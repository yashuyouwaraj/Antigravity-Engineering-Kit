<#
.SYNOPSIS
    Multi-Agent Activation & Task-Routing Bootstrapper for Antigravity-Engineering-Kit (v1.5.2).
.DESCRIPTION
    Dynamically discovers existing agent definitions in the target repository (.agents/agents/*.md),
    kit source, and global gravitas-native plugin without overwriting user-customized agents.
    Generates .agents/AGENT-ACTIVATION.md and distinguishes installed definitions from live
    runtime execution (NEEDS_RUNTIME_VERIFICATION).
#>

[CmdletBinding()]
param(
    [Parameter(Mandatory = $true)]
    [string]$TargetPath,

    [string]$GlobalSkillsPath = '',
    [string]$GravitasPathOverride = '',
    [switch]$SkipActivation,
    [switch]$DryRun,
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

function Read-KitAgentDefinition {
    param(
        [string]$FilePath,
        [string]$SourceLabel,
        [string]$DefaultStatus
    )
    $raw = [System.IO.File]::ReadAllText($FilePath)
    $baseName = [System.IO.Path]::GetFileNameWithoutExtension($FilePath)
    $name = $baseName
    $desc = ''
    $permMode = ''
    $tools = New-Object System.Collections.Generic.List[string]

    if ($raw -match '(?s)^---\r?\n(.*?)\r?\n---') {
        $fm = $Matches[1]
        if ($fm -match '(?m)^name:\s*(.+)$') { $name = $Matches[1].Trim().Trim('"').Trim("'") }
        if ($fm -match '(?m)^description:\s*(.+)$') { $desc = $Matches[1].Trim().Trim('"').Trim("'") }
        if ($fm -match '(?m)^permissionMode:\s*(.+)$') { $permMode = $Matches[1].Trim() }
        if ($fm -match '(?ms)^tools:\s*\r?\n((?:\s+-\s+.+\r?\n?)+)') {
            foreach ($line in ($Matches[1] -split '\r?\n')) {
                if ($line -match '^\s+-\s+(.+)$') { $tools.Add($Matches[1].Trim()) | Out-Null }
            }
        }
    }
    if ([string]::IsNullOrWhiteSpace($desc)) { $desc = "Agent definition loaded from $SourceLabel" }

    return [PSCustomObject]@{
        name               = $name
        description        = $desc
        source             = $SourceLabel
        source_path        = $FilePath
        permission_mode    = $permMode
        tools              = @($tools.ToArray())
        availability       = if ($SourceLabel -eq 'gravitas-native') { 'NATIVE_PLUGIN_DETECTED' } else { 'AVAILABLE_LOCAL' }
        activation_status  = $DefaultStatus
        runtime_status     = 'NEEDS_RUNTIME_VERIFICATION'
    }
}

$userHome = [Environment]::GetFolderPath('UserProfile')
$gravitasPluginDir = if (-not [string]::IsNullOrWhiteSpace($GravitasPathOverride)) {
    $GravitasPathOverride
} else {
    Join-Path $userHome '.gemini\config\plugins\gravitas-native'
}
$gravitasDetected = Test-Path -LiteralPath $gravitasPluginDir -PathType Container

$discoveredAgents = New-Object System.Collections.Generic.List[object]
$seenNames = @{}

# Always include Main Antigravity Orchestrator as the runtime coordinator
$discoveredAgents.Add([PSCustomObject]@{
    name              = 'Main Orchestrator'
    description       = 'Analyze task, select skills, coordinate plan/approval, delegate, and summarize.'
    source            = 'Antigravity Runtime'
    source_path       = 'runtime'
    permission_mode   = 'coordinator'
    tools             = @()
    availability      = 'ACTIVE_IN_RUNTIME'
    activation_status = 'ACTIVE_IN_RUNTIME'
    runtime_status    = 'ACTIVE_IN_RUNTIME'
}) | Out-Null
$seenNames['main orchestrator'] = $true

# 1. Discover target repository .agents/agents/*.md (preserving user-customized agents)
$targetAgentsDir = Join-Path $targetCanon '.agents\agents'
if (Test-Path -LiteralPath $targetAgentsDir -PathType Container) {
    foreach ($f in (Get-ChildItem -LiteralPath $targetAgentsDir -Filter '*.md' -File | Sort-Object Name)) {
        $def = Read-KitAgentDefinition -FilePath $f.FullName -SourceLabel '.agents/agents' -DefaultStatus 'INSTALLED'
        if (-not $seenNames.ContainsKey($def.name.ToLowerInvariant())) {
            $seenNames[$def.name.ToLowerInvariant()] = $true
            $discoveredAgents.Add($def) | Out-Null
        }
    }
}

# 2. Discover gravitas-native plugin agents/*.md
$gravAgentsDir = Join-Path $gravitasPluginDir 'agents'
if ($gravitasDetected -and (Test-Path -LiteralPath $gravAgentsDir -PathType Container)) {
    foreach ($f in (Get-ChildItem -LiteralPath $gravAgentsDir -Filter '*.md' -File | Sort-Object Name)) {
        $def = Read-KitAgentDefinition -FilePath $f.FullName -SourceLabel 'gravitas-native' -DefaultStatus 'NATIVE_PLUGIN_DETECTED'
        if (-not $seenNames.ContainsKey($def.name.ToLowerInvariant())) {
            $seenNames[$def.name.ToLowerInvariant()] = $true
            $discoveredAgents.Add($def) | Out-Null
        }
    }
}

$architectInstalled = $seenNames.ContainsKey('architect')
$implementerInstalled = $seenNames.ContainsKey('implementer')

$rulesDir = Join-Path $targetCanon '.agents\rules'
$ruleCount = if (Test-Path -LiteralPath $rulesDir -PathType Container) { @(Get-ChildItem -LiteralPath $rulesDir -Filter '*.md' -File).Count } else { 0 }

$skillsDir = Join-Path $targetCanon '.agents\skills'
$localSkillCount = if (Test-Path -LiteralPath $skillsDir -PathType Container) { @(Get-ChildItem -LiteralPath $skillsDir -Directory).Count } else { 0 }
$gsDir = if (-not [string]::IsNullOrWhiteSpace($GlobalSkillsPath)) { $GlobalSkillsPath } else { Join-Path $userHome '.agents\skills' }
$globalSkillCount = if (Test-Path -LiteralPath $gsDir -PathType Container) { @(Get-ChildItem -LiteralPath $gsDir -Directory).Count } else { 0 }

$routesCfg = ConvertFrom-KitJson -Path (Join-Path $kitRoot 'intelligence\routing-rules.json')
$routeRows = New-Object System.Collections.Generic.List[string]
foreach ($rt in $routesCfg.routes) {
    $allSk = (@($rt.upstream_skills) + @($rt.local_skills) + @($rt.global_skills)) -join ', '
    $routeRows.Add("| ``$($rt.intent)`` | ``$($rt.recommended_subagent)`` | $allSk |") | Out-Null
}

$agentRows = New-Object System.Collections.Generic.List[string]
foreach ($ag in $discoveredAgents) {
    $agentRows.Add("| **$($ag.name)** | ``$($ag.source)`` | $($ag.description) | $($ag.activation_status) |") | Out-Null
}

$activationContent = @(
    "# Antigravity Multi-Agent & Skill Activation Guide",
    "",
    "Generated by Antigravity Engineering Kit v1.5.2. Load skills on demand from ``.agents/skills/<name>/SKILL.md`` or global ``~/.agents/skills/<name>/SKILL.md``.",
    "",
    "## Available Agent Roles",
    "",
    "| Role | Owner | Responsibility | Status |",
    "|---|---|---|---|",
    ($agentRows -join "`n"),
    "",
    "## Task-to-Skill & Agent Routing",
    "",
    "| Intent | Subagent | On-Demand Skills |",
    "|---|---|---|",
    ($routeRows -join "`n"),
    "",
    "## Least-Privilege Credential & Safety Boundaries",
    "",
    "- Agents may inspect environment variable **names** and ``.env.example`` placeholders, **never** print or echo raw secret values.",
    "- Never place private keys in ``VITE_*``, ``NEXT_PUBLIC_*``, or browser bundles.",
    "- Never modify ``.gravitas/`` internals, bypass approval gates, or stage/commit Git changes without authorization.",
    "",
    "## Runtime Verification Note",
    "",
    "- Live Antigravity subagent delegation requires an active Antigravity Desktop session (``NEEDS_RUNTIME_VERIFICATION``)."
) -join "`n"

$activationRel = '.agents/AGENT-ACTIVATION.md'
$activationFull = Join-Path $targetCanon '.agents\AGENT-ACTIVATION.md'
if (-not $DryRun -and -not $SkipActivation) {
    Write-KitUtf8NoBomFile -Path $activationFull -Content $activationContent
}

$out = [PSCustomObject]@{
    schema_version         = '1.0'
    target_path            = $targetCanon
    dry_run                = [bool]$DryRun
    skipped                = [bool]$SkipActivation
    activation_file        = $activationRel
    architect_installed    = $architectInstalled
    implementer_installed  = $implementerInstalled
    gravitas_native_found  = $gravitasDetected
    rules_count            = $ruleCount
    local_skills_count     = $localSkillCount
    global_skills_count    = $globalSkillCount
    runtime_execution      = 'NEEDS_RUNTIME_VERIFICATION'
    discovered_agents      = @($discoveredAgents.ToArray())
    roles                  = @(
        [PSCustomObject]@{ role = 'main-orchestrator'; owner = 'antigravity'; status = 'NEEDS_RUNTIME_VERIFICATION' },
        [PSCustomObject]@{ role = 'architect'; owner = 'kit'; status = if ($architectInstalled) { 'INSTALLED' } else { 'NEEDS_SETUP' } },
        [PSCustomObject]@{ role = 'implementer'; owner = 'kit'; status = if ($implementerInstalled) { 'INSTALLED' } else { 'NEEDS_SETUP' } },
        [PSCustomObject]@{ role = 'investigator'; owner = 'gravitas-native'; status = if ($gravitasDetected) { 'NATIVE_PLUGIN_DETECTED' } else { 'NEEDS_SETUP' } },
        [PSCustomObject]@{ role = 'impact-auditor'; owner = 'gravitas-native'; status = if ($gravitasDetected) { 'NATIVE_PLUGIN_DETECTED' } else { 'NEEDS_SETUP' } },
        [PSCustomObject]@{ role = 'verifier'; owner = 'gravitas-native'; status = if ($gravitasDetected) { 'NATIVE_PLUGIN_DETECTED' } else { 'NEEDS_SETUP' } }
    )
}

if ($Json) { $out | ConvertTo-Json -Depth 6; exit 0 }
Write-Host "Multi-Agent Activation: discovered=$($discoveredAgents.Count) | architect=$architectInstalled | implementer=$implementerInstalled | gravitas-native=$gravitasDetected | skipped=$SkipActivation | runtime=NEEDS_RUNTIME_VERIFICATION"
exit 0
