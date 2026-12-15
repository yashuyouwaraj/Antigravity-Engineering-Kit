# Research Workflow & MCP Routing Policy

## 1. 10-Stage Research Workflow

1. **Clarify Question & Constraints:** Define exact library/tool name, target version, OS (`Windows 11`), and runtime (`PowerShell 5.1`, Antigravity Desktop).
2. **Check Local Context First:** Inspect codebase and `.engineering/` (`Tier 0–4`). Stop if answered locally.
3. **Decide If External Research Is Needed:** Skip external calls for repo-local or standard-syntax questions.
4. **Select Minimal Source Set:** Prefer official vendor documentation, release notes, and primary repositories over blog summaries.
5. **Route to Lowest-Overhead Tool:** Apply the routing matrix below.
6. **Cross-Verify Critical Claims:** Confirm breaking changes, security advisories, or transport specs against an independent primary source.
7. **Record Temporal Metadata:** Capture publication/access date (`YYYY-MM-DD`) and exact version; flag stale docs.
8. **Separate Provenance:** Label every finding as **VERIFIED** (directly observed), **INFERRED** (derived), or **UNVERIFIED** (gap/untested).
9. **Emit Concise Cited Summary:** Include URLs and access dates; never dump raw fetched pages into context.
10. **Persist Durable Knowledge Only:** Write approved, long-lived decisions to `.engineering/` via `project-memory`.

## 2. MCP Routing & Token-Efficiency Matrix

| Task Type | Primary Route (If Configured) | Mandatory Offline Fallback | Guardrail |
|---|---|---|---|
| **Library API / versioned docs** | `context7` (`resolve-library-id` -> `query-docs`) | `search_web` on official docs domain | Pass targeted `query`; never dump full docs |
| **Ecosystem / recent changes** | `exa` (`web_search_exa` with `dynamicHighlights=true`) | `search_web` | Cap result count; use `web_fetch_exa` only if snippets lack detail |
| **Repo-specific implementation** | Local codebase (`Tier 1–4`) | — | Zero MCP calls |
| **Architecture / security advisory** | Local codebase + `exa` / `search_web` | `search_web` | Cross-verify dates and versions |
| **Interactive JS-rendered docs** | `browser` subagent | `search_web` | Only when static search fails |
| **Simple coding question** | No external tool | — | Zero external calls |

## 3. Deduplication & Handoff

- Record retrieved URLs, versions, and key findings in compact delta handoffs (`.agents/skills/agent-handoff/SKILL.md`) so subagents do not repeat identical queries.
- Never spawn external research subagents for questions already answered in `CONTEXT` or `.engineering/`.
