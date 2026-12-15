# Antigravity Engineering Kit — Setup & Onboarding Hub (`v1.5.2`)

Welcome to **Antigravity Engineering Kit** (`v1.5.2`, Phase 20 — Visual Installer & Guided Project Activation). This setup system guides you from a fresh repository to a verified, Gemini-only Antigravity Desktop engineering environment on Windows 11.

## Visual GUI & CLI Onboarding Flow

0. **Native Windows 11 WPF Installer (Optional GUI):**
   ```powershell
   powershell -ExecutionPolicy Bypass -STA -File .\scripts\Start-KitInstallerGui.ps1
   ```
   Supports **Guided** and **Advanced** modes, Complete (`139` skills) vs Recommended vs Custom selection, Win32 Credential Manager + `.env`/`.env.local` setup, multi-agent activation, and Project AI Readiness verification.
1. **Inspect & Scan Project (Read-Only):** Run `.\scripts\intelligence\Get-ProjectProfile.ps1 -TargetPath "<repo>"` and `.\scripts\setup\Show-KitSetup.ps1 -TargetPath "<repo>"` to detect languages, frameworks, databases, runtimes, global skills (`~/.agents/skills/`), and MCP config.
2. **Adaptive Profile Recommendations:** Run `.\scripts\intelligence\Get-ProfileRecommendations.ps1 -TargetPath "<repo>"` (or pick manually from [PROFILES.md](PROFILES.md)).
3. **One-Command Guided Onboarding (Recommended):**
   ```powershell
   # Preview (zero mutations)
   powershell -ExecutionPolicy Bypass -File .\scripts\onboarding\Start-KitOnboarding.ps1 -TargetPath "D:\Projects\MyApp" -DryRun
   # Guided install (prompts for approval, or pass -ApproveRecommendations)
   powershell -ExecutionPolicy Bypass -File .\scripts\onboarding\Start-KitOnboarding.ps1 -TargetPath "D:\Projects\MyApp"
   ```
4. **Configure Optional MCP Integrations:** Follow [MCP-SETUP.md](MCP-SETUP.md) for opt-in servers (`firecrawl`, `github`, `magic-21st`, `stitch`, `context7`, `exa`).
5. **Route Tasks & Check Health:** Run `.\scripts\intelligence\Get-TaskResourceRoute.ps1 -Task "<task>" -TargetPath "D:\Projects\MyApp"` and `.\scripts\dashboard\Get-KitHealthDashboard.ps1 -TargetPath "D:\Projects\MyApp"`.
6. **Manage Lifecycle:** Run `.\scripts\lifecycle\Invoke-KitLifecycle.ps1 -TargetPath "D:\Projects\MyApp" -Action Status|Verify|Repair|Update|Orphans|AuditMcp|Remove`.

## Evidence-Based Status Model

`Test-KitResources.ps1` never guesses readiness:

| Status | Meaning |
|---|---|
| `INCLUDED` | Present in the kit source checkout (`upstream/` or `configs/`) |
| `INSTALLED` | Copied/installed into the target repository (`kit-installation.json` / `.agents/skills/`) |
| `DISCOVERED` | Present in `.agents/skills/<name>/SKILL.md` with valid YAML frontmatter (restart Antigravity session if newly added) |
| `CONFIGURED` | Present in `~/.gemini/config/mcp_config.json` with valid transport and **no** unexpanded `${VAR}` placeholders |
| `CONNECTED` | Live runtime/MCP connection verified inside Antigravity Desktop |
| `VERIFIED` | Integrity/build/test check passed after installation |
| `OPTIONAL` | Not required for core kit operation; opt-in |
| `NEEDS_SETUP` | Requires user action (e.g., missing CLI, unexpanded `${VAR}`, or missing `mcp_config.json` entry) |
| `BLOCKED` | Rejected by policy/license (e.g., `menervatripolska/awwwards-scroll-skills` has `NONE` license) |
| `DEFERRED` | Intentionally postponed/optional |

## Guides & Checklists

- [GETTING-STARTED.md](GETTING-STARTED.md) — Quickstart + 6 real-world stack walkthroughs
- [RESOURCE-CATALOG.md](RESOURCE-CATALOG.md) — Every skill pack, library, CLI, MCP, and global resource
- [PROFILES.md](PROFILES.md) — All 15 profiles, dependencies, and Phase 1–15 roadmap
- [MCP-SETUP.md](MCP-SETUP.md) — Safe Antigravity MCP configuration
- [CLI-SETUP.md](CLI-SETUP.md) — Package managers and CLIs
- [COMPONENT-LIBRARIES.md](COMPONENT-LIBRARIES.md) — Magic UI, React Bits, Aceternity UI, 21st.dev
- [AUTH-AND-ENV-GUIDE.md](AUTH-AND-ENV-GUIDE.md) — Secret hygiene & OAuth
- [TROUBLESHOOTING.md](TROUBLESHOOTING.md) — Windows 11, PowerShell 5.1, MCP & skill fixes
- [UPDATES-AND-MAINTENANCE.md](UPDATES-AND-MAINTENANCE.md) — Updates, backups, and safe uninstall
- [checklists/fresh-repo-onboarding.md](checklists/fresh-repo-onboarding.md) — Step-by-step checklist
