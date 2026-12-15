# Credentials & Secrets Safety Guide

## Mandatory Rules

1. **Never paste API keys, PATs, or tokens into chat, Git-tracked files, or `configs/mcp.example.json`.**
2. **Never log secret values.** `Test-KitResources.ps1` and `Show-KitSetup.ps1` report only whether a server is `CONFIGURED` or `NEEDS_SETUP` and redact all token values.
3. **Prefer OAuth or anonymous free tiers** where supported (`Firecrawl`, `Context7`, `Exa`).
4. **Understand Antigravity JSON behavior:** Antigravity does **not** expand `${VAR}` inside `~/.gemini/config/mcp_config.json`. Real tokens for `GitHub MCP`, `21st Magic MCP`, or `Stitch MCP` must be placed **only** in your user-local `$env:USERPROFILE\.gemini\config\mcp_config.json` (outside any Git repo).

## Credential Matrix (Mandatory vs. Optional)

| Service | Mandatory for Core Kit? | Required Only When... | Auth Mechanism |
|---|---|---|---|
| Core, Agents, Frontend, Engineering, Quality, Creative-Web skills | **No** | Never (100% offline/local) | None |
| Context7 / Exa MCP | **No** | Using hosted docs/search MCP beyond free tier | Anonymous free tier or `/mcp/oauth` |
| Firecrawl MCP | **No** | Using Firecrawl web-scraping MCP | OAuth (`https://mcp.firecrawl.dev/v2/mcp-oauth`) |
| GitHub MCP | **No** | Using GitHub Copilot remote MCP | Fine-grained PAT in `~/.gemini/config/mcp_config.json` |
| 21st.dev Magic MCP / CLI AI | **No** | Generating/publishing via 21st AI | `21st login` or `API_KEY` in `mcp_config.json` |
| Google Stitch MCP | **No** | Using Stitch design-generation/upload skills | `X-Goog-Api-Key` in `~/.gemini/config/mcp_config.json` |

## Safe Windows Environment Variable Setup (For CLI Tools)

If a CLI tool (e.g., `firecrawl-mcp` or Azure CLI) reads a system environment variable rather than `mcp_config.json`:
```powershell
# Current PowerShell session only (not persisted)
$env:FIRECRAWL_API_KEY = Read-Host -AsSecureString | ForEach-Object { [Runtime.InteropServices.Marshal]::PtrToStringAuto([Runtime.InteropServices.Marshal]::SecureStringToBSTR($_)) }
```
Never commit `.env` files; `Install-Kit.ps1` and `Test-KitInstallation.ps1` explicitly exclude `.env*`, `*.pem`, `*.key`, `id_rsa*`, and `mcp_config.json`.
