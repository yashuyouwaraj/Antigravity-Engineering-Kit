---
name: agent-handoff
description: >-
  Use when delegating a task to any subagent (architect, implementer, investigator, impact-auditor,
  verifier) to keep context minimal and contracts unambiguous.
---

# Agent Handoff Protocol

Keep subagent context minimal. Never dump full conversation history or unrelated files into a subagent prompt.

## Required 12-Field Handoff Format

```text
TASK: <short-task-id>
OBJECTIVE: <single measurable goal>
CONTEXT: <2-5 lines of verified facts and exact file paths>
SCOPE: <exact work authorized>
EXCLUSIONS: <explicit non-goals>
FILES OWNED: <exact files writable by this agent, or READ-ONLY>
DEPENDENCIES: <upstream outputs or prerequisite tasks>
CONSTRAINTS: <policy, model, OS/PowerShell, and approval constraints>
ACCEPTANCE CRITERIA: <verifiable outcomes>
VERIFICATION: <exact checks/commands to run>
DELIVERABLE: <expected output structure>
STATUS: <APPROVED | READ_ONLY_RECON | BLOCKED>
```

## Subagent Reporting Rules

Every subagent must:
1. Cite exact file paths and observed command output.
2. Distinguish verified facts from assumptions.
3. Report blockers immediately rather than guessing or expanding scope.
4. Avoid repeating investigations already summarized in `CONTEXT`.
5. Never silently expand `SCOPE` or `FILES OWNED`.
6. Never claim tests passed without executing them after the final edit.

## Delta-Handoff Compression Rules

- Compress `CONTEXT` to 2–5 bulleted verified facts with `path#Lstart-Lend` citations and decisions already made.
- Omit generic policy boilerplate already enforced by `.agents/rules/` and `gravitas-invariants.md`.
- Pass only remaining acceptance criteria and exact verification commands.
