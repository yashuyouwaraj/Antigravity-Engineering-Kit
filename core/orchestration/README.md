# Orchestration Architecture

`Antigravity-Engineering-Kit` implements a coordinated, Gemini-only multi-agent engineering team layered cleanly on top of `gravitas-native`.

## Team Composition

| Role | Provider | Mode / Permissions | Primary Responsibility |
|---|---|---|---|
| **Tech Lead / Orchestrator** | Root Antigravity session | Full (approval-gated) | Classify tasks, plan, enforce approval gates, assign ownership, resolve conflicts, deliver final report |
| **Architect** | `.agents/agents/architect.md` | Read-only (`plan`, `sandbox`) | Architecture analysis, Take/Borrow/Build reuse evaluation, interface specs, risk & migration review |
| **Implementer** | `.agents/agents/implementer.md` | Scoped write (`auto` within `FILES OWNED`) | Execute approved plans, reuse utilities, run focused tests, report changed files & evidence |
| **Investigator** | `gravitas-native` (reused) | Read-only | Deep codebase reconnaissance & dependency mapping when uncertainty/fan-out is high |
| **Impact Auditor** | `gravitas-native` (reused) | Read-only | Blast-radius, public API, regression, and policy compliance audit |
| **Verifier** | `gravitas-native` (reused) | Read-only + test execution | Adversarial acceptance-criteria verification emitting `VERDICT: PASS` or `VERDICT: FAIL` |

## Non-Duplication Guarantee

- `investigator`, `impact-auditor`, and `verifier` are **never** redefined in `.agents/agents/`.
- `gravitas-native` `hooks.json` and `gravitas-invariants.md` are **never** duplicated or bypassed.

## Supporting Documents

- [execution-lifecycle.md](./execution-lifecycle.md) — End-to-end 10-stage lifecycle and gate rules
- [task-contract-schema.md](./task-contract-schema.md) — Gravitas formal contract & 12-field handoff schema
- [ownership-policy.md](./ownership-policy.md) — Parallelism, file ownership, and Git isolation rules
- [model-routing-policy.md](./model-routing-policy.md) — Gemini-only tier routing
- [failure-recovery.md](./failure-recovery.md) — Failure modes, recovery actions, and checkpoint state
