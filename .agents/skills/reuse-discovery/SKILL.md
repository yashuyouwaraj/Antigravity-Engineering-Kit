---
name: reuse-discovery
description: Discover existing reusable components, services, utilities, schemas, paired tests, dependencies, and installed skills before creating net-new code.
---

# Reuse Discovery

Use this skill during the **Discover → Understand** phase before creating any new component, service, utility, schema, script, or dependency.

## Workflow

1. **Check Project Memory First (Read-Only):**
   - Inspect `.engineering/reusable-assets.md` (canonical path). If absent on a case-sensitive path, check legacy `.engineering/REUSABLE_ASSETS.md` read-only.
   - Never silently modify `.engineering/reusable-assets.md` during discovery.
2. **Reuse the Single File-Discovery Index:**
   - Use `.engineering/memory-index.json` (maintained by `scripts/memory-tools/Update-EngineeringIndex.ps1`) as the file-discovery foundation.
   - Do **not** create a duplicate repository index and do **not** assume symbol-level AST/LSP index capabilities that do not exist.
3. **Run Bounded Read-Only Discovery:**
   ```powershell
   powershell -NoProfile -ExecutionPolicy Bypass -File scripts\reuse\Find-ReusableAssets.ps1 `
     -TargetPath "." -Query "<symbol-or-capability>" -Category "all" -TopK 10 -AsJson
   ```
   - Supported `-Category` values: `all`, `frontend`, `backend`, `data`, `infra`, `general`, `dependency`.
   - Use `-DetectDuplicates` to surface repeated symbol/validator definitions across files.
4. **Inspect Local Dependency Manifests & Global Skills:**
   - Review `package.json`, `pyproject.toml`, `requirements.txt`, `pom.xml`, `build.gradle`, `go.mod`, `Cargo.toml`, and `Dockerfile*` before proposing any new package.
   - Check globally installed Antigravity skills (`~/.agents/skills/`) and workspace skills (`.agents/skills/`) before creating a new skill.
5. **Verify Top Candidates with Bounded Reads:**
   - Read only the top ranked candidate files and their paired tests (`*.test.*`, `*.spec.*`, `validate-*.ps1`) using bounded `read_file` ranges.
   - Pass compact candidate summaries (path, matched symbols, paired tests, manifest hits) to child agents via `agent-handoff` so they do not re-scan the repository.

## References

- `core/reuse/README.md`
- `core/reuse/reuse-discovery-and-ecosystems.md`
- `core/reuse/domain-and-dependency-reuse.md`
