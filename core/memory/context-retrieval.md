# Deterministic Tier 0–4 Context Retrieval

`Antigravity-Engineering-Kit` uses deterministic, progressive context loading instead of vector databases or embeddings.

## Loading Tiers

| Tier | Sources | When to Load | Token / Size Target |
|---|---|---|---|
| **Tier 0** | `.agents/rules/*.md` + active `.gravitas/sessions/*/contract.json` | Always-on at session start | < 20,000 tokens (Antigravity budget) |
| **Tier 1** | `.engineering/memory-index.json` + `.engineering/architecture.md` | Start of any non-trivial task | Fast orientation (< 250 lines) |
| **Tier 2** | `.engineering/conventions.md`, `decisions.md`, `reusable-assets.md` | When task touches architecture, style, or shared utilities | Selective by domain |
| **Tier 3** | `.gravitas/repo-index.json` + targeted `rg` / `Select-String` queries | When locating specific symbols, callers, or tests | Bounded search results |
| **Tier 4** | Exact target files via `read_file` with `StartLine` / `EndLine` | Before any edit or verification | <= 150 lines per read |

## Retrieval Rules

1. **Never dump whole repositories:** Always start at Tier 1 to identify candidate paths, then use Tier 3 to locate exact lines, then Tier 4 to read only what is needed.
2. **Respect Gravitas Invariant 1:** Before editing any file, read the target, its tests, and its callers at Tier 4.
3. **No Vector DB / Embeddings:** Deterministic path matching, extension filtering, `rg` / `Select-String`, and `memory-index.json` metadata are sufficient, fast, offline, and dependency-free.
4. **Refresh Before Relying on Stale State:** If files were modified outside the session, run `Update-EngineeringIndex.ps1` before Tier 1 lookup.
