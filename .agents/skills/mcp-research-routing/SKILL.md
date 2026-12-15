---
name: mcp-research-routing
description: >-
  Route research queries across optional Context7 and Exa Streamable HTTP MCP
  servers with mandatory offline search_web fallback and token guardrails.
---

# MCP Research Routing

Use this skill when deciding whether and how to invoke optional MCP research tools (`context7`, `exa`) versus built-in `search_web` or `browser`.

## Routing Matrix

| Query Type | Primary (If Configured) | Offline / Unconfigured Fallback | Token Guardrail |
|---|---|---|---|
| **Versioned library API / docs** | `context7` (`resolve-library-id` -> `query-docs`) | `search_web` (`domain` = official docs) | Narrow `query`; never dump full docs |
| **Recent ecosystem / advisories** | `exa` (`web_search_exa`, `dynamicHighlights=true`) | `search_web` | Cap results; use `web_fetch_exa` sparingly |
| **JS-rendered interactive docs** | `browser` subagent | `search_web` | Only when static search cannot read content |
| **Repo-local code or policy** | Local `Tier 1–4` / `measure-context.ps1` | — | Zero external calls |

## Antigravity Configuration Rules

- **Optional Integrations:** Neither `context7` nor `exa` is required for kit operation; `search_web` is always available with zero keys.
- **Transport:** Remote MCP servers in `~/.gemini/config/mcp_config.json` use `"serverUrl"` (`https://...`), never legacy `"url"`, `"httpUrl"`, or `"sseUrl"`.
- **No `${VAR}` Expansion:** Antigravity JSON does not expand `${VAR}` placeholders. Use OAuth (`/mcp/oauth`), anonymous free tier (omit `headers`), or explicit tokens in user-local `~/.gemini/config/mcp_config.json`.
- **Lazy Loading:** Rely on `call_mcp_tool` lazy schema loading; avoid `"eager": true`.

## Failure & Offline Fallback

- If an MCP server is unconfigured, times out, or returns `401`/rate-limit: **do not retry byte-identically**.
- Fall back once to `search_web`, or mark the item `UNVERIFIED` and proceed.
