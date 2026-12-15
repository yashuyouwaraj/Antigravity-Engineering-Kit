# Kit Profiles & Phase Roadmap

Source of truth: [kit-profiles.json](../scripts/installer/kit-profiles.json).

## All 15 Selective Profiles + `full-kit`

| Profile | Depends On | Purpose & Best Fit |
|---|---|---|
| `core` | — | Core Antigravity rules, Gravitas integration, approval gates, installer runtime, `setup/` docs & `scripts/setup/` tools. |
| `agents` | `core` | Orchestration, `task-contracts`, `parallel-execution`, `agent-handoff`, `architect`/`implementer`, `spec-driven-development`. |
| `memory` | `core` | Persistent `.engineering/` memory, onboarding, incremental indexing, deterministic Tier 0–4 retrieval. |
| `optimization` | `core, memory` | Token budget management, retrieval ranking, and context measurement (`measure-context.ps1`). |
| `research` | `core` | 10-stage external research intelligence and MCP research routing (`context7`, `exa`, offline fallback). |
| `reuse` | `core` | Reuse-first discovery and 0–100 evaluation scoring (`Find-ReusableAssets.ps1`). |
| `frontend` | `core` | Frontend architecture, design system intelligence, WCAG 2.2 accessibility, and Visual QA. |
| `motion` | `core, frontend` | GSAP/Motion choreography, Lenis scroll, Three.js/WebGL 3D, GLSL/TSL shaders, motion QA. |
| `backend` | `core` | Backend architecture, REST/GraphQL/gRPC contracts, DBs/migrations, messaging, Docker/K8s, OTel/security. |
| `quality` | `core` | `test-engineering`, `playwright-e2e`, `security-engineering`, `supply-chain-security`, `release-quality-gates`, `systematic-debugging`, `code-review-and-quality`, `requesting-code-review`, `receiving-code-review`. |
| `ai` | `core` | `ai-rag-architecture`, `ai-security-and-guardrails`, plus Microsoft `foundry-iq-skills` & `microsoft-foundry`. |
| `creative-web` | `core, frontend` | Genuine upstream `impeccable`, `ibelick`, `stitch-skills`, `21st-dev`, `awwwards`, plus `Magic UI`, `React Bits`, `Aceternity UI`, `21st.dev` library workflows. |
| `engineering` | `core, agents` | Full `addyosmani/agent-skills`, `obra/superpowers`, and `explore-index` engineering skill packs. |
| `infrastructure` | `core, backend` | Microsoft `aks-skills`, `azure-observability`, and `deep-wiki`. |
| `integrations` | `core` | Opt-in MCP integration templates (`firecrawl-mcp`, `github-mcp`, `21st-magic-mcp`, `stitch-mcp`). |
| `full-kit` (bundle) | All 15 profiles | Installs all 15 profiles (`817+` installable paths). |

## Phase Numbering Rationale (Phases 1–15)

- **Phases 1–12 (`v1.0.0`):** Initial foundation, domain intelligence, and portable PowerShell installer.
- **Phase 13 (`v1.1.0`):** Initial upstream skill adoption & coverage report.
- **Phase 14 (`v1.2.0`):** Genuine upstream skill trees, component ecosystems, and SHA256 registry (`upstream/`).
- **Phase 15 (`v1.3.0`):** Complete setup experience, `setup/resource-registry.json`, onboarding guides, and read-only setup/verification utilities.
