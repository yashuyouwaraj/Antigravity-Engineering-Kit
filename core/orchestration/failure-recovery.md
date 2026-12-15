# Failure Handling & Recovery

## Checkpoint State Schema

The Tech Lead maintains a concise task state in session memory (or `.gravitas/sessions/<id>/state.json`) so recovery resumes without repeating completed investigation:

```yaml
current_stage: <investigate | architect | approval | implement | audit | verify | memory | done>
completed_work: [<list of verified milestones>]
pending_work: [<remaining steps>]
active_agent: <role or none>
file_ownership:
  <agent>: [<owned paths>]
blockers: [<open blockers or none>]
last_verified_checkpoint: <commit hash, validator run, or stage>
```

## Recovery Playbook

| Failure Mode | Recovery Action |
|---|---|
| **Subagent invocation blocked (provisional session)** | Initialize formal Gravitas contract via `init_session.py --conversation-id <id> --contract <file>`; never bypass hooks. |
| **Subagent invocation failure / hang** | Check `manage_subagents(Action="list")`; kill hung child (`Action="kill"`). Verify exact Antigravity tool names; retry once with corrected brief or execute directly if bounded. |
| **Invalid tool name in agent frontmatter** | Run `scripts/validate-agents.ps1`, fix `tools:` to exact Antigravity tool names (`read_file`, `edit_file`, `write_file`, `run_command`, `search_web`), and re-test. |
| **Timeout** | Narrow `SCOPE` / `FILES OWNED` into smaller slices or switch from parallel to sequential execution. |
| **Conflicting agent recommendations** | Tech Lead inspects cited file paths/evidence directly; if still ambiguous or high-risk, escalate to user with both options. |
| **Incomplete implementation** | Inspect `Changed Files` vs `ACCEPTANCE CRITERIA`; resume same `implementer` via `send_message` with remaining criteria (do not spawn a duplicate). |
| **Failed tests or failed impact audit** | Do **not** mark complete. Route exact failure output to `implementer` (within approved scope) or request renewed approval if fix requires scope expansion. |
| **Missing task contract** | Stop mutations, create formal contract JSON, and run `init_session.py`. |
| **Context exhaustion / interrupted session** | Read `last_verified_checkpoint`, `.gravitas/sessions/<id>/state.json`, and `git status`/`git diff`; resume from `pending_work` without re-reading unchanged files. |
