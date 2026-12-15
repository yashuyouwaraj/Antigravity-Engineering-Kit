# Deterministic Retrieval Ranking & Task Budgets

Builds on Phase 4 Tier 0–4 context loading ([context-retrieval.md](../memory/context-retrieval.md)) without vector databases or embeddings.

## 1. Deterministic Relevance Scoring

When selecting candidate files from `.engineering/memory-index.json` (or `.gravitas/repo-index.json`), rank files deterministically using additive integer weights:

| Signal | Weight | Condition |
|---|---:|---|
| **Exact file-path match** | `+100` | Path explicitly named in task or handoff |
| **Path token match** | `+40` | Path segment matches task keywords (e.g., `auth`, `validate`) |
| **Symbol / content match** | `+35` | Targeted `rg` / `Select-String` hit in file |
| **Paired test / spec file** | `+25` | Matches `*.test.*`, `*.spec.*`, `Test-*`, or `validate-*.ps1` for a matched target |
| **Git active / recent change** | `+20` | File is modified, staged, or untracked in `git status` |
| **Core architecture doc** | `+15` | `.engineering/architecture.md` or `README.md` |

Break ties alphabetically by normalized path. Load only the top `K` files allowed by the task budget, using line-bounded `read_file` (`StartLine`/`EndLine`, <= 150 lines).

## 2. Task-Type Context Budgets

| Task Type | Target Budget Strategy | Typical Top-K Files |
|---|---|---:|
| **Small bug fix** | Target file + direct caller/test only | 2–4 files |
| **UI component change** | Component + style/tokens + component test | 3–6 files |
| **API / script change** | Handler/script + schema/validator + tests | 3–6 files |
| **Architecture / multi-module** | `architecture.md` + module interfaces + affected tests | 5–10 files |
| **Large refactor** | Incremental bounded slices per `FILES OWNED` | <= 10 files/slice |

Never skip a required dependency, caller, or test solely to stay under `K`—escalate to the next slice instead.
