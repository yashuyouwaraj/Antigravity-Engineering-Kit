# Execution Lifecycle

## Standard 10-Stage Flow

```text
USER REQUEST
    |
    v
TECH LEAD / ORCHESTRATOR  (classify complexity, risk, and delegation need)
    |
    v
INVESTIGATION             (read-only; spawn investigator only if fan-out/uncertainty is high)
    |
    v
ARCHITECTURE & REUSE      (spawn architect for multi-file/design work; Take/Borrow/Build)
    |
    v
IMPLEMENTATION PLAN       (files, ownership, risks, rollback, acceptance criteria)
    |
    v
USER APPROVAL             <-- MANDATORY STOP before any source/config/dependency mutation
    |
    v
IMPLEMENTATION            (scoped to approved plan and FILES OWNED)
    |
    v
IMPACT AUDIT              (gravitas-native impact-auditor for API/shared/multi-file changes)
    |
    v
VERIFICATION              (gravitas-native verifier + PowerShell/project validators)
    |
    v
PROJECT MEMORY UPDATE     (update docs / .engineering/ only after verification passes)
    |
    v
FINAL REPORT              (evidence-backed summary, exact checks, residual risks)
```

## Mandatory Gate Rules

1. **No Premature Delegation:** Trivial single-file tasks run directly in the root session with zero subagents.
2. **Read-Only Before Planning:** Investigation and architecture analysis may proceed without implementation approval, but cannot mutate files.
3. **Explicit User Approval Gate:** No source code, configuration, or dependency writes may occur before explicit user approval.
4. **Scope Lock:** Any discovered need to expand scope stops implementation and requires renewed user approval.
5. **Observable Verification:** Failed or unrun checks must never be reported as passing.
6. **High-Risk Review:** Security-sensitive, schema-migration, or destructive-risk changes require `gravitas-highstakes` checkpointing and independent `verifier` review.
