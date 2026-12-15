# Phase 7 — Reuse-First Engineering (`core/reuse/`)

Phase 7 operationalizes reuse-first engineering for `Antigravity-Engineering-Kit` on Windows 11 (PowerShell 5.1, Gemini-only) without adding always-on rule bloat, duplicate repository indexes, or heavy AST/LSP dependencies.

## 1. Seven-Step Reuse Lifecycle

Before creating any new component, service, utility, schema, script, or dependency:

1. **Discover** — Inspect `.engineering/memory-index.json` (when present) or repository files, `.engineering/reusable-assets.md`, dependency manifests, and globally installed Antigravity skills (`~/.agents/skills/`).
2. **Filter & Rank** — Run read-only `scripts/reuse/Find-ReusableAssets.ps1` with `-Query`, `-Category`, and `-TopK` to surface bounded candidates and paired tests.
3. **Understand** — Read top candidates and their callers/tests via bounded `read_file` calls before deciding.
4. **Gate Check (Hard Overrides)** — Evaluate security, license, runtime/platform compatibility, and bounded-context isolation gates before numerical scoring.
5. **Score & Classify** — Apply the deterministic 0–100 scoring model (`core/reuse/reuse-decision-engine.md`) to assign `REUSE`, `EXTEND`, `ADAPT`, `BUILD`, or `REJECT`.
6. **Execute** — Reuse as-is, apply minimal backward-compatible extension, wrap in a boundary adapter, or build the smallest justified new implementation.
7. **Verify & Record** — Run targeted + regression validators; if a net-new reusable asset is created, propose updating `.engineering/reusable-assets.md` (never silently mutated by read-only discovery scripts).

## 2. Repository-Index Architecture & Boundaries

- **Single File-Discovery Foundation (Phase 4):** Phase 7 reuses `.engineering/memory-index.json` (maintained transactionally by `scripts/memory-tools/Update-EngineeringIndex.ps1`) for Git-aware incremental file discovery (`committed`, `staged`, `unstaged`, `untracked`, `renamed`, `deleted`) and SHA256 non-Git fallback.
- **No Duplicate Index:** Phase 7 does **not** create a second repository index or shadow `.gravitas/repo-index.json`. `.gravitas/repo-index.json` may be inspected read-only if populated, but Phase 7 does not assume symbol-level or AST index capabilities that do not exist in `.engineering/memory-index.json` or `.gravitas/repo-index.json`.
- **Lightweight Text & Manifest Layer:** Candidate discovery layers targeted regex/token heuristics and manifest inspection (`package.json`, `pyproject.toml`, `requirements.txt`, `pom.xml`, `build.gradle`, `go.mod`, `Cargo.toml`, `Dockerfile*`) on top of the file index. Heavyweight AST/LSP servers (`tree-sitter`) and bundled clone engines (`jscpd`) are intentionally excluded.
- **Strictly Read-Only Scanner:** `scripts/reuse/Find-ReusableAssets.ps1` is strictly read-only. It never writes to `.engineering/reusable-assets.md`, `.engineering/memory-index.json`, or any user-owned project memory.
- **Canonical Asset Registry Path & Legacy Reference:**
  - Canonical path: `.engineering/reusable-assets.md` (aligned with Phase 4 `core/memory/engineering-layout.md`).
  - Legacy reference: `.agents/rules/reuse-first.md` (preserved unchanged to maintain zero rule diffs) references `.engineering/REUSABLE_ASSETS.md`. Discovery tooling treats `.engineering/reusable-assets.md` as canonical and checks `.engineering/REUSABLE_ASSETS.md` read-only as a legacy fallback on case-sensitive paths.

## 3. Integration with Phases 2–6

- **Phase 2 (Core Rules):** Preserves `.agents/rules/reuse-first.md` unchanged; adds zero new always-on rules (`0` bytes added to always-on rule budget).
- **Phase 3 (Orchestration & Agents):** Reuses existing `architect` (reuse design/classification) and `implementer` (scoped execution) plus `gravitas-native` `investigator`, `impact-auditor`, and `verifier`. Zero new agents added.
- **Phase 4 (Project Memory):** Consumes `.engineering/memory-index.json` and `.engineering/reusable-assets.md` read-only; never creates parallel task-state files.
- **Phase 5 (Token Optimization):** Enforces `-TopK` bounded retrieval, additive integer ranking, and compact candidate delta handoffs via `agent-handoff`.
- **Phase 6 (Research Intelligence):** Escalates to `context7` / `exa` / `search_web` only after local manifests and code cannot verify an external dependency's API, license, or security advisory.

## 4. Document Map

- `core/reuse/reuse-discovery-and-ecosystems.md` — Multi-language and framework discovery heuristics.
- `core/reuse/reuse-decision-engine.md` — Deterministic 0–100 scoring model, hard override gates, and 5-way classifications.
- `core/reuse/domain-and-dependency-reuse.md` — Frontend/Design-System, Backend/Data, Dependency manifest, and Duplication/Bounded-Context rules.
- `core/reuse/validation-and-fixtures.md` — Specification of the 12 temporary-fixture validation tests and measurement discipline.
