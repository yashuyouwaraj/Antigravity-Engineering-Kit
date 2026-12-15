# Parallel Execution & File Ownership Policy

## Native Antigravity Modes Evaluated

1. **Sequential Delegation (`Workspace="inherit"`):** Default for implementation. Lowest coordination cost, zero merge conflicts.
2. **Independent Read-Only Parallelism (`Workspace="inherit"`):** Safe for concurrent `investigator` or `architect` + read-only checks.
3. **Branch / Worktree Isolation (`Workspace="branch"` or `"share"`):** Antigravity creates an isolated clone (`branch`) or shared-repo working copy (`share`). Requires a Git repository.
4. **Agent-to-Agent Messaging (`send_message`):** Used to resume or clarify with an existing subagent without spawning duplicates.

## Mandatory Ownership Rules

1. **Single Implementer Default:** Use one `implementer` unless subtasks are clearly independent and disjoint.
2. **Read-Only Parallelism:** Read-only investigations may run in parallel when search fan-out is high. When invoking `architect` from an `implement` session, mark it read-only (`ReadOnly: true` / `mode: plan`) so `gravitas-native` does not assign mutating child scope.
3. **No Concurrent Same-File Writes:** Two agents must **never** edit the same file simultaneously.
4. **Explicit `FILES OWNED`:** Every implementer contract lists exact writable paths; all other paths are read-only.
5. **Interfaces First:** Shared schemas, APIs, and types must be finalized by `architect` and approved before parallel implementers start.
6. **Git Isolation for Parallel Writers:** Concurrent implementers on disjoint files must use `Workspace="branch"` or `"share"`.
7. **Verify Before Merge:** Merge isolated changes back only after targeted tests and `verifier` pass.
8. **Skip Parallelism When Costly:** If coordination/merge cost exceeds benefit, run sequentially.
