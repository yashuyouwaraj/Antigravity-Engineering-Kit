<#
.SYNOPSIS
    Project AI Readiness & First-Run Validation Verifier for Antigravity-Engineering-Kit (v1.5.2).
.DESCRIPTION
    Implements the central acceptance chain:
    INSTALL -> CONFIGURE -> ACTIVATE -> CONNECT -> VERIFY -> READY.
    Audits Skills, Agents, Rules/Workflows, MCP Integrations, Application Env/Boundaries,
    and Security (.gitignore, Git tracking, frontend secret exposure). Never claims live
    Antigravity runtime execution is verified without runtime evidence
    (NEEDS_RUNTIME_VERIFICATION).
#>

[CmdletBinding()]
param(
    [Parameter(Mandatory = $true)]
    [string]$TargetPath,

    [string]$McpConfigPath = '',
    [string]$GlobalSkillsPath = '',
    [switch]$RuntimeVerified,
    [string[]]$AuthenticatedMcpServers = @(),
    [string[]]$ConnectedMcpServers = @(),
    [string[]]$VerifiedMcpTools = @(),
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

# 1. INSTALL check (Test-KitInstallation.ps1)
$instStatePath = Join-Path $targetCanon '.engineering\kit-installation.json'
$installStatus = 'NEEDS_SETUP'
$integrityOk = $false
$missingCount = 0
$modifiedCount = 0
if (Test-Path -LiteralPath $instStatePath -PathType Leaf) {
    $valOut = (& (Join-Path $kitRoot 'scripts\Test-KitInstallation.ps1') -TargetPath $targetCanon -Json) -join "`n"
    $valObj = $valOut | ConvertFrom-Json
    $installStatus = [string]$valObj.status
    $integrityOk = [bool]$valObj.integrity_ok
    $missingCount = @($valObj.missing_files).Count
    $modifiedCount = @($valObj.modified_files).Count
}

# 2. CONFIGURE & CONNECT check (Test-KitResources.ps1)
$resArgs = @{ TargetPath = $targetCanon; Json = $true }
if (-not [string]::IsNullOrWhiteSpace($McpConfigPath)) { $resArgs['McpConfigPath'] = $McpConfigPath }
if ($AuthenticatedMcpServers.Count -gt 0) { $resArgs['AuthenticatedMcpServers'] = $AuthenticatedMcpServers }
if ($ConnectedMcpServers.Count -gt 0) { $resArgs['ConnectedMcpServers'] = $ConnectedMcpServers }
$resObj = ((& (Join-Path $kitRoot 'scripts\setup\Test-KitResources.ps1') @resArgs) -join "`n") | ConvertFrom-Json

$mcpResources = @($resObj.resources | Where-Object { $_.category -eq 'mcp-server' })
$mcpServersSummary = New-Object System.Collections.Generic.List[object]
foreach ($mr in $mcpResources) {
    $srvId = [string]$mr.id
    $srvStatus = [string]$mr.status
    $toolsVerified = @($VerifiedMcpTools | Where-Object { $_ -like "$srvId*" -or $_ -eq $srvId })
    $connStatus = if ($toolsVerified.Count -gt 0) {
        'VERIFIED'
    } elseif ($ConnectedMcpServers -contains $srvId -or $srvStatus -eq 'CONNECTED') {
        'CONNECTED'
    } elseif ($srvStatus -eq 'NEEDS_SETUP' -and ([string]$mr.evidence -match 'placeholder|401|auth|OAuth')) {
        'NEEDS_AUTH'
    } elseif ($srvStatus -in @('CONFIGURED', 'AUTHENTICATED')) {
        'EVALUATED_OFFLINE'
    } elseif ($srvStatus -eq 'NEEDS_SETUP') {
        'NOT_CONFIGURED'
    } else {
        $srvStatus
    }
    $mcpServersSummary.Add([PSCustomObject]@{
        id                  = $srvId
        config_status       = $srvStatus
        auth_status         = if ($AuthenticatedMcpServers -contains $srvId -or $srvStatus -eq 'AUTHENTICATED') { 'AUTHENTICATED' } elseif ($connStatus -eq 'NEEDS_AUTH') { 'NEEDS_AUTH' } else { 'UNVERIFIED' }
        connection_status   = $connStatus
        callable_tools      = @($toolsVerified)
        tools_verified      = ($toolsVerified.Count -gt 0)
        evidence            = [string]$mr.evidence
    }) | Out-Null
}

$connectStage = if ($VerifiedMcpTools.Count -gt 0) {
    'VERIFIED'
} elseif ($ConnectedMcpServers.Count -gt 0) {
    'CONNECTED'
} elseif (@($mcpServersSummary | Where-Object { $_.connection_status -eq 'NEEDS_AUTH' }).Count -gt 0) {
    'NEEDS_AUTH'
} elseif (@($mcpServersSummary | Where-Object { $_.connection_status -eq 'EVALUATED_OFFLINE' }).Count -gt 0) {
    'EVALUATED_OFFLINE'
} else {
    'EVALUATED_OFFLINE'
}

# 3. ACTIVATE check (Skills, Rules, Agent Activation)
$activationFile = Join-Path $targetCanon '.agents\AGENT-ACTIVATION.md'
$activationPresent = Test-Path -LiteralPath $activationFile -PathType Leaf
$rulesDir = Join-Path $targetCanon '.agents\rules'
$rulesCount = if (Test-Path -LiteralPath $rulesDir -PathType Container) { @(Get-ChildItem -LiteralPath $rulesDir -Filter '*.md' -File).Count } else { 0 }
$skillsDir = Join-Path $targetCanon '.agents\skills'
$localSkillCount = if (Test-Path -LiteralPath $skillsDir -PathType Container) { @(Get-ChildItem -LiteralPath $skillsDir -Directory).Count } else { 0 }
$agentsDir = Join-Path $targetCanon '.agents\agents'
$localAgentCount = if (Test-Path -LiteralPath $agentsDir -PathType Container) { @(Get-ChildItem -LiteralPath $agentsDir -Filter '*.md' -File).Count } else { 0 }
$userHome = [Environment]::GetFolderPath('UserProfile')
$gravitasAgentsDir = Join-Path $userHome '.gemini\config\plugins\gravitas-native\agents'
$gravitasAgentCount = if (Test-Path -LiteralPath $gravitasAgentsDir -PathType Container) { @(Get-ChildItem -LiteralPath $gravitasAgentsDir -Filter '*.md' -File).Count } else { 0 }
$totalAgentsDiscovered = $localAgentCount + $gravitasAgentCount + 1 # +1 Main Antigravity Orchestrator

# 4. SECURITY & BOUNDARY check (.env*, .gitignore, frontend VITE_/NEXT_PUBLIC_ leaks)
$securityIssues = New-Object System.Collections.Generic.List[string]
foreach ($envName in @('.env', '.env.local', '.env.development.local')) {
    $envPath = Join-Path $targetCanon $envName
    if (Test-Path -LiteralPath $envPath -PathType Leaf) {
        $lines = [System.IO.File]::ReadAllLines($envPath, [System.Text.Encoding]::UTF8)
        foreach ($ln in $lines) {
            if ($ln -match '^\s*(VITE_|NEXT_PUBLIC_|PUBLIC_)[A-Za-z0-9_]*(SECRET|KEY|TOKEN|PASSWORD|PRIVATE|AUTH)\s*=') {
                $securityIssues.Add("Frontend-exposed secret variable in $envName`: $($Matches[1])$($Matches[2])") | Out-Null
            }
        }
        $gitCmd = Get-Command 'git' -ErrorAction SilentlyContinue
        if ($null -ne $gitCmd -and (Test-Path -LiteralPath (Join-Path $targetCanon '.git'))) {
            $null = & git -C $targetCanon check-ignore -q -- $envName 2>&1
            if ($LASTEXITCODE -ne 0) {
                $securityIssues.Add("Secret file '$envName' is NOT ignored by .gitignore") | Out-Null
            }
            $tracked = & git -C $targetCanon ls-files -- $envName 2>&1
            if ($tracked) {
                $securityIssues.Add("Secret file '$envName' is tracked by Git") | Out-Null
            }
        }
    }
}

$exPath = Join-Path $targetCanon '.env.example'
if (Test-Path -LiteralPath $exPath -PathType Leaf) {
    $exRaw = [System.IO.File]::ReadAllText($exPath, [System.Text.Encoding]::UTF8)
    if ($exRaw -match '(?m)^(sk-|ghp_|AIza|xoxb-)') {
        $securityIssues.Add(".env.example appears to contain a real secret prefix") | Out-Null
    }
}

# 5. Guided first-run validation prompts (7 checks from Section 14)
$firstRunChecklist = @(
    "Read .agents/rules/core-engineering.md and .agents/AGENT-ACTIVATION.md and summarize project rules.",
    "List installed local (.agents/skills/) and global (~/.agents/skills/) skills relevant to this repo.",
    "Identify available agent roles (Main Orchestrator, architect, implementer, Gravitas investigator/impact-auditor/verifier).",
    "Explain how a multi-file feature request would be delegated across architect -> implementer -> verifier.",
    "List configured MCP integrations without printing any credentials.",
    "Identify required environment variable names from .env.example without revealing secret values.",
    "Report any missing prerequisites or runtime capabilities honestly."
)

$readyState = if (-not $integrityOk -or $securityIssues.Count -gt 0) {
    'BLOCKED'
} elseif (-not $activationPresent -or $rulesCount -eq 0) {
    'NEEDS_SETUP'
} elseif ($RuntimeVerified) {
    'RUNTIME_VERIFIED'
} else {
    'READY_FOR_RUNTIME_VERIFICATION'
}

$verifyStage = if (-not ($integrityOk -and $securityIssues.Count -eq 0)) {
    'FAILED'
} elseif ($RuntimeVerified) {
    'RUNTIME_VERIFIED'
} else {
    'VERIFIED_STATIC'
}

$instRes = Get-KitInstructionResolution -KitRoot $kitRoot -TargetPath $targetCanon

$out = [PSCustomObject]@{
    schema_version           = '1.0'
    target_path              = $targetCanon
    pipeline_stages          = [PSCustomObject]@{
        install   = $installStatus
        configure = 'EVALUATED'
        activate  = if ($activationPresent) { 'ACTIVATED' } else { 'NEEDS_SETUP' }
        connect   = $connectStage
        verify    = $verifyStage
        ready     = $readyState
    }
    instruction_resolution   = $instRes
    integrity_ok             = $integrityOk
    missing_resources_count  = $missingCount
    modified_resources_count = $modifiedCount
    activation_present       = $activationPresent
    rules_count              = $rulesCount
    local_skills_count       = $localSkillCount
    agents_discovered_count  = $totalAgentsDiscovered
    local_agents_count       = $localAgentCount
    gravitas_agents_count    = $gravitasAgentCount
    mcp_integrations         = @($mcpServersSummary.ToArray())
    security_issues          = @($securityIssues.ToArray())
    runtime_status           = if ($RuntimeVerified) { 'RUNTIME_VERIFIED' } else { 'NEEDS_RUNTIME_VERIFICATION' }
    first_run_checklist      = $firstRunChecklist
}

if ($Json) { $out | ConvertTo-Json -Depth 6; exit 0 }
Write-Host "Project AI Readiness: $readyState (install=$installStatus, rules=$rulesCount, skills=$localSkillCount, security_issues=$($securityIssues.Count))"
exit 0
