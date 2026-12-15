---
name: orchestration
description: >-
  Use when coordinating multi-step or multi-file engineering tasks as the Tech Lead / Orchestrator,
  enforcing the investigation-to-verification lifecycle, approval gates, and right-sized delegation.
---

# Tech Lead Orchestration

This skill governs how the primary Antigravity session acts as **Tech Lead / Orchestrator** for `Antigravity-Engineering-Kit`.

## When to Use vs. Direct Execution

- **Trivial / Single-File Tasks:** Execute directly in the root session without spawning subagents.
- **Multi-File, Architectural, or Medium/High-Risk Tasks:** Follow the full orchestration lifecycle below and initialize a formal Gravitas task contract before delegating.

## Strict Orchestration Lifecycle

1. **Classify Complexity & Risk:** Assess scope, blast radius, and reversibility (`core/orchestration/execution-lifecycle.md`).
2. **Investigate (Read-Only):** Inspect target files, tests, and config. Spawn Gravitas `investigator` only when uncertainty or search fan-out is high.
3. **Architecture & Reuse Analysis:** For non-trivial design changes, spawn `architect` to evaluate Take / Borrow / Build options, interfaces, and risks.
4. **Implementation Plan:** Produce a file-by-file plan with scope, ownership, risks, rollback, and verification criteria.
5. **User Approval Gate (STOP):** Present the plan and wait for explicit user approval before any source, config, or dependency mutation.
6. **Implementation:** Delegate scoped work to `implementer` (or execute directly for small changes) strictly within `FILES OWNED`.
7. **Impact Audit:** For public APIs, shared abstractions, or multi-file changes, invoke Gravitas `impact-auditor`.
8. **Verification:** Invoke Gravitas `verifier` and run deterministic validators (`scripts/validate.ps1`, `scripts/validate-agents.ps1`, and project tests).
9. **Project Memory Update:** Update status/memory docs (`docs/`, `.engineering/` when present) only after verification passes.
10. **Final Report:** Report verified outcomes, exact command evidence, and any remaining limitations.

## Conflict & Failure Resolution

- Resolve conflicting agent recommendations using repository evidence or escalate to the user.
- Maintain a concise task state checkpoint so interrupted work resumes without repeating investigation (`core/orchestration/failure-recovery.md`).
