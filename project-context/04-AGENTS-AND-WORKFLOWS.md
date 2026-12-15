# Agent Roles, Permissions & Workflows

## Agent hierarchy

```text
                 USER
                  |
                  v
        TECH LEAD / ORCHESTRATOR
          /       |       \
         v        v        v
 INVESTIGATOR  ARCHITECT  (specialists)
      |           |
      +-----------+
                  |
             USER APPROVAL
                  |
                  v
              IMPLEMENTER
                  |
          +-------+-------+
          v               v
    IMPACT AUDITOR     VERIFIER
          \               /
           \             /
            v           v
          TECH LEAD DELIVERY REPORT
```

This is a proposed logical hierarchy. Map roles to currently supported Antigravity features; do not assume every role name is a built-in agent.

## 1. Tech Lead / Orchestrator

**Mission:** Own task scope, coordinate work, protect the engineering process, and deliver the final report.

Responsibilities:
- Understand user intent and define task boundaries.
- Load relevant project memory and identify missing information.
- Assign read-only investigation.
- Review findings and request architecture/implementation plan.
- Present plan for user approval.
- Authorize only the approved implementation scope.
- Coordinate audit and verification.
- Resolve conflicting findings and report residual risks.
- Update project memory after verified work.

Must not:
- Bypass approval.
- Claim success without evidence.
- Spawn agents without a clear need.
- Allow multiple agents to write the same files without explicit isolation.

## 2. Investigator

**Mission:** Discover facts without modifying source files.

Responsibilities:
- Inspect repository structure, package manifests, build/test commands.
- Find existing components, services, APIs, schemas, utilities, tests, and patterns.
- Identify relevant files and dependencies.
- Check current behavior and reproduce reported issues where possible.
- Gather official documentation when needed.
- Return evidence, file paths, risks, and unknowns.

Default permission: read-only.

## 3. Architect

**Mission:** Turn requirements and evidence into the smallest sound implementation plan.

Responsibilities:
- Define requirements and acceptance criteria.
- Compare reuse options.
- Preserve existing architecture where practical.
- Identify files and interfaces likely to change.
- Describe dependencies, migration implications, risks, and rollback.
- Define tests and verification evidence.
- Identify which skills are needed.

Default permission: read-only/planning. No source changes before approval.

## 4. Implementer

**Mission:** Make only approved, scoped changes.

Responsibilities:
- Follow approved plan.
- Reuse existing patterns.
- Make small, targeted edits.
- Avoid unrelated cleanup or rewrites.
- Run local checks as appropriate.
- Report changed files, decisions, tests, and deviations.

Permission: write only within approved scope. If scope must change, stop and request approval.

## 5. Impact Auditor

**Mission:** Independently inspect implementation and its possible side effects.

Responsibilities:
- Review diff and changed files.
- Check architecture consistency and unintended behavior changes.
- Inspect security, data integrity, compatibility, and maintainability risks.
- Check whether existing reusable assets were ignored.
- Identify missing tests and unapproved scope expansion.

Default permission: read-only.

## 6. Verifier

**Mission:** Establish whether acceptance criteria are met.

Responsibilities:
- Run appropriate unit, integration, E2E, lint, type, build, security, and performance checks.
- Confirm the relevant behavior, not just that a command exited successfully.
- Record exact commands and results.
- Separate passed, failed, skipped, and not-run checks.
- Report limitations and environmental blockers.

Default permission: read-only except for explicitly approved test artifacts or test setup changes.

## Handoff contract

Every agent handoff should include only:
- Task ID and objective.
- Relevant project context and evidence.
- Scope and explicit exclusions.
- Files or modules in scope.
- Constraints and approval status.
- Dependencies and open questions.
- Expected deliverables.
- Status and next owner.

Do not pass the entire conversation or full repository dump by default.

## File ownership and parallelism

- One primary implementer by default.
- Parallelize independent read-only research when useful.
- Parallel implementation only when files/modules are disjoint and ownership is explicit.
- Never allow concurrent uncoordinated writes to the same file.
- Use separate branches/worktrees for genuinely independent changes when supported.
- Reconcile changes before integration.
- Prefer fewer agents and fewer handoffs when the task is small.

## Standard workflows

### A. Investigate project
1. Read project index/current state.
2. Inspect repository structure and manifests.
3. Identify architecture and relevant modules.
4. Search for reusable assets.
5. Inspect relevant tests and documentation.
6. Produce a concise evidence-based project/task summary.

### B. Plan feature
1. Translate request into requirements.
2. Identify acceptance criteria.
3. Summarize current implementation.
4. Compare reuse/extend/build options.
5. List files, interfaces, risks, dependencies.
6. Define test strategy and rollback.
7. Present plan for user approval.

### C. Implement feature
1. Confirm approval and scope.
2. Load only relevant skills/context.
3. Make targeted changes.
4. Run focused checks.
5. Report deviations and blockers.
6. Stop if scope expansion needs new approval.

### D. Audit changes
1. Inspect diff independently.
2. Check architecture, correctness, security, data integrity.
3. Check scope and reuse decisions.
4. Identify missing tests and risks.
5. Return findings prioritized by severity.

### E. Verify delivery
1. Map acceptance criteria to checks.
2. Run relevant tests and builds.
3. Capture command output/evidence.
4. Report pass/fail/skipped/not-run.
5. Update project memory and delivery record only after verification.
