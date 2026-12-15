# Phase 12 — Portable PowerShell Installer Architecture

The Antigravity Engineering Kit Portable Installer provides a dependency-free, transactional, Windows PowerShell 5.1-compatible mechanism to install, update, validate, restore, and safely uninstall selected kit profiles in target repositories.

---

## 1. Architecture

- **`scripts/installer/Kit-Common.ps1`**: Shared runtime library providing path normalization, canonical containment, reparse-point detection, SHA256 hashing, StrictMode-safe JSON access, atomic UTF-8 no-BOM writes (`System.Text.UTF8Encoding($false)`), exclusive locking (`System.IO.FileMode.CreateNew`), manifest validation, topological dependency resolution, backup/restore, and transaction journaling.
- **`scripts/installer/kit-profiles.json`**: Declarative JSON registry defining 10 installable profiles, the `full-kit` bundle, and `kit_only_files`, accounting for all 137 `MANIFEST.yaml` paths exactly once.
- **`scripts/Install-Kit.ps1`**: Preflight-first selective installer, updater, and backup restorer.
- **`scripts/Uninstall-Kit.ps1`**: Safe uninstaller that removes only unmodified kit-managed files.
- **`scripts/Test-KitInstallation.ps1`**: Strictly read-only offline installation validator that runs without access to the original kit checkout.

---

## 2. Profiles & Dependency Graph

| Profile | Depends On | Purpose |
|---|---|---|
| `core` | `[]` | Core rules, Gravitas integration, approval gates, installer runtime, offline validator |
| `agents` | `core` | `architect` & `implementer` agents, orchestration, task contracts, handoff skills |
| `memory` | `core` | `.engineering/` onboarding, incremental indexing, context retrieval, maintenance |
| `optimization` | `core`, `memory` | Token budget management, retrieval ranking, context measurement |
| `research` | `core` | 10-stage external research intelligence and MCP routing |
| `reuse` | `core` | Reuse discovery, 0–100 evaluation scoring, asset scanner |
| `frontend` | `core` | Frontend engineering, design-system tokens, responsive/WCAG 2.2 a11y, visual QA |
| `motion` | `core`, `frontend` | Motion choreography, ScrollTrigger/Lenis, Three.js/WebGL, shaders, motion QA |
| `backend` | `core` | Backend architecture, API contracts, databases, messaging, cloud/containers, security |
| `quality` | `core` | Test engineering, STRIDE/SAST/DAST, supply-chain security, CI quality gates |

- **Bundle `full-kit`**: Expands to all 10 profiles.
- **Deterministic Resolution**: Topological sort rejects unknown profile IDs and dependency cycles. If required dependencies are missing and `-ResolveDependencies` is not passed, installation fails during preflight before any disk writes.

---

## 3. Ownership & Collision Policy

Installation state is recorded in `.engineering/kit-installation.json`, kept strictly separate from `.engineering/memory-index.json`, `.engineering/index-state.json`, and user-owned `.engineering/*.md` files.

### Collision Policies (`-CollisionPolicy`)
- **`Preserve` (default)**: Never overwrites user-owned, unknown, or locally modified kit-owned files. Preserved pre-existing files are recorded with `managed_by_kit: false` so the uninstaller never deletes them.
- **`BackupAndOverwrite`**: Creates a verified backup before overwriting colliding files.
- **`Overwrite`**: Overwrites colliding files (a transaction backup is still created for rollback safety).
- **`Fail`**: Aborts during preflight if any collision is detected.

---

## 4. Transaction Lifecycle, Backups & Rollback

1. **Preflight**: Validates source manifest, profile registry, target root safety, version compatibility (`-AllowDowngrade` required for downgrades), collisions, and reparse points. `-DryRun` exits here with zero disk writes.
2. **Exclusive Lock**: Creates `.engineering/.kit-install.lock` via `FileMode.CreateNew`.
3. **Interrupted-Transaction Recovery**: If a prior `.engineering/.kit-transaction.json` is stuck in `in_progress`, the installer automatically restores its backup before proceeding.
4. **Backup Creation**: Snapshots all mutable target paths (recording `existed: true/false` and SHA256 hashes) into `.engineering/.kit-backups/<backupId>/` with `backup-manifest.json`. Default retention is `5`; active, restore, and incomplete-transaction backups are never pruned.
5. **Atomic Apply & Validation**: Copies files atomically via temp-file + hash check + replace, then runs `Test-KitInstallation.ps1` offline validation.
6. **Rollback & Manual Restore**: Any failure during apply triggers automatic `Restore-KitBackup` to restore exact previous contents and delete newly created files. Manual restore is available via `Install-Kit.ps1 -TargetPath <path> -RestoreBackup <backupId>`.

---

## 5. Safe Uninstall

`scripts/Uninstall-Kit.ps1` removes only files that:
1. Are recorded in `.engineering/kit-installation.json` with `managed_by_kit: true`.
2. Reside inside the validated target root.
3. Match the recorded SHA256 hash (unmodified locally).

Always preserved: user-owned files (`managed_by_kit: false`), unknown files, locally modified kit files (unless `-Force` is used, which previews and creates a backup first), `.engineering/` user memory, `.gravitas/`, `.gitignore`, global Antigravity config, and non-empty directories.

---

## 6. Security Boundaries

- **Path Safety**: Rejects `..` traversal, UNC paths (`\\...`), drive-relative paths (`C:foo`), alternate data streams (`file:stream`), and illegal characters.
- **Reparse-Point Protection**: Inspects every path segment for NTFS junctions/symlinks (`FileAttributes.ReparsePoint`).
- **Protected Targets**: Rejects the source kit repository, paths inside the source kit, `$env:USERPROFILE`, `~/.gemini`, and `~/.agents`.
- **Secret Hygiene**: Never reads or copies `.env*`, `*.pem`, `*.key`, `id_rsa*`, `mcp_config.json`, or `*secret*`/`*credentials*` files.
- **Zero External Execution**: Never executes scripts from the target repository, installs external packages, or makes network calls.

---

## 7. Troubleshooting

- **Lock exists (`.engineering/.kit-install.lock`)**: Confirm no other installer process is running, then inspect or remove the stale lock file.
- **Missing dependency error**: Re-run `Install-Kit.ps1` with `-ResolveDependencies` or include `core` (and `memory`/`frontend` as required).
- **Version conflict**: Target has a newer kit version; pass `-AllowDowngrade` only if intentional.
- **Modified file flagged by `Test-KitInstallation.ps1`**: Expected if you customized a kit-managed file; default `Preserve` updates and default `Uninstall-Kit.ps1` will keep your edits intact.
