<#
.SYNOPSIS
    Isolated fixture validator for Antigravity-Engineering-Kit Phase 12 Portable Installer.
.DESCRIPTION
    Executes deterministic, isolated tests under $env:TEMP with try/finally cleanup
    covering all 26+ required installer, updater, rollback, uninstall, offline
    validator, security, and parity scenarios. Compatible with Windows PowerShell 5.1.
#>

[CmdletBinding()]
param(
    [string]$RootPath = ''
)

Set-StrictMode -Version Latest
$ErrorActionPreference = 'Stop'

if ([string]::IsNullOrWhiteSpace($RootPath)) {
    $RootPath = Split-Path -Parent $PSScriptRoot
}

. (Join-Path $RootPath 'scripts\installer\Kit-Common.ps1')

$script:Failures = New-Object System.Collections.Generic.List[string]
$script:Warnings = New-Object System.Collections.Generic.List[string]
$script:FixtureCount = 0

function Add-Pass {
    param([string]$Message)
    Write-Host "[PASS] $Message" -ForegroundColor Green
}

function Add-Fail {
    param([string]$Message)
    $script:Failures.Add($Message) | Out-Null
    Write-Host "[FAIL] $Message" -ForegroundColor Red
}

function Invoke-Fixture {
    param(
        [string]$Name,
        [scriptblock]$Body
    )
    $script:FixtureCount++
    $tempRoot = Join-Path $env:TEMP ("agk-p12-" + [Guid]::NewGuid().ToString('N').Substring(0, 10))
    [System.IO.Directory]::CreateDirectory($tempRoot) | Out-Null
    try {
        & $Body $tempRoot
        Add-Pass "Fixture $($script:FixtureCount): $Name"
    } catch {
        Add-Fail "Fixture $($script:FixtureCount) ($Name): $($_.Exception.Message)"
    } finally {
        if ([System.IO.Directory]::Exists($tempRoot)) {
            # Remove any junctions safely before recursive delete
            Get-ChildItem -Path $tempRoot -Recurse -Force -ErrorAction SilentlyContinue | Where-Object {
                ($_.Attributes -band [System.IO.FileAttributes]::ReparsePoint) -ne 0
            } | ForEach-Object {
                if ($_.PSIsContainer) {
                    cmd /c rmdir "$($_.FullName)" 2>$null | Out-Null
                } else {
                    [System.IO.File]::Delete($_.FullName)
                }
            }
            Remove-Item -Path $tempRoot -Recurse -Force -ErrorAction SilentlyContinue
        }
    }
}

Write-Host "=== Phase 12 Portable Installer Validator ===" -ForegroundColor Cyan
Write-Host "Root: $RootPath"

# AST Checks for all Phase 12 PowerShell scripts
$psScripts = @(
    'scripts\installer\Kit-Common.ps1',
    'scripts\Install-Kit.ps1',
    'scripts\Uninstall-Kit.ps1',
    'scripts\Test-KitInstallation.ps1',
    'scripts\validate-installer.ps1'
)
foreach ($rel in $psScripts) {
    $full = Join-Path $RootPath $rel
    $tokens = $null; $parseErrors = $null
    $null = [System.Management.Automation.Language.Parser]::ParseFile($full, [ref]$tokens, [ref]$parseErrors)
    if ($parseErrors.Count -eq 0) {
        Add-Pass "PS 5.1 AST valid: $rel"
    } else {
        Add-Fail "PS 5.1 AST errors in $rel ($($parseErrors.Count))"
    }
}

$installScript = Join-Path $RootPath 'scripts\Install-Kit.ps1'
$uninstallScript = Join-Path $RootPath 'scripts\Uninstall-Kit.ps1'
$testScript = Join-Path $RootPath 'scripts\Test-KitInstallation.ps1'

# Fixture 1: Empty target repository
Invoke-Fixture "Empty target repository" {
    param($tmp)
    $target = Join-Path $tmp 'empty-repo'
    [System.IO.Directory]::CreateDirectory($target) | Out-Null
    $out = & $installScript -TargetPath $target -Profiles @('core') -Json
    if ($LASTEXITCODE -ne 0) { throw "Install failed on empty repo" }
    $res = ($out -join "`n") | ConvertFrom-Json
    if ($res.status -ne 'committed') { throw "Expected committed status" }
}

# Fixture 2: Core-only installation
Invoke-Fixture "Core-only installation" {
    param($tmp)
    $target = Join-Path $tmp 'core-repo'
    $null = & $installScript -TargetPath $target -Profiles @('core') -Json
    if (-not (Test-Path (Join-Path $target '.agents\rules\core-engineering.md'))) { throw "Missing core rule" }
    if (-not (Test-Path (Join-Path $target 'scripts\Test-KitInstallation.ps1'))) { throw "Missing offline validator" }
    if (Test-Path (Join-Path $target '.agents\agents\architect.md')) { throw "Unexpected agents file in core-only install" }
}

# Fixture 3: Frontend profile installation
Invoke-Fixture "Frontend profile installation" {
    param($tmp)
    $target = Join-Path $tmp 'frontend-repo'
    $null = & $installScript -TargetPath $target -Profiles @('frontend') -ResolveDependencies -Json
    if (-not (Test-Path (Join-Path $target '.agents\skills\frontend-engineering\SKILL.md'))) { throw "Missing frontend skill" }
    if (-not (Test-Path (Join-Path $target 'core\gravitas-integration.md'))) { throw "Missing resolved core dependency" }
}

# Fixture 4: Backend profile installation
Invoke-Fixture "Backend profile installation" {
    param($tmp)
    $target = Join-Path $tmp 'backend-repo'
    $null = & $installScript -TargetPath $target -Profiles @('backend') -ResolveDependencies -Json
    if (-not (Test-Path (Join-Path $target '.agents\skills\backend-architecture\SKILL.md'))) { throw "Missing backend skill" }
    if (-not (Test-Path (Join-Path $target 'scripts\backend\Get-BackendProfile.ps1'))) { throw "Missing backend scanner" }
}

# Fixture 5: Quality profile installation
Invoke-Fixture "Quality profile installation" {
    param($tmp)
    $target = Join-Path $tmp 'quality-repo'
    $null = & $installScript -TargetPath $target -Profiles @('quality') -ResolveDependencies -Json
    if (-not (Test-Path (Join-Path $target '.agents\skills\test-engineering\SKILL.md'))) { throw "Missing quality skill" }
    if (-not (Test-Path (Join-Path $target 'scripts\quality\Get-QualityProfile.ps1'))) { throw "Missing quality scanner" }
}

# Fixture 6: Full-kit installation
Invoke-Fixture "Full-kit installation" {
    param($tmp)
    $target = Join-Path $tmp 'full-repo'
    $out = & $installScript -TargetPath $target -Profiles @('full-kit') -Json
    $res = ($out -join "`n") | ConvertFrom-Json
    if ($res.installed_profiles.Count -ne 15) { throw "Expected 15 installed profiles, got $($res.installed_profiles.Count)" }
    if (Test-Path (Join-Path $target 'project-context')) { throw "Protected project-context should not be copied" }
    if (Test-Path (Join-Path $target '.gravitas')) { throw "Protected .gravitas should not be copied" }
}

# Fixture 7: Dependency resolution (motion -> core, frontend, motion)
Invoke-Fixture "Dependency resolution" {
    param($tmp)
    $reg = Get-KitProfileRegistry -SourceRoot $RootPath -SkipManifestParity
    $resolved = Resolve-KitProfiles -Registry $reg -RequestedProfiles @('motion') -ResolveDependencies
    if ($resolved[0] -ne 'core' -or ($resolved -notcontains 'frontend') -or $resolved[-1] -ne 'motion') {
        throw "Unexpected resolution order: $($resolved -join ', ')"
    }
}

# Fixture 8: Missing dependencies rejected without -ResolveDependencies
Invoke-Fixture "Missing dependencies rejection" {
    param($tmp)
    $target = Join-Path $tmp 'missing-deps'
    $threw = $false
    try {
        $null = & $installScript -TargetPath $target -Profiles @('frontend') -Json
    } catch {
        $threw = $true
    }
    if (-not $threw) { throw "Expected failure when dependency 'core' is missing" }
    if (Test-Path $target) { throw "Target directory should not be created on preflight failure" }
}

# Fixture 9: Dependency cycle rejection
Invoke-Fixture "Dependency cycle rejection" {
    param($tmp)
    $fakeReg = [PSCustomObject]@{
        Profiles = @{
            'a' = [PSCustomObject]@{ Id = 'a'; DependsOn = @('b'); Files = @() }
            'b' = [PSCustomObject]@{ Id = 'b'; DependsOn = @('a'); Files = @() }
        }
        OrderedIds = @('a', 'b')
        Bundles = $null
    }
    $threw = $false
    try {
        $null = Resolve-KitProfiles -Registry $fakeReg -RequestedProfiles @('a') -ResolveDependencies
    } catch {
        if ($_.Exception.Message -match 'cycle') { $threw = $true }
    }
    if (-not $threw) { throw "Expected dependency cycle error" }
}

# Fixture 10: Existing user-owned file preservation
Invoke-Fixture "Existing user-owned file preservation" {
    param($tmp)
    $target = Join-Path $tmp 'user-owned'
    $rulePath = Join-Path $target '.agents\rules\core-engineering.md'
    Write-KitUtf8NoBomFile -Path $rulePath -Content "USER_CUSTOM_RULE"
    $null = & $installScript -TargetPath $target -Profiles @('core') -Json
    $content = [System.IO.File]::ReadAllText($rulePath, [System.Text.Encoding]::UTF8)
    if ($content -ne 'USER_CUSTOM_RULE') { throw "User-owned file was overwritten" }
    $state = ConvertFrom-KitJson -Path (Join-Path $target '.engineering\kit-installation.json')
    $rec = $state.files.'.agents/rules/core-engineering.md'
    if ($rec.managed_by_kit -ne $false) { throw "Preserved user file must have managed_by_kit: false" }
}

# Fixture 11: Modified kit-owned file preservation
Invoke-Fixture "Modified kit-owned file preservation" {
    param($tmp)
    $target = Join-Path $tmp 'mod-preserve'
    $null = & $installScript -TargetPath $target -Profiles @('core') -Json
    $rulePath = Join-Path $target '.agents\rules\core-engineering.md'
    Write-KitUtf8NoBomFile -Path $rulePath -Content "MODIFIED_BY_USER"
    $null = & $installScript -TargetPath $target -Profiles @('core') -Update -Json
    $content = [System.IO.File]::ReadAllText($rulePath, [System.Text.Encoding]::UTF8)
    if ($content -ne 'MODIFIED_BY_USER') { throw "Modified kit-owned file was overwritten under Preserve" }
}

# Fixture 12: Backup and overwrite behavior
Invoke-Fixture "Backup and overwrite behavior" {
    param($tmp)
    $target = Join-Path $tmp 'backup-overwrite'
    $rulePath = Join-Path $target '.agents\rules\core-engineering.md'
    Write-KitUtf8NoBomFile -Path $rulePath -Content "OLD_USER_CONTENT"
    $out = & $installScript -TargetPath $target -Profiles @('core') -CollisionPolicy BackupAndOverwrite -Json
    $res = ($out -join "`n") | ConvertFrom-Json
    $content = [System.IO.File]::ReadAllText($rulePath, [System.Text.Encoding]::UTF8)
    if ($content -eq 'OLD_USER_CONTENT') { throw "Expected file to be overwritten" }
    $bkCheck = Test-KitBackupIntegrity -TargetRoot $target -BackupId $res.backup_id
    if (-not $bkCheck.Valid) { throw "Backup integrity failed: $($bkCheck.Reason)" }
}

# Fixture 13: Interrupted installation recovery
Invoke-Fixture "Interrupted installation recovery" {
    param($tmp)
    $target = Join-Path $tmp 'interrupted-tx'
    $null = & $installScript -TargetPath $target -Profiles @('core') -Json
    $rulePath = Join-Path $target '.agents\rules\core-engineering.md'
    $origHash = Get-KitFileSha256 -Path $rulePath
    $bk = New-KitBackup -TargetRoot $target -RelativePaths @('.agents/rules/core-engineering.md') -Reason 'sim'
    Write-KitUtf8NoBomFile -Path $rulePath -Content "PARTIAL_CORRUPT_WRITE"
    $null = Write-KitTransactionJournal -TargetRoot $target -TransactionId 'tx-sim' -Status 'in_progress' -BackupId $bk.BackupId -Operation 'update'
    $out = & $installScript -TargetPath $target -Profiles @('core') -Update -Json
    $res = ($out -join "`n") | ConvertFrom-Json
    if (-not $res.recovered_prior_tx) { throw "Expected interrupted transaction recovery" }
    if ((Get-KitFileSha256 -Path $rulePath) -ne $origHash) { throw "File not recovered to original hash" }
}

# Fixture 14: Rollback after injected failure
Invoke-Fixture "Rollback after injected failure" {
    param($tmp)
    $target = Join-Path $tmp 'rollback-fail'
    $rulePath = Join-Path $target '.agents\rules\core-engineering.md'
    Write-KitUtf8NoBomFile -Path $rulePath -Content "ORIGINAL_PRE_INSTALL"
    $threw = $false
    try {
        $null = & $installScript -TargetPath $target -Profiles @('core') -CollisionPolicy BackupAndOverwrite -InjectFailureAfterPath '.agents/rules/core-engineering.md' -Json
    } catch {
        $threw = $true
    }
    if (-not $threw) { throw "Expected injected failure to throw" }
    $content = [System.IO.File]::ReadAllText($rulePath, [System.Text.Encoding]::UTF8)
    if ($content -ne 'ORIGINAL_PRE_INSTALL') { throw "Rollback did not restore exact prior file contents" }
}

# Fixture 15: Safe uninstall
Invoke-Fixture "Safe uninstall" {
    param($tmp)
    $target = Join-Path $tmp 'safe-uninstall'
    Write-KitUtf8NoBomFile -Path (Join-Path $target '.gitignore') -Content "node_modules/"
    Write-KitUtf8NoBomFile -Path (Join-Path $target '.engineering\notes.md') -Content "User notes"
    Write-KitUtf8NoBomFile -Path (Join-Path $target 'src\app.js') -Content "console.log(1);"
    $null = & $installScript -TargetPath $target -Profiles @('core') -Json
    $out = & $uninstallScript -TargetPath $target -Json
    $res = ($out -join "`n") | ConvertFrom-Json
    if ($res.removed_count -lt 10) { throw "Expected kit-managed files removed" }
    if (-not (Test-Path (Join-Path $target '.gitignore'))) { throw ".gitignore was removed" }
    if (-not (Test-Path (Join-Path $target '.engineering\notes.md'))) { throw "User .engineering notes removed" }
    if (-not (Test-Path (Join-Path $target 'src\app.js'))) { throw "User file removed" }
    if (Test-Path (Join-Path $target '.agents\rules\core-engineering.md')) { throw "Kit rule still exists" }
}

# Fixture 16: Modified file uninstall preservation
Invoke-Fixture "Modified file uninstall preservation" {
    param($tmp)
    $target = Join-Path $tmp 'mod-uninstall'
    $null = & $installScript -TargetPath $target -Profiles @('core') -Json
    $rulePath = Join-Path $target '.agents\rules\core-engineering.md'
    Write-KitUtf8NoBomFile -Path $rulePath -Content "LOCAL_EDIT"
    $null = & $uninstallScript -TargetPath $target -Json
    if (-not (Test-Path $rulePath)) { throw "Locally modified kit file was deleted by default uninstall" }
}

# Fixture 17: Path traversal rejection
Invoke-Fixture "Path traversal rejection" {
    param($tmp)
    $threw = $false
    try {
        $null = & $installScript -TargetPath (Join-Path $tmp 'sub\..\escape') -Profiles @('core') -Json
    } catch { $threw = $true }
    if (-not $threw) { throw "Expected path traversal rejection" }
}

# Fixture 18: UNC path rejection
Invoke-Fixture "UNC path rejection" {
    param($tmp)
    $threw = $false
    try {
        $null = & $installScript -TargetPath '\\localhost\c$\temp\evil' -Profiles @('core') -Json
    } catch { $threw = $true }
    if (-not $threw) { throw "Expected UNC path rejection" }
}

# Fixture 19: Junction/reparse-point rejection
Invoke-Fixture "Junction and reparse-point rejection" {
    param($tmp)
    $realDir = Join-Path $tmp 'real'
    $juncDir = Join-Path $tmp 'junc'
    [System.IO.Directory]::CreateDirectory($realDir) | Out-Null
    cmd /c mklink /J "$juncDir" "$realDir" | Out-Null
    $threw = $false
    try {
        $null = & $installScript -TargetPath $juncDir -Profiles @('core') -Json
    } catch { $threw = $true }
    if (-not $threw) { throw "Expected junction reparse-point rejection" }
}

# Fixture 20: Dry-run no-write guarantee
Invoke-Fixture "Dry-run no-write guarantee" {
    param($tmp)
    $target = Join-Path $tmp 'dryrun-target'
    $out = & $installScript -TargetPath $target -Profiles @('core') -DryRun -Json
    if ($LASTEXITCODE -ne 0) { throw "Dry-run failed" }
    if (Test-Path $target) { throw "Dry-run created target directory" }
}

# Fixture 21: Installation validator missing-file detection
Invoke-Fixture "Installation validator missing-file detection" {
    param($tmp)
    $target = Join-Path $tmp 'val-missing'
    $null = & $installScript -TargetPath $target -Profiles @('core') -Json
    Remove-Item -Path (Join-Path $target '.agents\rules\core-engineering.md') -Force
    $out = & $testScript -TargetPath $target -Json
    if ($LASTEXITCODE -eq 0) { throw "Expected non-zero exit for missing file" }
    $res = ($out -join "`n") | ConvertFrom-Json
    if ($res.missing_files -notcontains '.agents/rules/core-engineering.md') { throw "Missing file not reported" }
}

# Fixture 22: Installation validator modified-file detection
Invoke-Fixture "Installation validator modified-file detection" {
    param($tmp)
    $target = Join-Path $tmp 'val-modified'
    $null = & $installScript -TargetPath $target -Profiles @('core') -Json
    Write-KitUtf8NoBomFile -Path (Join-Path $target '.agents\rules\core-engineering.md') -Content "TAMPERED"
    $out = & $testScript -TargetPath $target -Json
    if ($LASTEXITCODE -eq 0) { throw "Expected non-zero exit for modified file" }
    $res = ($out -join "`n") | ConvertFrom-Json
    if ($res.modified_files -notcontains '.agents/rules/core-engineering.md') { throw "Modified file not reported" }
}

# Fixture 23: Backup integrity verification
Invoke-Fixture "Backup integrity verification" {
    param($tmp)
    $target = Join-Path $tmp 'bk-integrity'
    Write-KitUtf8NoBomFile -Path (Join-Path $target 'file.txt') -Content "HELLO"
    $bk = New-KitBackup -TargetRoot $target -RelativePaths @('file.txt') -Reason 'test'
    $ok = Test-KitBackupIntegrity -TargetRoot $target -BackupId $bk.BackupId
    if (-not $ok.Valid) { throw "Valid backup failed check" }
    Write-KitUtf8NoBomFile -Path (Join-Path $bk.BackupDir 'files\file.txt') -Content "CORRUPTED"
    $bad = Test-KitBackupIntegrity -TargetRoot $target -BackupId $bk.BackupId
    if ($bad.Valid) { throw "Corrupted backup passed check" }
}

# Fixture 24: Version conflict rejection
Invoke-Fixture "Version conflict rejection" {
    param($tmp)
    $target = Join-Path $tmp 'ver-conflict'
    $null = & $installScript -TargetPath $target -Profiles @('core') -Json
    $statePath = Join-Path $target '.engineering\kit-installation.json'
    $state = ConvertFrom-KitJson -Path $statePath
    $state.kit_version = '9.9.0'
    Write-KitUtf8NoBomFile -Path $statePath -Content ($state | ConvertTo-Json -Depth 8)
    $threw = $false
    try {
        $null = & $installScript -TargetPath $target -Profiles @('core') -Update -Json
    } catch { $threw = $true }
    if (-not $threw) { throw "Expected version conflict error without -AllowDowngrade" }
}

# Fixture 25: Manifest tampering rejection
Invoke-Fixture "Manifest tampering rejection" {
    param($tmp)
    $fakeKit = Join-Path $tmp 'fake-kit'
    Copy-KitFileAtomic -SourcePath (Join-Path $RootPath 'MANIFEST.yaml') -DestinationPath (Join-Path $fakeKit 'MANIFEST.yaml')
    $threw = $false
    try {
        $null = Get-KitManifest -SourceRoot $fakeKit
    } catch { $threw = $true }
    if (-not $threw) { throw "Expected manifest tampering error when referenced files are missing" }
}

# Fixture 26: Profile registry and manifest parity
Invoke-Fixture "Profile registry and manifest parity" {
    param($tmp)
    $reg = Get-KitProfileRegistry -SourceRoot $RootPath
    $manifest = Get-KitManifest -SourceRoot $RootPath
    if ($manifest.OwnedPaths.Count -ne 1619) {
        throw "Expected 1619 manifest paths, got $($manifest.OwnedPaths.Count)"
    }
    if ($reg.Version -ne '1.5.2') {
        throw "Expected registry version 1.5.2, got $($reg.Version)"
    }
}

# Fixture 27: Self-targeting and global .gemini rejection
Invoke-Fixture "Self-targeting and global directory rejection" {
    param($tmp)
    $threwSelf = $false
    try { $null = Assert-KitValidTargetRoot -TargetPath $RootPath -SourceRoot $RootPath } catch { $threwSelf = $true }
    if (-not $threwSelf) { throw "Expected self-targeting rejection" }

    $globalGemini = Join-Path ([Environment]::GetFolderPath('UserProfile')) '.gemini'
    $threwGemini = $false
    try { $null = Assert-KitValidTargetRoot -TargetPath $globalGemini -SourceRoot $RootPath } catch { $threwGemini = $true }
    if (-not $threwGemini) { throw "Expected global .gemini rejection" }
}

# Fixture 28: Interrupted in_progress transaction blocks uninstall and validator
Invoke-Fixture "Interrupted in_progress transaction blocks uninstall and validator" {
    param($tmp)
    $target = Join-Path $tmp 'tx-inprogress'
    $null = & $installScript -TargetPath $target -Profiles @('core') -Json
    $bk = New-KitBackup -TargetRoot $target -RelativePaths @('.agents/rules/core-engineering.md') -Reason 'sim'
    $null = Write-KitTransactionJournal -TargetRoot $target -TransactionId 'tx-inp' -Status 'in_progress' -BackupId $bk.BackupId -Operation 'update'

    $uninstalled = $false
    try { $null = & $uninstallScript -TargetPath $target -Json; $uninstalled = $true } catch {}
    if ($uninstalled) { throw "Uninstall should block on in_progress transaction" }

    $null = & $testScript -TargetPath $target -Json
    if ($LASTEXITCODE -eq 0) { throw "Validator should fail on in_progress transaction" }

    $out = & $installScript -TargetPath $target -Profiles @('core') -Update -Json
    $res = ($out -join "`n") | ConvertFrom-Json
    if (-not $res.recovered_prior_tx) { throw "Install-Kit did not recover in_progress transaction" }
}

# Fixture 29: Interrupted validating transaction blocks uninstall and validator, then recovers
Invoke-Fixture "Interrupted validating transaction blocks uninstall and validator" {
    param($tmp)
    $target = Join-Path $tmp 'tx-validating'
    $null = & $installScript -TargetPath $target -Profiles @('core') -Json
    $rulePath = Join-Path $target '.agents\rules\core-engineering.md'
    $origHash = Get-KitFileSha256 -Path $rulePath
    $bk = New-KitBackup -TargetRoot $target -RelativePaths @('.agents/rules/core-engineering.md') -Reason 'sim'
    Write-KitUtf8NoBomFile -Path $rulePath -Content "INTERRUPTED_VALIDATING"
    $null = Write-KitTransactionJournal -TargetRoot $target -TransactionId 'tx-val' -Status 'validating' -BackupId $bk.BackupId -Operation 'update'

    $uninstalled = $false
    try { $null = & $uninstallScript -TargetPath $target -Json; $uninstalled = $true } catch {}
    if ($uninstalled) { throw "Uninstall should block on validating transaction" }

    $null = & $testScript -TargetPath $target -Json
    if ($LASTEXITCODE -eq 0) { throw "Standalone validator should fail on validating transaction" }

    $out = & $installScript -TargetPath $target -Profiles @('core') -Update -Json
    $res = ($out -join "`n") | ConvertFrom-Json
    if (-not $res.recovered_prior_tx) { throw "Install-Kit did not recover validating transaction" }
    if ((Get-KitFileSha256 -Path $rulePath) -ne $origHash) { throw "File not restored after validating recovery" }
}

# Fixture 30: Completed (committed) transaction allows validation and uninstall
Invoke-Fixture "Completed transaction validation and uninstall" {
    param($tmp)
    $target = Join-Path $tmp 'tx-committed'
    $null = & $installScript -TargetPath $target -Profiles @('core') -Json
    $txState = Get-KitTransactionState -TargetRoot $target
    if (-not $txState.IsValid -or $txState.IsIncomplete -or $txState.Status -ne 'committed') {
        throw "Expected committed transaction state, got '$($txState.Status)'"
    }
    $null = & $testScript -TargetPath $target -Json
    if ($LASTEXITCODE -ne 0) { throw "Validator failed on committed transaction" }
    $null = & $uninstallScript -TargetPath $target -Json
    if ($LASTEXITCODE -ne 0) { throw "Uninstall failed on committed transaction" }
}

# Fixture 31: Invalid transaction journal blocks install, uninstall, and validator
Invoke-Fixture "Invalid transaction journal rejection" {
    param($tmp)
    $target = Join-Path $tmp 'tx-invalid'
    $null = & $installScript -TargetPath $target -Profiles @('core') -Json
    Write-KitUtf8NoBomFile -Path (Join-Path $target '.engineering\.kit-transaction.json') -Content "{bad-json"

    $threwInstall = $false
    try { $null = & $installScript -TargetPath $target -Profiles @('core') -Update -Json } catch { $threwInstall = $true }
    if (-not $threwInstall) { throw "Install-Kit should reject corrupted transaction journal" }

    $threwUninstall = $false
    try { $null = & $uninstallScript -TargetPath $target -Json } catch { $threwUninstall = $true }
    if (-not $threwUninstall) { throw "Uninstall-Kit should reject corrupted transaction journal" }

    $null = & $testScript -TargetPath $target -Json
    if ($LASTEXITCODE -eq 0) { throw "Test-KitInstallation should fail on corrupted transaction journal" }
}

# Fixture 32: Recovery failure with missing backup fails safely without modifying files
Invoke-Fixture "Recovery failure with missing backup" {
    param($tmp)
    $target = Join-Path $tmp 'tx-recovery-fail'
    $null = & $installScript -TargetPath $target -Profiles @('core') -Json
    $rulePath = Join-Path $target '.agents\rules\core-engineering.md'
    Write-KitUtf8NoBomFile -Path $rulePath -Content "PRESERVED_BEFORE_RECOVERY_FAIL"
    $null = Write-KitTransactionJournal -TargetRoot $target -TransactionId 'tx-missing-bk' -Status 'validating' -BackupId 'nonexistent-backup-id' -Operation 'update'

    $threw = $false
    try { $null = & $installScript -TargetPath $target -Profiles @('core') -Update -Json } catch { $threw = $true }
    if (-not $threw) { throw "Expected recovery failure when backup is missing" }
    if ([System.IO.File]::ReadAllText($rulePath, [System.Text.Encoding]::UTF8) -ne 'PRESERVED_BEFORE_RECOVERY_FAIL') {
        throw "Target file was modified despite recovery failure"
    }
}

# Fixture 33: Offline validator fallback mode (without Kit-Common.ps1) enforces containment & security
Invoke-Fixture "Offline validator fallback mode security without Kit-Common.ps1" {
    param($tmp)
    $target = Join-Path $tmp 'fallback-target'
    $null = & $installScript -TargetPath $target -Profiles @('core') -Json

    $standaloneDir = Join-Path $tmp 'standalone-validator'
    [System.IO.Directory]::CreateDirectory($standaloneDir) | Out-Null
    $standaloneScript = Join-Path $standaloneDir 'Test-KitInstallation.ps1'
    Copy-KitFileAtomic -SourcePath $testScript -DestinationPath $standaloneScript

    # Valid installation passes without Kit-Common.ps1
    $null = & $standaloneScript -TargetPath $target -Json
    if ($LASTEXITCODE -ne 0) { throw "Standalone fallback validator failed on valid installation" }

    # Malicious traversal path in kit-installation.json rejected
    $statePath = Join-Path $target '.engineering\kit-installation.json'
    $origState = [System.IO.File]::ReadAllText($statePath, [System.Text.Encoding]::UTF8)
    $stateObj = $origState | ConvertFrom-Json
    $stateObj.files | Add-Member -NotePropertyName '../escape.txt' -NotePropertyValue ([PSCustomObject]@{ managed_by_kit = $true; sha256 = 'ABC'; size = 1 }) -Force
    Write-KitUtf8NoBomFile -Path $statePath -Content ($stateObj | ConvertTo-Json -Depth 8)
    $out = & $standaloneScript -TargetPath $target -Json
    if ($LASTEXITCODE -eq 0) { throw "Fallback validator allowed traversal path in kit-installation.json" }

    # Rooted path in kit-installation.json rejected
    $stateObj = $origState | ConvertFrom-Json
    $stateObj.files | Add-Member -NotePropertyName 'C:\Windows\win.ini' -NotePropertyValue ([PSCustomObject]@{ managed_by_kit = $true; sha256 = 'ABC'; size = 1 }) -Force
    Write-KitUtf8NoBomFile -Path $statePath -Content ($stateObj | ConvertTo-Json -Depth 8)
    $out = & $standaloneScript -TargetPath $target -Json
    if ($LASTEXITCODE -eq 0) { throw "Fallback validator allowed rooted path in kit-installation.json" }

    # Sensitive path (.env) in kit-installation.json rejected
    $stateObj = $origState | ConvertFrom-Json
    $stateObj.files | Add-Member -NotePropertyName '.env' -NotePropertyValue ([PSCustomObject]@{ managed_by_kit = $true; sha256 = 'ABC'; size = 1 }) -Force
    Write-KitUtf8NoBomFile -Path $statePath -Content ($stateObj | ConvertTo-Json -Depth 8)
    $out = & $standaloneScript -TargetPath $target -Json
    if ($LASTEXITCODE -eq 0) { throw "Fallback validator allowed sensitive .env path in kit-installation.json" }

    # Restore valid state and test UNC + Junction TargetPath rejection in fallback mode
    Write-KitUtf8NoBomFile -Path $statePath -Content $origState
    $null = & $standaloneScript -TargetPath '\\localhost\c$\temp\evil' -Json
    if ($LASTEXITCODE -eq 0) { throw "Fallback validator allowed UNC TargetPath" }

    $juncTarget = Join-Path $tmp 'fallback-junc'
    cmd /c mklink /J "$juncTarget" "$target" | Out-Null
    $null = & $standaloneScript -TargetPath $juncTarget -Json
    if ($LASTEXITCODE -eq 0) { throw "Fallback validator allowed junction TargetPath" }
}

# Fixture 34: AI profile installation with dependency resolution
Invoke-Fixture "AI profile installation" {
    param($tmp)
    $target = Join-Path $tmp 'ai-repo'
    $null = & $installScript -TargetPath $target -Profiles @('ai') -ResolveDependencies -Json
    if (-not (Test-Path (Join-Path $target '.agents\skills\ai-rag-architecture\SKILL.md'))) { throw "Missing ai-rag-architecture skill" }
    if (-not (Test-Path (Join-Path $target '.agents\skills\ai-security-and-guardrails\SKILL.md'))) { throw "Missing ai-security-and-guardrails skill" }
    if (-not (Test-Path (Join-Path $target 'core\gravitas-integration.md'))) { throw "Missing resolved core dependency" }
}

# Fixture 35: Creative-web profile installation with upstream skills and libraries
Invoke-Fixture "Creative-web profile installation" {
    param($tmp)
    $target = Join-Path $tmp 'creative-repo'
    $null = & $installScript -TargetPath $target -Profiles @('creative-web') -ResolveDependencies -Json
    if (-not (Test-Path (Join-Path $target '.agents\skills\impeccable\SKILL.md'))) { throw "Missing impeccable skill" }
    if (-not (Test-Path (Join-Path $target 'upstream\libraries\magicui\registry\magicui\border-beam.tsx'))) { throw "Missing vendored Magic UI component" }
    if (-not (Test-Path (Join-Path $target 'upstream\libraries\react-bits\LICENSE.md'))) { throw "Missing React Bits license" }
}

# Fixture 36: Upstream registry SHA256 integrity verification
Invoke-Fixture "Upstream registry SHA256 integrity" {
    param($tmp)
    $upRegPath = Join-Path $RootPath 'upstream\manifests\upstream-registry.json'
    if (-not (Test-Path $upRegPath)) { throw "Missing upstream-registry.json" }
    $upReg = ConvertFrom-KitJson -Path $upRegPath
    if ($upReg.packages.Count -lt 10) { throw "Expected at least 10 upstream packages" }
    $checked = 0
    foreach ($pkg in $upReg.packages) {
        foreach ($prop in $pkg.file_sha256.PSObject.Properties) {
            $full = Join-Path $RootPath ($prop.Name -replace '/', '\')
            if (-not (Test-Path $full)) { throw "Missing upstream file: $($prop.Name)" }
            $actual = Get-KitFileSha256 -Path $full
            if ($actual -ne $prop.Value) { throw "SHA256 mismatch for $($prop.Name)" }
            $checked++
        }
    }
    if ($checked -lt 500) { throw "Expected at least 500 verified upstream files, got $checked" }
}

# Fixture 37: Core installation includes setup docs and read-only setup tools
Invoke-Fixture "Core installation includes setup experience" {
    param($tmp)
    $target = Join-Path $tmp 'core-setup'
    $null = & $installScript -TargetPath $target -Profiles @('core') -Json
    if (-not (Test-Path (Join-Path $target 'setup\README.md'))) { throw "Missing setup/README.md in core install" }
    if (-not (Test-Path (Join-Path $target 'setup\resource-registry.json'))) { throw "Missing setup/resource-registry.json in core install" }
    if (-not (Test-Path (Join-Path $target 'scripts\setup\Show-KitSetup.ps1'))) { throw "Missing Show-KitSetup.ps1 in core install" }
    if (-not (Test-Path (Join-Path $target 'scripts\setup\Test-KitResources.ps1'))) { throw "Missing Test-KitResources.ps1 in core install" }
    $sOut = (& (Join-Path $target 'scripts\setup\Show-KitSetup.ps1') -TargetPath $target -Json) -join "`n"
    $sObj = $sOut | ConvertFrom-Json
    if (-not $sObj.kit_installed) { throw "Show-KitSetup.ps1 did not detect kit_installed inside target repo" }
}

Write-Host ""
Write-Host "Phase 12 Installer Summary: $($script:FixtureCount) fixtures run, $($script:Failures.Count) failure(s), $($script:Warnings.Count) warning(s)." -ForegroundColor Cyan

if ($script:Failures.Count -gt 0) {
    exit 1
}
exit 0
