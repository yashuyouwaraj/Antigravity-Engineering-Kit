---
name: memory-maintenance
description: >-
  Audit, prune stale entries, recover interrupted indexing runs, and validate
  .engineering/ and core/memory/ integrity using validate-memory.ps1.
---

# Memory Maintenance

Use this skill to keep project memory accurate, clean, and compliant with Phase 4 boundaries.

## Routine & Recovery Procedures

1. **Interrupted Run Recovery:**
   If a previous `Update-EngineeringIndex.ps1` run crashed leaving `.engineering/.index.lock` or `*.tmp` files, simply re-run `Update-EngineeringIndex.ps1`; it detects dead PIDs/stale locks, cleans `.tmp` artifacts, logs `recovered_from_crash: true`, and rebuilds from the last valid checkpoint.
2. **Branch Switch / History Rewrite:**
   Run `Update-EngineeringIndex.ps1 -ForceFull` when `last_commit` in `.engineering/index-state.json` is no longer in `HEAD` history.
3. **Prune Deleted or Excluded Files:**
   Deleted files and newly excluded secret/binary files are automatically removed from `memory-index.json` on the next indexer run.
4. **Validate Integrity:**
   ```powershell
   powershell -ExecutionPolicy Bypass -File .\scripts\validate-memory.ps1
   ```
   Confirm `0 failure(s)` and verify `project-context/` and `.gravitas/` remain untouched.
