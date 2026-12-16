<#
.SYNOPSIS
    Transactional, profile-based installer and updater for Antigravity-Engineering-Kit.
.DESCRIPTION
    Installs or updates selected profiles into a target repository with preflight
    containment/reparse-point checks, collision preservation, exclusive locking,
    automatic backups, transaction journaling, rollback, and offline validation.
    Compatible with Windows PowerShell 5.1.
#>

[CmdletBinding()]
param(
    [Parameter(Mandatory = $true)]
    [string]$TargetPath,

    [string[]]$Profiles = @('core'),

    [switch]$ResolveDependencies,

    [ValidateSet('Preserve', 'BackupAndOverwrite', 'Overwrite', 'Fail')]
    [string]$CollisionPolicy = 'Preserve',

    [ValidateRange(1, 50)]
    [int]$BackupRetention = 5,

    [switch]$DryRun,

    [switch]$Update,

    [string]$RestoreBackup = '',

    [switch]$AllowDowngrade,

    [string]$InjectFailureAfterPath = '',

    [switch]$Json
)

Set-StrictMode -Version Latest
$ErrorActionPreference = 'Stop'

$sourceRoot = Split-Path -Parent $PSScriptRoot
. (Join-Path $PSScriptRoot 'installer\Kit-Common.ps1')

function Get-KitExistingState {
    param([string]$TargetRoot)
    $statePath = Join-Path $TargetRoot '.engineering\kit-installation.json'
    if (-not [System.IO.File]::Exists($statePath)) { return $null }
    $state = ConvertFrom-KitJson -Path $statePath
    $filesObj = Get-KitJsonProperty -Object $state -Name 'files'
    if ($null -ne $filesObj) {
        foreach ($prop in $filesObj.PSObject.Properties) {
            $null = Assert-KitSafeRelativePath -RelativePath $prop.Name
        }
    }
    return $state
}

# 1. Validate target root & source
$canonTarget = Assert-KitValidTargetRoot -TargetPath $TargetPath -SourceRoot $sourceRoot
$canonSource = Get-KitCanonicalPath -Path $sourceRoot

# 2. Handle -RestoreBackup mode
if (-not [string]::IsNullOrWhiteSpace($RestoreBackup)) {
    if (-not [System.IO.Directory]::Exists($canonTarget)) {
        throw "Target directory does not exist for restore: '$canonTarget'"
    }
    if ($DryRun) {
        $check = Test-KitBackupIntegrity -TargetRoot $canonTarget -BackupId $RestoreBackup
        $res = [PSCustomObject]@{
            mode      = 'restore-dry-run'
            target    = $canonTarget
            backup_id = $RestoreBackup
            valid     = $check.Valid
            reason    = (Get-KitJsonProperty -Object $check -Name 'Reason' -DefaultValue '')
        }
        if ($Json) { $res | ConvertTo-Json -Depth 5 } else { $res }
        if (-not $check.Valid) { exit 1 }
        exit 0
    }

    $lockPath = Enter-KitInstallLock -TargetRoot $canonTarget -Operation 'restore'
    try {
        $restored = Restore-KitBackup -TargetRoot $canonTarget -BackupId $RestoreBackup
        $res = [PSCustomObject]@{
            mode           = 'restore'
            status         = 'restored'
            target         = $canonTarget
            backup_id      = $restored.BackupId
            restored_count = $restored.RestoredCount
            removed_count  = $restored.RemovedCount
        }
        if ($Json) { $res | ConvertTo-Json -Depth 5 } else {
            Write-Host "[PASS] Restored backup '$($restored.BackupId)' ($($restored.RestoredCount) restored, $($restored.RemovedCount) removed)." -ForegroundColor Green
        }
    } finally {
        Exit-KitInstallLock -LockPath $lockPath
    }
    exit 0
}

# 3. Preflight: validate source manifest and profile registry
$manifest = Get-KitManifest -SourceRoot $canonSource
$registry = Get-KitProfileRegistry -SourceRoot $canonSource

function Get-KitInstallPlan {
    param(
        [string]$CanonSource,
        [string]$CanonTarget,
        $Manifest,
        $Registry,
        [string[]]$RequestedProfiles,
        [bool]$UseUpdate,
        [bool]$ExplicitProfiles,
        [bool]$ResolveDeps,
        [string]$Policy,
        [bool]$AllowDowngradeFlag
    )

    $existingState = $null
    $installedProfiles = @()
    $existingFilesMap = @{}
    if ([System.IO.Directory]::Exists($CanonTarget)) {
        $existingState = Get-KitExistingState -TargetRoot $CanonTarget
        if ($null -ne $existingState) {
            $existingVer = [string](Get-KitJsonProperty -Object $existingState -Name 'kit_version' -DefaultValue '')
            if (-not [string]::IsNullOrWhiteSpace($existingVer)) {
                $cmp = Compare-KitSemVer -Left $Manifest.Version -Right $existingVer
                if ($cmp -lt 0 -and -not $AllowDowngradeFlag) {
                    throw "Version conflict: target has '$existingVer', source is '$($Manifest.Version)'. Pass -AllowDowngrade to override."
                }
            }
            $installedProfiles = @(Get-KitJsonProperty -Object $existingState -Name 'installed_profiles' -DefaultValue @() | ForEach-Object { [string]$_ })
            $filesObj = Get-KitJsonProperty -Object $existingState -Name 'files'
            if ($null -ne $filesObj) {
                foreach ($prop in $filesObj.PSObject.Properties) {
                    $existingFilesMap[$prop.Name] = $prop.Value
                }
            }
        }
    }

    $requested = $RequestedProfiles
    if ($UseUpdate -and (-not $ExplicitProfiles) -and $installedProfiles.Count -gt 0) {
        $requested = $installedProfiles
    }

    $resolvedProfiles = @(Resolve-KitProfiles -Registry $Registry -RequestedProfiles $requested -ResolveDependencies:$ResolveDeps -AlreadyInstalledProfiles $installedProfiles)

    $finalProfiles = New-Object System.Collections.Generic.List[string]
    foreach ($ip in $installedProfiles) {
        if ($Registry.Profiles.ContainsKey($ip) -and $finalProfiles -notcontains $ip) {
            $finalProfiles.Add($ip) | Out-Null
        }
    }
    foreach ($rp in $resolvedProfiles) {
        if ($finalProfiles -notcontains $rp) {
            $finalProfiles.Add($rp) | Out-Null
        }
    }

    $plannedEntries = New-Object System.Collections.Generic.List[object]
    $seenPlanned = @{}
    foreach ($profileId in $resolvedProfiles) {
        $pDef = $Registry.Profiles[$profileId]
        foreach ($rel in $pDef.Files) {
            if ($seenPlanned.ContainsKey($rel)) { continue }
            $seenPlanned[$rel] = $true
            if (Test-KitSensitivePath -RelativePath $rel) {
                throw "Refusing to install sensitive path: '$rel'"
            }
            $srcFile = Join-Path $CanonSource ($rel -replace '/', '\')
            $dstFile = Join-Path $CanonTarget ($rel -replace '/', '\')

            if (-not (Test-KitPathContainment -RootPath $CanonTarget -ChildPath $dstFile)) {
                throw "Destination path escapes target root: '$rel'"
            }
            if ([System.IO.Directory]::Exists($CanonTarget) -and (Test-KitReparsePointPath -Path $dstFile)) {
                throw "Reparse point detected on target path: '$dstFile'"
            }

            $srcHash = Get-KitFileSha256 -Path $srcFile
            $srcSize = (New-Object System.IO.FileInfo($srcFile)).Length
            $existsOnTarget = [System.IO.File]::Exists($dstFile)
            $action = 'install'
            $classification = 'new'
            $managedByKit = $true
            $dstHash = ''
            $dstSize = 0

            if ($existsOnTarget) {
                $dstHash = Get-KitFileSha256 -Path $dstFile
                $dstSize = (New-Object System.IO.FileInfo($dstFile)).Length
                $prevRecord = if ($existingFilesMap.ContainsKey($rel)) { $existingFilesMap[$rel] } else { $null }
                $prevManaged = if ($null -ne $prevRecord) { [bool](Get-KitJsonProperty -Object $prevRecord -Name 'managed_by_kit' -DefaultValue $false) } else { $false }
                $prevHash = if ($null -ne $prevRecord) { [string](Get-KitJsonProperty -Object $prevRecord -Name 'sha256' -DefaultValue '') } else { '' }

                if ($prevManaged) {
                    if ($dstHash -eq $prevHash) {
                        $classification = 'kit_unchanged'
                        $action = if ($dstHash -eq $srcHash) { 'unchanged' } else { 'update' }
                    } else {
                        $classification = 'kit_modified'
                        if ($dstHash -eq $srcHash) {
                            $action = 'unchanged'
                        } elseif ($Policy -eq 'Preserve') {
                            $action = 'skip_preserve'
                        } elseif ($Policy -eq 'Fail') {
                            throw "Collision on modified kit-owned file '$rel' with CollisionPolicy=Fail."
                        } else {
                            $action = 'overwrite'
                        }
                    }
                } else {
                    $classification = 'user_or_unknown'
                    if ($Policy -eq 'Preserve') {
                        $action = 'skip_preserve'
                        $managedByKit = $false
                    } elseif ($Policy -eq 'Fail') {
                        throw "Collision on user-owned/unknown file '$rel' with CollisionPolicy=Fail."
                    } else {
                        $action = 'overwrite'
                        $managedByKit = $true
                    }
                }
            }

            $plannedEntries.Add([PSCustomObject]@{
                path           = $rel
                profile        = $profileId
                source_path    = $srcFile
                target_path    = $dstFile
                source_sha256  = $srcHash
                source_size    = $srcSize
                target_sha256  = $dstHash
                target_size    = $dstSize
                classification = $classification
                action         = $action
                managed_by_kit = $managedByKit
            }) | Out-Null
        }
    }

    return [PSCustomObject]@{
        ExistingState     = $existingState
        ExistingFilesMap  = $existingFilesMap
        ResolvedProfiles  = @($resolvedProfiles)
        FinalProfiles     = @($finalProfiles.ToArray())
        PlannedEntries    = @($plannedEntries.ToArray())
        SeenPlanned       = $seenPlanned
    }
}

$explicitProfiles = $PSBoundParameters.ContainsKey('Profiles')
$plan = Get-KitInstallPlan -CanonSource $canonSource -CanonTarget $canonTarget -Manifest $manifest -Registry $registry -RequestedProfiles $Profiles -UseUpdate ([bool]$Update) -ExplicitProfiles $explicitProfiles -ResolveDeps ([bool]$ResolveDependencies) -Policy $CollisionPolicy -AllowDowngradeFlag ([bool]$AllowDowngrade)
$existingState = $plan.ExistingState
$existingFilesMap = $plan.ExistingFilesMap
$resolvedProfiles = $plan.ResolvedProfiles
$finalProfiles = $plan.FinalProfiles
$plannedEntries = $plan.PlannedEntries
$seenPlanned = $plan.SeenPlanned

$interruptedTx = $null
$txState = $null
$stateTxIncomplete = $false
if ([System.IO.Directory]::Exists($canonTarget)) {
    $txState = Get-KitTransactionState -TargetRoot $canonTarget
    if ($txState.Exists -and (-not $txState.IsValid)) {
        if (-not $DryRun) {
            throw "Invalid transaction journal at '$canonTarget': $($txState.Error)"
        }
    } elseif ($txState.IsIncomplete) {
        $interruptedTx = $txState.Journal
    }
    if ($null -ne $existingState) {
        $stTx = [string](Get-KitJsonProperty -Object $existingState -Name 'transaction_status' -DefaultValue '')
        if ($stTx -in @('in_progress', 'validating')) {
            $stateTxIncomplete = $true
            if ((-not $txState.Exists) -and (-not $DryRun)) {
                throw "Installation state indicates incomplete transaction '$stTx' without a recovery journal."
            }
        }
    }
}

if ($DryRun) {
    $dryGitHygiene = if ([System.IO.Directory]::Exists($canonTarget)) { Set-KitManagedGitIgnore -TargetPath $canonTarget -DryRun } else { $null }
    $planSummary = [PSCustomObject]@{
        mode                    = 'dry-run'
        kit_version             = $manifest.Version
        target                  = $canonTarget
        resolved_profiles       = @($resolvedProfiles)
        collision_policy        = $CollisionPolicy
        interrupted_transaction = (($null -ne $interruptedTx) -or $stateTxIncomplete -or ($null -ne $txState -and $txState.Exists -and (-not $txState.IsValid)))
        invalid_transaction     = ($null -ne $txState -and $txState.Exists -and (-not $txState.IsValid))
        planned_install         = @($plannedEntries | Where-Object { $_.action -eq 'install' }).Count
        planned_update          = @($plannedEntries | Where-Object { $_.action -eq 'update' }).Count
        planned_overwrite       = @($plannedEntries | Where-Object { $_.action -eq 'overwrite' }).Count
        planned_skip_preserve   = @($plannedEntries | Where-Object { $_.action -eq 'skip_preserve' }).Count
        planned_unchanged       = @($plannedEntries | Where-Object { $_.action -eq 'unchanged' }).Count
        git_hygiene             = $dryGitHygiene
        operations              = @($plannedEntries | Select-Object path, profile, classification, action, managed_by_kit)
    }
    if ($Json) {
        $planSummary | ConvertTo-Json -Depth 6
    } else {
        Write-Host "=== Dry-Run Plan ($($manifest.Version)) ===" -ForegroundColor Cyan
        Write-Host "Target: $canonTarget"
        Write-Host "Profiles: $($resolvedProfiles -join ', ')"
        Write-Host "Install: $($planSummary.planned_install) | Update: $($planSummary.planned_update) | Overwrite: $($planSummary.planned_overwrite) | Preserve/Skip: $($planSummary.planned_skip_preserve) | Unchanged: $($planSummary.planned_unchanged)"
    }
    exit 0
}

# Ensure target root exists before locking
if (-not [System.IO.Directory]::Exists($canonTarget)) {
    [System.IO.Directory]::CreateDirectory($canonTarget) | Out-Null
}

$lockPath = Enter-KitInstallLock -TargetRoot $canonTarget -Operation $(if ($Update) { 'update' } else { 'install' })
$txId = 'tx-' + [DateTime]::UtcNow.ToString('yyyyMMddTHHmmssZ') + '-' + ([Guid]::NewGuid().ToString('N').Substring(0, 8))
$backupId = ''

try {
    # Recover any interrupted prior transaction before starting a new one
    $recoveredPriorTx = $false
    if ($null -ne $interruptedTx) {
        $priorBackupId = [string](Get-KitJsonProperty -Object $interruptedTx -Name 'backup_id' -DefaultValue '')
        if (-not [string]::IsNullOrWhiteSpace($priorBackupId)) {
            $null = Restore-KitBackup -TargetRoot $canonTarget -BackupId $priorBackupId
            $priorTxId = [string](Get-KitJsonProperty -Object $interruptedTx -Name 'transaction_id' -DefaultValue 'prior')
            $null = Write-KitTransactionJournal -TargetRoot $canonTarget -TransactionId $priorTxId -Status 'rolled_back' -BackupId $priorBackupId -Operation 'recovery'
            $recoveredPriorTx = $true
        } else {
            throw "Interrupted transaction detected without a valid backup_id."
        }
    }

    # Recompute plan after recovery so stale pre-recovery classifications are never used
    if ($recoveredPriorTx) {
        $plan = Get-KitInstallPlan -CanonSource $canonSource -CanonTarget $canonTarget -Manifest $manifest -Registry $registry -RequestedProfiles $Profiles -UseUpdate ([bool]$Update) -ExplicitProfiles $explicitProfiles -ResolveDeps ([bool]$ResolveDependencies) -Policy $CollisionPolicy -AllowDowngradeFlag ([bool]$AllowDowngrade)
        $existingState = $plan.ExistingState
        $existingFilesMap = $plan.ExistingFilesMap
        $resolvedProfiles = $plan.ResolvedProfiles
        $finalProfiles = $plan.FinalProfiles
        $plannedEntries = $plan.PlannedEntries
        $seenPlanned = $plan.SeenPlanned
    }

    # Create backup of all mutable paths + kit-installation.json (always tracked for rollback)
    $mutatingEntries = @($plannedEntries | Where-Object { $_.action -in @('install', 'update', 'overwrite') })
    $backupPaths = New-Object System.Collections.Generic.List[string]
    foreach ($me in $mutatingEntries) {
        $backupPaths.Add($me.path) | Out-Null
    }
    $backupPaths.Add('.engineering/kit-installation.json') | Out-Null

    $backup = New-KitBackup -TargetRoot $canonTarget -RelativePaths @($backupPaths.ToArray()) -Reason $(if ($Update) { 'update' } else { 'install' })
    $backupId = $backup.BackupId

    $null = Write-KitTransactionJournal -TargetRoot $canonTarget -TransactionId $txId -Status 'in_progress' -BackupId $backupId -Operation $(if ($Update) { 'update' } else { 'install' }) -PlannedPaths @($mutatingEntries | ForEach-Object { $_.path })

    try {
        foreach ($entry in $mutatingEntries) {
            Copy-KitFileAtomic -SourcePath $entry.source_path -DestinationPath $entry.target_path
            if (-not [string]::IsNullOrWhiteSpace($InjectFailureAfterPath) -and $entry.path -eq $InjectFailureAfterPath) {
                throw "Injected failure after writing '$($entry.path)'."
            }
        }
    } catch {
        $errMsg = $_.Exception.Message
        if (-not [string]::IsNullOrWhiteSpace($backupId)) {
            $null = Restore-KitBackup -TargetRoot $canonTarget -BackupId $backupId
            $null = Write-KitTransactionJournal -TargetRoot $canonTarget -TransactionId $txId -Status 'rolled_back' -BackupId $backupId -Operation $(if ($Update) { 'update' } else { 'install' })
        }
        throw "Installation failed and rolled back cleanly: $errMsg"
    }

    # Build updated files inventory
    $nowUtc = [DateTime]::UtcNow.ToString('o')
    $installedAt = if ($null -ne $existingState) { [string](Get-KitJsonProperty -Object $existingState -Name 'installed_at' -DefaultValue $nowUtc) } else { $nowUtc }
    $updatedFilesMap = [ordered]@{}

    # Keep prior records for files not in current planned set
    foreach ($k in ($existingFilesMap.Keys | Sort-Object)) {
        if (-not $seenPlanned.ContainsKey($k)) {
            $updatedFilesMap[$k] = $existingFilesMap[$k]
        }
    }

    foreach ($entry in $plannedEntries) {
        if ($entry.action -in @('install', 'update', 'overwrite')) {
            $updatedFilesMap[$entry.path] = [PSCustomObject]@{
                managed_by_kit = $true
                profile        = $entry.profile
                sha256         = $entry.source_sha256
                size           = $entry.source_size
                disposition    = $entry.action
            }
        } elseif ($entry.action -eq 'unchanged') {
            $updatedFilesMap[$entry.path] = [PSCustomObject]@{
                managed_by_kit = $true
                profile        = $entry.profile
                sha256         = $entry.target_sha256
                size           = $entry.target_size
                disposition    = 'unchanged'
            }
        } elseif ($entry.action -eq 'skip_preserve') {
            $prevRecord = if ($existingFilesMap.ContainsKey($entry.path)) { $existingFilesMap[$entry.path] } else { $null }
            $prevManaged = if ($null -ne $prevRecord) { [bool](Get-KitJsonProperty -Object $prevRecord -Name 'managed_by_kit' -DefaultValue $false) } else { $false }
            $recordedHash = if ($prevManaged -and $null -ne $prevRecord) { [string](Get-KitJsonProperty -Object $prevRecord -Name 'sha256' -DefaultValue $entry.target_sha256) } else { $entry.target_sha256 }
            $recordedSize = if ($prevManaged -and $null -ne $prevRecord) { [long](Get-KitJsonProperty -Object $prevRecord -Name 'size' -DefaultValue $entry.target_size) } else { $entry.target_size }
            $updatedFilesMap[$entry.path] = [PSCustomObject]@{
                managed_by_kit = $prevManaged
                profile        = $entry.profile
                sha256         = $recordedHash
                size           = $recordedSize
                disposition    = 'preserved'
            }
        }
    }

    $stateObj = [PSCustomObject]@{
        schema_version         = '1.0'
        kit_name               = 'Antigravity-Engineering-Kit'
        kit_version            = $manifest.Version
        source_type            = 'local-kit-checkout'
        installed_at           = $installedAt
        updated_at             = $nowUtc
        last_validation_at     = $nowUtc
        last_validation_status = 'pending'
        transaction_status     = 'validating'
        installed_profiles     = @($finalProfiles)
        backup_reference       = $backupId
        backup_retention       = $BackupRetention
        files                  = $updatedFilesMap
    }

    $statePath = Join-Path $canonTarget '.engineering\kit-installation.json'
    Write-KitUtf8NoBomFile -Path $statePath -Content ($stateObj | ConvertTo-Json -Depth 8)
    $null = Write-KitTransactionJournal -TargetRoot $canonTarget -TransactionId $txId -Status 'validating' -BackupId $backupId -Operation $(if ($Update) { 'update' } else { 'install' }) -PlannedPaths @($mutatingEntries | ForEach-Object { $_.path })

    # Run offline installation validator from source kit (never executing target scripts)
    $finalValidationStatus = 'passed'
    $validatorScript = Join-Path $PSScriptRoot 'Test-KitInstallation.ps1'
    if ([System.IO.File]::Exists($validatorScript)) {
        $valOut = & $validatorScript -TargetPath $canonTarget -AllowValidating -Json
        $valCode = $LASTEXITCODE
        if ($valCode -ne 0) {
            $valObj = $null
            try { $valObj = ($valOut -join "`n") | ConvertFrom-Json } catch {}
            $valStatus = if ($null -ne $valObj) { [string](Get-KitJsonProperty -Object $valObj -Name 'status' -DefaultValue 'failed') } else { 'failed' }
            if ($valStatus -ne 'integrity_modified') {
                $null = Restore-KitBackup -TargetRoot $canonTarget -BackupId $backupId
                $null = Write-KitTransactionJournal -TargetRoot $canonTarget -TransactionId $txId -Status 'rolled_back' -BackupId $backupId -Operation $(if ($Update) { 'update' } else { 'install' })
                throw "Post-install validation failed: $valOut"
            }
            $finalValidationStatus = $valStatus
        }
    }

    $stateObj.last_validation_status = $finalValidationStatus
    $stateObj.transaction_status = 'committed'
    Write-KitUtf8NoBomFile -Path $statePath -Content ($stateObj | ConvertTo-Json -Depth 8)
    $null = Write-KitTransactionJournal -TargetRoot $canonTarget -TransactionId $txId -Status 'committed' -BackupId $backupId -Operation $(if ($Update) { 'update' } else { 'install' }) -PlannedPaths @($mutatingEntries | ForEach-Object { $_.path })

    $prunedCount = Invoke-KitBackupPruning -TargetRoot $canonTarget -Retention $BackupRetention -ProtectedBackupIds @($backupId)
    $gitHygiene = Set-KitManagedGitIgnore -TargetPath $canonTarget

    $result = [PSCustomObject]@{
        status                  = 'committed'
        kit_version             = $manifest.Version
        target                  = $canonTarget
        installed_profiles      = @($finalProfiles)
        backup_id               = $backupId
        pruned_backups          = $prunedCount
        recovered_prior_tx      = $recoveredPriorTx
        installed_count         = @($plannedEntries | Where-Object { $_.action -eq 'install' }).Count
        updated_count           = @($plannedEntries | Where-Object { $_.action -eq 'update' }).Count
        overwritten_count       = @($plannedEntries | Where-Object { $_.action -eq 'overwrite' }).Count
        preserved_count         = @($plannedEntries | Where-Object { $_.action -eq 'skip_preserve' }).Count
        unchanged_count         = @($plannedEntries | Where-Object { $_.action -eq 'unchanged' }).Count
        git_hygiene             = $gitHygiene
    }

    if ($Json) {
        $result | ConvertTo-Json -Depth 6
    } else {
        Write-Host "[PASS] Installed Antigravity-Engineering-Kit v$($manifest.Version) to $canonTarget" -ForegroundColor Green
        Write-Host "Profiles: $($finalProfiles -join ', ') | Backup: $backupId"
    }
} finally {
    Exit-KitInstallLock -LockPath $lockPath
}
