# Third-Party Licenses & Attribution Policy

## Kit License Policy

All kit-authored files in `Antigravity-Engineering-Kit` are designed for portable, non-commercial and commercial engineering use. Before importing any external skill, script, or MCP configuration, its upstream license **must** be verified and recorded in `references/upstream-sources.yaml`.

## Rules for Upstream Sources

1. **Permissive licenses preferred:** `MIT` and `Apache-2.0` sources may be referenced or selectively adapted with proper attribution and preserved copyright notices.
2. **Copyleft scrutiny:** `AGPL-3.0` / `GPL` tools (e.g., self-hosted `firecrawl/firecrawl`) must **not** be bundled into the kit repository; if ever used, they remain external optional services.
3. **Unlicensed repositories rejected:** Repositories without an explicit `LICENSE` file or clear per-skill license terms (e.g., `jaceyi/agent-skills`, `menervatripolska/awwwards-scroll-skills`, and `anthropics/skills` root unless per-skill license is verified) **must not** be copied into the kit.
4. **No secret or proprietary leakage:** Upstream examples must never include live keys, tokens, or proprietary endpoints.

## Verified Upstream Licenses (Phase 1–2 Baseline)

| Source | License | Disposition |
|---|---|---|
| `udaysharmadev/Gravitas` | MIT | Active globally via `gravitas-native`; integrated by reference |
| `upstash/context7` | MIT | Optional MCP example (`configs/mcp.example.json`) |
| `exa-labs/exa-mcp-server` | MIT | Optional MCP example (`configs/mcp.example.json`) |
| `addyosmani/agent-skills` | MIT | Candidate for selective import (Phases 3, 8–11) |
| `obra/superpowers` | MIT | Candidate for selective import (Phase 3) |
| `Ai-Eastern/reuse-before-build` | MIT | Candidate for selective import (Phase 7) |
| `adityachauhan0/explore-index` | MIT | Candidate for Phase 4–5 benchmark |
| `muratcankoylan/Agent-Skills-for-Context-Engineering` | MIT | Candidate for selective import (Phase 4) |
| `nextlevelbuilder/ui-ux-pro-max-skill` | MIT | Already installed globally in `~/.agents/skills/` |
| `pbakaus/impeccable` | Apache-2.0 | Candidate for Phase 8 |
| `google-labs-code/stitch-skills` | Apache-2.0 | Candidate for Phase 8 |
| `ibelick/skills` | MIT | Candidate for Phases 8–9 |
| `vercel-labs/open-agents` | MIT | Candidate for Phases 8–9 |
| `rtk-ai/rtk` | Apache-2.0 | Candidate for Phase 5 benchmark |
| `microsoft/playwright` | Apache-2.0 | Reference testing framework (Phase 11 / v1.1.0) |

## v1.2.0 Genuine Upstream Skills & Ecosystem Attribution

| Resource | Repository / Source | License | Disposition |
|---|---|---|---|
| Impeccable | `pbakaus/impeccable` | Apache-2.0 | Imported `.agents/skills/impeccable/*` (`68` files + `LICENSE`) |
| Ibelick Skills | `ibelick/skills` | MIT | Imported `15` skills (`39` files + `LICENSE`) |
| Addy Osmani Agent Skills | `addyosmani/agent-skills` | MIT | Imported `26` skills (`56` files + `LICENSE`) |
| Obra Superpowers | `obra/superpowers` | MIT | Imported `15` skills (`82` files + `LICENSE`) |
| Google Stitch Skills | `google-labs-code/stitch-skills` | Apache-2.0 | Imported `16` skills (`95` files + `LICENSE`) |
| 21st.dev Skill Pack | `21st-dev/skill` | Apache-2.0 | Imported `5` skills (`11` files + `LICENSE`) |
| 21st.dev Magic MCP | `21st-dev/magic-mcp` | ISC | Opt-in MCP integration (`upstream/integrations/21st-magic-mcp/`) |
| Awwwards Skills | `juliobsz/skills` | MIT | Imported `awwwards` & `jury` skills (`31` files + `LICENSE`) |
| Explore Index | `adityachauhan0/explore-index` | MIT | Imported `explore-index` skill (`7` files + `LICENSE`) |
| Microsoft Agent Skills | `microsoft/skills` | MIT | Imported `5` selected plugins (`aks-skills`, `azure-observability`, `deep-wiki`, `foundry-iq-skills`, `microsoft-foundry`) |
| Magic UI | `magicuidesign/magicui` | MIT | Vendored `81` `registry/magicui/*.tsx` components + `registry.json` + `LICENSE.md` |
| React Bits | `DavidHDev/react-bits` | MIT + Commons Clause v1.0 | Official `@react-bits` shadcn/jsrepo CLI workflow + `LICENSE.md` |
| Aceternity UI | `ui.aceternity.com` | Proprietary Aceternity License | Official `@aceternity` shadcn registry workflow only (no source redistribution) |
| Firecrawl MCP | `firecrawl/firecrawl` | AGPL-3.0 | Opt-in hosted OAuth MCP config only (no AGPL source vendoring) |
| GitHub MCP | `github/github-mcp-server` | MIT | Opt-in remote MCP config (`upstream/integrations/github-mcp/`) |
