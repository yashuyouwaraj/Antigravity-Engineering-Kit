<#
.SYNOPSIS
    Displays profile-specific or resource-specific setup instructions from the kit registries.
.DESCRIPTION
    Reads scripts/installer/kit-profiles.json and setup/resource-registry.json to
    present accurate dependencies, install commands, auth requirements, verification,
    update, and removal instructions. Strictly read-only.
#>

[CmdletBinding()]
param(
    [string]$Profile = '',
    [string]$ResourceId = '',
    [switch]$Json
)

Set-StrictMode -Version Latest
$ErrorActionPreference = 'Stop'

$kitRoot = Split-Path -Parent (Split-Path -Parent $PSScriptRoot)
. (Join-Path $kitRoot 'scripts\installer\Kit-Common.ps1')

$kp = ConvertFrom-KitJson -Path (Join-Path $kitRoot 'scripts\installer\kit-profiles.json')
$reg = ConvertFrom-KitJson -Path (Join-Path $kitRoot 'setup\resource-registry.json')

$matchedProfile = $null
if (-not [string]::IsNullOrWhiteSpace($Profile)) {
    if ($Profile -eq 'full-kit') {
        $matchedProfile = [PSCustomObject]@{
            id          = 'full-kit'
            description = 'Bundle installing all 15 kit profiles.'
            depends_on  = @($kp.bundles.'full-kit')
            file_count  = 'all'
        }
    } else {
        $pObj = Get-KitJsonProperty -Object $kp.profiles -Name $Profile
        if ($null -eq $pObj) { throw "Unknown profile '$Profile'" }
        $matchedProfile = [PSCustomObject]@{
            id          = $Profile
            description = $pObj.description
            depends_on  = @($pObj.depends_on)
            file_count  = @($pObj.files).Count
        }
    }
}

$matchedResources = @($reg.resources)
if (-not [string]::IsNullOrWhiteSpace($ResourceId)) {
    $matchedResources = @($matchedResources | Where-Object { $_.id -eq $ResourceId })
    if ($matchedResources.Count -eq 0) { throw "Unknown ResourceId '$ResourceId'" }
} elseif (-not [string]::IsNullOrWhiteSpace($Profile) -and $Profile -ne 'full-kit') {
    $matchedResources = @($matchedResources | Where-Object { @($_.profiles) -contains $Profile })
}

$outObj = [PSCustomObject]@{
    kit_version = $reg.kit_version
    profile     = $matchedProfile
    resources   = $matchedResources
}

if ($Json) {
    $outObj | ConvertTo-Json -Depth 6
    exit 0
}

Write-Host "=== Antigravity Setup Guide (v$($reg.kit_version)) ===" -ForegroundColor Cyan
if ($null -ne $matchedProfile) {
    Write-Host "Profile: $($matchedProfile.id) ($($matchedProfile.file_count) files)"
    Write-Host "Description: $($matchedProfile.description)"
    Write-Host "Depends On: $(if ($matchedProfile.depends_on.Count -gt 0) { $matchedProfile.depends_on -join ', ' } else { 'none' })"
    Write-Host "Install: .\scripts\Install-Kit.ps1 -TargetPath `"<repo>`" -Profiles $($matchedProfile.id) -ResolveDependencies"
    Write-Host ""
}
Write-Host "Resources ($($matchedResources.Count)):"
foreach ($r in $matchedResources) {
    Write-Host "  - $($r.id) [$($r.category)] | License: $($r.license)"
    Write-Host "    Install: $($r.install_command)"
    Write-Host "    Verify:  $($r.verify_command)"
    Write-Host "    Update:  $($r.update_command)"
    Write-Host "    Remove:  $($r.remove_command)"
}
exit 0
