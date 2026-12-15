# Upstream Ecosystem Adoption & Provenance Report (v1.2.0)

## 1. Summary

- **Kit Version:** `1.2.0`
- **Target Platform:** Windows 11, Windows PowerShell 5.1+, Google Antigravity Desktop (Gemini-only)
- **Manifest-Owned Paths:** `1,577` unique paths (`15` installer profiles + `full-kit` bundle)
- **Genuine Upstream Skills Synced to `.agents/skills/`:** `102` genuine upstream skills (`0` frontmatter patches required; all 102 already contain valid YAML frontmatter)
- **Upstream Integrity Ledger:** [upstream-registry.json](file:///d:/Full%20Stack/Project/Antigravity-Engineering-Kit/upstream/manifests/upstream-registry.json) records exact pinned commit SHAs, SPDX licenses, and SHA256 hashes for every unmodified upstream file.

---

## 2. Requested Upstream Skills & Tools

| # | Resource | Repository | Pinned Commit SHA | License | Original Skills / Assets Imported | Local Paths | Integration Mechanism | Installer Profile | Status |
|---|---|---|---|---|---|---|---|---|---|
| 1 | **Awwwards Scroll Skills** | `menervatripolska/awwwards-scroll-skills` (Rejected) / `juliobsz/skills` (Adopted) | `05839f3b5c58` (rejected) / `9532295aa6e02a84225c5f41dcbe81386e8e1ca6` (adopted) | `NONE` (rejected) / `MIT` (adopted) | `awwwards`, `jury` (`31` files including `LICENSE`) | `upstream/skills/awwwards/`, `.agents/skills/awwwards/`, `.agents/skills/jury/` | Native `.agents/skills/` sync | `creative-web` | **ADOPTED** (`juliobsz/skills`); `menervatripolska` rejected (no license + social-media content) |
| 2 | **Google Stitch Skills** | `google-labs-code/stitch-skills` | `953d8f86cb1d19517afc93350e376b56778ee73e` | `Apache-2.0` | `16` skills across `stitch-build`, `stitch-design`, `stitch-utilities` (`95` files + `LICENSE`) | `upstream/skills/stitch-skills/`, `.agents/skills/stitch-*` | Native `.agents/skills/` sync + optional `upstream/integrations/stitch-mcp/` | `creative-web` | **ADOPTED** |
| 3 | **Impeccable** | `pbakaus/impeccable` | `a5e851836e762f73cd00282c20e4311ac059303f` | `Apache-2.0` | Canonical `.agents/skills/impeccable/*` (`69` files including `reference/` + `LICENSE`) | `upstream/skills/impeccable/`, `.agents/skills/impeccable/` | Native `.agents/skills/` sync | `creative-web` | **ADOPTED** |
| 4 | **Ibelick Skills** | `ibelick/skills` | `9cbc21ecaadc099e4ba6478b051b615cbe9d066a` | `MIT` | `15` skills (`39` files + `LICENSE`) | `upstream/skills/ibelick/`, `.agents/skills/{baseline-ui,...}` | Native `.agents/skills/` sync | `creative-web` | **ADOPTED** |
| 5 | **Addy Osmani Agent Skills** | `addyosmani/agent-skills` | `57d90c8b288b6d87787e6451f24af6e095ef4488` | `MIT` | All `26` skills (`56` files + `LICENSE`) | `upstream/skills/addyosmani/`, `.agents/skills/{spec-driven-development,code-review-and-quality,...}` | Native `.agents/skills/` sync | `agents` (`spec-driven-development`), `quality` (`code-review-and-quality`), `engineering` (remaining 24) | **ADOPTED** |
| 6 | **Superpowers** | `obra/superpowers` (`obra/superpowers-skills` archived) | `522986dabe61efd8bee711a6ffe30df679cf6195` | `MIT` | All `15` skills + supporting scripts/docs (`82` files + `LICENSE`) | `upstream/skills/superpowers/`, `.agents/skills/{systematic-debugging,requesting-code-review,receiving-code-review,sp-*}` | Native `.agents/skills/` sync | `quality` (`systematic-debugging`, `requesting-code-review`, `receiving-code-review`), `engineering` (remaining 12) | **ADOPTED** |
| 7 | **Microsoft Agent Skills** | `microsoft/skills` | `a50fc3f32c922763fef923d8ce4623fd5badbf73` | `MIT` | `5` selected plugins (`aks-skills`, `azure-observability`, `deep-wiki`, `foundry-iq-skills`, `microsoft-foundry`; `foundry-iq-skills/graph` 16.7 MB viz blobs excluded) | `upstream/skills/microsoft/`, `.agents/skills/{ms-*,...}` | Native `.agents/skills/` sync | `ai` (`foundry-iq-skills`, `microsoft-foundry`), `infrastructure` (`aks-skills`, `azure-observability`, `deep-wiki`) | **ADOPTED (Selective)** |
| 8 | **21st.dev Skill Pack** | `21st-dev/skill` (+ `21st-dev/cli`, `21st-dev/magic-mcp`) | `b4a32b12f7ed89c510b64e2eb67ada97ce0d2b83` | `Apache-2.0` (`skill`), `ISC` (`magic-mcp`) | `5` skills (`21st`, `21st-ai`, `21st-design-sync`, `21st-registry`, `21st-video`; `11` files) | `upstream/skills/21st-dev/`, `.agents/skills/21st*`, `upstream/libraries/21st-dev-ecosystem/`, `upstream/integrations/21st-magic-mcp/` | Native `.agents/skills/` sync + CLI workflow + opt-in MCP | `creative-web`, `integrations` | **ADOPTED** |
| 9 | **Explore Index** | `adityachauhan0/explore-index` | `7db3ff30ed0413b06a0ce27aca67ffe2ddf51cce` | `MIT` | `explore-index` skill + supporting files (`7` files + `LICENSE`) | `upstream/skills/explore-index/`, `.agents/skills/explore-index/` | Native `.agents/skills/` sync | `engineering` | **ADOPTED** |
| 10 | **Firecrawl** | `firecrawl/firecrawl` | `182a014c39a5d240762404e0072726900a31ba31` | `AGPL-3.0` | Hosted OAuth MCP fragment (`https://mcp.firecrawl.dev/v2/mcp-oauth`) + setup guide | `upstream/integrations/firecrawl-mcp/` | Opt-in MCP config (no AGPL code vendored) | `integrations` | **INTEGRATED (Opt-in MCP)** |
| 11 | **GitHub MCP** | `github/github-mcp-server` | `0395fa5ce3c0bf2c2cfd7be17ce562f2ac2565f1` | `MIT` | Official Copilot remote MCP fragment (`https://api.githubcopilot.com/mcp/`) + setup guide | `upstream/integrations/github-mcp/` | Opt-in MCP config | `integrations` | **INTEGRATED (Opt-in MCP)** |

---

## 3. Component Ecosystems

| Ecosystem | Source | Pinned SHA | License | Assets / Integration | Local Path | Installer Profile | Status |
|---|---|---|---|---|---|---|---|
| **Magic UI** | `magicuidesign/magicui` | `6874efdc42dec5d5d52005743abc69bf0e8c9fe7` | `MIT` | `81` genuine `registry/magicui/*.tsx` components + `registry.json` + `LICENSE.md` + shadcn CLI workflow | `upstream/libraries/magicui/` | `creative-web` | **ADOPTED** |
| **React Bits** | `DavidHDev/react-bits` | `ca1d7868e1b1f9f8896b263235e7bef8c9e2f3d8` | `MIT + Commons Clause v1.0` | `LICENSE.md` + `@react-bits` shadcn / `jsrepo` CLI workflow | `upstream/libraries/react-bits/` | `creative-web` | **ADOPTED (Registry/CLI + License)** |
| **Aceternity UI** | `ui.aceternity.com/r/` | Hosted registry | **Proprietary Aceternity License** | `registry.example.json` + `@aceternity` shadcn CLI workflow (proprietary source not bulk-redistributed) | `upstream/libraries/aceternity-ui/` | `creative-web` | **INTEGRATED (Official Registry)** |
| **21st.dev** | `21st-dev/skill` + `@21st-dev/cli` + `21st-dev/magic-mcp` | `b4a32b12f7ed` / `4c9de1cef4d4` | `Apache-2.0` / `ISC` | `5` skills + CLI guide + opt-in MCP config | `upstream/libraries/21st-dev-ecosystem/` | `creative-web`, `integrations` | **ADOPTED** |

---

## 4. v1.1.0 Skill Migration Summary

- **`spec-driven-development`**: Replaced v1.1.0 imitation with genuine `addyosmani/agent-skills` `spec-driven-development` (`MIT`).
- **`systematic-debugging`**: Replaced v1.1.0 imitation with genuine `obra/superpowers` `systematic-debugging` (`MIT`, including supporting files).
- **`code-review`**: Removed v1.1.0 imitation and replaced with genuine `addyosmani/agent-skills` `code-review-and-quality` (`MIT`) and `obra/superpowers` `requesting-code-review` + `receiving-code-review` (`MIT`).
- **Gravitas / Windows 11 Supplements**: Preserved in [v1.1.0-migration-supplements.md](file:///d:/Full%20Stack/Project/Antigravity-Engineering-Kit/upstream/patches/v1.1.0-migration-supplements.md).
- **Retained Local Skills**: `playwright-e2e`, `ai-rag-architecture`, `ai-security-and-guardrails`, `frontend-engineering` remain clearly separated as kit-authored local skills.

---

## 5. Validation & Limitations

- Verified via `scripts/validate.ps1`, `scripts/validate-installer.ps1` (`36` isolated fixtures including `creative-web` install and full `upstream-registry.json` SHA256 verification), PowerShell 5.1 AST checks, protected-file SHA256 comparison, and independent Gravitas `investigator`, `impact-auditor`, and `verifier` reviews.
- **Remaining Limitations:**
  - `React Bits` (`5.43 MB` `src/content/*`) and `Aceternity UI` (proprietary license) use official shadcn/jsrepo CLI workflows rather than bulk-vendoring all component files; target projects install components on demand via `npx shadcn@latest add`.
  - `Microsoft` skills (`216` total across `17` plugins) were selectively imported (`5` general/AI/infra plugins) to avoid `23 MB+` language-specific SDK bloat.
  - External MCP servers (`firecrawl`, `github`, `21st-magic`, `stitch`) are opt-in and require user API keys or OAuth at runtime.
