# Incremental Indexing & Crash Recovery

`scripts/memory-tools/Update-EngineeringIndex.ps1` maintains `.engineering/memory-index.json` and `.engineering/index-state.json` incrementally on Windows 11 (PowerShell 5.1+).

## 1. Git Repository Mode

When `git` is available and the target directory is inside a Git work tree:

1. **Initial Run (no `last_commit` in `index-state.json` or `-ForceFull`):**
   - Enumerates tracked files (`git ls-files`) and untracked non-ignored files (`git ls-files --others --exclude-standard`).
2. **Incremental Run (`last_commit` present and valid):**
   - **Committed changes:** `git diff --name-status -M <last_commit> HEAD`
   - **Staged changes:** `git diff --cached --name-status -M`
   - **Unstaged changes:** `git diff --name-status -M`
   - **Untracked files:** `git ls-files --others --exclude-standard`
3. **Change Semantics:**
   - `A`, `M`, `C`, `T`: Re-validate exclusions, compute SHA256 + size, update entry.
   - `R<score>`: Remove old path key from `files`, index new path key.
   - `D`: Remove path key from `files`.
   - Working-tree deletions of previously indexed untracked/tracked files are also pruned if no longer present on disk.

## 2. Non-Git Fallback Mode (SHA256)

When the target directory is not a Git repository (or `git` is unavailable):
- Recursively scans the workspace while applying directory, secret, and binary exclusions.
- Computes `SHA256` (`Get-FileHash -Algorithm SHA256`) for candidate files.
- Compares against existing `memory-index.json` entries:
  - New path → `added`
  - Changed `sha256` or `size_bytes` → `modified`
  - Missing path → `deleted`
  - Identical `sha256` and `size_bytes` → `unchanged`

## 3. Transactional Writes & Crash Recovery

1. **Lock Acquisition:** Creates `.engineering/.index.lock` containing `pid` and `started_at`.
2. **Stale Lock / Interrupted-Run Detection:**
   - If `.index.lock` already exists, checks whether `pid` is still active.
   - If the process is no longer running (or lock age exceeds 15 minutes), or if orphaned `*.tmp` files exist, cleans up the orphaned `.tmp` files and stale `.index.lock`, sets `recovered_from_crash = true`, and re-evaluates from the last committed `memory-index.json` / `index-state.json` checkpoint.
3. **Atomic Commit:**
   - Writes `memory-index.json.tmp` and `index-state.json.tmp` (UTF-8 without BOM).
   - Verifies both `.tmp` files parse cleanly via `ConvertFrom-Json`.
   - Moves `.tmp` files over the target files and removes `.index.lock`.

## 4. Idempotency

File keys in `memory-index.json` are sorted deterministically. Running `Update-EngineeringIndex.ps1` twice in a row with no workspace changes results in `added=0, modified=0, renamed=0, deleted=0` and identical indexed file entries.
