# Antigravity Engineering Kit

A portable, Gemini-only engineering intelligence kit for **Google Antigravity Desktop** on **Windows 11**.

## Purpose

`Antigravity-Engineering-Kit` provides a structured, non-destructive engineering layer—policies, approval gates, reuse-first discipline, progressive skills, project memory templates, and Windows PowerShell validation—that can be selectively installed into repositories without overwriting existing user or project configuration.

## Compatibility & Constraints

- **Operating System:** Windows 11 (Windows PowerShell 5.1+)
- **Platform:** Google Antigravity Desktop (`2.38.0+`)
- **Models:** **Gemini models only** (no Claude, Codex, or third-party coding-model dependencies)
- **Gravitas Integration:** Designed to layer cleanly on top of the `gravitas-native` plugin (`investigator`, `impact-auditor`, `verifier`, and runtime hooks) without duplicating or shadowing it.
- **Native Formats:** Uses `.agents/rules/*.md` and `.agents/skills/<name>/SKILL.md`. Legacy `.agents/workflows/*.md` files are intentionally omitted because Antigravity deprecated Markdown workflows in favor of Agent Skills and `run_workflow`.

## Installation Philosophy

- **Non-destructive:** Never overwrite `~/.gemini/config/config.json`, `~/.gemini/config/mcp_config.json`, `.gravitas/`, or existing project documentation.
- **Separation of concerns:** Machine-level MCP registrations and credentials stay outside repositories; project-level rules, skills, and `.engineering/` memory stay scoped to the target repo.
- **Progressive disclosure:** Keep always-on rules concise (< 24 KB per file, well within Antigravity's 20,000-token `defaultRulesBudget`) and load domain skills on demand.

## Foundation Structure (Phases 2–12)

- `.agents/agents/` — Kit-unique Antigravity custom agents (`architect`, `implementer`)
- `.agents/rules/` — Concise, always-on Antigravity engineering rules
- `.agents/skills/` — On-demand skills across Phases 3–11 (orchestration, project memory, token optimization, research intelligence & MCP routing, reuse discovery & evaluation, frontend & UI/UX, motion & 3D/shaders, backend & infrastructure, and testing/security/quality assurance)
- `core/` — Approval gate specifications, `gravitas-native` integration, `installer/`, `orchestration/`, `memory/`, `optimization/`, `research/`, `reuse/`, `frontend/`, `motion/`, `backend/`, and `quality/` policies
- `references/` — Provenance and license register (`upstream-sources.yaml`)
- `configs/` — Safe MCP configuration examples and Gemini-only model routing
- `scripts/` — Windows PowerShell 5.1 installer (`Install-Kit.ps1`, `Uninstall-Kit.ps1`, `Test-KitInstallation.ps1`, `installer/`) and read-only validation, measurement & discovery tooling (`validate.ps1`, `validate-*.ps1`)
- `docs/` — Phase status and handoff records

## Portable Installer Usage (Phase 12)

- **Supported Environment:** Windows 11, Windows PowerShell 5.1 (`5.1+`), zero external package dependencies, no automatic network access.
- **Selective Profiles:** `core`, `agents`, `memory`, `optimization`, `research`, `reuse`, `frontend`, `motion`, `backend`, `quality`, and the `full-kit` bundle (`scripts/installer/kit-profiles.json`).
- **Dry-Run Preflight:**
  ```powershell
  powershell -ExecutionPolicy Bypass -File scripts/Install-Kit.ps1 -TargetPath "C:\path\to\repo" -Profiles frontend -ResolveDependencies -DryRun
  ```
- **Selective Install (with Dependency Resolution):**
  ```powershell
  powershell -ExecutionPolicy Bypass -File scripts/Install-Kit.ps1 -TargetPath "C:\path\to\repo" -Profiles frontend,backend -ResolveDependencies
  ```
- **Full-Kit Install:**
  ```powershell
  powershell -ExecutionPolicy Bypass -File scripts/Install-Kit.ps1 -TargetPath "C:\path\to\repo" -Profiles full-kit
  ```
- **Transactional Update (Preserving User & Modified Files by Default):**
  ```powershell
  powershell -ExecutionPolicy Bypass -File scripts/Install-Kit.ps1 -TargetPath "C:\path\to\repo" -Update
  ```
- **Restore from Backup:**
  ```powershell
  powershell -ExecutionPolicy Bypass -File scripts/Install-Kit.ps1 -TargetPath "C:\path\to\repo" -RestoreBackup "<backup-id>"
  ```
- **Offline Installation Validation (no original kit checkout required):**
  ```powershell
  powershell -ExecutionPolicy Bypass -File scripts/Test-KitInstallation.ps1 -TargetPath "C:\path\to\repo" -Json
  ```
- **Safe Uninstall (removes only unmodified kit-managed files):**
  ```powershell
  powershell -ExecutionPolicy Bypass -File scripts/Uninstall-Kit.ps1 -TargetPath "C:\path\to\repo"
  ```
- **Security Boundaries:** Rejects path traversal (`..`), UNC paths, drive-relative paths, alternate data streams, NTFS junctions/reparse points, self-targeting, `$env:USERPROFILE`, `~/.gemini`, and `~/.agents`; never reads/copies `.env*`, `*.pem`, `*.key`, `id_rsa*`, or `mcp_config.json`; never executes scripts from target repositories. See [core/installer/README.md](core/installer/README.md).

## Delivery Roadmap

| Phase | Name | Status |
|---:|---|---|
| 1 | Environment & Compatibility Audit | Completed |
| 2 | Core Foundation | Completed |
| 3 | Agent Architecture & Orchestration | Completed |
| 4 | Context Engineering & Project Memory | Completed |
| 5 | Token Optimization | Completed |
| 6 | Research Intelligence & MCP | Completed |
| 7 | Reuse-First Engineering | Completed |
| 8 | Frontend & UI/UX Intelligence | Completed |
| 9 | Motion & Immersive Engineering | Completed |
| 10 | Backend & Infrastructure Intelligence | Completed |
| 11 | Testing, Security & Quality Assurance | Completed |
| 12 | Portable PowerShell Installer & Release | Completed |

## Release v1.0.0 & Maintenance Policy

- **Release Version:** `1.0.0` (138 manifest-owned paths across Phases 1–12; see [docs/FINAL-RELEASE-REPORT.md](docs/FINAL-RELEASE-REPORT.md))
- **External Adoption Verification:** Verified end-to-end in an isolated disposable Git repository under `$env:TEMP` across core install, selective profile install (`agents`, `research`), offline validation (including standalone fallback without `Kit-Common.ps1`), transactional update with user-edit preservation, safe uninstall, and failure-safety checks. Scope of adoption testing is a single disposable Windows 11 / PowerShell 5.1 repository fixture rather than broad multi-environment production telemetry.
- **Known Limitations:** `Test-KitInstallation.ps1` validates against local `.engineering/kit-installation.json` and `scripts/installer/kit-profiles.json` rather than an external signed catalog; `Uninstall-Kit.ps1 -Force` requires preview/backup and preserves `.gitignore`, `.gravitas/`, and `.engineering/` user memory.
- **Maintenance & Compatibility Policy:** Semantic versioning (`MAJOR.MINOR.PATCH`); `1.0.x` preserves `.engineering/kit-installation.json` schema `1.0`, Windows PowerShell 5.1 compatibility, Gemini-only model constraints, and non-destructive `Preserve` collision defaults.
