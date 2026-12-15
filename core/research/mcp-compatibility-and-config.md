# MCP Compatibility & Configuration (Antigravity Desktop)

## 1. Configuration Locations

Google Antigravity Desktop loads MCP server definitions from three locations:
1. **User-global:** `~/.gemini/config/mcp_config.json` (recommended for personal API keys and active servers)
2. **Workspace:** `<workspace>/.agents/mcp_config.json` (triggers Antigravity folder-trust prompts; never store real keys here)
3. **Plugin:** `<plugin-root>/mcp_config.json` (managed by installed plugins)

**Kit Rule:** The kit never modifies `~/.gemini/config/mcp_config.json` automatically. `configs/mcp.example.json` is a portable reference template only.

## 2. Supported Transports

Antigravity `mcp_config.json` supports **two** transports:
- **Local Stdio:** `command`, `args`, `env` (where `"KEY": ""` clears a host environment variable).
- **Remote Streamable HTTP:** `serverUrl`, `headers`, `timeoutSeconds`.

### Unsupported Legacy Fields
Do **not** use `"url"`, `"httpUrl"`, `"sseUrl"`, or HTTP+SSE streaming in Antigravity `mcp_config.json`. Remote servers must use `"serverUrl"` with an `https://` endpoint.

## 3. No `${VAR}` Interpolation in JSON

Antigravity does **not** expand `${VAR}` environment-variable placeholders inside `mcp_config.json` strings—literal `${VAR}` text is sent verbatim in HTTP headers (causing `401` errors).
- For **anonymous free-tier** usage of Context7 or Exa, omit the `headers` block.
- For **authenticated** usage, either use the `/mcp/oauth` endpoint or manually replace placeholders with your real token inside user-local `~/.gemini/config/mcp_config.json`.

## 4. Lazy Tool Loading & Subagent Access

- **Lazy Loading:** Antigravity caches MCP tool schemas under `~/.gemini/antigravity/mcp/<serverName>/` and invokes them via `call_mcp_tool` on demand. Avoid `"eager": true` unless a server is needed on every turn.
- **Subagents:** Custom agents only receive `call_mcp_tool`, `list_resources`, and `read_resource` when MCP tools are enabled (`EnableMCPTools`).

## 5. Optional Hosted Integrations

| Server | Streamable HTTP (`serverUrl`) | OAuth Endpoint | Primary Tools |
|---|---|---|---|
| **Context7** (MIT) | `https://mcp.context7.com/mcp` | `https://mcp.context7.com/mcp/oauth` | `resolve-library-id`, `query-docs` |
| **Exa** (MIT) | `https://mcp.exa.ai/mcp?dynamicHighlights=true` | `https://mcp.exa.ai/mcp/oauth` | `web_search_exa`, `web_fetch_exa`, `web_search_advanced_exa`, `agent_run` |
