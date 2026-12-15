# Authority & Boundaries

## 1. Gravitas Is Authoritative for Task & Session State

`gravitas-native` owns all active task and session state under `.gravitas/sessions/`:
- `contract.json` (mode, objective, acceptance criteria, `allowed_write_scope`, budget)
- Session lifecycle hooks (`SessionStart`, `PreToolUse`, `PostToolUse`, `Stop`)
- Evidence and completion receipts

**Hard Rule:** `Antigravity-Engineering-Kit` **never** creates `current-task.json` or any parallel task-tracking state file in `.engineering/`.

## 2. Reuse `.gravitas/repo-index.json`

`gravitas-native` maintains `.gravitas/repo-index.json` (`version`, `root`, `files`, `limitations`).
- Phase 4 tools may **read** `.gravitas/repo-index.json` to reference or cross-check repository root and known file entries.
- Phase 4 tools **never** modify `.gravitas/` and **never** duplicate `.gravitas/repo-index.json` inside `.engineering/`.
- `.engineering/memory-index.json` stores incremental memory metadata (change tracking, SHA256 hashes, sizes, extensions, and exclusion/index state) that complements `.gravitas/repo-index.json`.

## 3. Preserve Existing `.engineering/` User Content

Human-maintained and agent-curated knowledge files in `.engineering/` (`architecture.md`, `conventions.md`, `decisions.md`, `reusable-assets.md`) belong to the repository:
- Onboarding creates missing template files only; it **never** overwrites existing files.
- `Update-EngineeringIndex.ps1` only updates machine-managed index files (`memory-index.json`, `index-state.json`) and never touches user Markdown files.

## 4. Protected Assets

The following paths are strictly read-only for all kit scripts and skills:
- `project-context/` (10 original reference files)
- `.gravitas/` (managed exclusively by `gravitas-native`)
- Global Antigravity configuration (`~/.gemini/config/`), global skills, and installed plugins
