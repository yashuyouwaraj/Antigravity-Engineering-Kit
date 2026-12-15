# Memory Maintenance Policy

## 1. When to Run Maintenance

- After major refactors, branch switches, or rebases (`Update-EngineeringIndex.ps1 -ForceFull` if `last_commit` is no longer an ancestor of `HEAD`).
- After an interrupted indexing run (automatic crash recovery via `.index.lock` + `.tmp` cleanup).
- Before releasing or handing off a milestone (`scripts/validate-memory.ps1`).

## 2. Pruning & Stale Entry Removal

- Deleted or newly excluded files (e.g., a file added to `.gitignore` or matching secret/binary rules) are automatically removed from `memory-index.json` on the next `Update-EngineeringIndex.ps1` run.
- `decisions.md` is append-only; supersede old decisions with a new dated entry marked `Superseded by ADR-NNN` rather than deleting history.

## 3. Integrity & Non-Duplication Checks

`scripts/validate-memory.ps1` verifies:
1. All 7 `core/memory/` documents exist.
2. All 5 Phase 4 skills exist with valid `name`/`description` frontmatter and Gemini-only compliance.
3. `scripts/memory-tools/Update-EngineeringIndex.ps1` has zero PowerShell 5.1 syntax errors.
4. No `current-task.json` creation or `.gravitas/repo-index.json` duplication exists.
5. `project-context/` and `.gravitas/` remain untouched by kit tooling.
