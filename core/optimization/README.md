# Token Optimization & Context Efficiency Architecture

Phase 5 adds deterministic context ranking, agent-spawning discipline, handoff compression, tool-output bounding, and empirical context measurement on top of Phases 2–4 (`Antigravity-Engineering-Kit` v`0.5.0`, Gemini-only, Windows 11 / PowerShell 5.1+).

## Design Principles

1. **Correctness First:** Never sacrifice dependency discovery, security checks, or test/validator completeness to save tokens.
2. **Zero Redundancy:** Reuse existing `.agents/rules/token-efficiency.md`, `configs/model-routing.md`, `core/orchestration/model-routing-policy.md`, `core/memory/context-retrieval.md`, and `.gravitas/` session state.
3. **Measured vs. Estimated:** Report exact measured bytes, file counts, tool calls, and elapsed time; label `ceiling(bytes / 4)` explicitly as **estimated tokens** whenever host token telemetry is unavailable.

## Policy Documents

| Document | Scope |
|---|---|
| [retrieval-ranking-policy.md](./retrieval-ranking-policy.md) | Deterministic relevance scoring and task-type context budgets |
| [agent-efficiency-policy.md](./agent-efficiency-policy.md) | Spawning thresholds, specialist reuse, and delta-handoff compression |
| [tool-output-policy.md](./tool-output-policy.md) | Bounded reads, filtered CLI output, and checkpoint validation |
| [measurement-framework.md](./measurement-framework.md) | Reproducible baseline vs. optimized benchmarking protocol |

## Cross-References

- Model tier routing: [configs/model-routing.md](../../configs/model-routing.md) & [core/orchestration/model-routing-policy.md](../orchestration/model-routing-policy.md)
- Tier 0–4 loading & `.engineering/`: [core/memory/context-retrieval.md](../memory/context-retrieval.md)
