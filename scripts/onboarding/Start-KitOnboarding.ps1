<#
.SYNOPSIS
    One-command guided project onboarding for Antigravity-Engineering-Kit (v1.5.0).
.DESCRIPTION
    Scans the target repository, generates adaptive profile recommendations, enforces an
    explicit approval gate before any mutation, runs idempotent installation and
    verification, and writes .engineering/ONBOARDING-REPORT.md in the target repo.
#>

[CmdletBinding()]
param(
    [Parameter(Mandatory = $true)]
    [string]$TargetPath,

    [switch]$ApproveRecommendations,
    [switch]$IncludeOptional,
    [switch]$DryRun,
    [string]$McpConfigPath = '',
    [string]$GlobalSkillsPath = '',
    [switch]$Json
)

Set-StrictMode -Version Latest
$ErrorActionPreference = 'Stop'

$kitRoot = Split-Path -Parent (Split-Path -Parent $PSScriptRoot)
. (Join-Path $kitRoot 'scripts\installer\Kit-Common.ps1')

$profArgs = @{ TargetPath = $TargetPath; Json = $true }
if (-not [string]::IsNullOrWhiteSpace($McpConfigPath)) { $profArgs['McpConfigPath'] = $McpConfigPath }
if (-not [string]::IsNullOrWhiteSpace($GlobalSkillsPath)) { $profArgs['GlobalSkillsPath'] = $GlobalSkillsPath }
$profOut = (& (Join-Path $kitRoot 'scripts\intelligence\Get-ProjectProfile.ps1') @profArgs) -join "`n"
$profile = $profOut | ConvertFrom-Json

$recArgs = @{ TargetPath = $TargetPath; ProjectProfileJson = $profOut; Json = $true }
if (-not [string]::IsNullOrWhiteSpace($McpConfigPath)) { $recArgs['McpConfigPath'] = $McpConfigPath }
if (-not [string]::IsNullOrWhiteSpace($GlobalSkillsPath)) { $recArgs['GlobalSkillsPath'] = $GlobalSkillsPath }
$recOut = (& (Join-Path $kitRoot 'scripts\intelligence\Get-ProfileRecommendations.ps1') @recArgs) -join "`n"
$recs = $recOut | ConvertFrom-Json

$targetProfiles = @($recs.recommended_profiles)
if ($IncludeOptional -and $recs.optional_profiles.Count -gt 0) {
    $targetProfiles = @($targetProfiles + @($recs.optional_profiles))
}

if ($DryRun) {
    $dryRes = [PSCustomObject]@{
        schema_version        = '1.0'
        status                = 'dry_run'
        target_path           = $profile.target_path
        recommended_profiles  = $targetProfiles
        estimated_files       = $recs.estimated_files
        estimated_bytes       = $recs.estimated_bytes
        net_new_files         = $recs.net_new_files
        missing_prerequisites = $recs.missing_prerequisites
        duplicate_warnings    = $recs.duplicate_warnings
        mutation_performed    = $false
    }
    if ($Json) { $dryRes | ConvertTo-Json -Depth 6; exit 0 }
    Write-Host "[DRY-RUN] Would install profiles: $($targetProfiles -join ', ') ($($recs.estimated_files) files, $($recs.net_new_files) net-new). No changes written." -ForegroundColor Yellow
    if (@($recs.missing_prerequisites).Count -gt 0) { Write-Host "[DRY-RUN] Missing prerequisites: $($recs.missing_prerequisites -join '; ')" -ForegroundColor Yellow }
    exit 0
}

$approved = [bool]$ApproveRecommendations
if (-not $approved) {
    if ($Json) {
        $awaitRes = [PSCustomObject]@{
            schema_version       = '1.0'
            status               = 'awaiting_approval'
            target_path          = $profile.target_path
            recommended_profiles = $targetProfiles
            estimated_files      = $recs.estimated_files
            mutation_performed   = $false
        }
        $awaitRes | ConvertTo-Json -Depth 6
        exit 0
    }
    Write-Host "Recommended profiles: $($targetProfiles -join ', ') ($($recs.estimated_files) files)" -ForegroundColor Cyan
    $ans = Read-Host "Approve installation into '$($profile.target_path)'? [y/N]"
    if ($ans -match '^(y|yes)$') { $approved = $true }
}

if (-not $approved) {
    Write-Host "Onboarding cancelled by user. Zero changes written." -ForegroundColor Yellow
    exit 0
}

$installScript = Join-Path $kitRoot 'scripts\Install-Kit.ps1'
$testInstScript = Join-Path $kitRoot 'scripts\Test-KitInstallation.ps1'
$testResScript = Join-Path $kitRoot 'scripts\setup\Test-KitResources.ps1'

$isUpdate = [bool]$profile.antigravity_state.kit_installed
$instArgs = @{
    TargetPath          = $profile.target_path
    Profiles            = $targetProfiles
    ResolveDependencies = $true
    Json                = $true
}
if ($isUpdate) { $instArgs['Update'] = $true }

$instOut = (& $installScript @instArgs) -join "`n"
$instObj = $instOut | ConvertFrom-Json

$valExit = 0
$valOut = (& $testInstScript -TargetPath $profile.target_path -Json) -join "`n"
if ($LASTEXITCODE) { $valExit = $LASTEXITCODE }
$valObj = $valOut | ConvertFrom-Json

$resArgs = @{ TargetPath = $profile.target_path; Json = $true }
if (-not [string]::IsNullOrWhiteSpace($McpConfigPath)) { $resArgs['McpConfigPath'] = $McpConfigPath }
$resOut = (& $testResScript @resArgs) -join "`n"
$resObj = $resOut | ConvertFrom-Json

$mcpNeedsSetup = @($resObj.resources | Where-Object { $_.category -eq 'mcp-server' -and $_.status -eq 'NEEDS_SETUP' } | ForEach-Object { $_.id })
$mcpConfigured = @($resObj.resources | Where-Object { $_.category -eq 'mcp-server' -and $_.status -in @('CONFIGURED', 'AUTHENTICATED', 'CONNECTED', 'VERIFIED') } | ForEach-Object { $_.id })

$instRes = Get-KitInstructionResolution -KitRoot $kitRoot -TargetPath $profile.target_path -WriteReferenceIfPreserved

$langs = @($profile.languages | ForEach-Object { $_.name }) -join ', '
$fws = @($profile.frameworks | ForEach-Object { $_.name }) -join ', '
$prereqLine = if (@($recs.missing_prerequisites).Count -gt 0) { $recs.missing_prerequisites -join '; ' } else { 'none' }
$dupLine = if (@($recs.duplicate_warnings).Count -gt 0) { $recs.duplicate_warnings -join ', ' } else { 'none' }
$reportLines = @(
    "# Antigravity Onboarding Report",
    "",
    "- **Target:** $($profile.target_path)",
    "- **Kit Version:** $($profile.kit_version)",
    "- **Detected Languages:** $(if ($langs) { $langs } else { 'none' })",
    "- **Detected Frameworks:** $(if ($fws) { $fws } else { 'none' })",
    "- **Installed Profiles:** $($instObj.installed_profiles -join ', ')",
    "- **Installation Validation:** $($valObj.status) (integrity_ok=$($valObj.integrity_ok))",
    "- **Central Instruction (`GEMINI.md`):** $($instRes.status) -- $($instRes.recommendation)",
    "- **Global Skills Reused:** $($recs.global_reused -join ', ')",
    "- **Duplicate Skill Warnings:** $dupLine",
    "- **Missing Prerequisites:** $prereqLine",
    "- **Java Build Readiness:** $($resObj.java_build_readiness.status)",
    "- **MCP Servers Configured:** $(if ($mcpConfigured.Count -gt 0) { $mcpConfigured -join ', ' } else { 'none' })",
    "- **MCP Servers Needing Setup:** $(if ($mcpNeedsSetup.Count -gt 0) { $mcpNeedsSetup -join ', ' } else { 'none' })",
    "",
    "## Next Steps",
    "1. Open or reload the workspace in Antigravity Desktop so ``.agents/skills/`` are discovered.",
    "2. Run ``.\scripts\dashboard\Get-KitHealthDashboard.ps1 -TargetPath `"$($profile.target_path)`"`` anytime to inspect project health."
)
$reportPath = Join-Path $profile.target_path '.engineering\ONBOARDING-REPORT.md'
Write-KitUtf8NoBomFile -Path $reportPath -Content ($reportLines -join "`n")

$overallStatus = if ($valObj.integrity_ok -and $valExit -eq 0) { 'completed' } else { 'completed_with_warnings' }
$finalObj = [PSCustomObject]@{
    schema_version        = '1.0'
    status                = $overallStatus
    target_path           = $profile.target_path
    installed_profiles    = $instObj.installed_profiles
    validation_status     = $valObj.status
    integrity_ok          = $valObj.integrity_ok
    instruction_status    = $instRes.status
    instruction_detail    = $instRes
    missing_prerequisites = $recs.missing_prerequisites
    duplicate_warnings    = $recs.duplicate_warnings
    java_build_status     = $resObj.java_build_readiness.status
    report_path           = '.engineering/ONBOARDING-REPORT.md'
    mutation_performed    = $true
}

if ($Json) {
    $finalObj | ConvertTo-Json -Depth 6
    exit 0
}

Write-Host "Onboarding completed! Profiles: $($instObj.installed_profiles -join ', ') | Report: .engineering/ONBOARDING-REPORT.md" -ForegroundColor Green
exit 0
