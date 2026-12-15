---
name: incremental-indexing
description: >-
  Run and interpret transactional incremental indexing via Update-EngineeringIndex.ps1
  for Git (committed, staged, unstaged, untracked, renamed, deleted) and non-Git (SHA256) repos.
---

# Incremental Indexing

Use this skill to keep `.engineering/memory-index.json` and `.engineering/index-state.json` synchronized with the workspace on Windows 11 (PowerShell 5.1+).

## Running the Indexer

```powershell
powershell -ExecutionPolicy Bypass -File .\scripts\memory-tools\Update-EngineeringIndex.ps1 -TargetPath .
```

Optional flags:
- `-ForceFull`: Force a full re-scan (useful after `git rebase`, branch switch, or history rewrite).
- `-DryRun`: Preview detected additions, modifications, renames, deletions, and exclusions without writing.
- `-MaxFileSizeKB 512`: Adjust size cap for content inspection.

## Supported Modes

- **Git Mode:** Detects committed (`last_commit..HEAD`), staged (`--cached`), unstaged, untracked (`--exclude-standard`), renamed (`-M`), and deleted (`D`) files.
- **Non-Git Fallback:** Computes `SHA256` hashes via `Get-FileHash` and diffs against `memory-index.json`.
- **Transactional & Crash-Safe:** Uses `.engineering/.index.lock` and `.tmp` staging. Interrupted runs are automatically recovered on the next invocation.
- **Reuses `.gravitas/repo-index.json`:** Records a read-only reference when present without modifying `.gravitas/`.
