# Antigravity MCP Server Setup Guide

## Critical Antigravity Rules (Read First)

1. **Configuration File:** User-global `~/.gemini/config/mcp_config.json` (recommended for personal keys/OAuth). Never commit real keys into `<repo>/.agents/mcp_config.json` or tracked files.
2. **Supported Transports Only:**
   - **Remote Streamable HTTP:** `"serverUrl"` (`https://...`), optional `"headers"`, `"timeoutSeconds"`.
   - **Local Stdio:** `"command"`, `"args"`, `"env"`.
   - Do **not** use legacy `"url"`, `"httpUrl"`, or `"sseUrl"`.
3. **NO `${ENV_VAR}` Expansion:** Antigravity does **not** expand `${VAR}` placeholders in `mcp_config.json`—it sends `${VAR}` literally, causing `401` errors! Either use `/mcp/oauth` or paste your real token **only** in user-local `~/.gemini/config/mcp_config.json`.
4. **Opt-In Only:** Installing the `integrations` profile copies reference fragments under `upstream/integrations/`, which does **not** activate or connect any MCP server.

---

## Available MCP Integrations

| Server | Transport | Endpoint / Command | Auth | Fragment / Example |
|---|---|---|---|---|
| **Firecrawl** | Streamable HTTP | `https://mcp.firecrawl.dev/v2/mcp-oauth` | OAuth (no key in JSON) | `upstream/integrations/firecrawl-mcp/mcp.fragment.json` |
| **GitHub MCP** | Streamable HTTP | `https://api.githubcopilot.com/mcp/` | Bearer PAT in `~/.gemini/config/mcp_config.json` | `upstream/integrations/github-mcp/mcp.fragment.json` |
| **21st Magic MCP** | Stdio (`npx`) | `npx -y @21st-dev/magic@latest` | `API_KEY` in `env` block | `upstream/integrations/21st-magic-mcp/mcp.fragment.json` |
| **Google Stitch MCP** | Streamable HTTP | `https://stitch.googleapis.com/mcp` | `X-Goog-Api-Key` header | `upstream/integrations/stitch-mcp/mcp.fragment.json` |
| **Context7** | Streamable HTTP | `https://mcp.context7.com/mcp` | Anonymous free tier, OAuth, or Bearer | `configs/mcp.example.json` |
| **Exa** | Streamable HTTP | `https://mcp.exa.ai/mcp?dynamicHighlights=true` | Anonymous free tier, OAuth, or `x-api-key` | `configs/mcp.example.json` |

## Safe Windows Setup & Verification

1. Copy the desired `"mcpServers"` entry into `$env:USERPROFILE\.gemini\config\mcp_config.json`.
2. Replace any `${...}` placeholder with your real token (or remove `headers` for OAuth/anonymous servers).
3. Run `.\scripts\setup\Test-KitResources.ps1 -TargetPath <repo>` to verify status progression:
   - **`CONFIGURED`**: Valid `mcp_config.json` entry without credentials (e.g., OAuth/anonymous pending).
   - **`AUTHENTICATED`**: Non-placeholder credentials or OAuth session configured (values always redacted).
   - **`CONNECTED`**: Live MCP server process/endpoint handshake succeeded in Antigravity Desktop.
   - **`VERIFIED`**: A representative MCP tool call completed successfully.
4. **Reproducible Optional Live-Connectivity Procedure:**
   - Enable a single server (e.g., `context7` or `github`) in `~/.gemini/config/mcp_config.json`.
   - Restart Antigravity Desktop and confirm the server appears in `<mcp_servers>`.
   - Invoke one read-only tool (e.g., `resolve-library-id` for `context7`) and record the observed response.
5. **Disable / Remove:** Delete the server key from `~/.gemini/config/mcp_config.json` and restart Antigravity Desktop.
