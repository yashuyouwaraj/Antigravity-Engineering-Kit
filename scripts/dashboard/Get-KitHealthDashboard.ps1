<#
.SYNOPSIS
    Lightweight Project Health Dashboard for Antigravity-Engineering-Kit (v1.5.0).
.DESCRIPTION
    Aggregates project profile, installed profiles, local/global skills, MCP 4-stage
    readiness, lifecycle integrity (missing/outdated/user-modified/orphaned), and
    recommendations into terminal, JSON, or Markdown output. Strictly read-only unless
    -MarkdownPath is specified.
#>

[CmdletBinding()]
param(
    [Parameter(Mandatory = $true)]
    [string]$TargetPath,

    [string]$McpConfigPath = '',
    [string]$GlobalSkillsPath = '',
    [string]$MarkdownPath = '',
    [switch]$Json
)

Set-StrictMode -Version Latest
$ErrorActionPreference = 'Stop'

$kitRoot = Split-Path -Parent (Split-Path -Parent $PSScriptRoot)
. (Join-Path $kitRoot 'scripts\installer\Kit-Common.ps1')

if (-not [string]::IsNullOrWhiteSpace($MarkdownPath)) {
    if ((($MarkdownPath -replace '/', '\') -split '\\') -contains '..') {
        throw "Path traversal segment '..' rejected in MarkdownPath: '$MarkdownPath'"
    }
    if (Test-KitUnsafePathInput -Path $MarkdownPath) {
        throw "Unsafe MarkdownPath rejected: '$MarkdownPath'"
    }
    $mdCanon = Get-KitCanonicalPath -Path $MarkdownPath
    if (Test-KitReparsePointPath -Path $mdCanon) {
        throw "Reparse point / junction MarkdownPath rejected: '$mdCanon'"
    }
}

$profArgs = @{ TargetPath = $TargetPath; Json = $true }
if (-not [string]::IsNullOrWhiteSpace($McpConfigPath)) { $profArgs['McpConfigPath'] = $McpConfigPath }
if (-not [string]::IsNullOrWhiteSpace($GlobalSkillsPath)) { $profArgs['GlobalSkillsPath'] = $GlobalSkillsPath }
$profOut = (& (Join-Path $kitRoot 'scripts\intelligence\Get-ProjectProfile.ps1') @profArgs) -join "`n"
$prof = $profOut | ConvertFrom-Json

$recArgs = @{ TargetPath = $TargetPath; ProjectProfileJson = $profOut; Json = $true }
if (-not [string]::IsNullOrWhiteSpace($McpConfigPath)) { $recArgs['McpConfigPath'] = $McpConfigPath }
if (-not [string]::IsNullOrWhiteSpace($GlobalSkillsPath)) { $recArgs['GlobalSkillsPath'] = $GlobalSkillsPath }
$recs = ((& (Join-Path $kitRoot 'scripts\intelligence\Get-ProfileRecommendations.ps1') @recArgs) -join "`n") | ConvertFrom-Json
$resArgs = @{ TargetPath = $prof.target_path; Json = $true }
if (-not [string]::IsNullOrWhiteSpace($McpConfigPath)) { $resArgs['McpConfigPath'] = $McpConfigPath }
$resState = ((& (Join-Path $kitRoot 'scripts\setup\Test-KitResources.ps1') @resArgs) -join "`n") | ConvertFrom-Json

$lifecycle = $null
if ($prof.antigravity_state.kit_installed) {
    $lifecycle = ((& (Join-Path $kitRoot 'scripts\lifecycle\Invoke-KitLifecycle.ps1') -TargetPath $prof.target_path -Action 'Status' -Json) -join "`n") | ConvertFrom-Json
}

$mcpSummary = [PSCustomObject]@{
    configured    = @($resState.resources | Where-Object { $_.category -eq 'mcp-server' -and $_.status -eq 'CONFIGURED' } | ForEach-Object { $_.id })
    authenticated = @($resState.resources | Where-Object { $_.category -eq 'mcp-server' -and $_.status -eq 'AUTHENTICATED' } | ForEach-Object { $_.id })
    connected     = @($resState.resources | Where-Object { $_.category -eq 'mcp-server' -and $_.status -eq 'CONNECTED' } | ForEach-Object { $_.id })
    verified      = @($resState.resources | Where-Object { $_.category -eq 'mcp-server' -and $_.status -eq 'VERIFIED' } | ForEach-Object { $_.id })
    needs_setup   = @($resState.resources | Where-Object { $_.category -eq 'mcp-server' -and $_.status -eq 'NEEDS_SETUP' } | ForEach-Object { $_.id })
}

$dashLangs = @()
if ($null -ne $prof.languages) {
    $dashLangs = @($prof.languages | Where-Object { $null -ne $_ } | ForEach-Object { $_.name })
}
$dashFws = @()
if ($null -ne $prof.frameworks) {
    $dashFws = @($prof.frameworks | Where-Object { $null -ne $_ } | ForEach-Object { $_.name })
}

$allStatuses = @('INCLUDED', 'INSTALLED', 'DISCOVERED', 'CONFIGURED', 'AUTHENTICATED', 'CONNECTED', 'VERIFIED', 'OPTIONAL', 'NEEDS_SETUP', 'BLOCKED', 'DEFERRED')
$resourceStatusSummary = [ordered]@{}
foreach ($stName in $allStatuses) {
    $resourceStatusSummary[$stName.ToLowerInvariant()] = @($resState.resources | Where-Object { $_.status -eq $stName } | ForEach-Object { $_.id })
}

$dash = [PSCustomObject]@{
    schema_version          = '1.0'
    kit_version             = $prof.kit_version
    target_path             = $prof.target_path
    languages               = $dashLangs
    frameworks              = $dashFws
    kit_installed           = $prof.antigravity_state.kit_installed
    installed_profiles      = $prof.antigravity_state.installed_profiles
    recommended_profiles    = $recs.recommended_profiles
    local_skills_count      = @($prof.antigravity_state.local_skills).Count
    global_skills_count     = @($prof.antigravity_state.global_skills).Count
    duplicate_skills        = $recs.duplicate_warnings
    missing_prerequisites   = $recs.missing_prerequisites
    mcp_summary             = $mcpSummary
    resource_status_summary = [PSCustomObject]$resourceStatusSummary
    java_build_readiness    = $resState.java_build_readiness
    lifecycle               = $lifecycle
}

if (-not [string]::IsNullOrWhiteSpace($MarkdownPath)) {
    $resCountsLine = ($allStatuses | ForEach-Object {
        $k = $_.ToLowerInvariant()
        "$k=$(@($resourceStatusSummary[$k]).Count)"
    }) -join ', '
    $md = @(
        "# Antigravity Project Health Dashboard",
        "",
        "- **Target:** $($dash.target_path)",
        "- **Kit Version:** $($dash.kit_version)",
        "- **Kit Installed:** $($dash.kit_installed) ($($dash.installed_profiles -join ', '))",
        "- **Languages:** $(if ($dash.languages.Count -gt 0) { $dash.languages -join ', ' } else { 'none' })",
        "- **Frameworks:** $(if ($dash.frameworks.Count -gt 0) { $dash.frameworks -join ', ' } else { 'none' })",
        "- **Local Skills:** $($dash.local_skills_count) | **Global Skills:** $($dash.global_skills_count) | **Duplicates:** $($dash.duplicate_skills.Count)",
        "- **MCP:** configured=$($mcpSummary.configured.Count), authenticated=$($mcpSummary.authenticated.Count), connected=$($mcpSummary.connected.Count), verified=$($mcpSummary.verified.Count), needs_setup=$($mcpSummary.needs_setup.Count)",
        "- **Resources:** $resCountsLine",
        "- **Java Build Readiness:** $($resState.java_build_readiness.status)"
    ) -join "`n"
    Write-KitUtf8NoBomFile -Path $MarkdownPath -Content $md
}

if ($Json) {
    $dash | ConvertTo-Json -Depth 7
    exit 0
}

Write-Host "=== Antigravity Project Health Dashboard (v$($dash.kit_version)) ===" -ForegroundColor Cyan
Write-Host "Target: $($dash.target_path)"
Write-Host "Stack:  Lang=[$($dash.languages -join ', ')] | Frameworks=[$($dash.frameworks -join ', ')]"
Write-Host "Kit:    Installed=$($dash.kit_installed) | Profiles=[$($dash.installed_profiles -join ', ')] | Recommended=[$($recs.recommended_profiles -join ', ')]"
Write-Host "Skills: Local=$($dash.local_skills_count) | Global=$($dash.global_skills_count) | Duplicates=$($dash.duplicate_skills.Count)"
Write-Host "MCP:    Configured=$($mcpSummary.configured.Count) | Authenticated=$($mcpSummary.authenticated.Count) | Connected=$($mcpSummary.connected.Count) | Verified=$($mcpSummary.verified.Count)"
if ($null -ne $lifecycle) {
    Write-Host "Health: Missing=$($lifecycle.missing_files.Count) | Outdated=$($lifecycle.outdated_files.Count) | UserModified=$($lifecycle.user_modified.Count) | Orphans=$($lifecycle.orphaned_files.Count)"
}
exit 0
