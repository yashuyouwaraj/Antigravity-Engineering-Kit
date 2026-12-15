# `.engineering/` Directory Layout & Schemas

## Directory Structure

```text
.engineering/
├── architecture.md       # System boundaries, modules, entry points (user/agent curated)
├── conventions.md        # Coding style, naming, error handling, test patterns (user/agent curated)
├── decisions.md          # Architectural Decision Records (ADRs) (append-friendly)
├── reusable-assets.md    # Internal helpers, shared utilities, and Take/Borrow catalog
├── memory-index.json     # Machine-managed incremental file & metadata index
└── index-state.json      # Machine-managed indexer checkpoint, mode, and recovery log
```

Transient transactional files (removed upon commit):
- `.engineering/.index.lock`
- `.engineering/memory-index.json.tmp`
- `.engineering/index-state.json.tmp`

## Ownership Matrix

| File | Owner | Mutated By | Overwrite Policy |
|---|---|---|---|
| `architecture.md` | Repository / Agent | `project-onboarding`, `project-memory` | Create if missing; never overwrite |
| `conventions.md` | Repository / Agent | `project-onboarding`, `project-memory` | Create if missing; never overwrite |
| `decisions.md` | Repository / Agent | `project-memory` | Append new ADRs; preserve history |
| `reusable-assets.md` | Repository / Agent | `project-onboarding`, `project-memory` | Create if missing; update entries |
| `memory-index.json` | Indexer Tool | `Update-EngineeringIndex.ps1` | Transactional atomic replace |
| `index-state.json` | Indexer Tool | `Update-EngineeringIndex.ps1` | Transactional atomic replace |

## `memory-index.json` Schema (v1)

```json
{
  "schema_version": 1,
  "generated_at": "2026-12-15T12:00:00Z",
  "root": "D:\\Path\\To\\Repo",
  "mode": "git",
  "gravitas_repo_index_ref": ".gravitas/repo-index.json",
  "file_count": 42,
  "files": {
    "scripts/validate.ps1": {
      "sha256": "...",
      "size_bytes": 9800,
      "extension": ".ps1",
      "status": "tracked",
      "last_indexed": "2026-12-15T12:00:00Z"
    }
  }
}
```

## `index-state.json` Schema (v1)

```json
{
  "schema_version": 1,
  "mode": "git",
  "last_commit": "601f20eb05c3a77cd57e049e7f4f0384aaf31d6d",
  "last_run_at": "2026-12-15T12:00:00Z",
  "last_status": "completed",
  "recovered_from_crash": false,
  "stats": {
    "added": 0,
    "modified": 0,
    "renamed": 0,
    "deleted": 0,
    "skipped_excluded": 0,
    "unchanged": 42
  }
}
```
