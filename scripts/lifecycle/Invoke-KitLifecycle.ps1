<#
.SYNOPSIS
    Unified Resource Lifecycle Manager for Antigravity-Engineering-Kit (v1.5.0).
.DESCRIPTION
    Supports Status, Verify, Repair, Update, Remove, Orphans, and AuditMcp actions
    using 3-way SHA256 comparison (installed_sha256 vs disk_sha256 vs kit_source_sha256)
    so user-modified files are never silently overwritten.
#>

[CmdletBinding()]
param(
    [Parameter(Mandatory = $true)]
    [string]$TargetPath,

    [ValidateSet('Status', 'Verify', 'Repair', 'Update', 'Remove', 'Orphans', 'AuditMcp')]
    [string]$Action = 'Status',

    [string]$McpConfigPath = '',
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
$targetCanon = Assert-KitValidTargetRoot -TargetPath $TargetPath -SourceRoot $kitRoot
if (-not (Test-Path -LiteralPath $targetCanon -PathType Container)) {
    throw "TargetPath does not exist: '$targetCanon'"
}
if (Test-KitReparsePointPath -Path $targetCanon) {
    throw "Reparse point / junction TargetPath rejected: '$targetCanon'"
}
$statePath = Join-Path $targetCanon '.engineering\kit-installation.json'

if ($Action -eq 'AuditMcp') {
    $argsMap = @{ TargetPath = $targetCanon; Json = $true }
    if (-not [string]::IsNullOrWhiteSpace($McpConfigPath)) { $argsMap['McpConfigPath'] = $McpConfigPath }
    $rOut = (& (Join-Path $kitRoot 'scripts\setup\Test-KitResources.ps1') @argsMap) -join "`n"
    if ($Json) { Write-Output $rOut; exit 0 }
    $obj = $rOut | ConvertFrom-Json
    $obj.resources | Where-Object { $_.category -eq 'mcp-server' } | ForEach-Object {
        Write-Host "[$($_.status)] $($_.id) -- $($_.evidence)"
    }
    exit 0
}

if (-not (Test-Path -LiteralPath $statePath -PathType Leaf)) {
    throw "Kit is not installed at '$targetCanon' (missing .engineering/kit-installation.json)"
}

$state = ConvertFrom-KitJson -Path $statePath
$kpReg = Get-KitProfileRegistry -SourceRoot $kitRoot
$installedProfiles = @($state.installed_profiles)

# Expected paths for installed profiles
$expectedSet = @{}
foreach ($pName in $installedProfiles) {
    if ($kpReg.Profiles.ContainsKey($pName)) {
        foreach ($rel in $kpReg.Profiles[$pName].Files) { $expectedSet[$rel] = $true }
    }
}

$missingFiles = New-Object System.Collections.Generic.List[string]
$userModified = New-Object System.Collections.Generic.List[string]
$outdatedFiles = New-Object System.Collections.Generic.List[string]
$orphanedFiles = New-Object System.Collections.Generic.List[string]
$repairedFiles = New-Object System.Collections.Generic.List[string]

$filesObj = Get-KitJsonProperty -Object $state -Name 'files'
$repairLock = $null
$repairBackupId = ''
$stateDirty = $false
if ($Action -eq 'Repair') {
    $repairLock = Enter-KitInstallLock -TargetRoot $targetCanon -Operation 'repair'
}
try {
    if ($null -ne $filesObj) {
        foreach ($prop in $filesObj.PSObject.Properties) {
            $rel = Assert-KitSafeRelativePath -RelativePath $prop.Name
            $rec = $prop.Value
            $managed = [bool](Get-KitJsonProperty -Object $rec -Name 'managed_by_kit' -DefaultValue $false)
            if (-not $managed) { continue }
            if (-not $expectedSet.ContainsKey($rel)) {
                $orphanedFiles.Add($rel) | Out-Null
            }
            $diskPath = Join-Path $targetCanon ($rel -replace '/', '\')
            if (-not (Test-KitPathContainment -RootPath $targetCanon -ChildPath $diskPath)) {
                throw "Recorded path escapes target root: '$rel'"
            }
            if (Test-KitReparsePointPath -Path $diskPath) {
                throw "Reparse point detected on recorded path: '$diskPath'"
            }
            $srcPath = Join-Path $kitRoot ($rel -replace '/', '\')
            if (-not (Test-Path -LiteralPath $diskPath -PathType Leaf)) {
                $missingFiles.Add($rel) | Out-Null
                if ($Action -eq 'Repair' -and (Test-Path -LiteralPath $srcPath -PathType Leaf)) {
                    if ([string]::IsNullOrWhiteSpace($repairBackupId)) {
                        $bInfo = New-KitBackup -TargetRoot $targetCanon -RelativePaths @('.engineering/kit-installation.json') -Reason 'repair'
                        $repairBackupId = $bInfo.BackupId
                    }
                    Copy-KitFileAtomic -SourcePath $srcPath -DestinationPath $diskPath
                    $newHash = Get-KitFileSha256 -Path $diskPath
                    $instHashPrev = [string](Get-KitJsonProperty -Object $rec -Name 'sha256' -DefaultValue '')
                    if ($newHash -ne $instHashPrev) {
                        $rec.sha256 = $newHash
                        $stateDirty = $true
                    }
                    $repairedFiles.Add($rel) | Out-Null
                }
            } else {
                $diskHash = Get-KitFileSha256 -Path $diskPath
                $instHash = [string](Get-KitJsonProperty -Object $rec -Name 'sha256' -DefaultValue '')
                if ($diskHash -ne $instHash) {
                    $userModified.Add($rel) | Out-Null
                } elseif (Test-Path -LiteralPath $srcPath -PathType Leaf) {
                    $srcHash = Get-KitFileSha256 -Path $srcPath
                    if ($srcHash -ne $instHash) { $outdatedFiles.Add($rel) | Out-Null }
                }
            }
        }
    }
    if ($Action -eq 'Repair' -and $stateDirty) {
        $stateJson = $state | ConvertTo-Json -Depth 8
        Write-KitUtf8NoBomFile -Path $statePath -Content $stateJson
    }
} finally {
    if ($null -ne $repairLock) {
        Exit-KitInstallLock -LockPath $repairLock
    }
}

if ($Action -eq 'Update') {
    $updateProfiles = if ($installedProfiles.Count -gt 0) { $installedProfiles } else { @('core') }
    $uOut = (& (Join-Path $kitRoot 'scripts\Install-Kit.ps1') -TargetPath $targetCanon -Profiles $updateProfiles -ResolveDependencies -Update -Json) -join "`n"
    if ($Json) { Write-Output $uOut; exit 0 }
    Write-Host "Updated profiles: $($updateProfiles -join ', ')" -ForegroundColor Green
    exit 0
}

if ($Action -eq 'Remove') {
    $rmOut = (& (Join-Path $kitRoot 'scripts\Uninstall-Kit.ps1') -TargetPath $targetCanon -Json) -join "`n"
    if ($Json) { Write-Output $rmOut; exit 0 }
    Write-Host "Safely uninstalled unmodified kit-managed files." -ForegroundColor Green
    exit 0
}

if ($Action -eq 'Verify') {
    $vOut = (& (Join-Path $kitRoot 'scripts\Test-KitInstallation.ps1') -TargetPath $targetCanon -Json) -join "`n"
    if ($Json) { Write-Output $vOut; exit $LASTEXITCODE }
    Write-Output $vOut
    exit $LASTEXITCODE
}

$result = [PSCustomObject]@{
    schema_version     = '1.0'
    action             = $Action
    target_path        = $targetCanon
    kit_version        = $state.kit_version
    installed_profiles = $installedProfiles
    missing_files      = @($missingFiles.ToArray())
    user_modified      = @($userModified.ToArray())
    outdated_files     = @($outdatedFiles.ToArray())
    orphaned_files     = @($orphanedFiles.ToArray())
    repaired_files     = @($repairedFiles.ToArray())
}

if ($Json) {
    $result | ConvertTo-Json -Depth 6
    exit 0
}

Write-Host "=== Kit Lifecycle ($Action) ===" -ForegroundColor Cyan
Write-Host "Profiles: $($installedProfiles -join ', ') | Missing: $($missingFiles.Count) | User-Modified (preserved): $($userModified.Count) | Outdated: $($outdatedFiles.Count) | Orphans: $($orphanedFiles.Count) | Repaired: $($repairedFiles.Count)"
exit 0
