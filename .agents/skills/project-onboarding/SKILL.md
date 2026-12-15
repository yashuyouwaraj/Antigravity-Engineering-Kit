---
name: project-onboarding
description: >-
  Bootstrap persistent .engineering/ project memory non-destructively in a new or existing
  repository while keeping Gravitas authoritative for task/session state.
---

# Project Onboarding

Use this skill when initializing `.engineering/` memory in a repository for the first time or onboarding onto an unfamiliar codebase.

## Rules

1. **Preserve existing `.engineering/` content:** Never overwrite existing `architecture.md`, `conventions.md`, `decisions.md`, or `reusable-assets.md`. Create only missing files.
2. **Gravitas stays authoritative:** Never create `current-task.json`. Active task and session state lives exclusively in `.gravitas/sessions/`.
3. **Reuse `.gravitas/repo-index.json`:** Read `.gravitas/repo-index.json` if present; never duplicate or modify it.
4. **Exclude secrets and binaries:** Follow `core/memory/security-and-exclusions.md`.

## Procedure

1. Run the incremental indexer to build `.engineering/memory-index.json` and `.engineering/index-state.json`:
   ```powershell
   powershell -ExecutionPolicy Bypass -File .\scripts\memory-tools\Update-EngineeringIndex.ps1 -TargetPath .
   ```
2. Inspect `.engineering/memory-index.json` (and `.gravitas/repo-index.json` if present) to map top-level modules, entry points, and test suites.
3. For each missing file in `.engineering/` (`architecture.md`, `conventions.md`, `decisions.md`, `reusable-assets.md`), create a concise initial summary grounded in observed files only.
4. Verify with `scripts/validate-memory.ps1`.
