# Complete Resource Catalog (`v1.3.0`)

Machine-readable source of truth: [resource-registry.json](resource-registry.json) (`22` entries covering all `10` `upstream-registry.json` packages, all `14` requested resources, `Context7`, `Exa`, global Antigravity skills/plugins, and rejected/blocked entries).

## 1. Upstream Skill Packs (Included & Synced to `.agents/skills/`)

| Resource | Repository | Pinned Commit | License | Profile(s) | Separate Install? | Credentials |
|---|---|---|---|---|---|---|
| **Awwwards** | `juliobsz/skills` | `9532295aa6e0` | `MIT` | `creative-web` | No | None |
| **awwwards-scroll-skills** | `menervatripolska/awwwards-scroll-skills` | `05839f3b5c58` | `NONE` (**BLOCKED**) | — | Rejected (no license + non-web content) | N/A |
| **Google Stitch Skills** | `google-labs-code/stitch-skills` | `953d8f86cb1d` | `Apache-2.0` | `creative-web` | No (Stitch MCP optional) | Optional `stitch-mcp` key |
| **Impeccable** | `pbakaus/impeccable` | `a5e851836e76` | `Apache-2.0` | `creative-web` | No | None |
| **Ibelick Skills** | `ibelick/skills` | `9cbc21ecaadc` | `MIT` | `creative-web` | No | None |
| **Addy Osmani Skills** | `addyosmani/agent-skills` | `57d90c8b288b` | `MIT` | `agents`, `quality`, `engineering` | No | None |
| **Obra Superpowers** | `obra/superpowers` | `522986dabe61` | `MIT` | `quality`, `engineering` | No | None |
| **Microsoft Skills** | `microsoft/skills` | `a50fc3f32c92` | `MIT` | `ai`, `infrastructure` | No | Optional Azure CLI |
| **21st.dev Skill Pack** | `21st-dev/skill` | `b4a32b12f7ed` | `Apache-2.0` | `creative-web` | No | Optional `21st login` |
| **Explore Index** | `adityachauhan0/explore-index` | `7db3ff30ed04` | `MIT` | `engineering` | No | None |

## 2. Component Libraries & CLIs

| Resource | Source | Pinned Ref | License | Profile | Separate Install? | Install / Verify |
|---|---|---|---|---|---|---|
| **Magic UI** | `magicuidesign/magicui` | `6874efdc42de` | `MIT` | `creative-web` | App-level (`npx shadcn@latest add "@magicui/..."`) | `npm run build` |
| **React Bits** | `DavidHDev/react-bits` | `ca1d7868e1b1` | `MIT + Commons Clause v1.0` | `creative-web` | Yes (`npx shadcn@latest add "@react-bits/..."`) | `npm run build` |
| **Aceternity UI** | `ui.aceternity.com/r/` | `official-registry` | `Proprietary Aceternity License` | `creative-web` | Yes (`npx shadcn@latest add "@aceternity/..."`) | `npm run build` |
| **21st.dev CLI** | `21st-dev/cli` | `66909f29d5ca` | No repo LICENSE (npm) | `creative-web` | Yes (`npm i -g @21st-dev/cli` or `npx`) | `npx @21st-dev/cli@latest --version` |

## 3. Optional MCP Integrations (Opt-In Only)

| Resource | Transport | Endpoint / Command | License | Profile | Auth / Credentials |
|---|---|---|---|---|---|
| **Firecrawl MCP** | Streamable HTTP | `https://mcp.firecrawl.dev/v2/mcp-oauth` | `AGPL-3.0` (self-host) | `integrations` | OAuth (no key in JSON) |
| **GitHub MCP** | Streamable HTTP | `https://api.githubcopilot.com/mcp/` | `MIT` | `integrations` | Bearer PAT in `~/.gemini/config/mcp_config.json` |
| **21st Magic MCP** | Stdio | `npx -y @21st-dev/magic@latest` | `ISC` | `integrations` | `API_KEY` in `~/.gemini/config/mcp_config.json` |
| **Stitch MCP** | Streamable HTTP | `https://stitch.googleapis.com/mcp` | `Apache-2.0` | `integrations` | `X-Goog-Api-Key` in `~/.gemini/config/mcp_config.json` |
| **Context7 MCP** | Streamable HTTP | `https://mcp.context7.com/mcp` | `MIT` | `research` | Anonymous free tier / OAuth / optional Bearer |
| **Exa MCP** | Streamable HTTP | `https://mcp.exa.ai/mcp?dynamicHighlights=true` | `MIT` | `research` | Anonymous free tier / OAuth / optional `x-api-key` |

## 4. Global Antigravity & Kit-Local Resources

- **Global Skills (`~/.agents/skills/`):** `banner-design`, `brand`, `design`, `design-system`, `slides`, `ui-styling`, `ui-ux-pro-max` — reused automatically by Antigravity; never duplicated into repos.
- **Global Plugins (`~/.gemini/config/plugins/`):** `gravitas-native`, `data-agent-kit-plugin` — managed in Antigravity Plugin Manager.
- **Kit-Local Skills (`.agents/skills/`):** `37` kit-authored skills (including `frontend-engineering`, `playwright-e2e`, `ai-rag-architecture`, `ai-security-and-guardrails`, `test-engineering`, `security-engineering`, etc.).

For detailed install/config/update/removal commands per resource, run `.\scripts\setup\Get-KitSetupGuide.ps1 -ResourceId <id>`.
