---
name: context-optimization
description: >-
  Apply deterministic relevance ranking, task-type context budgets, bounded reads,
  and tool-output filtering to minimize context bloat without sacrificing accuracy.
---

# Context Optimization

Use this skill on multi-file tasks, unfamiliar repositories, or long engineering sessions.

## Procedure

1. **Rank Before Reading:** Run `scripts/optimization/measure-context.ps1 -TargetPath . -Query "<keywords>" -TopK <K>` (or consult `.engineering/memory-index.json`) to rank candidate files deterministically (`core/optimization/retrieval-ranking-policy.md`).
2. **Enforce Task Budgets:**
   - Small bug fix: 2–4 files
   - UI / API / script change: 3–6 files
   - Architecture / refactor slice: 5–10 files
3. **Locate Then Bound:** Use `rg -n` / `Select-String` to find exact lines, then `read_file` with `StartLine`/`EndLine` (<= 150 lines). Never re-read unchanged files.
4. **Filter Output:** Never dump full JSON indexes or unfiltered recursive listings. Reserve full `scripts/validate.ps1` runs for checkpoints (`core/optimization/tool-output-policy.md`).
5. **Preserve Correctness:** Never skip required callers, tests, or error output to save tokens.
