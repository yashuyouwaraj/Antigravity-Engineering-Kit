# Task Contract & Handoff Schema

## 1. Gravitas Formal Root Contract (`contract.json`)

`gravitas-native`'s `session_start.py` creates a provisional contract (`"provisional": true`, `"advisory": true`) for new sessions. Its `pre_tool.py` hook **blocks** `invoke_subagent` while `"provisional": true`.

To enable formal delegation, initialize a contract via `gravitas-native`'s `scripts/init_session.py`:

```powershell
python "$env:USERPROFILE\.gemini\config\plugins\gravitas-native\scripts\init_session.py" `
  --conversation-id "<conversation-id>" `
  --contract "<path-to-contract.json>" `
  --task-id "<task-id>"
```

### Supported Fields (Verified in `gravitas-native`)

| Field | Type | Required | Description |
|---|---|---|---|
| `mode` | string | Yes | `answer`, `research`, `plan`, `review`, `debug`, `implement`, `migration`, `security-review` |
| `objective` | string | Yes | Non-empty task goal |
| `acceptance_criteria` | string[] or object[] | Yes (non-empty for delegation) | Observable outcomes. For mutating `implementer` delegation, use structured objects `{id, statement, validators}` so `gravitas-native` (`child_session.py`) preserves write scope instead of downgrading to `research` mode. |
| `non_goals` | string[] | Recommended | Explicit exclusions |
| `risk` | string | Recommended | `low` \| `medium` \| `high` |
| `budget` | string | Recommended | `eco` \| `balanced` \| `deep` \| `team` |
| `allowed_write_scope` | string[] | Yes for write modes | Exact files or directory prefixes (`[]` for read-only modes) |
| `verification` | string | Recommended | `targeted` \| `full` |

## 2. Compact Subagent Handoff Format

Every `invoke_subagent` prompt must use this 12-field structure to keep context minimal:

```text
TASK:
OBJECTIVE:
CONTEXT:
SCOPE:
EXCLUSIONS:
FILES OWNED:
DEPENDENCIES:
CONSTRAINTS:
ACCEPTANCE CRITERIA:
VERIFICATION:
DELIVERABLE:
STATUS:
```

### Rules
- Never pass full conversation logs or unrequested file contents.
- Distinguish verified facts from assumptions in `CONTEXT`.
- Subagents must never expand `SCOPE` or `FILES OWNED` without renewed approval.
