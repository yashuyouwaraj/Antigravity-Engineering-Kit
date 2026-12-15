# Phase 8 — Frontend & UI/UX Intelligence

Phase 8 adds **Frontend & UI/UX Intelligence** to `Antigravity-Engineering-Kit` on Windows 11 and Google Antigravity Desktop (Gemini models only). It provides repository-aware design-system profiling, product-context UI/UX reasoning, reuse-first component engineering, responsive and WCAG 2.2 accessibility workflows, performance-aware Phase 8 motion fundamentals, design-to-code guidance, and a 10-step Visual QA workflow.

---

## Architecture Overview

| Layer | Kit Component | Purpose |
|---|---|---|
| **Core Policies** | `core/frontend/*.md` | Architecture, token discovery, UI/UX reasoning, responsive/a11y, motion/perf, Visual QA & 15 fixture specs |
| **On-Demand Skills** | `.agents/skills/frontend-engineering/SKILL.md` | End-to-end frontend lifecycle, component reuse, implementation planning, performance, design-to-code |
| **On-Demand Skills** | `.agents/skills/design-system-intelligence/SKILL.md` | Design-System Profile discovery, token/library detection, preservation, global UI/UX skill delegation |
| **On-Demand Skills** | `.agents/skills/responsive-and-a11y-engineering/SKILL.md` | 6-viewport responsive checks, WCAG 2.2 workflow, keyboard/focus/form/contrast verification |
| **On-Demand Skills** | `.agents/skills/visual-quality-assurance/SKILL.md` | 10-step Visual QA workflow, browser subagent integration, screenshot comparison, evidence reporting |
| **Scanner** | `scripts/frontend/Get-DesignSystemProfile.ps1` | Read-only PowerShell 5.1 Design-System Profile scanner (reuses `.engineering/memory-index.json`) |
| **Validator** | `scripts/validate-frontend.ps1` | PowerShell 5.1 validator with 15 isolated `$env:TEMP` fixture tests and AST checks |

---

## Frontend Engineering Lifecycle

1. **Profile Design System:** Run `Get-DesignSystemProfile.ps1` to inspect existing frameworks, styling systems, tokens, UI libraries, and animation dependencies without modifying files.
2. **Reason in Product Context:** Establish information hierarchy, navigation, layout density, user flows, and interaction feedback (delegate greenfield visual direction to installed global skills when no design system exists).
3. **Reuse-First Component Check:** Discover existing components, inspect public APIs/consumers/paired tests/styles, and apply the Phase 7 5-way decision (`REUSE`, `EXTEND`, `ADAPT`, `BUILD`, `REJECT`).
4. **Implement Responsively & Accessibly:** Build with semantic HTML, existing tokens, 6-viewport responsiveness (`320px` to `1440px+`), keyboard/focus support, and `prefers-reduced-motion`.
5. **Verify Visually & Technically:** Execute the 10-step Visual QA workflow using Antigravity's `browser` subagent (for live UI) alongside static/build/test checks, then report evidence honestly.

---

## Relationship with Phases 1–7

- **Phase 2 (Core & Gravitas):** Respects `.agents/rules/` (no new always-on rules added) and Gravitas `contract.json` scope/evidence gates.
- **Phase 3 (Orchestration):** Uses existing `architect`, `implementer`, `investigator`, `impact-auditor`, and `verifier` roles without creating new agents.
- **Phase 4 (Project Memory):** Reuses `.engineering/memory-index.json` when present as the file-discovery foundation instead of creating a duplicate repository index.
- **Phase 5 (Token Optimization):** Bounds file counts, file sizes, and output via `-TopK` and excluded-directory rules.
- **Phase 6 (Research & MCP):** Uses existing research routing (`context7`, `exa`, `search_web` fallback) without adding new global MCP servers.
- **Phase 7 (Reuse-First):** Applies the deterministic `REUSE` / `EXTEND` / `ADAPT` / `BUILD` / `REJECT` decision model to UI components and packages.

---

## Phase 9 Boundary

Phase 8 covers **CSS transitions, CSS keyframes, Web Animations API, basic motion tokens, micro-interactions, reduced-motion support, and performance-aware animation**.

The following are explicitly **deferred to Phase 9**:
- Advanced GSAP choreography and ScrollTrigger timelines
- Lenis smooth-scroll orchestration
- WebGL, Three.js, React Three Fiber (R3F), and Theatre.js
- Immersive 3D scenes and scroll-driven storytelling experiences

---

## Global Skill Delegation

Do **not** copy or duplicate globally installed UI/UX Pro Max skills (`~/.agents/skills/`). Delegate greenfield visual direction, palette/font pairing, brand identity, banners, and slides to the existing global skills:
- `ui-ux-pro-max`
- `ui-styling`
- `design-system`
- `design`
- `banner-design`
- `slides`
- `brand`

---

## Tool Selection and Security Boundaries

- **Read-Only Scanning:** `Get-DesignSystemProfile.ps1` never writes to target repositories, never installs packages, and never extracts secret values (`.env`, keys, credentials are excluded).
- **Browser Verification:** Use Antigravity's built-in `browser` subagent for live UI inspection. Do **not** install Playwright or configure new global MCP servers; use project-local tooling only if already installed.
- **Model Constraint:** Gemini models only.
