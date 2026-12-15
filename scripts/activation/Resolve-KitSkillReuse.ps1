<#
.SYNOPSIS
    Reuse-First Skill & Resource Resolution Engine for Antigravity-Engineering-Kit (v1.5.2).
.DESCRIPTION
    Reads MANIFEST.yaml, scripts/installer/kit-profiles.json, setup/resource-registry.json,
    and upstream/manifests/upstream-registry.json to resolve Recommended, Complete (all 139
    original kit skills), or Custom installations using reuse-first priority:
    1. LOCAL_VALID -> 2. GLOBAL_REUSED -> 3. NEEDS_REPAIR -> 4. INSTALL_FROM_KIT -> 5. BLOCKED.
    Never overwrites user-modified skills silently.
#>

[CmdletBinding()]
param(
    [Parameter(Mandatory = $true)]
    [string]$TargetPath,

    [ValidateSet('Recommended', 'Complete', 'Custom')]
    [string]$Mode = 'Recommended',

    [string[]]$Profiles = @(),
    [string[]]$Skills = @(),
    [string]$GlobalSkillsPath = '',
    [switch]$Json
)

Set-StrictMode -Version Latest
$ErrorActionPreference = 'Stop'

$kitRoot = Split-Path -Parent (Split-Path -Parent $PSScriptRoot)
. (Join-Path $kitRoot 'scripts\installer\Kit-Common.ps1')

if ((($TargetPath -replace '/', '\') -split '\\') -contains '..') {
    throw "Path traversal segment '..' rejected: '$TargetPath'"
}
if (Test-KitUnsafePathInput -Path $TargetPath) {
    throw "Unsafe TargetPath rejected: '$TargetPath'"
}
$targetCanon = Get-KitCanonicalPath -Path $TargetPath
if (-not (Test-Path -LiteralPath $targetCanon -PathType Container)) {
    throw "TargetPath does not exist: '$targetCanon'"
}
if (Test-KitReparsePointPath -Path $targetCanon) {
    throw "Reparse point / junction TargetPath rejected: '$targetCanon'"
}

$kpReg = Get-KitProfileRegistry -SourceRoot $kitRoot
$resReg = ConvertFrom-KitJson -Path (Join-Path $kitRoot 'setup\resource-registry.json')

$userHome = [Environment]::GetFolderPath('UserProfile')
$globalDir = if (-not [string]::IsNullOrWhiteSpace($GlobalSkillsPath)) { $GlobalSkillsPath } else { Join-Path $userHome '.agents\skills' }

# Discover all original kit skills from .agents/skills/
$kitSkillsDir = Join-Path $kitRoot '.agents\skills'
$allKitSkills = @(Get-ChildItem -LiteralPath $kitSkillsDir -Directory | Sort-Object Name | ForEach-Object { $_.Name })

# Map skill -> profile(s) from kit-profiles.json
$skillProfileMap = @{}
foreach ($pName in $kpReg.Profiles.Keys) {
    foreach ($f in $kpReg.Profiles[$pName].Files) {
        if ($f -match '^\.agents/skills/([^/]+)/') {
            $sk = $Matches[1]
            if (-not $skillProfileMap.ContainsKey($sk)) {
                $skillProfileMap[$sk] = New-Object System.Collections.Generic.List[string]
            }
            if ($skillProfileMap[$sk] -notcontains $pName) {
                $skillProfileMap[$sk].Add($pName) | Out-Null
            }
        }
    }
}

$selectedProfiles = @()
if ($Mode -eq 'Complete') {
    $selectedProfiles = @(Get-KitJsonProperty -Object $kpReg.Bundles -Name 'full-kit' -DefaultValue @($kpReg.Profiles.Keys))
} elseif ($Mode -eq 'Recommended') {
    $recArgs = @{ TargetPath = $targetCanon; Json = $true }
    if (-not [string]::IsNullOrWhiteSpace($GlobalSkillsPath)) { $recArgs['GlobalSkillsPath'] = $GlobalSkillsPath }
    $rec = ((& (Join-Path $kitRoot 'scripts\intelligence\Get-ProfileRecommendations.ps1') @recArgs) -join "`n") | ConvertFrom-Json
    $selectedProfiles = @($rec.recommended_profiles)
} else {
    $req = if ($Profiles.Count -gt 0) { $Profiles } else { @('core') }
    $selectedProfiles = @(Resolve-KitProfiles -Registry $kpReg -RequestedProfiles $req -ResolveDependencies)
}

# Determine target skills list (all 139 kit skills + discoverable global routing skills like ui-ux-pro-max)
$routesCfg = ConvertFrom-KitJson -Path (Join-Path $kitRoot 'intelligence\routing-rules.json')
$routingGlobalSkills = New-Object System.Collections.Generic.List[string]
foreach ($rt in $routesCfg.routes) {
    foreach ($gs in @($rt.global_skills)) {
        if (-not [string]::IsNullOrWhiteSpace($gs) -and $routingGlobalSkills -notcontains $gs) {
            $routingGlobalSkills.Add($gs) | Out-Null
        }
    }
}

$targetSkills = New-Object System.Collections.Generic.List[string]
if ($Mode -eq 'Complete') {
    foreach ($sk in $allKitSkills) { $targetSkills.Add($sk) | Out-Null }
    foreach ($gs in $routingGlobalSkills) {
        if (($targetSkills -notcontains $gs) -and (Test-Path -LiteralPath (Join-Path $globalDir "$gs\SKILL.md") -PathType Leaf)) {
            $targetSkills.Add($gs) | Out-Null
        }
    }
} elseif ($Skills.Count -gt 0) {
    foreach ($sk in $Skills) { if ($targetSkills -notcontains $sk) { $targetSkills.Add($sk) | Out-Null } }
} else {
    foreach ($sk in $allKitSkills) {
        if ($skillProfileMap.ContainsKey($sk)) {
            $matchP = @($skillProfileMap[$sk] | Where-Object { $selectedProfiles -contains $_ })
            if ($matchP.Count -gt 0) { $targetSkills.Add($sk) | Out-Null }
        }
    }
    if ($selectedProfiles -contains 'frontend' -or $selectedProfiles -contains 'creative-web') {
        foreach ($gs in $routingGlobalSkills) {
            if (($targetSkills -notcontains $gs) -and (Test-Path -LiteralPath (Join-Path $globalDir "$gs\SKILL.md") -PathType Leaf)) {
                $targetSkills.Add($gs) | Out-Null
            }
        }
    }
}

# Check existing kit-installation.json for user modifications
$statePath = Join-Path $targetCanon '.engineering\kit-installation.json'
$installedFiles = @{}
if (Test-Path -LiteralPath $statePath -PathType Leaf) {
    $st = ConvertFrom-KitJson -Path $statePath
    $fObj = Get-KitJsonProperty -Object $st -Name 'files'
    if ($null -ne $fObj) {
        foreach ($prop in $fObj.PSObject.Properties) { $installedFiles[$prop.Name] = $prop.Value }
    }
}

function Test-ValidSkillMd {
    param([string]$SkillDir)
    $md = Join-Path $SkillDir 'SKILL.md'
    if (-not (Test-Path -LiteralPath $md -PathType Leaf)) { return $false }
    $raw = [System.IO.File]::ReadAllText($md, [System.Text.Encoding]::UTF8)
    return ($raw -match '(?s)^---\r?\n.*?name\s*:.*?description\s*:.*?\r?\n---')
}

$resolvedSkills = New-Object System.Collections.Generic.List[object]
foreach ($sk in $targetSkills) {
    $localDir = Join-Path $targetCanon ".agents\skills\$sk"
    $globalDirSk = Join-Path $globalDir $sk
    $kitDirSk = Join-Path $kitSkillsDir $sk

    $localOk = Test-ValidSkillMd -SkillDir $localDir
    $globalOk = Test-ValidSkillMd -SkillDir $globalDirSk
    $kitOk = Test-ValidSkillMd -SkillDir $kitDirSk

    $userMod = $false
    $relMd = ".agents/skills/$sk/SKILL.md"
    if ($localOk -and $installedFiles.ContainsKey($relMd)) {
        $rec = $installedFiles[$relMd]
        $diskHash = Get-KitFileSha256 -Path (Join-Path $localDir 'SKILL.md')
        if ($diskHash -ne [string]$rec.sha256) { $userMod = $true }
    }

    $action = 'INSTALL_FROM_KIT'
    $reason = 'Genuine kit/upstream skill ready for installation'
    if ($userMod) {
        $action = 'USER_MODIFIED_PRESERVED'
        $reason = 'Local skill has user modifications; preserved'
    } elseif ($localOk) {
        $action = 'LOCAL_VALID'
        $reason = 'Valid local skill already installed in .agents/skills/'
    } elseif ($globalOk) {
        $action = 'GLOBAL_REUSED'
        $reason = 'Compatible skill already discoverable in ~/.agents/skills/'
    } elseif ($installedFiles.ContainsKey($relMd) -and $kitOk) {
        $action = 'NEEDS_REPAIR'
        $reason = 'Previously installed skill missing on disk; eligible for repair'
    } elseif (-not $kitOk) {
        $action = 'BLOCKED'
        $reason = 'Skill source unavailable in kit .agents/skills/'
    }

    $resolvedSkills.Add([PSCustomObject]@{
        name         = $sk
        profiles     = if ($skillProfileMap.ContainsKey($sk)) { @($skillProfileMap[$sk].ToArray()) } else { @() }
        action       = $action
        reason       = $reason
        local_valid  = $localOk
        global_valid = $globalOk
    }) | Out-Null
}

# Include explicitly blocked entries from resource-registry.json
$blockedResources = @($resReg.resources | Where-Object { (Get-KitJsonProperty -Object $_ -Name 'status_override' -DefaultValue '') -eq 'BLOCKED' } | ForEach-Object {
    [PSCustomObject]@{ id = $_.id; name = $_.name; status = 'BLOCKED'; reason = $_.notes }
})

$out = [PSCustomObject]@{
    schema_version    = '1.0'
    mode              = $Mode
    target_path       = $targetCanon
    total_kit_skills  = $allKitSkills.Count
    selected_profiles = @($selectedProfiles)
    selected_skills   = @($resolvedSkills.ToArray())
    blocked_resources = $blockedResources
}

if ($Json) { $out | ConvertTo-Json -Depth 6; exit 0 }
Write-Host "Skill Resolution ($Mode): $($resolvedSkills.Count)/$($allKitSkills.Count) skills | Profiles=[$($selectedProfiles -join ', ')]"
exit 0
