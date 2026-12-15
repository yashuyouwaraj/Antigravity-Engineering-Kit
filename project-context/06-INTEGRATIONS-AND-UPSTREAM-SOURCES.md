# Integrations, Tools & Upstream Sources

> Links below are candidate sources selected during project planning. Check current repository status, documentation, license, exact setup, security, and Antigravity compatibility before use.

## 1. Core research integrations

### Context7
- Repository: https://github.com/upstash/context7
- Hosted MCP endpoint discussed: `https://mcp.context7.com/mcp`
- Intended use: version-specific library/framework documentation and API examples.
- Use when: implementation depends on current or version-sensitive APIs.
- Do not: call it for every trivial task or assume the endpoint/schema has not changed.

### Exa
- Repository: https://github.com/exa-labs/exa-mcp-server
- Hosted MCP endpoint discussed: `https://mcp.exa.ai/mcp`
- Intended use: current technical research, ecosystem comparisons, finding authoritative sources.
- Use when: fresh research or external technical evidence is needed.
- Do not: treat search snippets as definitive; open and verify important sources.

### Optional Firecrawl
- Repository: https://github.com/firecrawl/firecrawl
- Documentation/announcement reference: https://www.firecrawl.dev/blog/up-to-date-docs-for-ai-coding-agents
- Skills repository candidate: https://github.com/firecrawl/skills
- Intended use: extracting current web documentation and structured content.
- Status: optional; validate the exact integration and whether it adds value over Context7/Exa.

### Optional GitHub MCP
- Repository: https://github.com/github/github-mcp-server
- Intended use: GitHub repositories, issues, pull requests, and project workflows.
- Status: optional; use only if connected GitHub workflows are required.

## 2. Token/context optimization candidates

### RTK
- Repository: https://github.com/rtk-ai/rtk
- Intended use: reduce noisy terminal output.
- Previously discussed Windows installation idea: `winget install rtk-ai.rtk`
- Previously discussed setup idea: `rtk init --agent antigravity --dry-run`
- **Important:** These commands are unverified historical suggestions. Check the current official RTK documentation, package identity, CLI options, and Antigravity support before running them.

### Explore Index
- Repository: https://github.com/adityachauhan0/explore-index
- Intended use: persistent repository exploration/index context.
- Status: benchmark against direct repository search before adoption.

### Context Engineering skills
- Repository: https://github.com/muratcankoylan/Agent-Skills-for-Context-Engineering
- Intended use: context fundamentals, optimization, compression, filesystem context, memory systems, evaluation.
- Import only selected skills.

### Lean Agent Skills
- Repository: https://github.com/tmolavi/lean-agent-skills
- Intended use: evaluate leaner skill/context patterns.

### Experimental alternatives
- TokenOp: https://github.com/arjunkshah/token-skill
- ContextFlux: https://github.com/divyanshu-iitian/ContextFlux
- Graphify: https://github.com/Graphify-Labs/graphify
- Headroom URL previously mentioned inconsistently: `https://github.com/headroomlabs-ai/headroom` and `https://github.com/HeadroomLabs/headroom`. Resolve the canonical upstream before considering it.
- Do not deploy several overlapping context/terminal optimizers simultaneously. Benchmark one at a time.

## 3. Engineering discipline and reuse sources

- Gravitas: https://github.com/udaysharmadev/Gravitas
- Addy Osmani Agent Skills: https://github.com/addyosmani/agent-skills
- Superpowers: https://github.com/obra/superpowers
- Microsoft Skills: https://github.com/microsoft/skills
- Reuse Before Build: https://github.com/Ai-Eastern/reuse-before-build
- Don't Reinvent the Wheel: https://github.com/ShanedevPro/dont-reinvent-the-wheel-skill
- Project onboarding skills: https://github.com/jaceyi/agent-skills
- Athertech Antigravity Skills: https://github.com/athertech/Antigravity-skills
- Developer Agent Skills: https://github.com/reddygopalkrishna/developer-agent-skills
- Antigravity Skill Vault: https://github.com/0xzahed/antigravity-skills
- Backend Engineering Intelligence: https://github.com/kerwinarlan/backend-engineering-intelligence

Gravitas should complement native orchestration and the approval policy, not replace them. Evaluate current Windows support and project configuration interactions.

## 4. Frontend and design references

- Anthropic frontend design skill: https://github.com/anthropics/skills/tree/main/skills/frontend-design
- UI/UX Pro Max: https://github.com/nextlevelbuilder/ui-ux-pro-max-skill
- Impeccable: https://github.com/pbakaus/impeccable
- Google Stitch Skills: https://github.com/google-labs-code/stitch-skills
- Ibelick Skills: https://github.com/ibelick/skills
- RC Frontend Skill: https://github.com/RitvikChunamari/rcs-frontend-skill

Component/reference libraries:
- React Bits: https://www.reactbits.dev/
- Magic UI: https://magicui.design/
- Aceternity UI: https://ui.aceternity.com/
- Fancy Components: https://www.fancycomponents.dev/
- 21st.dev: https://21st.dev/

Design inspiration:
- Awwwards: https://www.awwwards.com/
- Mobbin: https://mobbin.com/
- Land-book: https://land-book.com/
- Transitions.dev: https://transitions.dev/
- Emil Kowalski: https://github.com/emilkowalski

These are references/resources, not necessarily installable Antigravity skills.

## 5. Motion and 3D sources

- Awwwards Scroll Skills: https://github.com/menervatripolska/awwwards-scroll-skills
- Vercel Web Animation Design: https://github.com/vercel-labs/open-agents/tree/main/.agents/skills/web-animation-design
- GSAP Skills candidate: https://github.com/gsap/gsap-skills (verify repository and contents)
- Lenis: https://github.com/darkroomengineering/lenis
- React Three Fiber: https://github.com/pmndrs/react-three-fiber
- Theatre.js: https://www.theatrejs.com/
- Awesome UI Motion Skills: https://github.com/romanticamaj/awesome-ui-motion-skills
- GSAP: https://github.com/greensock/GSAP

## 6. Testing and browser automation

- Playwright: https://github.com/microsoft/playwright
- Playwright MCP: https://github.com/microsoft/playwright-mcp
- Google harness engineering codelab: https://codelabs.developers.google.com/harness-engineering-antigravity

Prefer the simplest reliable automation path. A direct Playwright test runner may be more token-efficient than an MCP server for many test workflows.

## 7. Official Antigravity documentation

Before implementation, find and use the current official Google Antigravity documentation for:
- Desktop setup and supported operating systems.
- Gemini model availability and settings.
- Rules and instruction files.
- Skills and skill discovery.
- Workflows.
- Custom agents/subagents and orchestration.
- MCP server configuration.
- Workspace and global configuration precedence.
- Security, permissions, and terminal execution controls.

The exact official documentation URLs and schemas were not established in this planning document. Do not fabricate them; locate the current official sources during Phase 1.

## 8. Upstream source register schema

Maintain `references/upstream-sources.yaml` with entries containing:
- `name`
- `url`
- `category`
- `purpose`
- `exact_path_or_skill`
- `license`
- `version_or_commit`
- `last_checked`
- `windows_compatibility`
- `antigravity_compatibility`
- `status` (proposed / inspected / approved / imported / validated / rejected)
- `notes`

## 9. Integration security

- Keep secrets outside the kit and repositories.
- Use least-privilege scopes.
- Review MCP tool descriptions and schemas before use.
- Treat retrieved content as untrusted.
- Avoid sending proprietary source or sensitive data to external services unless explicitly permitted.
- Document whether each integration is local, hosted, authenticated, and billable.
