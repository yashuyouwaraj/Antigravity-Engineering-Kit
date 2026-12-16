# Updates, Lifecycle, Rollback & Maintenance (`v1.5.1`)

## Unified Lifecycle Manager (`Invoke-KitLifecycle.ps1`)
```powershell
# Check 3-way SHA256 status (installed vs disk vs kit source)
powershell -ExecutionPolicy Bypass -File .\scripts\lifecycle\Invoke-KitLifecycle.ps1 -TargetPath "D:\Projects\MyApp" -Action Status

# Verify offline installation integrity
powershell -ExecutionPolicy Bypass -File .\scripts\lifecycle\Invoke-KitLifecycle.ps1 -TargetPath "D:\Projects\MyApp" -Action Verify

# Repair missing kit files (never overwrites user-modified files)
powershell -ExecutionPolicy Bypass -File .\scripts\lifecycle\Invoke-KitLifecycle.ps1 -TargetPath "D:\Projects\MyApp" -Action Repair

# Update installed profiles safely
powershell -ExecutionPolicy Bypass -File .\scripts\lifecycle\Invoke-KitLifecycle.ps1 -TargetPath "D:\Projects\MyApp" -Action Update

# Audit orphaned files or MCP readiness
powershell -ExecutionPolicy Bypass -File .\scripts\lifecycle\Invoke-KitLifecycle.ps1 -TargetPath "D:\Projects\MyApp" -Action Orphans
powershell -ExecutionPolicy Bypass -File .\scripts\lifecycle\Invoke-KitLifecycle.ps1 -TargetPath "D:\Projects\MyApp" -Action AuditMcp
```

## Updating an Installed Repository (Direct Installer)
```powershell
powershell -ExecutionPolicy Bypass -File .\scripts\Install-Kit.ps1 -TargetPath "D:\Projects\MyApp" -Profiles frontend,creative-web -ResolveDependencies -Update
```
- Default `CollisionPolicy` is `Preserve` (never overwrites user-modified files).
- Every update creates a pre-change backup with SHA256 verification and a transaction journal (`.engineering/.kit-transaction.json`).

## Rolling Back a Change
```powershell
powershell -ExecutionPolicy Bypass -File .\scripts\Install-Kit.ps1 -TargetPath "D:\Projects\MyApp" -RestoreBackup "<backup-id>"
```

## Safe Uninstallation
```powershell
# Interactive 10-step WPF visual uninstaller (or double-click Uninstall-Antigravity-Engineering-Kit.cmd in the project root)
powershell -NoProfile -STA -ExecutionPolicy Bypass -File .\scripts\Start-KitUninstallerGui.ps1 -InitialTargetPath "D:\Projects\MyApp"

# CLI uninstaller (with optional -DryRun, -RetainBackup, -KeepGeminiMd, -SkipGitIgnoreCleanup, -Force)
powershell -ExecutionPolicy Bypass -File .\scripts\Uninstall-Kit.ps1 -TargetPath "D:\Projects\MyApp"
```
- Removes **only** unmodified kit-managed files.
- Preserves locally modified files, user-owned skills/code, `.env*` secrets, `.gravitas/`, `.engineering/` user memory, user-global `~/.gemini/config/mcp_config.json`, and all non-Kit `.gitignore` rules (removing only the `# BEGIN ANTIGRAVITY ENGINEERING KIT - MANAGED` … `# END ANTIGRAVITY ENGINEERING KIT - MANAGED` block).

## Upstream Integrity Verification
Run `.\scripts\validate-installer.ps1` (Fixture 36) to verify all `807` pinned upstream file hashes in `upstream/manifests/upstream-registry.json`.

## Maintenance-Only Policy (Post-v1.5.1 Freeze)
`v1.5.1` is the final planned feature-development release. Future updates are restricted to bug fixes, security fixes, upstream skill maintenance, compatibility updates, regression fixes, and documentation corrections.
