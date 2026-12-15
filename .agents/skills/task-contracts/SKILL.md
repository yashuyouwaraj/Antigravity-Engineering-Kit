---
name: task-contracts
description: >-
  Use when initializing a formal Gravitas task contract before subagent delegation or scoped
  implementation, ensuring compatibility with gravitas-native hooks.
---

# Formal Task Contracts

`gravitas-native` blocks `invoke_subagent` in provisional root sessions (`"provisional": true`) with:
`Delegation is disabled for a provisional root session; create a formal task contract with acceptance criteria and child validators first.`

## Establishing a Formal Contract

1. **Create a contract JSON** (e.g., in a scratch path or inline JSON) matching `core/orchestration/task-contract-schema.md`:
   - `mode`: `research` | `plan` | `review` | `debug` | `implement` | `migration` | `security-review`
   - `objective`: Concise, non-empty string
   - `acceptance_criteria`: Non-empty list of verifiable outcomes. For mutating `implementer` delegation, use structured objects (`{ "id": "AC1", "statement": "...", "validators": ["..."] }`) so `gravitas-native` preserves write scope instead of downgrading to `research` mode.
   - `non_goals`: Explicit exclusions
   - `risk`: `low` | `medium` | `high`
   - `budget`: `eco` | `balanced` | `deep` | `team`
   - `allowed_write_scope`: Exact file paths or prefixes (empty `[]` for read-only modes)
   - `verification`: `targeted` | `full`
2. **Initialize via `gravitas-native`:**
   ```powershell
   python "$env:USERPROFILE\.gemini\config\plugins\gravitas-native\scripts\init_session.py" `
     --conversation-id "<conversation-id>" `
     --contract "<path-to-contract.json>" `
     --task-id "<task-id>"
   ```
   Verify the output JSON reports `"session_id"` and `"criteria_count" > 0`.
3. **Never Bypass Hooks:** Do not hand-edit `.gravitas/sessions/*/contract.json` to strip `"provisional"` or circumvent `PreToolUse` / `Stop` gates. Always use `init_session.py`.

## Mapping to Subagent Handoffs

Translate the formal contract into the compact 12-field handoff format (`.agents/skills/agent-handoff/SKILL.md`) so subagents receive only the scope, `FILES OWNED`, constraints, and acceptance criteria they need.
