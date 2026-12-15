---
name: parallel-execution
description: >-
  Use when deciding between sequential and parallel subagent execution, assigning exclusive
  file ownership, or isolating concurrent writes with Git branches/worktrees.
---

# Parallel Execution & File Ownership

## Default Rule

Default to **sequential execution** with **one primary implementer**. Spawn parallel agents only when coordination overhead is lower than the time/quality benefit.

## Safe Parallelism Rules

1. **Read-Only Parallelism Allowed:** Multiple read-only tasks (e.g., `investigator` on separate subsystems, `architect` + `read_file`) may run in parallel.
2. **Zero Concurrent Same-File Writes:** Multiple agents must **never** edit the same file concurrently.
3. **Exclusive File Ownership:** Every implementer handoff must declare a disjoint `FILES OWNED` list.
4. **Agree Interfaces First:** Shared APIs, schemas, or types must be designed and approved before parallel implementers start.
5. **Isolate Concurrent Writers:** When two implementers work simultaneously on disjoint files, use `invoke_subagent` with `Workspace="branch"` or `Workspace="share"` (requires a Git repository).
6. **Merge After Verification:** Merge isolated branch/worktree changes back only after each slice passes its targeted tests and `verifier` checks.
7. **Abandon Unnecessary Parallelism:** If tasks share tight coupling or frequent cross-file edits, keep them sequential.

See `core/orchestration/ownership-policy.md` for full policy details.
