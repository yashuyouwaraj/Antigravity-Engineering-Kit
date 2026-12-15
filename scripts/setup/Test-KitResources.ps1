<#
.SYNOPSIS
    Evidence-based resource status verifier for Antigravity-Engineering-Kit.
.DESCRIPTION
    Evaluates all resources in setup/resource-registry.json using actual evidence
    (INCLUDED, INSTALLED, DISCOVERED, CONFIGURED, CONNECTED, VERIFIED, OPTIONAL,
    NEEDS_SETUP, BLOCKED, DEFERRED). Never reports a configuration file as CONNECTED,
    never logs secret values, and makes zero network calls.
#>

[CmdletBinding()]
param(
    [string]$TargetPath = '',
    [string]$McpConfigPath = '',
    [string[]]$AuthenticatedMcpServers = @(),
    [string[]]$ConnectedMcpServers = @(),
    [string[]]$VerifiedResources = @(),
    [string[]]$DeferredResources = @(),
    [switch]$Json
)

Set-StrictMode -Version Latest
$ErrorActionPreference = 'Stop'

$kitRoot = Split-Path -Parent (Split-Path -Parent $PSScriptRoot)
. (Join-Path $kitRoot 'scripts\installer\Kit-Common.ps1')

$regPath = Join-Path $kitRoot 'setup\resource-registry.json'
if (-not (Test-Path -LiteralPath $regPath -PathType Leaf)) {
    throw "Missing setup/resource-registry.json"
}
$registry = ConvertFrom-KitJson -Path $regPath

$targetCanon = $null
$installedProfiles = @()
if (-not [string]::IsNullOrWhiteSpace($TargetPath)) {
    if ((($TargetPath -replace '/', '\') -split '\\') -contains '..') {
        throw "Path traversal segment '..' rejected: '$TargetPath'"
    }
    if (Test-KitUnsafePathInput -Path $TargetPath) {
        throw "Unsafe TargetPath rejected: '$TargetPath'"
    }
    $targetCanon = Get-KitCanonicalPath -Path $TargetPath
    if (Test-Path -LiteralPath $targetCanon -PathType Container) {
        if (Test-KitReparsePointPath -Path $targetCanon) {
            throw "Reparse point / junction TargetPath rejected: '$targetCanon'"
        }
        $stateFile = Join-Path $targetCanon '.engineering\kit-installation.json'
        if (Test-Path -LiteralPath $stateFile -PathType Leaf) {
            $state = ConvertFrom-KitJson -Path $stateFile
            $p = Get-KitJsonProperty -Object $state -Name 'installed_profiles'
            if ($null -ne $p) { $installedProfiles = @($p) }
        }
    }
}

$userHome = [Environment]::GetFolderPath('UserProfile')
$effectiveMcpPath = if ([string]::IsNullOrWhiteSpace($McpConfigPath)) { Join-Path $userHome '.gemini\config\mcp_config.json' } else { $McpConfigPath }
$mcpServersObj = $null
$mcpJsonError = $false
if (Test-Path -LiteralPath $effectiveMcpPath -PathType Leaf) {
    try {
        $mcpDoc = ConvertFrom-KitJson -Path $effectiveMcpPath
        $mcpServersObj = Get-KitJsonProperty -Object $mcpDoc -Name 'mcpServers'
    } catch {
        $mcpJsonError = $true
    }
}

function Test-SkillFrontmatterValid {
    param([string]$SkillMdPath)
    if (-not (Test-Path -LiteralPath $SkillMdPath -PathType Leaf)) { return $false }
    $raw = [System.IO.File]::ReadAllText($SkillMdPath, [System.Text.Encoding]::UTF8)
    if ($raw -notmatch '(?s)^---\r?\n(.*?)\r?\n---') { return $false }
    $fm = $Matches[1]
    return ($fm -match '(?m)^name\s*:' -and $fm -match '(?m)^description\s*:')
}

$results = New-Object System.Collections.Generic.List[object]

foreach ($res in $registry.resources) {
    $status = 'OPTIONAL'
    $evidence = ''
    $override = Get-KitJsonProperty -Object $res -Name 'status_override'
    $resProfiles = @($res.profiles)
    $profileRequested = ($installedProfiles.Count -gt 0 -and @($resProfiles | Where-Object { $installedProfiles -contains $_ }).Count -gt 0)

    if (-not [string]::IsNullOrWhiteSpace($override)) {
        $status = $override
        $evidence = [string](Get-KitJsonProperty -Object $res -Name 'notes' -DefaultValue 'Policy override')
    } elseif ($DeferredResources -contains $res.id) {
        $status = 'DEFERRED'
        $evidence = "Explicitly deferred by user/project configuration"
    } elseif ($VerifiedResources -contains $res.id) {
        $status = 'VERIFIED'
        $evidence = "Runtime build/test/tool verification recorded"
    } elseif ($res.category -eq 'skill-pack') {
        $agRel = [string]$res.antigravity_path
        $checkRoot = if ($null -ne $targetCanon) { $targetCanon } else { $kitRoot }
        $sampleRel = ($agRel -replace '\*', '') -replace '/', '\'
        if ($agRel -like '*stitch-*') {
            $sampleSkillMd = Join-Path $checkRoot '.agents\skills\stitch-loop\SKILL.md'
        } else {
            $sampleSkillMd = Join-Path $checkRoot (Join-Path $sampleRel 'SKILL.md')
        }
        if ($null -ne $targetCanon) {
            if (Test-SkillFrontmatterValid -SkillMdPath $sampleSkillMd) {
                $status = 'DISCOVERED'
                $evidence = "Valid SKILL.md frontmatter present in target .agents/skills/ (restart Antigravity session if newly added)"
            } elseif ($profileRequested) {
                $status = 'NEEDS_SETUP'
                $evidence = "Profile installed but expected skill missing in target .agents/skills/"
            } elseif ($res.included_in_kit) {
                $status = 'INCLUDED'
                $evidence = "Included in kit source; install profile [$($resProfiles -join ', ')] to add to target"
            }
        } else {
            if (Test-SkillFrontmatterValid -SkillMdPath $sampleSkillMd) {
                $status = 'DISCOVERED'
                $evidence = "Valid SKILL.md frontmatter present in kit .agents/skills/"
            } else {
                $status = 'INCLUDED'
                $evidence = "Present in $($res.local_path)"
            }
        }
    } elseif ($res.category -eq 'component-library') {
        $libRel = ([string]$res.local_path) -replace '/', '\'
        $inTarget = ($null -ne $targetCanon -and (Test-Path -LiteralPath (Join-Path $targetCanon $libRel) -PathType Container))
        if ($res.id -eq 'magicui' -and $inTarget) {
            $status = 'INSTALLED'
            $evidence = "Vendored Magic UI registry components present in target; run npx shadcn@latest add in app"
        } elseif ($res.included_in_kit) {
            $status = 'INCLUDED'
            $evidence = "Guide/assets in $($res.local_path); install components into app via official CLI"
        } else {
            $status = 'OPTIONAL'
            $evidence = "External component registry; install into app via $($res.install_command)"
        }
    } elseif ($res.category -eq 'cli') {
        $cliName = [string](Get-KitJsonProperty -Object $res -Name 'cli_command' -DefaultValue $res.id)
        $cmd = Get-Command -Name $cliName -ErrorAction SilentlyContinue | Select-Object -First 1
        if ($null -ne $cmd) {
            $status = 'INSTALLED'
            $evidence = "CLI binary '$cliName' found on PATH"
        } else {
            $status = 'OPTIONAL'
            $evidence = "Optional CLI '$cliName' not on PATH (can run via npx)"
        }
    } elseif ($res.category -eq 'mcp-server') {
        if ($mcpJsonError) {
            $status = 'BLOCKED'
            $evidence = "Invalid JSON in MCP config file (redacted)"
        } elseif ($null -eq $mcpServersObj) {
            $status = if ($profileRequested) { 'NEEDS_SETUP' } else { 'OPTIONAL' }
            $evidence = "No mcp_config.json found; opt-in configuration required"
        } else {
            $keys = @(Get-KitJsonProperty -Object $res -Name 'mcp_server_keys' -DefaultValue @($res.id))
            $matchedKey = $null
            $matchedVal = $null
            foreach ($k in $keys) {
                $v = Get-KitJsonProperty -Object $mcpServersObj -Name $k
                if ($null -ne $v) { $matchedKey = $k; $matchedVal = $v; break }
            }
            if ($null -eq $matchedVal) {
                $status = if ($profileRequested) { 'NEEDS_SETUP' } else { 'OPTIONAL' }
                $evidence = "Server not configured in mcp_config.json"
            } else {
                $rawJson = $matchedVal | ConvertTo-Json -Depth 6 -Compress
                $hasLegacyUrl = ($null -ne (Get-KitJsonProperty -Object $matchedVal -Name 'url') -or $null -ne (Get-KitJsonProperty -Object $matchedVal -Name 'httpUrl') -or $null -ne (Get-KitJsonProperty -Object $matchedVal -Name 'sseUrl'))
                $hasPlaceholder = ($rawJson -match '\$\{[A-Za-z0-9_]+\}')
                $hasEmptyCred = ($rawJson -match '"(Authorization|X-Goog-Api-Key|x-api-key|API_KEY)"\s*:\s*"(Bearer\s*)?"')
                $hasTokenCred = ($rawJson -match '"(Authorization|X-Goog-Api-Key|x-api-key|API_KEY)"\s*:\s*"[^"]+"')
                if ($hasLegacyUrl) {
                    $status = 'NEEDS_SETUP'
                    $evidence = "Entry '$matchedKey' uses unsupported legacy url/httpUrl/sseUrl; use serverUrl"
                } elseif ($hasPlaceholder -or $hasEmptyCred) {
                    $status = 'NEEDS_SETUP'
                    $evidence = "Entry '$matchedKey' has missing or unexpanded credential placeholder (Antigravity does not expand `${VAR}`)"
                } elseif ($ConnectedMcpServers -contains $matchedKey -or $ConnectedMcpServers -contains $res.id) {
                    $status = 'CONNECTED'
                    $evidence = "Entry '$matchedKey' configured and live connection attested"
                } elseif ($AuthenticatedMcpServers -contains $matchedKey -or $AuthenticatedMcpServers -contains $res.id -or ($hasTokenCred -and -not $hasPlaceholder -and -not $hasEmptyCred)) {
                    $status = 'AUTHENTICATED'
                    $evidence = "Entry '$matchedKey' has non-placeholder auth configured (values redacted; invoke tool in Antigravity to verify CONNECTED)"
                } else {
                    $status = 'CONFIGURED'
                    $evidence = "Entry '$matchedKey' present in mcp_config.json without credentials (OAuth/anonymous or auth pending)"
                }
            }
        }
    } elseif ($res.category -eq 'global-skill-pack') {
        $gsDir = Join-Path $userHome '.agents\skills'
        if (Test-Path -LiteralPath $gsDir -PathType Container) {
            $found = @(Get-ChildItem -LiteralPath $gsDir -Directory -ErrorAction SilentlyContinue | ForEach-Object { $_.Name })
            $status = if ($found.Count -gt 0) { 'DISCOVERED' } else { 'OPTIONAL' }
            $evidence = "$($found.Count) global skill(s) detected in ~/.agents/skills/"
        } else {
            $status = 'OPTIONAL'
            $evidence = "No global ~/.agents/skills/ directory"
        }
    } elseif ($res.category -eq 'global-plugin') {
        $gpDir = Join-Path $userHome '.gemini\config\plugins'
        if (Test-Path -LiteralPath $gpDir -PathType Container) {
            $found = @(Get-ChildItem -LiteralPath $gpDir -Directory -ErrorAction SilentlyContinue | ForEach-Object { $_.Name })
            $status = if ($found.Count -gt 0) { 'INSTALLED' } else { 'OPTIONAL' }
            $evidence = "$($found.Count) global plugin(s) detected in ~/.gemini/config/plugins/"
        } else {
            $status = 'OPTIONAL'
            $evidence = "No global ~/.gemini/config/plugins/ directory"
        }
    }

    $results.Add([PSCustomObject]@{
        id       = $res.id
        name     = $res.name
        category = $res.category
        status   = $status
        evidence = $evidence
    }) | Out-Null
}

$hasJava = $null -ne (Get-Command -Name 'java' -ErrorAction SilentlyContinue | Select-Object -First 1)
$hasJavac = $null -ne (Get-Command -Name 'javac' -ErrorAction SilentlyContinue | Select-Object -First 1)
$hasMvn = $null -ne (Get-Command -Name 'mvn' -ErrorAction SilentlyContinue | Select-Object -First 1)
$hasGradle = $null -ne (Get-Command -Name 'gradle' -ErrorAction SilentlyContinue | Select-Object -First 1)
$hasMvnw = ($null -ne $targetCanon -and (Test-Path -LiteralPath (Join-Path $targetCanon 'mvnw.cmd') -PathType Leaf))
$hasGradlew = ($null -ne $targetCanon -and (Test-Path -LiteralPath (Join-Path $targetCanon 'gradlew.bat') -PathType Leaf))
$hasPom = ($null -ne $targetCanon -and (Test-Path -LiteralPath (Join-Path $targetCanon 'pom.xml') -PathType Leaf))
$hasBuildGradle = ($null -ne $targetCanon -and (Test-Path -LiteralPath (Join-Path $targetCanon 'build.gradle') -PathType Leaf))

$javaBuildStatus = 'OPTIONAL'
if ($hasPom -and -not $hasMvn -and -not $hasMvnw) {
    $javaBuildStatus = 'NEEDS_SETUP'
} elseif ($hasBuildGradle -and -not $hasGradle -and -not $hasGradlew) {
    $javaBuildStatus = 'NEEDS_SETUP'
} elseif (($hasPom -and ($hasMvn -or $hasMvnw)) -or ($hasBuildGradle -and ($hasGradle -or $hasGradlew))) {
    $javaBuildStatus = 'INSTALLED'
}

$javaReadiness = [PSCustomObject]@{
    status      = $javaBuildStatus
    java        = $hasJava
    javac       = $hasJavac
    mvn         = $hasMvn
    gradle      = $hasGradle
    mvnw_cmd    = $hasMvnw
    gradlew_bat = $hasGradlew
}

$output = [PSCustomObject]@{
    kit_version          = $registry.kit_version
    target_path          = $targetCanon
    java_build_readiness = $javaReadiness
    resources            = @($results.ToArray())
}

if ($Json) {
    $output | ConvertTo-Json -Depth 6
    exit 0
}

Write-Host "=== Antigravity Resource Status (v$($registry.kit_version)) ===" -ForegroundColor Cyan
foreach ($r in $results) {
    Write-Host ("[{0,-11}] {1,-32} ({2}) -- {3}" -f $r.status, $r.id, $r.category, $r.evidence)
}
exit 0
