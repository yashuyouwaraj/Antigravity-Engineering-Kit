<#
.SYNOPSIS
    Safe uninstaller for Antigravity-Engineering-Kit.
.DESCRIPTION
    Removes only unmodified kit-managed files recorded in .engineering/kit-installation.json
    inside the validated target root. Preserves user-owned files, unknown files,
    locally modified kit files (unless -Force with preview+backup), .engineering user
    memory, .gravitas/, .gitignore, and non-empty directories.
    Compatible with Windows PowerShell 5.1.
#>

[CmdletBinding()]
param(
    [Parameter(Mandatory = $true)]
    [string]$TargetPath,

    [switch]$DryRun,

    [switch]$Force,

    [switch]$RetainBackup,

    [switch]$KeepGeminiMd,

    [switch]$SkipGitIgnoreCleanup,

    [switch]$Json
)

Set-StrictMode -Version Latest
$ErrorActionPreference = 'Stop'

$sourceRoot = Split-Path -Parent $PSScriptRoot
. (Join-Path $PSScriptRoot 'installer\Kit-Common.ps1')

$isKitCheckout = ([System.IO.File]::Exists((Join-Path $sourceRoot 'MANIFEST.yaml')) -and (-not [System.IO.File]::Exists((Join-Path $sourceRoot '.engineering\kit-installation.json'))))
$effectiveSourceGuard = if ($isKitCheckout) { $sourceRoot } else { '' }
$canonTarget = Assert-KitValidTargetRoot -TargetPath $TargetPath -SourceRoot $effectiveSourceGuard
if (-not [System.IO.Directory]::Exists($canonTarget)) {
    throw "Target directory does not exist: '$canonTarget'"
}
if ([System.IO.File]::Exists((Join-Path $canonTarget 'MANIFEST.yaml')) -and (-not [System.IO.File]::Exists((Join-Path $canonTarget '.engineering\kit-installation.json')))) {
    throw "Refusing to uninstall from Engineering Kit source repository '$canonTarget'."
}

$statePath = Join-Path $canonTarget '.engineering\kit-installation.json'
if (-not [System.IO.File]::Exists($statePath)) {
    throw "Installation state not found at '$statePath'. Refusing to uninstall unknown directory."
}

$state = ConvertFrom-KitJson -Path $statePath
$txState = Get-KitTransactionState -TargetRoot $canonTarget
if ($txState.Exists -and (-not $txState.IsValid)) {
    throw "Invalid or corrupted transaction journal at '$canonTarget': $($txState.Error). Refusing to uninstall."
}
if ($txState.IsIncomplete) {
    throw "Incomplete transaction ($($txState.Status)) detected at '$canonTarget'. Run Install-Kit.ps1 to recover before uninstalling."
}
$stateTxStatus = [string](Get-KitJsonProperty -Object $state -Name 'transaction_status' -DefaultValue '')
if ($stateTxStatus -in @('in_progress', 'validating')) {
    throw "Installation state records incomplete transaction ($stateTxStatus) at '$canonTarget'. Run Install-Kit.ps1 to recover before uninstalling."
}
$filesObj = Get-KitJsonProperty -Object $state -Name 'files'
if ($null -eq $filesObj) {
    throw "Installation state '$statePath' has no 'files' inventory."
}

$toRemove = New-Object System.Collections.Generic.List[object]
$preserved = New-Object System.Collections.Generic.List[object]

foreach ($prop in $filesObj.PSObject.Properties) {
    $rel = Assert-KitSafeRelativePath -RelativePath $prop.Name
    $rec = $prop.Value
    $managed = [bool](Get-KitJsonProperty -Object $rec -Name 'managed_by_kit' -DefaultValue $false)
    $recHash = [string](Get-KitJsonProperty -Object $rec -Name 'sha256' -DefaultValue '')

    # Always preserve critical protected/user paths
    if ($rel.Equals('.gitignore', [System.StringComparison]::OrdinalIgnoreCase) -or $rel.StartsWith('.gravitas/', [System.StringComparison]::OrdinalIgnoreCase) -or $rel.StartsWith('project-context/', [System.StringComparison]::OrdinalIgnoreCase) -or ($rel.StartsWith('.engineering/', [System.StringComparison]::OrdinalIgnoreCase) -and (-not $rel.Equals('.engineering/kit-installation.json', [System.StringComparison]::OrdinalIgnoreCase)))) {
        $preserved.Add([PSCustomObject]@{ path = $rel; reason = 'protected_or_user_area' }) | Out-Null
        continue
    }

    if (-not $managed) {
        $preserved.Add([PSCustomObject]@{ path = $rel; reason = 'user_owned_not_managed' }) | Out-Null
        continue
    }

    $fullPath = Join-Path $canonTarget ($rel -replace '/', '\')
    if (-not (Test-KitPathContainment -RootPath $canonTarget -ChildPath $fullPath)) {
        throw "Recorded path escapes target root: '$rel'"
    }
    if (Test-KitReparsePointPath -Path $fullPath) {
        throw "Reparse point detected on recorded path: '$fullPath'"
    }

    if (-not [System.IO.File]::Exists($fullPath)) {
        $preserved.Add([PSCustomObject]@{ path = $rel; reason = 'already_missing' }) | Out-Null
        continue
    }

    if ($rel.Equals('GEMINI.md', [System.StringComparison]::OrdinalIgnoreCase) -and $KeepGeminiMd) {
        $preserved.Add([PSCustomObject]@{ path = $rel; reason = 'user_kept_gemini_md'; record = $rec }) | Out-Null
        continue
    }

    $actualHash = Get-KitFileSha256 -Path $fullPath
    if ($actualHash -ne $recHash) {
        if ($Force) {
            $toRemove.Add([PSCustomObject]@{ path = $rel; full_path = $fullPath; reason = 'force_modified_kit_file'; record = $rec }) | Out-Null
        } else {
            $preserved.Add([PSCustomObject]@{ path = $rel; reason = 'locally_modified'; record = $rec }) | Out-Null
        }
    } else {
        $toRemove.Add([PSCustomObject]@{ path = $rel; full_path = $fullPath; reason = 'unmodified_kit_file'; record = $rec }) | Out-Null
    }
}

if ($DryRun) {
    $giPreview = if ($SkipGitIgnoreCleanup) { $null } else { Remove-KitManagedGitIgnore -TargetPath $canonTarget -DryRun }
    $backupsDir = Join-Path $canonTarget '.engineering\.kit-backups'
    $backupNames = if ([System.IO.Directory]::Exists($backupsDir)) { @(Get-ChildItem -LiteralPath $backupsDir -Directory | Sort-Object Name -Descending | ForEach-Object { $_.Name }) } else { @() }
    $preview = [PSCustomObject]@{
        mode              = 'uninstall-dry-run'
        target            = $canonTarget
        kit_version       = [string](Get-KitJsonProperty -Object $state -Name 'kit_version' -DefaultValue '')
        installed_profiles = @($state.installed_profiles)
        force             = [bool]$Force
        retain_backup     = [bool]$RetainBackup
        keep_gemini_md    = [bool]$KeepGeminiMd
        remove_count      = $toRemove.Count
        preserved_count   = $preserved.Count
        backups_available = $backupNames
        gitignore_cleanup = $giPreview
        to_remove         = @($toRemove | Select-Object path, reason)
        preserved         = @($preserved | Select-Object path, reason)
    }
    if ($Json) { $preview | ConvertTo-Json -Depth 6 } else {
        Write-Host "=== Uninstall Preview ($canonTarget) ===" -ForegroundColor Cyan
        Write-Host "Remove: $($toRemove.Count) | Preserve: $($preserved.Count)"
    }
    exit 0
}

$lockPath = Enter-KitInstallLock -TargetRoot $canonTarget -Operation 'uninstall'
$backupId = ''
try {
    if (($Force -or $RetainBackup) -and $toRemove.Count -gt 0) {
        $backupPaths = @($toRemove | ForEach-Object { $_.path }) + @('.engineering/kit-installation.json')
        $backupReason = if ($Force) { 'force-uninstall' } else { 'uninstall' }
        $backup = New-KitBackup -TargetRoot $canonTarget -RelativePaths $backupPaths -Reason $backupReason
        $backupId = $backup.BackupId
    }

    $removedPaths = New-Object System.Collections.Generic.List[string]
    foreach ($item in $toRemove) {
        if ([System.IO.File]::Exists($item.full_path)) {
            [System.IO.File]::Delete($item.full_path)
            $removedPaths.Add($item.path) | Out-Null
        }
    }

    if ($removedPaths.Count -gt 0) {
        Remove-KitEmptyDirectories -TargetRoot $canonTarget -CandidateFiles @($removedPaths.ToArray())
    }

    # Update or remove kit-installation.json
    $remainingManaged = @($preserved | Where-Object { $_.reason -eq 'locally_modified' })
    if ($remainingManaged.Count -eq 0) {
        if ([System.IO.File]::Exists($statePath)) {
            [System.IO.File]::Delete($statePath)
        }
    } else {
        $newFilesMap = [ordered]@{}
        foreach ($p in $preserved) {
            if ($null -ne (Get-KitJsonProperty -Object $p -Name 'record')) {
                $newFilesMap[$p.path] = $p.record
            }
        }
        $state | Add-Member -NotePropertyName 'files' -NotePropertyValue $newFilesMap -Force
        $state | Add-Member -NotePropertyName 'updated_at' -NotePropertyValue ([DateTime]::UtcNow.ToString('o')) -Force
        Write-KitUtf8NoBomFile -Path $statePath -Content ($state | ConvertTo-Json -Depth 8)
    }

    $giCleanup = if ($SkipGitIgnoreCleanup) { $null } else { Remove-KitManagedGitIgnore -TargetPath $canonTarget }

    $result = [PSCustomObject]@{
        status            = 'uninstalled'
        target            = $canonTarget
        force             = [bool]$Force
        retain_backup     = [bool]$RetainBackup
        backup_id         = $backupId
        removed_count     = $removedPaths.Count
        preserved_count   = $preserved.Count
        gitignore_cleanup = $giCleanup
        removed_paths     = @($removedPaths.ToArray())
        preserved_paths   = @($preserved | Select-Object path, reason)
    }

    if ($Json) { $result | ConvertTo-Json -Depth 6 } else {
        Write-Host "[PASS] Uninstalled $($removedPaths.Count) kit-managed file(s) from $canonTarget ($($preserved.Count) preserved)." -ForegroundColor Green
    }
} finally {
    Exit-KitInstallLock -LockPath $lockPath
}
