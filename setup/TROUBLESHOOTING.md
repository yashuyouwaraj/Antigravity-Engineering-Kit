# Troubleshooting Guide (Windows 11 & Antigravity Desktop)

1. **MCP Server Returns `401 Unauthorized`:**
   - **Cause:** An unexpanded `${VAR}` placeholder was left in `~/.gemini/config/mcp_config.json`. Antigravity sends `${VAR}` literally.
   - **Fix:** Replace the placeholder with your real token in user-local `~/.gemini/config/mcp_config.json`, or use an `/mcp/oauth` endpoint. Re-run `.\scripts\setup\Test-KitResources.ps1 -TargetPath <repo>`.

2. **Newly Installed Skills Not Showing in Antigravity:**
   - **Cause:** Antigravity Desktop discovers `.agents/skills/<name>/SKILL.md` at session start.
   - **Fix:** Start a new Antigravity conversation or reload the workspace window, and verify `SKILL.md` exists via `.\scripts\setup\Test-KitResources.ps1 -TargetPath <repo>`.

3. **PowerShell Execution Policy Blocks `.ps1` Scripts:**
   - **Fix:** Run with `powershell -ExecutionPolicy Bypass -File .\scripts\setup\Show-KitSetup.ps1 -TargetPath <repo>`.

4. **`Install-Kit.ps1` Rejects Target Path (Reparse Point / Traversal / Self-Target):**
   - **Cause:** Security boundaries in `Kit-Common.ps1` block `..`, UNC paths, NTFS junctions/symlinks, `~/.gemini`, `~/.agents`, and self-targeting the kit checkout.
   - **Fix:** Pass a clean, non-junction local path (e.g., `D:\Projects\MyApp`).

5. **`Test-KitResources.ps1` Reports `CONFIGURED` Instead of `CONNECTED`:**
   - **Cause:** A valid entry in `mcp_config.json` proves configuration only, not live network/auth connectivity.
   - **Fix:** Invoke an MCP tool from that server inside Antigravity Desktop to verify live connectivity.

6. **Java / Spring Boot `NEEDS_SETUP` Despite `javac` on PATH:**
   - **Cause:** `Get-ProfileRecommendations.ps1` and `Test-KitResources.ps1` require `mvn`/`mvnw.cmd` (for `pom.xml`) or `gradle`/`gradlew.bat` (for `build.gradle`), never equating `javac` with Spring Boot build readiness.
   - **Fix:** Install Maven/Gradle or add the project's wrapper (`mvnw.cmd` / `gradlew.bat`).

7. **Missing or Modified Kit Files After Manual Edits:**
   - **Fix:** Run `.\scripts\lifecycle\Invoke-KitLifecycle.ps1 -TargetPath <repo> -Action Status` or `.\scripts\dashboard\Get-KitHealthDashboard.ps1 -TargetPath <repo>` to inspect `user_modified` vs `missing_files`, then `-Action Repair` to restore missing files without overwriting user edits.

8. **Kit-Managed Files Already Tracked in Git Before `.gitignore` Was Updated:**
   - **Cause:** `.gitignore` rules do not untrack files that were already committed to the Git index.
   - **Fix:** Review the `tracked_kit_paths` reported by `Install-Kit.ps1` / `Set-KitManagedGitIgnore` and, if you approve untracking them, run `git rm --cached "<path>"` manually.
