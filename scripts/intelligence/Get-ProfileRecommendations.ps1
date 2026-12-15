<#
.SYNOPSIS
    Adaptive Profile Recommendation Engine for Antigravity-Engineering-Kit (v1.5.0).
.DESCRIPTION
    Reads a target repository's project profile, maps detected technologies to minimal
    profiles via intelligence/recommendation-rules.json, reuses global skills, detects
    duplicates, estimates file/byte overhead, and explains every recommendation.
#>

[CmdletBinding()]
param(
    [Parameter(Mandatory = $true)]
    [string]$TargetPath,

    [string]$McpConfigPath = '',
    [string]$GlobalSkillsPath = '',
    [string]$ProjectProfileJson = '',
    [switch]$Json
)

Set-StrictMode -Version Latest
$ErrorActionPreference = 'Stop'

$kitRoot = Split-Path -Parent (Split-Path -Parent $PSScriptRoot)
. (Join-Path $kitRoot 'scripts\installer\Kit-Common.ps1')

$profJson = if (-not [string]::IsNullOrWhiteSpace($ProjectProfileJson)) {
    $ProjectProfileJson
} else {
    $profArgs = @{ TargetPath = $TargetPath; Json = $true }
    if (-not [string]::IsNullOrWhiteSpace($McpConfigPath)) { $profArgs['McpConfigPath'] = $McpConfigPath }
    if (-not [string]::IsNullOrWhiteSpace($GlobalSkillsPath)) { $profArgs['GlobalSkillsPath'] = $GlobalSkillsPath }
    (& (Join-Path $PSScriptRoot 'Get-ProjectProfile.ps1') @profArgs) -join "`n"
}
$project = $profJson | ConvertFrom-Json

$rules = ConvertFrom-KitJson -Path (Join-Path $kitRoot 'intelligence\recommendation-rules.json')
$kpReg = Get-KitProfileRegistry -SourceRoot $kitRoot

function Get-DetectedNames {
    param($Items)
    $list = New-Object System.Collections.Generic.List[string]
    if ($null -eq $Items) { return @() }
    foreach ($it in @($Items)) {
        if ($null -ne $it -and ($null -ne $it.PSObject.Properties['name'])) {
            $list.Add([string]$it.name) | Out-Null
        }
    }
    return @($list)
}

$langNames = Get-DetectedNames $project.languages
$fwNames = Get-DetectedNames $project.frameworks
$aiNames = Get-DetectedNames $project.ai_rag
$infraNames = (Get-DetectedNames $project.infrastructure) + (Get-DetectedNames $project.observability)
$testNames = Get-DetectedNames $project.testing
$cicdNames = Get-DetectedNames $project.cicd
$dbNames = Get-DetectedNames $project.databases

$recSet = New-Object System.Collections.Generic.List[string]
$optSet = New-Object System.Collections.Generic.List[string]
$reasons = [ordered]@{}

foreach ($bp in @($rules.baseline_profiles)) {
    if ($recSet -notcontains $bp) { $recSet.Add($bp) | Out-Null }
    $reasons[$bp] = "Required baseline engineering rules, Gravitas integration, and setup utilities"
}

function Test-AnyMatch {
    param([string[]]$Have, [string[]]$Want)
    if ($null -eq $Want -or $Want.Count -eq 0) { return $false }
    foreach ($w in $Want) { if ($Have -contains $w) { return $true } }
    return $false
}

foreach ($rule in $rules.rules) {
    $matched = $false
    if (Test-AnyMatch $fwNames (Get-KitJsonProperty -Object $rule -Name 'match_any_frameworks')) { $matched = $true }
    if (Test-AnyMatch $langNames (Get-KitJsonProperty -Object $rule -Name 'match_any_languages')) { $matched = $true }
    if (Test-AnyMatch $aiNames (Get-KitJsonProperty -Object $rule -Name 'match_any_ai_rag')) { $matched = $true }
    if (Test-AnyMatch $infraNames (Get-KitJsonProperty -Object $rule -Name 'match_any_infra')) { $matched = $true }
    if (Test-AnyMatch $testNames (Get-KitJsonProperty -Object $rule -Name 'match_any_testing')) { $matched = $true }
    if (Test-AnyMatch $cicdNames (Get-KitJsonProperty -Object $rule -Name 'match_any_cicd')) { $matched = $true }
    if (Test-AnyMatch $dbNames (Get-KitJsonProperty -Object $rule -Name 'match_any_databases')) { $matched = $true }
    if ($rule.profile -eq 'integrations' -and $null -ne $project.antigravity_state.configured_mcp_servers -and @($project.antigravity_state.configured_mcp_servers).Count -gt 0) { $matched = $true }

    if ($matched) {
        $isOpt = [bool](Get-KitJsonProperty -Object $rule -Name 'optional' -DefaultValue $false)
        if ($isOpt) {
            if ($optSet -notcontains $rule.profile -and $recSet -notcontains $rule.profile) {
                $optSet.Add($rule.profile) | Out-Null
                $reasons[$rule.profile] = $rule.reason
            }
        } else {
            if ($recSet -notcontains $rule.profile) {
                $recSet.Add($rule.profile) | Out-Null
                $reasons[$rule.profile] = $rule.reason
            }
        }
    }
}

$resolvedRec = Resolve-KitProfiles -Registry $kpReg -RequestedProfiles @($recSet.ToArray()) -ResolveDependencies
foreach ($rp in $resolvedRec) {
    if (-not $reasons.Contains($rp)) { $reasons[$rp] = "Required dependency of selected profile" }
}

$alreadyInstalled = @($project.antigravity_state.installed_profiles)
$globalSkills = @($project.antigravity_state.global_skills)
$localSkills = @($project.antigravity_state.local_skills)
$duplicates = @($localSkills | Where-Object { $globalSkills -contains $_ })

# Estimate files & bytes for recommended profiles (total and net-new)
$estFiles = 0
$estBytes = [long]0
$netNewFiles = 0
$netNewBytes = [long]0
$installedFilesSet = @{}
foreach ($ap in $alreadyInstalled) {
    $apObj = $kpReg.Profiles[$ap]
    if ($null -ne $apObj) {
        foreach ($rel in $apObj.Files) { $installedFilesSet[$rel] = $true }
    }
}
$seenPaths = @{}
foreach ($pName in $resolvedRec) {
    $pObj = $kpReg.Profiles[$pName]
    if ($null -eq $pObj) { continue }
    foreach ($rel in $pObj.Files) {
        if ($seenPaths.ContainsKey($rel)) { continue }
        $seenPaths[$rel] = $true
        $estFiles++
        $full = Join-Path $kitRoot ($rel -replace '/', '\')
        $fLen = [long]0
        if (Test-Path -LiteralPath $full -PathType Leaf) {
            $fLen = (Get-Item -LiteralPath $full).Length
            $estBytes += $fLen
        }
        if (-not $installedFilesSet.ContainsKey($rel)) {
            $netNewFiles++
            $netNewBytes += $fLen
        }
    }
}

$missingPrereqs = New-Object System.Collections.Generic.List[string]
if ($langNames -contains 'Java') {
    if ($null -eq (Get-Command 'java' -ErrorAction SilentlyContinue)) {
        $missingPrereqs.Add("Java runtime ('java') not found on PATH") | Out-Null
    }
    $hasMvn = $null -ne (Get-Command 'mvn' -ErrorAction SilentlyContinue)
    $hasMvnw = Test-Path -LiteralPath (Join-Path $project.target_path 'mvnw.cmd') -PathType Leaf
    if (-not $hasMvn -and -not $hasMvnw -and (Test-Path -LiteralPath (Join-Path $project.target_path 'pom.xml') -PathType Leaf)) {
        $missingPrereqs.Add("Maven ('mvn') or 'mvnw.cmd' not found for pom.xml") | Out-Null
    }
    $hasGradle = $null -ne (Get-Command 'gradle' -ErrorAction SilentlyContinue)
    $hasGradlew = Test-Path -LiteralPath (Join-Path $project.target_path 'gradlew.bat') -PathType Leaf
    $hasBuildGradle = (Test-Path -LiteralPath (Join-Path $project.target_path 'build.gradle') -PathType Leaf) -or (Test-Path -LiteralPath (Join-Path $project.target_path 'build.gradle.kts') -PathType Leaf)
    if (-not $hasGradle -and -not $hasGradlew -and $hasBuildGradle) {
        $missingPrereqs.Add("Gradle ('gradle') or 'gradlew.bat' not found for build.gradle") | Out-Null
    }
}
if ($langNames -contains 'Python' -and $null -eq (Get-Command 'python' -ErrorAction SilentlyContinue) -and $null -eq (Get-Command 'py' -ErrorAction SilentlyContinue)) {
    $missingPrereqs.Add("Python runtime ('python' or 'py') not found on PATH") | Out-Null
}
if (($langNames -contains 'JavaScript' -or $langNames -contains 'TypeScript') -and $null -eq (Get-Command 'node' -ErrorAction SilentlyContinue)) {
    $missingPrereqs.Add("Node.js runtime ('node') not found on PATH") | Out-Null
}

$outObj = [PSCustomObject]@{
    schema_version        = '1.0'
    kit_version           = $project.kit_version
    target_path           = $project.target_path
    recommended_profiles  = @($resolvedRec)
    optional_profiles     = @($optSet.ToArray())
    already_installed     = $alreadyInstalled
    global_reused         = $globalSkills
    duplicate_warnings    = $duplicates
    missing_prerequisites = @($missingPrereqs.ToArray())
    estimated_files       = $estFiles
    estimated_bytes       = $estBytes
    net_new_files         = $netNewFiles
    net_new_bytes         = $netNewBytes
    reasons               = [PSCustomObject]$reasons
}

if ($Json) {
    $outObj | ConvertTo-Json -Depth 6
    exit 0
}

Write-Host "=== Adaptive Profile Recommendations ===" -ForegroundColor Cyan
Write-Host "Recommended: $($resolvedRec -join ', ') ($estFiles files, $([math]::Round($estBytes / 1024.0, 1)) KB)"
if ($optSet.Count -gt 0) { Write-Host "Optional:    $($optSet -join ', ')" }
foreach ($k in $reasons.Keys) { Write-Host "  - ${k}: $($reasons[$k])" }
exit 0
