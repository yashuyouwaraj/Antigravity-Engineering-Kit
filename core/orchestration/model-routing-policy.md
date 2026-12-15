# Gemini-Only Model Routing Policy

Builds on [configs/model-routing.md](../../configs/model-routing.md). **Gemini models only** — never configure Claude, Codex, or unsupported model IDs.

## Task-to-Model Routing Matrix

| Task Type | Agent / Execution | Model Tier (`invoke_subagent` / frontmatter) | Rationale |
|---|---|---|---|
| **Simple / bounded lookup** | Root session or `investigator` | `flash_lite` / `flash` | Low latency and token cost for read-only sweeps |
| **Documentation updates** | Root session or `implementer` | `inherit` / `flash` | Efficient execution for well-specified prose |
| **Routine implementation** | `implementer` | `inherit` (e.g., Gemini 4 Hydrogen) | Balanced speed and code accuracy |
| **Architecture & design** | `architect` | `pro` (e.g., Gemini 4 Neon / Carbon) | Strong reasoning for interfaces, reuse, and trade-offs |
| **Security & impact review** | `impact-auditor` | `pro` | Deep blast-radius and vulnerability analysis |
| **Complex debugging** | Root session or `architect` + `implementer` | `pro` (diagnosis) → `inherit` (fix) | Avoids using `pro` for mechanical edits |
| **Independent verification** | `verifier` | `pro` or `inherit` | Independent adversarial check against criteria |
| **Large coordinated tasks** | Native Antigravity `Orchestrator` | Planner (`Neon`/`Carbon`) + Executor (`Hydrogen`) | Available on eligible Pro/Ultra/Enterprise plans |

## Rules

1. Do not hardcode version-locked or non-Gemini model strings in `.agents/agents/*.md`. Use Antigravity's verified tier aliases (`inherit`, `flash`, `pro`).
2. Do not use `pro` for trivial tasks or mechanical file edits.
3. Do not spawn subagents when the root session can complete the task cleanly in 1–2 steps.
