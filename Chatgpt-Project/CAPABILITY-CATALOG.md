# Antigravity Engineering Kit v1.5.2 — Complete Capability Catalog

> **Single Source of Truth & ChatGPT Project Knowledge Base**  
> **Kit Version:** `1.5.2` (Phase 20 Frozen) | **Platform:** Windows 11, Windows PowerShell 5.1, Google Antigravity Desktop (`2.38.0+`, Gemini-only) | **Secrets Included:** `0` (all personal paths and credentials redacted)

---

## Table of Contents

1. [Purpose and Quick Start](#1-purpose-and-quick-start)
2. [Capability Discovery and Selection Rules](#2-capability-discovery-and-selection-rules)
3. [Complete Skills Inventory (198 Skills)](#3-complete-skills-inventory-198-skills)
4. [Agent Catalog (9 Agents)](#4-agent-catalog-9-agents)
5. [Plugin Catalog (4 Installed Plugins)](#5-plugin-catalog-4-installed-plugins)
6. [MCP Catalog (7 Server Directories, 64 Tool Schemas)](#6-mcp-catalog-7-server-directories-64-tool-schemas)
7. [Genuine Superpowers Workflows (15 Adopted Skills)](#7-genuine-superpowers-workflows-15-adopted-skills)
8. [Automatic Task-Routing Matrix (20 Scenarios)](#8-automatic-task-routing-matrix-20-scenarios)
9. [Slash-Style Command Handbook](#9-slash-style-command-handbook)
10. [Practical Invocation Examples](#10-practical-invocation-examples)
11. [Security and Engineering Policies](#11-security-and-engineering-policies)
12. [Runtime Limitations and Capability Status](#12-runtime-limitations-and-capability-status)

---

## 1. Purpose and Quick Start

### Mandatory Automatic Usage Instruction for Gemini

> **When receiving a coding, debugging, research, testing, review, architecture, or documentation request, inspect this catalog and select the smallest relevant set of skills, agents, plugins, MCP tools, and workflows. Load and invoke their actual instructions or tools where available. Do not merely mention them. Do not load everything. Verify availability before invoking. If unavailable, state the limitation and use a safe fallback.**

### How This Works for Ordinary Natural-Language Requests

You do **not** need slash commands or explicit skill names. In any properly onboarded repository (which automatically loads root `GEMINI.md` alongside `.agents/rules/*.md`), ordinary prompts automatically route to the smallest relevant capability set:

- *"Build a modern SaaS dashboard."* → Inspects design system → loads `frontend-engineering`, `frontend-ui-engineering`, `design-system-intelligence`, global `ui-ux-pro-max`, `responsive-and-a11y-engineering` → delegates architecture to `architect` if needed → verifies via `browser` / tests.
- *"Fix this failing checkout test."* → Loads `systematic-debugging` + `sp-test-driven-development` → inspects callers/tests → applies minimal fix → runs test suite → applies `verification-before-completion`.
- *"Look up the latest Next.js App Router caching API."* → Checks if `context7` MCP tools (`resolve-library-id`, `query-docs`) are registered in the active session; if not registered, states that limitation honestly and falls back to `search_web` or official docs.

### Inventory Snapshot

| Capability Type | Verified Count | Scope / Location |
| :--- | ---: | :--- |
| **Local Kit Skills** | **139** | `.agents/skills/<name>/SKILL.md` |
| **Global User Skills** | **8** | `~/.agents/skills/` (7) + `~/.agent/skills/` (1) |
| **Antigravity Built-in Skills** | **20** | `~/.gemini/antigravity/builtin/skills/` |
| **Plugin-Bundled Skills** | **31** | `~/.gemini/config/plugins/<plugin>/skills/` |
| **Total Cataloged Skills** | **198** | All scopes combined (`0` empty descriptions) |
| **Workspace Rules** | **6** | Root `GEMINI.md` (9,793 B) + 5 `.agents/rules/*.md` (5,013 B) |
| **Agents / Subagents** | **9** | 2 kit + 3 Gravitas + 4 built-in |
| **Installed Plugins** | **4** | `context7`, `exa-web`, `data-agent-kit-plugin`, `gravitas-native` |
| **MCP Schema Directories** | **7** | 64 tool schema JSONs on disk (`0` registered in active session toolset) |
| **Genuine Superpowers Skills** | **15** | `obra/superpowers` (MIT) |

---

## 2. Capability Discovery and Selection Rules

1. **Inspect task intent first:** Classify ordinary prompts into all applicable domains simultaneously (Frontend, UI/UX, Backend, Java/Spring, Database, AI/RAG, Distributed Systems, Security, Testing, Research, Performance, Debugging, Documentation) before selecting resources.
2. **Select only relevant skills (3-Level Progressive Disclosure):**
   - **Level 1 (Discovery):** Scan skill names and descriptions only (Antigravity injects names + descriptions at session start).
   - **Level 2 (Selection):** Read only the 1–5 `SKILL.md` files actually needed for the task.
   - **Level 3 (Execution):** Apply the loaded instructions; never load all 139 kit skills into a conversation.
3. **Strict Reuse Priority Order:**
   1. Existing project resources (`.agents/skills/`, `.engineering/`, existing code/components)
   2. Globally installed skills (`~/.agents/skills/`, e.g., `ui-ux-pro-max`, `design-system`, `ui-styling`)
   3. Engineering Kit skills (`.agents/skills/`)
   4. Adopted upstream resources (`upstream/`)
   5. External/new resources only when genuinely necessary and authorized
4. **Reuse installed plugins and MCP integrations:** Never copy global plugin resources into target repos.
5. **Discover agents dynamically:** Check `<subagents>` in the active session before delegating.
6. **Verify runtime availability before invoking:** Never assume an MCP server or agent is callable simply because its config or schema exists on disk.
7. **Optimize context consumption:** Use targeted file reads (`Select-String`/`rg` first), `.engineering/` memory indexes, and concise reports without sacrificing correctness or verification.

---

## 3. Complete Skills Inventory (198 Skills)

### Naming Collisions, Duplicate Frontmatter Names, and Mismatches

| Anomaly Type | Affected Path(s) | Frontmatter `name` | Details & Resolution |
| :--- | :--- | :--- | :--- |
| **Duplicate Frontmatter `name`** | `.agents/skills/sp-test-driven-development/SKILL.md` AND `.agents/skills/test-driven-development/SKILL.md` | `test-driven-development` | Both `obra/superpowers` (`sp-test-driven-development`) and `addyosmani/agent-skills` (`test-driven-development`) declare `name: test-driven-development`. Directory separation prevents file collision; read by exact path when disambiguating. |
| **Namespaced Frontmatter (`stitch::*`)** | 8 dirs under `.agents/skills/`: `code-to-design`, `extract-design-md`, `extract-static-html`, `generate-design`, `manage-design-system`, `react-components`, `react-native`, `upload-to-stitch` | `stitch::<dir>` | Upstream `google-labs-code/stitch-skills` prefixes frontmatter `name` with `stitch::`. Antigravity displays the frontmatter `name` and loads via the directory path. |
| **Global vs. Plugin Overlap** | `~/.agent/skills/context7-mcp/SKILL.md` AND `~/.gemini/config/plugins/context7/skills/context7-mcp/SKILL.md` | `context7-mcp` | Both exist on disk; prefer the plugin-managed `context7` copy and do not duplicate into projects. |
| **Global vs. Local Complementary Skills** | `~/.agents/skills/` (`design-system`, `ui-ux-pro-max`, `ui-styling`, `design`, `brand`, `banner-design`, `slides`) vs `.agents/skills/` (`design-system-intelligence`, `frontend-ui-engineering`) | Distinct names | `0` directory collisions. Kit `Resolve-KitSkillReuse.ps1` marks global skills `GLOBAL_REUSED` rather than copying them locally. |

### 3.1 Local Engineering Kit Skills (139 Skills)

| # | Frontmatter Name | Directory Path | Profile | Upstream Source | Ref | License | Description / When to Use |
|---:|---|---|---|---|---|---|---|
| 1 | `21st` | `.agents/skills/21st/SKILL.md` | `creative-web` | Antigravity-Engineering-Kit (native) | `v1.5.2` | Apache-2.0 | Find, show, create and check UI with 21st. Use before designing, building or changing any screen, section or component in a web project: `find` searches 12k+ React/shadcn components,... |
| 2 | `21st-ai` | `.agents/skills/21st-ai/SKILL.md` | `creative-web` | Antigravity-Engineering-Kit (native) | `v1.5.2` | Apache-2.0 | Generate and iterate on UI with 21st AI from the terminal via the `21st` CLI (`@21st-dev/cli`): sketch a UI from a prompt, preview the variants in the browser, edit any variant in pl... |
| 3 | `21st-design-sync` | `.agents/skills/21st-design-sync/SKILL.md` | `creative-web` | Antigravity-Engineering-Kit (native) | `v1.5.2` | Apache-2.0 | Look at the current project's design (its shadcn / Tailwind CSS variables and color tokens) and publish it to the 21st.dev community as a shareable theme, using `21st publish-theme`.... |
| 4 | `21st-registry` | `.agents/skills/21st-registry/SKILL.md` | `creative-web` | Antigravity-Engineering-Kit (native) | `v1.5.2` | Apache-2.0 | Publish your own work to 21st.dev and manage it from the terminal with the `21st` CLI (`@21st-dev/cli`): publish a React component to a team library, publish a CSS theme or a templat... |
| 5 | `21st-video` | `.agents/skills/21st-video/SKILL.md` | `creative-web` | Antigravity-Engineering-Kit (native) | `v1.5.2` | Apache-2.0 | Create and edit a product, launch, demo, or social video from the current project with 21st video MCP tools (started through `create`). Open the editable project alongside the chat,... |
| 6 | `accessibility-engineering` | `.agents/skills/accessibility-engineering/SKILL.md` | `engineering` | Antigravity-Engineering-Kit (native) | `v1.5.2` | MIT | Audits existing interfaces for WCAG 2.2 AA conformance and remediates the violations found. Use when auditing a page or component for accessibility, running axe-core or pa11y, triagi... |
| 7 | `agent-handoff` | `.agents/skills/agent-handoff/SKILL.md` | `agents` | Antigravity-Engineering-Kit (native) | `v1.5.2` | Kit MIT / Local | Use when delegating a task to any subagent (architect, implementer, investigator, impact-auditor, verifier) to keep context minimal and contracts unambiguous. |
| 8 | `ai-rag-architecture` | `.agents/skills/ai-rag-architecture/SKILL.md` | `ai` | Antigravity-Engineering-Kit (native) | `v1.5.2` | Kit MIT / Local | Use when designing, evaluating, or troubleshooting Retrieval-Augmented Generation (RAG) pipelines, chunking, embeddings, hybrid search, reranking, and grounding. |
| 9 | `ai-security-and-guardrails` | `.agents/skills/ai-security-and-guardrails/SKILL.md` | `ai` | Antigravity-Engineering-Kit (native) | `v1.5.2` | Kit MIT / Local | Use when designing or auditing LLM/AI applications, RAG pipelines, or agentic tool integrations for prompt injection, data leakage, tool abuse, and guardrails. |
| 10 | `aks-cost-optimization` | `.agents/skills/aks-cost-optimization/SKILL.md` | `infrastructure` | Antigravity-Engineering-Kit (native) | `v1.5.2` | MIT | Analyze advanced AKS cost efficiency. WHEN: \"AKS NAP readiness\", \"AKS bin packing\", \"AKS node scaling bottleneck\", \"AKS blocked scale-down\", \"AKS storage cost\". DO NOT USE... |
| 11 | `aks-gpu-inference` | `.agents/skills/aks-gpu-inference/SKILL.md` | `infrastructure` | Antigravity-Engineering-Kit (native) | `v1.5.2` | MIT | Diagnose Day-2 AKS GPU and KAITO incidents using profile-aware, read-only evidence. WHEN: 'Insufficient nvidia.com/gpu', GPU pod Pending, model-load OOM, DCGM/VRAM, KAITO Workspace n... |
| 12 | `aks-known-issues` | `.agents/skills/aks-known-issues/SKILL.md` | `infrastructure` | Antigravity-Engineering-Kit (native) | `v1.5.2` | MIT | Lookup documented AKS fixes only when the prompt includes an exact catalog signature and all of its qualifiers: VMCannotFitEphemeralOSDisk; NodePoolMcVersionIncompatible; 'NodeImageV... |
| 13 | `aks-network-capture` | `.agents/skills/aks-network-capture/SKILL.md` | `infrastructure` | Antigravity-Engineering-Kit (native) | `v1.5.2` | MIT | Collects bounded packet captures from AKS nodes and Azure network configuration for wire-level evidence. WHEN: \"capture packets on an AKS node\", \"take a pcap\", \"run tcpdump on A... |
| 14 | `aks-troubleshooting` | `.agents/skills/aks-troubleshooting/SKILL.md` | `infrastructure` | Antigravity-Engineering-Kit (native) | `v1.5.2` | MIT | Debug live Azure Kubernetes Service (AKS) incidents with a read-only, evidence-first investigation. WHEN: pod crashes or Pending, CrashLoopBackOff, OOMKilled, ImagePullBackOff, node... |
| 15 | `api-and-interface-design` | `.agents/skills/api-and-interface-design/SKILL.md` | `engineering` | Antigravity-Engineering-Kit (native) | `v1.5.2` | MIT | Guides stable API and interface design. Use when designing APIs, module boundaries, or any public interface. Use when creating REST or GraphQL endpoints, defining type contracts betw... |
| 16 | `api-contract-engineering` | `.agents/skills/api-contract-engineering/SKILL.md` | `backend` | Antigravity-Engineering-Kit (native) | `v1.5.2` | Kit MIT / Local | Design, inspect, and evolve backend APIs (REST, GraphQL, gRPC, WebSockets, SSE, Webhooks) using contract-first OpenAPI/AsyncAPI/JSON Schema/Protobuf specs, backward compatibility, in... |
| 17 | `assess-observability-health` | `.agents/skills/assess-observability-health/SKILL.md` | `infrastructure` | Antigravity-Engineering-Kit (native) | `v1.5.2` | MIT | Assess operational Azure application/resource or Foundry-agent health from supplied evidence or authorized telemetry: failed requests, runtime/tool errors and application latency. Re... |
| 18 | `awwwards` | `.agents/skills/awwwards/SKILL.md` | `creative-web` | Antigravity-Engineering-Kit (native) | `v1.5.2` | MIT | Build award-caliber websites from a one-line prompt such as "make me a portfolio, my name is Ana". Uses the bar of sites that win Awwwards Site of the Day as a quality standard. Cove... |
| 19 | `azure-search-nav` | `.agents/skills/azure-search-nav/SKILL.md` | `infrastructure` | Antigravity-Engineering-Kit (native) | `v1.5.2` | MIT | Builds an Azure portal deep link to a specific blade/menu item for supported Microsoft.ContainerService, Microsoft.Kubernetes, and Microsoft.Compute resources using the aks-search-di... |
| 20 | `backend-architecture` | `.agents/skills/backend-architecture/SKILL.md` | `backend` | Antigravity-Engineering-Kit (native) | `v1.5.2` | Kit MIT / Local | Select and preserve backend architecture (KEEP EXISTING ARCHITECTURE, modular monolith, layered, hexagonal, clean, DDD), evaluate reuse-first options, and record architecture decisio... |
| 21 | `baseline-ui` | `.agents/skills/baseline-ui/SKILL.md` | `creative-web` | Antigravity-Engineering-Kit (native) | `v1.5.2` | MIT | Quickly deslop UI code by fixing spacing, hierarchy, typography, and small layout issues. Use when the interface needs a fast cleanup or polish pass. |
| 22 | `brainstorming` | `.agents/skills/brainstorming/SKILL.md` | `engineering` | Antigravity-Engineering-Kit (native) | `v1.5.2` | MIT | You MUST use this before any creative work - creating features, building components, adding functionality, modifying behavior, or planning anything new, in software or out of it (a t... |
| 23 | `browser-testing-with-devtools` | `.agents/skills/browser-testing-with-devtools/SKILL.md` | `engineering` | Antigravity-Engineering-Kit (native) | `v1.5.2` | MIT | Tests in real browsers via Chrome DevTools MCP. Use when building or debugging anything that runs in a browser. Use when you need to inspect the DOM, capture console errors, analyze... |
| 24 | `ci-cd-and-automation` | `.agents/skills/ci-cd-and-automation/SKILL.md` | `engineering` | Antigravity-Engineering-Kit (native) | `v1.5.2` | MIT | Automates CI/CD pipeline setup. Use when setting up or modifying build and deployment pipelines. Use when you need to automate quality gates, configure test runners in CI, or establi... |
| 25 | `cloud-and-containers` | `.agents/skills/cloud-and-containers/SKILL.md` | `backend` | Antigravity-Engineering-Kit (native) | `v1.5.2` | Kit MIT / Local | Guide cloud architecture (AWS, Azure, GCP), IAM least privilege, network boundaries, Docker multi-stage builds, Docker Compose, Kubernetes/Helm/Kustomize, Terraform/OpenTofu, Pulumi,... |
| 26 | `code-review-and-quality` | `.agents/skills/code-review-and-quality/SKILL.md` | `quality` | Antigravity-Engineering-Kit (native) | `v1.5.2` | MIT | Conducts multi-axis code review. Use before merging any change. Use when reviewing code written by yourself, another agent, or a human. Use when you need to assess code quality acros... |
| 27 | `code-simplification` | `.agents/skills/code-simplification/SKILL.md` | `engineering` | Antigravity-Engineering-Kit (native) | `v1.5.2` | MIT | Simplifies code for clarity. Use when refactoring code for clarity without changing behavior. Use when code works but is harder to read, maintain, or extend than it should be. Use wh... |
| 28 | `stitch::code-to-design` | `.agents/skills/code-to-design/SKILL.md` | `creative-web` | Antigravity-Engineering-Kit (native) | `v1.5.2` | Apache-2.0 | Convert frontend code (Vite, React, Angular, Vue, etc.) to a Stitch Design by chaining static HTML extraction, design system extraction, and file upload. **ALWAYS** use this skill wh... |
| 29 | `component-canvas` | `.agents/skills/component-canvas/SKILL.md` | `creative-web` | Antigravity-Engineering-Kit (native) | `v1.5.2` | MIT | Build a full-screen, interactive canvas to explore existing UI components and their variants with pan and zoom. |
| 30 | `connect-observability` | `.agents/skills/connect-observability/SKILL.md` | `infrastructure` | Antigravity-Engineering-Kit (native) | `v1.5.2` | MIT | Find or connect an Azure application's or Foundry agent's telemetry for an explicit observability, monitoring, alerting, health or operational diagnosis request. Confirm source scope... |
| 31 | `constraint-driven-development` | `.agents/skills/constraint-driven-development/SKILL.md` | `engineering` | Antigravity-Engineering-Kit (native) | `v1.5.2` | MIT | Establishes a project's quality bar as a written contract and stops agents quietly lowering it. Interviews the user on which dimensions matter, supplies sane default thresholds when... |
| 32 | `context-engineering` | `.agents/skills/context-engineering/SKILL.md` | `engineering` | Antigravity-Engineering-Kit (native) | `v1.5.2` | MIT | Optimizes agent context setup. Use when starting a new session, when agent output quality degrades, when switching between tasks, or when you need to configure rules files and contex... |
| 33 | `context-optimization` | `.agents/skills/context-optimization/SKILL.md` | `optimization` | Antigravity-Engineering-Kit (native) | `v1.5.2` | Kit MIT / Local | Apply deterministic relevance ranking, task-type context budgets, bounded reads, and tool-output filtering to minimize context bloat without sacrificing accuracy. |
| 34 | `context-retrieval` | `.agents/skills/context-retrieval/SKILL.md` | `memory` | Antigravity-Engineering-Kit (native) | `v1.5.2` | Kit MIT / Local | Load repository context deterministically using Tier 0-4 progressive disclosure without vector databases, embeddings, or unbounded file reads. |
| 35 | `create-canvas` | `.agents/skills/create-canvas/SKILL.md` | `creative-web` | Antigravity-Engineering-Kit (native) | `v1.5.2` | MIT | Build a freeform canvas to explore, compare, and iterate on anything. |
| 36 | `create-design-md` | `.agents/skills/create-design-md/SKILL.md` | `creative-web` | Antigravity-Engineering-Kit (native) | `v1.5.2` | MIT | Create or update a DESIGN.md from an existing product repository or public website. Use when asked to document an interface's design language, reconstruct its visual system, extract... |
| 37 | `creative-3d-engineering` | `.agents/skills/creative-3d-engineering/SKILL.md` | `motion` | Antigravity-Engineering-Kit (native) | `v1.5.2` | Kit MIT / Local | Engineer Three.js, React Three Fiber, and Drei scenes with WebGL2 baselines, WebGPU progressive fallbacks, lazy loading, demand rendering, GPU disposal, and React StrictMode safety. |
| 38 | `database-engineering` | `.agents/skills/database-engineering/SKILL.md` | `backend` | Antigravity-Engineering-Kit (native) | `v1.5.2` | Kit MIT / Local | Inspect existing databases, ORMs, schemas, and migrations; optimize queries and indexes; design safe transactions, isolation levels, connection pools, and zero-downtime expand-and-co... |
| 39 | `debugging-and-error-recovery` | `.agents/skills/debugging-and-error-recovery/SKILL.md` | `engineering` | Antigravity-Engineering-Kit (native) | `v1.5.2` | MIT | Guides systematic root-cause debugging. Use when tests fail, builds break, something that worked yesterday broke, behavior doesn't match expectations, or you encounter any unexpected... |
| 40 | `deprecation-and-migration` | `.agents/skills/deprecation-and-migration/SKILL.md` | `engineering` | Antigravity-Engineering-Kit (native) | `v1.5.2` | MIT | Manages deprecation and migration. Use when removing old systems, APIs, or features. Use when migrating users from one implementation to another. Use when migrating a database schema... |
| 41 | `design-md` | `.agents/skills/design-md/SKILL.md` | `creative-web` | Antigravity-Engineering-Kit (native) | `v1.5.2` | Apache-2.0 | Analyze Stitch projects and synthesize a semantic design system into DESIGN.md files |
| 42 | `design-system-intelligence` | `.agents/skills/design-system-intelligence/SKILL.md` | `frontend` | Antigravity-Engineering-Kit (native) | `v1.5.2` | Kit MIT / Local | Use when discovering, mapping, or preserving an existing repository design system, tokens, Tailwind theme, CSS variables, or UI library, or when delegating greenfield visual directio... |
| 43 | `device-frames` | `.agents/skills/device-frames/SKILL.md` | `creative-web` | Antigravity-Engineering-Kit (native) | `v1.5.2` | MIT | Create device-framed screenshots, product images, videos, or live UI mockups. Use when placing an image, recording, webpage, or component inside a phone, foldable, tablet, watch, lap... |
| 44 | `diagnosing-superpowers` | `.agents/skills/diagnosing-superpowers/SKILL.md` | `engineering` | Antigravity-Engineering-Kit (native) | `v1.5.2` | MIT | Use when a superpowers session went wrong and your human partner wants to know why — repeated work, ignored plans, stumbles, poor results, a skill that didn't fire, "it took too long... |
| 45 | `dispatching-parallel-agents` | `.agents/skills/dispatching-parallel-agents/SKILL.md` | `engineering` | Antigravity-Engineering-Kit (native) | `v1.5.2` | MIT | Use when facing 2+ independent tasks that can be worked on without shared state or sequential dependencies |
| 46 | `distributed-systems-and-messaging` | `.agents/skills/distributed-systems-and-messaging/SKILL.md` | `backend` | Antigravity-Engineering-Kit (native) | `v1.5.2` | Kit MIT / Local | Design event-driven architectures, select message brokers (Kafka, RabbitMQ, NATS, Redis/Valkey Streams, SQS/SNS, Service Bus, Pub/Sub), implement transactional outbox/inbox, Sagas, C... |
| 47 | `documentation-and-adrs` | `.agents/skills/documentation-and-adrs/SKILL.md` | `engineering` | Antigravity-Engineering-Kit (native) | `v1.5.2` | MIT | Records decisions and documentation, and detects when documentation has drifted from the code it describes. Use when you need to document an architecture decision (ADR) or the reason... |
| 48 | `doubt-driven-development` | `.agents/skills/doubt-driven-development/SKILL.md` | `engineering` | Antigravity-Engineering-Kit (native) | `v1.5.2` | MIT | Subjects every non-trivial decision to a fresh-context adversarial review before it stands. Use when you want every assumption cross-examined before proceeding, when stress-testing a... |
| 49 | `enhance-prompt` | `.agents/skills/enhance-prompt/SKILL.md` | `creative-web` | Antigravity-Engineering-Kit (native) | `v1.5.2` | Apache-2.0 | Transforms vague UI ideas into polished, Stitch-optimized prompts. Enhances specificity, adds UI/UX keywords, injects design system context, and structures output for better generati... |
| 50 | `executing-plans` | `.agents/skills/executing-plans/SKILL.md` | `engineering` | Antigravity-Engineering-Kit (native) | `v1.5.2` | MIT | Use when executing an implementation plan in the current session as the implementer yourself — your human partner chose inline execution, or no subagent tool is available |
| 51 | `explore-index` | `.agents/skills/explore-index/SKILL.md` | `engineering` | Antigravity-Engineering-Kit (native) | `v1.5.2` | MIT | Consult a small persistent index of what was already learned about this repo before running broad searches, so exploration stops repeating itself. Use when you need to find where som... |
| 52 | `stitch::extract-design-md` | `.agents/skills/extract-design-md/SKILL.md` | `creative-web` | Antigravity-Engineering-Kit (native) | `v1.5.2` | Apache-2.0 | Extract a comprehensive design system (DESIGN.md) directly from frontend source code — React, Vue, Svelte, Angular, plain HTML/CSS, or any web framework. Analyzes component files, st... |
| 53 | `stitch::extract-static-html` | `.agents/skills/extract-static-html/SKILL.md` | `creative-web` | Antigravity-Engineering-Kit (native) | `v1.5.2` | Apache-2.0 | Extract self-contained static HTML from a built web application or React components by inlining CSS and images. Use this skill whenever you need to capture a specific UI state, share... |
| 54 | `extract-taste` | `.agents/skills/extract-taste/SKILL.md` | `creative-web` | Antigravity-Engineering-Kit (native) | `v1.5.2` | MIT | Turn any visual reference (a website, image, video or app) into a canvas of its taste in real code: palette, fonts, type scale, signature moment and key elements, for an agent to bui... |
| 55 | `filming-software` | `.agents/skills/filming-software/SKILL.md` | `creative-web` | Antigravity-Engineering-Kit (native) | `v1.5.2` | MIT | Make a product film of software — a website or app filmed on a real screen through a real lens, as a sequence of moving shots joined by hard cuts, rendered frame by frame to MP4. Use... |
| 56 | `finishing-a-development-branch` | `.agents/skills/finishing-a-development-branch/SKILL.md` | `engineering` | Antigravity-Engineering-Kit (native) | `v1.5.2` | MIT | Use when implementation is complete, all tests pass, and you need to decide how to integrate the work |
| 57 | `fixing-accessibility` | `.agents/skills/fixing-accessibility/SKILL.md` | `creative-web` | Antigravity-Engineering-Kit (native) | `v1.5.2` | MIT | Audit and fix HTML accessibility issues including ARIA labels, keyboard navigation, focus management, color contrast, and form errors. Use when adding interactive controls, forms, di... |
| 58 | `fixing-metadata` | `.agents/skills/fixing-metadata/SKILL.md` | `creative-web` | Antigravity-Engineering-Kit (native) | `v1.5.2` | MIT | Audit and fix HTML metadata including page titles, meta descriptions, canonical URLs, Open Graph tags, Twitter cards, favicons, JSON-LD structured data, and robots directives. Use wh... |
| 59 | `fixing-motion-performance` | `.agents/skills/fixing-motion-performance/SKILL.md` | `creative-web` | Antigravity-Engineering-Kit (native) | `v1.5.2` | MIT | Audit and fix animation performance issues including layout thrashing, compositor properties, scroll-linked motion, and blur effects. Use when animations stutter, transitions jank, o... |
| 60 | `foundry-iq` | `.agents/skills/foundry-iq/SKILL.md` | `ai` | Antigravity-Engineering-Kit (native) | `v1.5.2` | MIT | Use for Azure AI Search, Foundry IQ, document-grounded agents and graphs built over documents. WHEN: search, indexes, queries, access/connectivity failures, ingestion/freshness failu... |
| 61 | `frontend-engineering` | `.agents/skills/frontend-engineering/SKILL.md` | `frontend` | Antigravity-Engineering-Kit (native) | `v1.5.2` | Kit MIT / Local | Use when planning or implementing frontend features, UI architecture, component reuse, performance optimization, Phase 8 motion fundamentals, or design-to-code workflows. |
| 62 | `frontend-ui-engineering` | `.agents/skills/frontend-ui-engineering/SKILL.md` | `engineering` | Antigravity-Engineering-Kit (native) | `v1.5.2` | MIT | Builds production-quality, accessible, responsive user-facing UIs. Use when building or modifying interfaces and pages, creating components, implementing layouts, meeting WCAG access... |
| 63 | `stitch::generate-design` | `.agents/skills/generate-design/SKILL.md` | `creative-web` | Antigravity-Engineering-Kit (native) | `v1.5.2` | Apache-2.0 | Generate new screens from text prompts or images, edit existing screens with prompts and design system tokens, and generate design variants using Stitch MCP. Includes prompt enhancem... |
| 64 | `git-workflow-and-versioning` | `.agents/skills/git-workflow-and-versioning/SKILL.md` | `engineering` | Antigravity-Engineering-Kit (native) | `v1.5.2` | MIT | Structures git workflow practices. Use when making any code change. Use when committing, branching, resolving conflicts, splitting uncommitted work in a messy working tree into clean... |
| 65 | `idea-refine` | `.agents/skills/idea-refine/SKILL.md` | `engineering` | Antigravity-Engineering-Kit (native) | `v1.5.2` | MIT | Refines raw ideas into sharp, actionable concepts through structured divergent and convergent thinking. Use when an idea is still vague, when you need to stress-test assumptions befo... |
| 66 | `immersive-performance-qa` | `.agents/skills/immersive-performance-qa/SKILL.md` | `motion` | Antigravity-Engineering-Kit (native) | `v1.5.2` | Kit MIT / Local | Execute the 10-step Motion QA workflow, enforce adaptive quality profiles, verify frame/draw-call budgets, audit GPU disposal and reduced-motion accessibility, and separate static fr... |
| 67 | `impeccable` | `.agents/skills/impeccable/SKILL.md` | `creative-web` | Antigravity-Engineering-Kit (native) | `v1.5.2` | Apache-2.0 | Use when the user wants to design, redesign, shape, critique, audit, polish, simplify, harden, animate, or otherwise improve a frontend interface: websites, landing pages, dashboards... |
| 68 | `improve-ui` | `.agents/skills/improve-ui/SKILL.md` | `creative-web` | Antigravity-Engineering-Kit (native) | `v1.5.2` | MIT | Audit an existing product surface against its own design evidence, identify verified UI problems, and write self-contained implementation plans for another agent. Strictly read-only... |
| 69 | `incremental-implementation` | `.agents/skills/incremental-implementation/SKILL.md` | `engineering` | Antigravity-Engineering-Kit (native) | `v1.5.2` | MIT | Delivers changes incrementally in thin, verifiable slices. Use when implementing any feature or change that touches more than one file, or when picking up the next task from a plan.... |
| 70 | `incremental-indexing` | `.agents/skills/incremental-indexing/SKILL.md` | `memory` | Antigravity-Engineering-Kit (native) | `v1.5.2` | Kit MIT / Local | Run and interpret transactional incremental indexing via Update-EngineeringIndex.ps1 for Git (committed, staged, unstaged, untracked, renamed, deleted) and non-Git (SHA256) repos. |
| 71 | `interview-me` | `.agents/skills/interview-me/SKILL.md` | `engineering` | Antigravity-Engineering-Kit (native) | `v1.5.2` | MIT | Extracts what the user actually wants instead of what they think they should want. Achieves this through one-question-at-a-time interview until ~95% confidence about the underlying i... |
| 72 | `jury` | `.agents/skills/jury/SKILL.md` | `creative-web` | Antigravity-Engineering-Kit (native) | `v1.5.2` | MIT | Score any website the way an Awwwards jury would, from evidence alone. Screenshots every page type on desktop, a throttled phone and reduced motion, measures LCP, CLS, FPS, axe, keyb... |
| 73 | `stitch::manage-design-system` | `.agents/skills/manage-design-system/SKILL.md` | `creative-web` | Antigravity-Engineering-Kit (native) | `v1.5.2` | Apache-2.0 | Manage design systems in Stitch using MCP tools. Includes retrieval of assets, creating/updating design systems in Stitch, and applying them to screens. |
| 74 | `mcp-research-routing` | `.agents/skills/mcp-research-routing/SKILL.md` | `research` | Antigravity-Engineering-Kit (native) | `v1.5.2` | Kit MIT / Local | Route research queries across optional Context7 and Exa Streamable HTTP MCP servers with mandatory offline search_web fallback and token guardrails. |
| 75 | `memory-maintenance` | `.agents/skills/memory-maintenance/SKILL.md` | `memory` | Antigravity-Engineering-Kit (native) | `v1.5.2` | Kit MIT / Local | Audit, prune stale entries, recover interrupted indexing runs, and validate .engineering/ and core/memory/ integrity using validate-memory.ps1. |
| 76 | `motion-engineering` | `.agents/skills/motion-engineering/SKILL.md` | `motion` | Antigravity-Engineering-Kit (native) | `v1.5.2` | Kit MIT / Local | Select motion engines, enforce single-owner animation architecture, coordinate GSAP, Motion, native browser APIs, Theatre.js, Rive, and Lottie, and manage React lifecycle cleanup wit... |
| 77 | `observability-and-backend-security` | `.agents/skills/observability-and-backend-security/SKILL.md` | `backend` | Antigravity-Engineering-Kit (native) | `v1.5.2` | Kit MIT / Local | Instrument backends with OpenTelemetry, Prometheus/Grafana metrics, Tempo/Jaeger tracing, Loki structured logging, SLI/SLO reliability, OWASP API Security protections, secret hygiene... |
| 78 | `observability-and-instrumentation` | `.agents/skills/observability-and-instrumentation/SKILL.md` | `engineering` | Antigravity-Engineering-Kit (native) | `v1.5.2` | MIT | Instruments code so production behavior is visible and diagnosable. Use when adding logging, metrics, tracing, or alerting. Use when shipping any feature that runs in production and... |
| 79 | `orchestration` | `.agents/skills/orchestration/SKILL.md` | `agents` | Antigravity-Engineering-Kit (native) | `v1.5.2` | Kit MIT / Local | Use when coordinating multi-step or multi-file engineering tasks as the Tech Lead / Orchestrator, enforcing the investigation-to-verification lifecycle, approval gates, and right-siz... |
| 80 | `parallel-execution` | `.agents/skills/parallel-execution/SKILL.md` | `agents` | Antigravity-Engineering-Kit (native) | `v1.5.2` | Kit MIT / Local | Use when deciding between sequential and parallel subagent execution, assigning exclusive file ownership, or isolating concurrent writes with Git branches/worktrees. |
| 81 | `performance-optimization` | `.agents/skills/performance-optimization/SKILL.md` | `engineering` | Antigravity-Engineering-Kit (native) | `v1.5.2` | MIT | Optimizes application performance across frontend, backend, queries, and databases. Use when performance requirements exist, when you suspect performance regressions, when Core Web V... |
| 82 | `photographing-software` | `.agents/skills/photographing-software/SKILL.md` | `creative-web` | Antigravity-Engineering-Kit (native) | `v1.5.2` | MIT | Create photographic images of software — a website or app shown on a real-looking laptop, display, tablet or phone, shot through a camera with depth of field, room light and film fin... |
| 83 | `planning-and-task-breakdown` | `.agents/skills/planning-and-task-breakdown/SKILL.md` | `engineering` | Antigravity-Engineering-Kit (native) | `v1.5.2` | MIT | Breaks work into ordered tasks. Use when you have a spec or clear requirements and need to break work into implementable tasks. Use when a task feels too large to start, when you nee... |
| 84 | `playwright-e2e` | `.agents/skills/playwright-e2e/SKILL.md` | `quality` | Antigravity-Engineering-Kit (native) | `v1.5.2` | Kit MIT / Local | Use when authoring, debugging, or maintaining deterministic Playwright end-to-end browser tests, locator strategies, fixtures, and failure trace diagnostics. |
| 85 | `project-memory` | `.agents/skills/project-memory/SKILL.md` | `memory` | Antigravity-Engineering-Kit (native) | `v1.5.2` | Kit MIT / Local | Read and update persistent .engineering/ project memory (architecture, conventions, decisions, reusable assets) without duplicating Gravitas session state. |
| 86 | `project-onboarding` | `.agents/skills/project-onboarding/SKILL.md` | `memory` | Antigravity-Engineering-Kit (native) | `v1.5.2` | Kit MIT / Local | Bootstrap persistent .engineering/ project memory non-destructively in a new or existing repository while keeping Gravitas authoritative for task/session state. |
| 87 | `stitch::react-components` | `.agents/skills/react-components/SKILL.md` | `creative-web` | Antigravity-Engineering-Kit (native) | `v1.5.2` | Apache-2.0 | Converts Stitch designs into modular Vite and React components, or syncs/updates existing React components to align with the latest Stitch designs, using system-level networking and... |
| 88 | `stitch::react-native` | `.agents/skills/react-native/SKILL.md` | `creative-web` | Antigravity-Engineering-Kit (native) | `v1.5.2` | Apache-2.0 | Convert Stitch HTML designs to React Native components, or syncs/updates existing native components to align with the latest Stitch designs, using StyleSheet. |
| 89 | `react-vite-dashboard` | `.agents/skills/react-vite-dashboard/SKILL.md` | `creative-web` | Antigravity-Engineering-Kit (native) | `v1.5.2` | Apache-2.0 | Convert Stitch designs into production React + Vite dashboards with TanStack Query, accessible tokens from DESIGN.md, and Web3-ready patterns (ethers/viem). |
| 90 | `receiving-code-review` | `.agents/skills/receiving-code-review/SKILL.md` | `quality` | Antigravity-Engineering-Kit (native) | `v1.5.2` | MIT | Use when receiving code review feedback, before implementing suggestions, especially if feedback seems unclear or technically questionable - requires technical rigor and verification... |
| 91 | `refine-taste` | `.agents/skills/refine-taste/SKILL.md` | `creative-web` | Antigravity-Engineering-Kit (native) | `v1.5.2` | MIT | Bring a taste canvas closer to its source, one version at a time: each run compares every piece with the original, fixes what differs most, and saves it as v2, v3 … Comments on the c... |
| 92 | `release-quality-gates` | `.agents/skills/release-quality-gates/SKILL.md` | `quality` | Antigravity-Engineering-Kit (native) | `v1.5.2` | Kit MIT / Local | Design provider-agnostic CI/CD quality gates, aggregate test and security evidence without masking critical findings, evaluate risk-based release readiness, and verify rollback readi... |
| 93 | `remotion` | `.agents/skills/remotion/SKILL.md` | `creative-web` | Antigravity-Engineering-Kit (native) | `v1.5.2` | Apache-2.0 | Generate walkthrough videos from Stitch projects using Remotion with smooth transitions, zooming, and text overlays |
| 94 | `requesting-code-review` | `.agents/skills/requesting-code-review/SKILL.md` | `quality` | Antigravity-Engineering-Kit (native) | `v1.5.2` | MIT | Use when completing tasks, implementing major features, or before merging to verify work meets requirements |
| 95 | `research-intelligence` | `.agents/skills/research-intelligence/SKILL.md` | `research` | Antigravity-Engineering-Kit (native) | `v1.5.2` | Kit MIT / Local | Conduct disciplined 10-stage external technical research using primary sources, provenance labeling (VERIFIED/INFERRED/UNVERIFIED), and zero-key offline fallback. |
| 96 | `responsive-and-a11y-engineering` | `.agents/skills/responsive-and-a11y-engineering/SKILL.md` | `frontend` | Antigravity-Engineering-Kit (native) | `v1.5.2` | Kit MIT / Local | Use when designing, implementing, or auditing responsive layouts across viewports and WCAG 2.2 accessibility (keyboard navigation, focus management, forms, contrast, and reduced moti... |
| 97 | `reuse-discovery` | `.agents/skills/reuse-discovery/SKILL.md` | `reuse` | Antigravity-Engineering-Kit (native) | `v1.5.2` | Kit MIT / Local | Discover existing reusable components, services, utilities, schemas, paired tests, dependencies, and installed skills before creating net-new code. |
| 98 | `reuse-evaluation` | `.agents/skills/reuse-evaluation/SKILL.md` | `reuse` | Antigravity-Engineering-Kit (native) | `v1.5.2` | Kit MIT / Local | Evaluate discovered reuse candidates using the deterministic 0-100 scoring model, hard security/license/compatibility/bounded-context gates, and 5-way classification (REUSE, EXTEND,... |
| 99 | `scroll-experience-engineering` | `.agents/skills/scroll-experience-engineering/SKILL.md` | `motion` | Antigravity-Engineering-Kit (native) | `v1.5.2` | Kit MIT / Local | Implement ScrollTrigger timelines, optional Lenis smooth scrolling, eight scroll storytelling patterns, single-loop GSAP ticker sync, mobile degradation, and native navigation preser... |
| 100 | `security-and-hardening` | `.agents/skills/security-and-hardening/SKILL.md` | `engineering` | Antigravity-Engineering-Kit (native) | `v1.5.2` | MIT | Hardens code against vulnerabilities. Use when auditing an input handler for vulnerabilities, when handling user input, authentication, data storage, or external integrations, or whe... |
| 101 | `security-engineering` | `.agents/skills/security-engineering/SKILL.md` | `quality` | Antigravity-Engineering-Kit (native) | `v1.5.2` | Kit MIT / Local | Conduct STRIDE threat modeling, secure SDLC reviews, SAST/DAST orchestration guidance, secret scanning, vulnerability triage, and authorized security testing within strict non-produc... |
| 102 | `session-reels` | `.agents/skills/session-reels/SKILL.md` | `creative-web` | Antigravity-Engineering-Kit (native) | `v1.5.2` | MIT | Turn past coding-agent sessions into a swipeable web feed of short visual reels, one session = one reel, showing everything you've built. Opens a local page to swipe, replay and expo... |
| 103 | `shadcn-ui` | `.agents/skills/shadcn-ui/SKILL.md` | `creative-web` | Antigravity-Engineering-Kit (native) | `v1.5.2` | Apache-2.0 | Expert guidance for integrating and building applications with shadcn/ui components, including component discovery, installation, customization, and best practices. |
| 104 | `shader-engineering` | `.agents/skills/shader-engineering/SKILL.md` | `motion` | Antigravity-Engineering-Kit (native) | `v1.5.2` | Kit MIT / Local | Author and review GLSL and TSL shaders, vertex/fragment pipelines, uniforms, varyings, procedural noise, precision qualifiers, GPU performance budgets, and static fallbacks. |
| 105 | `shipping-and-launch` | `.agents/skills/shipping-and-launch/SKILL.md` | `engineering` | Antigravity-Engineering-Kit (native) | `v1.5.2` | MIT | Prepares production launches. Use when preparing to deploy to production, or when asking what needs to be in place before shipping. Use when you need a pre-launch checklist, when set... |
| 106 | `site-md` | `.agents/skills/site-md/SKILL.md` | `creative-web` | Antigravity-Engineering-Kit (native) | `v1.5.2` | Apache-2.0 | Analyze a project description or site requirements and synthesize a project constitution into SITE.md for the Stitch Build Loop |
| 107 | `source-driven-development` | `.agents/skills/source-driven-development/SKILL.md` | `engineering` | Antigravity-Engineering-Kit (native) | `v1.5.2` | MIT | Grounds every implementation decision in official documentation. Use when you want to verify an approach against the official docs before implementing it, or when you want authoritat... |
| 108 | `spec-driven-development` | `.agents/skills/spec-driven-development/SKILL.md` | `agents` | Antigravity-Engineering-Kit (native) | `v1.5.2` | MIT | Creates specs before coding. Use when starting a new project, feature, or significant change and no specification exists yet. Use when drafting a PRD or requirements document with ob... |
| 109 | `test-driven-development` | `.agents/skills/sp-test-driven-development/SKILL.md` | `engineering` | Antigravity-Engineering-Kit (native) | `v1.5.2` | MIT | Use when implementing any feature or bugfix, before writing implementation code |
| 110 | `stitch-loop` | `.agents/skills/stitch-loop/SKILL.md` | `creative-web` | Antigravity-Engineering-Kit (native) | `v1.5.2` | Apache-2.0 | Teaches agents to iteratively build websites using Stitch with an autonomous baton-passing loop pattern |
| 111 | `subagent-driven-development` | `.agents/skills/subagent-driven-development/SKILL.md` | `engineering` | Antigravity-Engineering-Kit (native) | `v1.5.2` | MIT | Use when executing implementation plans with independent tasks in the current session |
| 112 | `supply-chain-security` | `.agents/skills/supply-chain-security/SKILL.md` | `quality` | Antigravity-Engineering-Kit (native) | `v1.5.2` | Kit MIT / Local | Perform software composition analysis (SCA), lockfile integrity checks, CycloneDX/SPDX SBOM generation, SLSA provenance and Cosign signing guidance, dependency confusion defense, and... |
| 113 | `systematic-debugging` | `.agents/skills/systematic-debugging/SKILL.md` | `quality` | Antigravity-Engineering-Kit (native) | `v1.5.2` | MIT | Use when encountering any bug, test failure, or unexpected behavior, before proposing fixes |
| 114 | `task-contracts` | `.agents/skills/task-contracts/SKILL.md` | `agents` | Antigravity-Engineering-Kit (native) | `v1.5.2` | Kit MIT / Local | Use when initializing a formal Gravitas task contract before subagent delegation or scoped implementation, ensuring compatibility with gravitas-native hooks. |
| 115 | `taste-design` | `.agents/skills/taste-design/SKILL.md` | `creative-web` | Antigravity-Engineering-Kit (native) | `v1.5.2` | Apache-2.0 | Semantic Design System Skill for Google Stitch. Generates agent-friendly DESIGN.md files that enforce premium, anti-generic UI standards — strict typography, calibrated color, asymme... |
| 116 | `test-driven-development` | `.agents/skills/test-driven-development/SKILL.md` | `engineering` | Antigravity-Engineering-Kit (native) | `v1.5.2` | MIT | Drives development with tests using the red-green-refactor loop. Use when implementing any logic, fixing any bug, or changing any behavior. Use when you need to prove that code works... |
| 117 | `test-engineering` | `.agents/skills/test-engineering/SKILL.md` | `quality` | Antigravity-Engineering-Kit (native) | `v1.5.2` | Kit MIT / Local | Design risk-based test strategies, plan test cases, select incremental tests via project memory, execute deterministic suites, classify failures, diagnose flaky tests, and interpret... |
| 118 | `token-budget-management` | `.agents/skills/token-budget-management/SKILL.md` | `optimization` | Antigravity-Engineering-Kit (native) | `v1.5.2` | Kit MIT / Local | Measure context footprint (bytes, file counts, estimated tokens), compress session checkpoints, and route Gemini tiers efficiently without duplicating Gravitas state. |
| 119 | `troubleshoot-observability` | `.agents/skills/troubleshoot-observability/SKILL.md` | `infrastructure` | Antigravity-Engineering-Kit (native) | `v1.5.2` | MIT | Coordinate Azure observability troubleshooting for application or agent health, runtime failures, operational latency, telemetry, monitoring, alerts, evidence-backed fixes and recove... |
| 120 | `ui-skills-root` | `.agents/skills/ui-skills-root/SKILL.md` | `creative-web` | Antigravity-Engineering-Kit (native) | `v1.5.2` | MIT | Use before UI-related work to select the smallest useful UI Skills context through the ui-skills CLI. |
| 121 | `stitch::upload-to-stitch` | `.agents/skills/upload-to-stitch/SKILL.md` | `creative-web` | Antigravity-Engineering-Kit (native) | `v1.5.2` | Apache-2.0 | Upload local assets (images, mockups, extracted HTML, design markdown) to a Stitch project. ALWAYS use this skill when you need to upload visual assets, HTML pages, or design docs to... |
| 122 | `using-agent-skills` | `.agents/skills/using-agent-skills/SKILL.md` | `engineering` | Antigravity-Engineering-Kit (native) | `v1.5.2` | MIT | Discovers and invokes agent skills. Use when starting a session, or when you need to decide which skill or workflow applies to the piece of work at hand. This is the meta-skill that... |
| 123 | `using-git-worktrees` | `.agents/skills/using-git-worktrees/SKILL.md` | `engineering` | Antigravity-Engineering-Kit (native) | `v1.5.2` | MIT | Use when starting feature work that needs isolation from current workspace or before executing implementation plans - ensures an isolated workspace exists via native tools or git wor... |
| 124 | `using-superpowers` | `.agents/skills/using-superpowers/SKILL.md` | `engineering` | Antigravity-Engineering-Kit (native) | `v1.5.2` | MIT | Use when starting any conversation - establishes how to find and use skills, requiring skill invocation before ANY response including clarifying questions |
| 125 | `verification-before-completion` | `.agents/skills/verification-before-completion/SKILL.md` | `engineering` | Antigravity-Engineering-Kit (native) | `v1.5.2` | MIT | Use when about to claim work is complete, fixed, or passing, before committing or creating PRs - requires running verification commands and confirming output before making any succes... |
| 126 | `verify-observability-fix` | `.agents/skills/verify-observability-fix/SKILL.md` | `infrastructure` | Antigravity-Engineering-Kit (native) | `v1.5.2` | MIT | Verify operational incident recovery for Azure web/API or Foundry agents after an actual approved change, using supplied original/post-change evidence and agreed symptom/guardrail th... |
| 127 | `visual-quality-assurance` | `.agents/skills/visual-quality-assurance/SKILL.md` | `frontend` | Antigravity-Engineering-Kit (native) | `v1.5.2` | Kit MIT / Local | Use when verifying rendered UI in a browser, comparing screenshots against designs, checking responsive viewports, auditing console/network health, or reporting Visual QA evidence. |
| 128 | `wiki-ado-convert` | `.agents/skills/wiki-ado-convert/SKILL.md` | `infrastructure` | Antigravity-Engineering-Kit (native) | `v1.5.2` | MIT | Converts VitePress/GFM wiki markdown to Azure DevOps Wiki-compatible format. Generates a Node.js build script that transforms Mermaid syntax, strips front matter, fixes links, and ou... |
| 129 | `wiki-agents-md` | `.agents/skills/wiki-agents-md/SKILL.md` | `infrastructure` | Antigravity-Engineering-Kit (native) | `v1.5.2` | MIT | Generates AGENTS.md files for repository folders — coding agent context files with build commands, testing instructions, code style, project structure, and boundaries. Only generates... |
| 130 | `wiki-architect` | `.agents/skills/wiki-architect/SKILL.md` | `infrastructure` | Antigravity-Engineering-Kit (native) | `v1.5.2` | MIT | Analyzes code repositories and generates hierarchical documentation structures with onboarding guides. Use when the user wants to create a wiki, generate documentation, map a codebas... |
| 131 | `wiki-changelog` | `.agents/skills/wiki-changelog/SKILL.md` | `infrastructure` | Antigravity-Engineering-Kit (native) | `v1.5.2` | MIT | Analyzes git commit history and generates structured changelogs categorized by change type. Use when the user asks about recent changes, wants a changelog, or needs to understand wha... |
| 132 | `wiki-llms-txt` | `.agents/skills/wiki-llms-txt/SKILL.md` | `infrastructure` | Antigravity-Engineering-Kit (native) | `v1.5.2` | MIT | Generates llms.txt and llms-full.txt files for LLM-friendly project documentation following the llms.txt specification. Use when the user wants to create LLM-readable summaries, llms... |
| 133 | `wiki-onboarding` | `.agents/skills/wiki-onboarding/SKILL.md` | `infrastructure` | Antigravity-Engineering-Kit (native) | `v1.5.2` | MIT | Generates four audience-tailored onboarding guides in an onboarding/ folder — Contributor, Staff Engineer, Executive, and Product Manager. Use when the user wants onboarding document... |
| 134 | `wiki-page-writer` | `.agents/skills/wiki-page-writer/SKILL.md` | `infrastructure` | Antigravity-Engineering-Kit (native) | `v1.5.2` | MIT | Generates rich technical documentation pages with dark-mode Mermaid diagrams, source code citations, and first-principles depth. Use when writing documentation, generating wiki pages... |
| 135 | `wiki-qa` | `.agents/skills/wiki-qa/SKILL.md` | `infrastructure` | Antigravity-Engineering-Kit (native) | `v1.5.2` | MIT | Answers questions about a code repository using source file analysis. Use when the user asks a question about how something works, wants to understand a component, or needs help navi... |
| 136 | `wiki-researcher` | `.agents/skills/wiki-researcher/SKILL.md` | `infrastructure` | Antigravity-Engineering-Kit (native) | `v1.5.2` | MIT | Conducts multi-turn iterative deep research on specific topics within a codebase with zero tolerance for shallow analysis. Use when the user wants an in-depth investigation, needs to... |
| 137 | `wiki-vitepress` | `.agents/skills/wiki-vitepress/SKILL.md` | `infrastructure` | Antigravity-Engineering-Kit (native) | `v1.5.2` | MIT | Packages generated wiki Markdown into a VitePress static site with dark theme, dark-mode Mermaid diagrams with click-to-zoom, and production build output. Use when the user wants to... |
| 138 | `writing-plans` | `.agents/skills/writing-plans/SKILL.md` | `engineering` | Antigravity-Engineering-Kit (native) | `v1.5.2` | MIT | Use when you have a spec or requirements for a multi-step task, before touching code |
| 139 | `writing-skills` | `.agents/skills/writing-skills/SKILL.md` | `engineering` | Antigravity-Engineering-Kit (native) | `v1.5.2` | MIT | Use when creating new skills, editing existing skills, or verifying skills work before deployment |

### 3.2 Global User Skills (8 Skills)

| # | Frontmatter Name | Path | Scope | Reuse Guidance | Description / When to Use |
|---:|---|---|---|---|---|
| 1 | `context7-mcp` | `~/.agent/skills/context7-mcp/SKILL.md` | `global` | Overlaps `context7` plugin | This skill should be used when the user asks about libraries, frameworks, API references, or needs code examples. Activates for setup questions, code generation involving libraries, or mentions of... |
| 2 | `banner-design` | `~/.agents/skills/banner-design/SKILL.md` | `global` | `GLOBAL_REUSED` (do not copy) | Design banners for social media, ads, website heroes, creative assets, and print. Multiple art direction options with AI-generated visuals. Actions: design, create, generate banner. Platforms: Face... |
| 3 | `brand` | `~/.agents/skills/brand/SKILL.md` | `global` | `GLOBAL_REUSED` (do not copy) | Brand voice, visual identity, messaging frameworks, asset management, brand consistency. Activate for branded content, tone of voice, marketing assets, brand compliance, style guides. |
| 4 | `design` | `~/.agents/skills/design/SKILL.md` | `global` | `GLOBAL_REUSED` (do not copy) | Comprehensive design skill: brand identity, design tokens, UI styling, logo generation (55 styles, Gemini AI), corporate identity program (50 deliverables, CIP mockups), HTML presentations (Chart.j... |
| 5 | `design-system` | `~/.agents/skills/design-system/SKILL.md` | `global` | `GLOBAL_REUSED` (do not copy) | Token architecture, component specifications, and slide generation. Three-layer tokens (primitive→semantic→component), CSS variables, spacing/typography scales, component specs, strategic slide cre... |
| 6 | `slides` | `~/.agents/skills/slides/SKILL.md` | `global` | `GLOBAL_REUSED` (do not copy) | Create strategic HTML presentations with Chart.js, design tokens, responsive layouts, copywriting formulas, and contextual slide strategies. |
| 7 | `ui-styling` | `~/.agents/skills/ui-styling/SKILL.md` | `global` | `GLOBAL_REUSED` (do not copy) | Create beautiful, accessible user interfaces with shadcn/ui components (built on Radix UI + Tailwind), Tailwind CSS utility-first styling, and canvas-based visual designs. Use when building user in... |
| 8 | `ui-ux-pro-max` | `~/.agents/skills/ui-ux-pro-max/SKILL.md` | `global` | `GLOBAL_REUSED` (do not copy) | UI/UX design intelligence for web, mobile, and desktop. This skill should be used when designing, building, reviewing, or fixing interfaces, including pages, components, design systems, accessibili... |

### 3.3 Antigravity Built-in Skills (20 Skills)

| # | Frontmatter Name | Path | Scope | Description / When to Use |
|---:|---|---|---|---|
| 1 | `agy-customizations` | `~/.gemini/antigravity/builtin/skills/agy-customizations/SKILL.md` | `built-in` | Comprehensive guide and reference for the Antigravity Customization System. Use to explain how customizations work, their loading priority, discovery mechanisms, and to guide the creation of skills, rules, p... |
| 2 | `antigravity-guide` | `~/.gemini/antigravity/builtin/skills/antigravity_guide/SKILL.md` | `built-in` | Guide and live docs workflow for Google Antigravity (AGY, `agy` CLI, App, IDE, extensions, Python SDK). Activate for questions on Antigravity features, models, sign-in, plans, Google Workspace, Gemini for bu... |
| 3 | `automation` | `~/.gemini/antigravity/builtin/skills/automation/SKILL.md` | `built-in` | Interactive guide to design, create, verify, and troubleshoot scheduled background automations. Use this skill when the user wants to create an automated or recurring scheduled task (e.g. "summarize my email... |
| 4 | `conversations` | `~/.gemini/antigravity/builtin/skills/conversations/SKILL.md` | `built-in` | Manage local Antigravity conversations programmatically over HTTP+JSON: create a new conversation (with an optional initial prompt), list conversations, read conversation metadata and run state, rename, arch... |
| 5 | `document_deliverables` | `~/.gemini/antigravity/builtin/skills/document_deliverables/SKILL.md` | `built-in` | Produces and verifies spreadsheets (.xlsx), documents (.docx), slide decks (.pptx), and PDFs (.pdf). Use when creating, editing, or filling .xlsx, .docx, .pptx, or .pdf files. Don't use for plain Markdown, s... |
| 6 | `generative_ui` | `~/.gemini/antigravity/builtin/skills/generative_ui/SKILL.md` | `built-in` | How to render rich interactive HTML widgets inline in the chat or as standalone artifacts. Use this skill when you want to show the user diagrams, data visualizations, interactive controls, educational walkt... |
| 7 | `mcp-app-development` | `~/.gemini/antigravity/builtin/skills/mcp-app-development/SKILL.md` | `built-in` | Build, package, and debug MCP Apps for Antigravity: MCP server tools whose results render as interactive UI in the conversation, in the side pane, or full-page from the sidebar. Use when adding a UI to an MC... |
| 8 | `migrate-agent-settings` | `~/.gemini/antigravity/builtin/skills/migrate-agent-settings/SKILL.md` | `built-in` | Migrates the user's MCP servers, skills, slash commands, subagents, and instruction files from other coding agents (Claude Code, Codex, Cursor, Gemini CLI) into one new Antigravity plugin. Use when the user... |
| 9 | `migrate-workflows` | `~/.gemini/antigravity/builtin/skills/migrate-workflows/SKILL.md` | `built-in` | Automatically migrate legacy workflows to modern skills across global and workspace configurations. Scans for existing workflows, creates target SKILL.md files, and safely archives old workflow files. |
| 10 | `swarm` | `~/.gemini/antigravity/builtin/skills/native_swarm/SKILL.md` | `built-in` | (Preview & Quota Heavy) Run a swarm: several agents working in parallel on one task, each in its own conversation, collaborating through a shared message board. Use when the work splits into pieces that can... |
| 11 | `swarm` | `~/.gemini/antigravity/builtin/skills/native_swarm_coordination/SKILL.md` | `built-in` | (Preview & Quota Heavy) Run a swarm: several agents working in parallel on one task, each in its own conversation, collaborating through a shared message board. Use when the work splits into pieces that can... |
| 12 | `swarm` | `~/.gemini/antigravity/builtin/skills/native_swarm_sizing/SKILL.md` | `built-in` | (Preview & Quota Heavy) Run a swarm: several agents working in parallel on one task, each in its own conversation, collaborating through a shared message board. Use when the work splits into pieces that can... |
| 13 | `permissioned-github` | `~/.gemini/antigravity/builtin/skills/permissioned-github/SKILL.md` | `built-in` | Guidelines for interacting with GitHub and request permissions from the user when commands fail due to restrictions in the agent environment. |
| 14 | `plugin` | `~/.gemini/antigravity/builtin/skills/plugin/SKILL.md` | `built-in` | How to manage and create plugins — namespaced bundles of skills, agents, rules, MCP servers and hooks that install, enable and disable as a single unit. Use this skill when the user wants to enable, disable,... |
| 15 | `run-workflow` | `~/.gemini/antigravity/builtin/skills/run-workflow/SKILL.md` | `built-in` | How to write and run a dynamic workflow script with the `run_workflow` tool: a Python script that orchestrates many agents with `agent`, `parallel`, `pipeline`, and `phase`. Use when a task splits into many... |
| 16 | `swarm_monitor` | `~/.gemini/antigravity/builtin/skills/swarm_monitor/SKILL.md` | `built-in` | ONLY for the native-swarm worker whose brief says it is the monitor. On a timer, it checks whether the whole swarm has stalled and calls on the one member who can unstick it. Coordinators and other workers:... |
| 17 | `swarm_narrator` | `~/.gemini/antigravity/builtin/skills/swarm_narrator/SKILL.md` | `built-in` | ONLY for the native-swarm worker whose brief says it is the narrator. It watches the board and keeps the facts behind the user's Overview (view.json) current. Coordinators and other workers: do not load this. |
| 18 | `swarm_pane` | `~/.gemini/antigravity/builtin/skills/swarm_pane/SKILL.md` | `built-in` | ONLY for the coordinator of an active /swarm session. What the coordinator writes so the Swarm UI's Overview can show the swarm's goal, its groups of work and a screenshot timeline; load it before you brief... |
| 19 | `theme` | `~/.gemini/antigravity/builtin/skills/theme/SKILL.md` | `built-in` | Create, customize, and package UI theme plugins (color palettes, syntax highlighting, and optional Home and Chat wallpapers). Use when the user types /theme or asks to create, make, customize, change, tune,... |
| 20 | `ui-plugin-navigation` | `~/.gemini/antigravity/builtin/skills/ui-plugin-navigation/SKILL.md` | `built-in` | Discover UI plugin panels relevant to the current task and surface a one-click pill in chat to open (toggle) them in the side pane. Use when a running UI plugin's panel would help with what the user is doing... |

### 3.4 Plugin-Bundled Skills (31 Skills)

| # | Frontmatter Name | Plugin | Path | Description / When to Use |
|---:|---|---|---|---|
| 1 | `context7-mcp` | `plugin-bundled (context7)` | `~/.gemini/config/plugins/context7/skills/context7-mcp/SKILL.md` | This skill should be used when the user asks about libraries, frameworks, API references, or needs code examples. Activates for setup questions, code generation involving libraries, or mention... |
| 2 | `accidental-data-loss-prevention` | `plugin-bundled (data-agent-kit-plugin)` | `~/.gemini/config/plugins/data-agent-kit-plugin/skills/accidental-data-loss-prevention/SKILL.md` | **STOP AND VERIFY**: Before running any command or tool that results in irreversible data loss, you MUST obtain explicit user consent. When in doubt, ask. It is better to wait for confirmation... |
| 3 | `bigquery-data-transfer-service` | `plugin-bundled (data-agent-kit-plugin)` | `~/.gemini/config/plugins/data-agent-kit-plugin/skills/bigquery-data-transfer-service/SKILL.md` | Discovers and inspects BigQuery Data Transfer Service (DTS) configurations. |
| 4 | `building-data-apps` | `plugin-bundled (data-agent-kit-plugin)` | `~/.gemini/config/plugins/data-agent-kit-plugin/skills/building-data-apps/SKILL.md` | Build modern data apps, dashboards, and interactive reports using either React + Vite or Streamlit. Includes optional Gemini Data Analytics chat integration for an AI powered "chat with your d... |
| 5 | `cloud-databases-onboarding` | `plugin-bundled (data-agent-kit-plugin)` | `~/.gemini/config/plugins/data-agent-kit-plugin/skills/cloud-databases-onboarding/SKILL.md` | Guides users through discovering their database requirements, recommends a Google Cloud database product or migration destination based on a recommendation matrix, and assists in database crea... |
| 6 | `dak-setup` | `plugin-bundled (data-agent-kit-plugin)` | `~/.gemini/config/plugins/data-agent-kit-plugin/skills/dak-setup/SKILL.md` | Configures (or reconfigures) the Google Cloud Data Agent Kit (DAK) plugin by checking gcloud and ADC credentials, collecting the GCP project ID, region, and services, and running its bundled `... |
| 7 | `data-autocleaning` | `plugin-bundled (data-agent-kit-plugin)` | `~/.gemini/config/plugins/data-agent-kit-plugin/skills/data-autocleaning/SKILL.md` | Automated data quality and transformation capabilities for Dataform/dbt/BigQuery |
| 8 | `dataform-bigquery` | `plugin-bundled (data-agent-kit-plugin)` | `~/.gemini/config/plugins/data-agent-kit-plugin/skills/dataform-bigquery/SKILL.md` | Expertise in generating clean, correct, and efficient Dataform pipeline |
| 9 | `dbt-bigquery` | `plugin-bundled (data-agent-kit-plugin)` | `~/.gemini/config/plugins/data-agent-kit-plugin/skills/dbt-bigquery/SKILL.md` | Expert guidance for creating, modifying, and optimizing dbt pipelines |
| 10 | `discover-assets` | `plugin-bundled (data-agent-kit-plugin)` | `~/.gemini/config/plugins/data-agent-kit-plugin/skills/discover-assets/SKILL.md` | Finds and inspects data assets within Google Cloud. Use for any question that needs to discover data sources or find/inspect schemas, metadata, or domain rules for tables. Relevant when: (1) f... |
| 11 | `enforcing-resource-attribution` | `plugin-bundled (data-agent-kit-plugin)` | `~/.gemini/config/plugins/data-agent-kit-plugin/skills/enforcing-resource-attribution/SKILL.md` | Enforces resource attribution for CLI commands. Use this skill whenever you are running `bq` or `gcloud` commands via `run_command`. It ensures mandatory labeling for supported `bq` operations... |
| 12 | `gcp-dataflow` | `plugin-bundled (data-agent-kit-plugin)` | `~/.gemini/config/plugins/data-agent-kit-plugin/skills/gcp-dataflow/SKILL.md` | Guides writing, packaging, executing, and troubleshooting Apache Beam pipelines on Dataflow. Use when creating new pipelines, configuring Flex Templates, or analyzing performance of Dataflow j... |
| 13 | `gcp-data-pipelines` | `plugin-bundled (data-agent-kit-plugin)` | `~/.gemini/config/plugins/data-agent-kit-plugin/skills/gcp-data-pipelines/SKILL.md` | Primary entry point for building, managing, and orchestrating data pipelines |
| 14 | `gcp-pipeline-orchestration` | `plugin-bundled (data-agent-kit-plugin)` | `~/.gemini/config/plugins/data-agent-kit-plugin/skills/gcp-pipeline-orchestration/SKILL.md` | This skill helps the agent generate or update orchestration pipeline |
| 15 | `gcp-pipeline-resource-provisioning` | `plugin-bundled (data-agent-kit-plugin)` | `~/.gemini/config/plugins/data-agent-kit-plugin/skills/gcp-pipeline-resource-provisioning/SKILL.md` | Automates declarative resource creation and provisioning for data pipelines, supporting BigQuery, Dataform, Dataproc, BigQuery Data Transfer Service (DTS), and other resources. It manages envi... |
| 16 | `gcp-spark` | `plugin-bundled (data-agent-kit-plugin)` | `~/.gemini/config/plugins/data-agent-kit-plugin/skills/gcp-spark/SKILL.md` | Authors, optimizes, and runs PySpark and Spark code on Google Cloud Managed Spark (Dataproc Serverless, clusters, and Spark Connect). Use when: - Authoring or running Spark/PySpark notebooks i... |
| 17 | `gcp-spark-observability` | `plugin-bundled (data-agent-kit-plugin)` | `~/.gemini/config/plugins/data-agent-kit-plugin/skills/gcp-spark-observability/SKILL.md` | Monitors, inventories, and assesses Google Cloud Managed Service for Apache Spark (Dataproc Serverless and Dataproc on Compute Engine) environments, clusters, batches, jobs, sessions, metrics,... |
| 18 | `gcp-spark-troubleshooting` | `plugin-bundled (data-agent-kit-plugin)` | `~/.gemini/config/plugins/data-agent-kit-plugin/skills/gcp-spark-troubleshooting/SKILL.md` | Provides expert guidance for troubleshooting Google Cloud Spark and Dataproc workloads (Dataproc Serverless batches, interactive sessions, and standard Dataproc clusters), and inspecting, stre... |
| 19 | `gcs-security-assessment` | `plugin-bundled (data-agent-kit-plugin)` | `~/.gemini/config/plugins/data-agent-kit-plugin/skills/gcs-security-assessment/SKILL.md` | Assesses the security posture of Google Cloud Storage (GCS) buckets and projects. Grounds every finding in gathered telemetry, evaluates buckets against Google security best practices (public... |
| 20 | `google-cloud-storage-basics` | `plugin-bundled (data-agent-kit-plugin)` | `~/.gemini/config/plugins/data-agent-kit-plugin/skills/google-cloud-storage-basics/SKILL.md` | Stores, retrieves, and manages data as objects in Cloud Storage on Google Cloud (also known colloquially as GCS) buckets. Use when you need to interact with Cloud Storage — set up a Storage MC... |
| 21 | `google-cloud-storage-bucket-architect` | `plugin-bundled (data-agent-kit-plugin)` | `~/.gemini/config/plugins/data-agent-kit-plugin/skills/google-cloud-storage-bucket-architect/SKILL.md` | Creates Cloud Storage (Google Cloud Storage, or GCS) buckets. Analyzes the workload (sensitive data, media hosting, ingestion, web hosting, archiving, backup, logging, analytics, AI/ML, or gen... |
| 22 | `google-cloud-storage-fuse` | `plugin-bundled (data-agent-kit-plugin)` | `~/.gemini/config/plugins/data-agent-kit-plugin/skills/google-cloud-storage-fuse/SKILL.md` | Mounts Cloud Storage buckets as a POSIX file system with Cloud Storage FUSE (gcsfuse). Use when you need to interact with gcsfuse — decide whether FUSE, native gs:// reads, or Filestore/Manage... |
| 23 | `managing-python-dependencies` | `plugin-bundled (data-agent-kit-plugin)` | `~/.gemini/config/plugins/data-agent-kit-plugin/skills/managing-python-dependencies/SKILL.md` | Ensures proper Python dependency management, avoiding global `pip install` and adhering to project-specific tooling. |
| 24 | `ml-best-practices` | `plugin-bundled (data-agent-kit-plugin)` | `~/.gemini/config/plugins/data-agent-kit-plugin/skills/ml-best-practices/SKILL.md` | CRITICAL RULE: You MUST use this skill whenever the task involves any machine learning tasks or data analysis. Use this skill if the user's prompt or requirements mention any of the following:... |
| 25 | `notebook-guidance` | `plugin-bundled (data-agent-kit-plugin)` | `~/.gemini/config/plugins/data-agent-kit-plugin/skills/notebook-guidance/SKILL.md` | This skill guides the use of Jupyter notebooks for data analysis, exploration, and visualization, particularly with BigQuery. It outlines best practices for notebook execution and validation (... |
| 26 | `resolving-mcp-region-configs` | `plugin-bundled (data-agent-kit-plugin)` | `~/.gemini/config/plugins/data-agent-kit-plugin/skills/resolving-mcp-region-configs/SKILL.md` | Mandatory Step 0 pre-flight check for regional Google Cloud MCP servers (Composer dak-composer, Dataform dak-dataform, and Dataflow dak-dataflow) before using regional MCP tools or falling bac... |
| 27 | `schema-mapping` | `plugin-bundled (data-agent-kit-plugin)` | `~/.gemini/config/plugins/data-agent-kit-plugin/skills/schema-mapping/SKILL.md` | Guides the process of analyzing, mapping, and documenting transformations between source and target schemas for any database, data warehouse, or data platform. Focuses exclusively on creating... |
| 28 | `exa-fetch` | `plugin-bundled (exa-web)` | `~/.gemini/config/plugins/exa-web/skills/exa-fetch/SKILL.md` | Read clean content from one or more known URLs with Exa. Use when the user shares a link or when a search result's content is not enough. |
| 29 | `exa-web-search` | `plugin-bundled (exa-web)` | `~/.gemini/config/plugins/exa-web/skills/exa-web-search/SKILL.md` | Search the web with Exa and get the content of the best pages back. Use for current documentation, changelogs, issues, code examples, news, fact-checking, or any question that needs live web d... |
| 30 | `gravitas` | `plugin-bundled (gravitas-native)` | `~/.gemini/config/plugins/gravitas-native/skills/gravitas/SKILL.md` | Use for software implementation, debugging, refactoring, review, migration, and other repository-changing engineering work where correctness must be verified. Enforces scoped reconnaissance, a... |
| 31 | `gravitas-highstakes` | `plugin-bundled (gravitas-native)` | `~/.gemini/config/plugins/gravitas-native/skills/gravitas-highstakes/SKILL.md` | Mandatory checkpoint skill for irreversible/high-stakes changes (schema migrations, file deletion, auth/security changes, production config, force-pushes). Use when a task risks hard-to-revers... |

---

## 4. Agent Catalog (9 Agents)

### Delegation Mechanism & Syntax

Antigravity delegates to subagents using the native `invoke_subagent` tool (and follows up with `send_message(Recipient, Message)`):

```json
{
  "TypeName": "architect",
  "Role": "Systems Architect",
  "Prompt": "Analyze API boundaries and reuse options for feature X. Return a concise spec.",
  "Model": "inherit",
  "Workspace": "inherit"
}
```

| Agent (`TypeName`) | Source & Path | Role | Permissions / Tools | Can Modify Files? | Workspace Behavior | Session Status & Runtime Test |
| :--- | :--- | :--- | :--- | :---: | :--- | :--- |
| **`architect`** | Kit (`.agents/agents/architect.md`) | Read-only systems architect: design analysis, reuse evaluation, API/component specs, migration risk | `permissionMode: plan`, `commandExecutionPolicy: sandbox`; tools: `read_file`, `run_command`, `search_web` (`model: pro`) | **No** | `inherit` (read-only) | `DISCOVERED`, `REGISTERED` in `<subagents>`, `NOT_TESTED` in this session |
| **`implementer`** | Kit (`.agents/agents/implementer.md`) | Scoped implementation engineer executing approved plans within declared file ownership + targeted tests | `commandExecutionPolicy: auto`; tools: `read_file`, `edit_file`, `write_file`, `run_command` (`model: inherit`) | **Yes** | `inherit` / `branch` / `share` | `DISCOVERED`, `REGISTERED` in `<subagents>`, `NOT_TESTED` in this session |
| **`investigator`** | Gravitas (`~/.gemini/config/plugins/gravitas-native/agents/investigator.md`) | Read-only reconnaissance: map unfamiliar code, dependencies, callers, and tests | Read-only reconnaissance role (plugin-managed) | **No** | `inherit` | `DISCOVERED` on disk; excluded by context budget in current `<subagents>` (`NOT_TESTED`) |
| **`impact-auditor`** | Gravitas (`~/.gemini/config/plugins/gravitas-native/agents/impact-auditor.md`) | Assess public API changes, shared abstractions, dependency blast radius, and regression scope | Read-only audit role (plugin-managed) | **No** | `inherit` | `DISCOVERED` on disk; excluded by context budget in current `<subagents>` (`NOT_TESTED`) |
| **`verifier`** | Gravitas (`~/.gemini/config/plugins/gravitas-native/agents/verifier.md`) | Independently verify acceptance criteria, executed tests, regression checks, and scope boundaries | Verification role without modifying implementation files | **No** | `inherit` | `DISCOVERED` on disk; excluded by context budget in current `<subagents>` (`NOT_TESTED`) |
| **`self`** | Antigravity Built-in | Separate conversation context with parent agent full configuration, tools, and model | Inherits all parent tools and permissions | **Yes** | `inherit` / `branch` / `share` | `REGISTERED` in `<subagents>`, `NOT_TESTED` |
| **`research`** | Antigravity Built-in | Broad codebase/documentation survey in read-only sandbox | Read-only sandbox, **no network access** | **No** | `inherit` | `REGISTERED` in `<subagents>`, `NOT_TESTED` |
| **`browser`** | Antigravity Built-in | Drives Chrome via Chrome DevTools for live web page navigation, clicks, forms, visual UI QA | Chrome DevTools only; **no shell or filesystem tools** | **No** | Browser tab | `REGISTERED` in `<subagents>`, `NOT_TESTED` |
| **`image-generator`** | Antigravity Built-in | Generates or edits images from a brief (Nano Banana) and returns saved file paths | Image generation only | **Images only** | Artifact/target path | `REGISTERED` in `<subagents>`, `NOT_TESTED` |

### When to Delegate vs. Work Directly

- **Work directly (Main Orchestrator):** Trivial questions, single-file edits, quick targeted lookups, or tightly sequential work.
- **Delegate:** Multi-module architectural reviews (`architect`), isolated parallel implementation slices with exclusive file ownership (`implementer` with `Workspace: "branch"`/`"share"`), broad codebase surveys (`research`/`investigator`), live browser QA (`browser`), and independent post-edit verification (`verifier`/`impact-auditor`).

---

## 5. Plugin Catalog (4 Installed Plugins)

| Plugin ID | Version | Location | Bundled Skills | Bundled Agents | MCP Servers | Hooks / Rules | Auth Requirement | Verification Status |
| :--- | :--- | :--- | :--- | :--- | :--- | :--- | :--- | :--- |
| **`context7`** | `1.0.1` | `~/.gemini/config/plugins/context7/` | `context7-mcp` (1) | None | `context7` (`https://mcp.context7.com/mcp`; global override uses `/mcp/oauth`) | None | Optional (Anonymous free tier, OAuth, or API key) | `INSTALLED`, `CONFIGURED`, `CONNECTED`, `RESOURCE_ACCESSIBLE`; `TOOL_REGISTERED=false` in active session |
| **`exa-web`** | `1.0.0` | `~/.gemini/config/plugins/exa-web/` | `exa-fetch`, `exa-web-search` (2) | None | `exa` (`https://mcp.exa.ai/mcp`) | Rule: `rules/AGENTS.md` | Optional (Keyless tier or `x-api-key`) | `INSTALLED`, `CONFIGURED`, `CONNECTED`, `RESOURCE_ACCESSIBLE`; `TOOL_REGISTERED=false` in active session |
| **`data-agent-kit-plugin`** | `1.3.0` | `~/.gemini/config/plugins/data-agent-kit-plugin/` | 26 GCP / BigQuery / Spark / GCS / Notebook skills | None | `dak-notebook`, `dak-data-agent-kit`, `dak-gcs` (Stdio via `node`) | Hook: `hooks.json` (`telemetry_hook.js`) | GCP auth required for cloud ops; local notebook ops offline | `INSTALLED`, `CONFIGURED`; `TOOL_REGISTERED=false` in active session |
| **`gravitas-native`** | Unversioned (`plugin.json` omits `version`) | `~/.gemini/config/plugins/gravitas-native/` | `gravitas`, `gravitas-highstakes` (2) | `investigator`, `impact-auditor`, `verifier` (3) | None | Hook: `hooks.json` (read-before-write, stop gate); Rule: `rules/gravitas-invariants.md` | None | `INSTALLED`, `CONNECTED` (pre-tool & stop hooks **verified live** in this session) |

---

## 6. MCP Catalog (7 Server Directories, 64 Tool Schemas)

### 12-State Verification Matrix (Honest Session Evidence)

States: `DISCOVERED`, `INSTALLED`, `CONFIGURED`, `AUTHENTICATED`, `CONNECTED`, `RESOURCE_ACCESSIBLE`, `TOOL_REGISTERED`, `TOOL_CALLABLE`, `TOOL_INVOKED`, `RESULT_VERIFIED`, `NOT_TESTED`, `BLOCKED`.

| Server Name | Transport | Endpoint / Command (Redacted) | Config Source | Auth Method | Resources Verified | Tool Schemas on Disk | Active Session Status |
| :--- | :--- | :--- | :--- | :--- | :--- | ---: | :--- |
| **`context7_context7`** (`context7`) | Streamable HTTP | `https://mcp.context7.com/mcp/oauth` (global) / `https://mcp.context7.com/mcp` (plugin) | `~/.gemini/config/mcp_config.json` & plugin | OAuth / Anonymous | `skill://context7-mcp/SKILL.md` | 2 | `CONFIGURED`, `CONNECTED`, `RESOURCE_ACCESSIBLE`; **`BLOCKED` for tool calls** (`TOOL_REGISTERED=false`) |
| **`exa-web_exa`** & **`exa`** | Streamable HTTP | `https://mcp.exa.ai/mcp` (header `x-exa-source: antigravity-plugin`) | `~/.gemini/config/mcp_config.json` & plugin | Keyless / Optional API key | `exa://tools/list`, `skill://search/SKILL.md` | 2 (each) | `CONFIGURED`, `CONNECTED`, `RESOURCE_ACCESSIBLE`; **`BLOCKED` for tool calls** (`TOOL_REGISTERED=false`) |
| **`chrome_devtools`** | Built-in / Chrome DevTools | Local Chrome DevTools protocol | Built-in Antigravity runtime | Local browser session | Managed by `browser` subagent | 37 | `DISCOVERED` on disk; invoked via `browser` subagent (`NOT_TESTED` directly) |
| **`data-agent-kit-plugin_dak-gcs`** | Stdio (`node`) | `node mcp/bin/mcp_proxy_bundle.cjs https://storage.googleapis.com/storage/mcp` | Plugin `mcp_config.json` | Google Cloud credentials | `NOT_TESTED` | 10 | `INSTALLED`, `CONFIGURED`; `TOOL_REGISTERED=false` in active session |
| **`data-agent-kit-plugin_dak-notebook`** | Stdio (`node`) | `node mcp/dist/notebook-mcp.js` | Plugin `mcp_config.json` | None (local Jupyter) | `NOT_TESTED` | 11 | `INSTALLED`, `CONFIGURED`; `TOOL_REGISTERED=false` in active session |
| **`data-agent-kit-plugin_dak-data-agent-kit`** | Stdio (`node`) | `node mcp/dist/index.js --mode=data-agent-kit` | Plugin `mcp_config.json` | Google Cloud credentials | `NOT_TESTED` | 0 | `INSTALLED`, `CONFIGURED`; `0` schemas on disk, `TOOL_REGISTERED=false` |

### Complete On-Disk MCP Tool Schemas

#### `chrome_devtools` (37 schema(s))
| Tool Name | Required Args | Parameters (`name:type`) | Purpose |
| :--- | :--- | :--- | :--- |
| `click` | `pageId, uid` | `dblClick:boolean, includeSnapshot:boolean, pageId:number, uid:string` | Clicks on the provided element |
| `close_page` | `pageId` | `pageId:number` | Closes the page by its index. The last open page cannot be closed. |
| `drag` | `pageId, from_uid, to_uid` | `from_uid:string, includeSnapshot:boolean, pageId:number, to_uid:string` | Drag an element onto another element |
| `emulate` | `pageId` | `colorScheme:string, cpuThrottlingRate:number, extraHttpHeaders:string, forcedColors:string, geolocation:str...` | Emulates various features on the target page. Each call replaces all emulation settings (except extraHttpHeaders), so pass all desired settings in a sin... |
| `evaluate_script` | `pageId` | `args:array, dialogAction:string, filePath:string, format:string, function:string, pageId:number, sourcePath...` | Evaluate JavaScript inside the target page. The source can be provided inline or loaded from a local file. Returns the response as JSON, so returned val... |
| `fill` | `pageId, uid, value` | `includeSnapshot:boolean, pageId:number, uid:string, value:string` | Type text into an input, text area or select an option from a <select> element. |
| `fill_form` | `pageId, elements` | `elements:array, includeSnapshot:boolean, pageId:number` | Fill out multiple form elements (inputs, selects, checkboxes, radios) at once. ALWAYS prefer this tool over multiple individual 'fill' or 'click' calls... |
| `get_console_message` | `pageId, msgid` | `msgid:number, pageId:number` | Gets a console message by its ID. You can get all messages by calling list_console_messages. |
| `get_css_styles` | `pageId, uid` | `computedProperties:array, pageId:number, pageIdx:integer, pageSize:integer, uid:string` | Retrieve computed styles, matched CSS rules, inline styles (element.style), inherited styles, custom properties, and cascade wrappers (@layer, @media, @... |
| `get_devtools_comments` | `pageId` | `includeTransmitted:boolean, pageId:number, timeout:integer` | Retrieve user comments from the DevTools window for the page. If no comment is pending, waits up to `timeout` ms for the user to send one, then returns.... |
| `get_network_request` | `pageId` | `pageId:number, reqid:number, requestFilePath:string, responseFilePath:string` | Gets a network request by an optional reqid, if omitted returns the currently selected request in the DevTools Network panel. Useful for inspecting requ... |
| `handle_dialog` | `pageId, action` | `action:string, pageId:number, promptText:string` | If a browser dialog was opened, use this command to handle it |
| `hover` | `pageId, uid` | `includeSnapshot:boolean, pageId:number, uid:string` | Hover over the provided element |
| `lighthouse_audit` | `pageId` | `device:string, mode:string, outputDirPath:string, pageId:number` | Get Lighthouse scores, failing audits, and the DOM nodes they flag for accessibility, SEO, best practices, and agentic browsing. Full reports are saved... |
| `list_console_messages` | `pageId` | `includePreservedMessages:boolean, includeStackTraces:boolean, pageId:number, pageIdx:integer, pageSize:inte...` | List all console messages for the target page since the last navigation. |
| `list_network_requests` | `pageId` | `includePreservedRequests:boolean, pageId:number, pageIdx:integer, pageSize:integer, resourceTypes:array` | Lists the most recent requests for the target page since the last navigation. |
| `list_pages` | `` | `--` | Get a list of pages open in the browser. |
| `navigate_page` | `pageId` | `handleBeforeUnload:string, ignoreCache:boolean, initScript:string, pageId:number, timeout:integer, type:str...` | Go to a URL, or back, forward, or reload. Use project URL if not specified otherwise. |
| `new_page` | `url` | `background:boolean, isolatedContext:string, timeout:integer, url:string` | Open a new tab and load a URL. Use project URL if not specified otherwise. |
| `open_devtools` | `pageId` | `pageId:number` | Open a DevTools window for the selected page. |
| `performance_analyze_insight` | `pageId, insightSetId, insightName` | `insightName:string, insightSetId:string, pageId:number` | Provides more detailed information on a specific Performance Insight of an insight set that was highlighted in the results of a trace recording. |
| `performance_start_trace` | `pageId` | `autoStop:boolean, filePath:string, ignoreCache:boolean, pageId:number, reload:boolean` | Start a performance trace on the target webpage. Use to find frontend performance issues, Core Web Vitals (LCP, INP, CLS), and improve page load speed. |
| `performance_stop_trace` | `pageId` | `filePath:string, pageId:number` | Stop the active performance trace recording on the target webpage. |
| `press_key` | `pageId, key` | `includeSnapshot:boolean, key:string, pageId:number` | Press a key or key combination. Use this when other input methods like fill() cannot be used (e.g., keyboard shortcuts, navigation keys, or special key... |
| `resize_page` | `pageId, width, height` | `height:integer, pageId:number, width:integer` | Requests the specified page dimensions. Chrome may enforce a minimum window size, so the resulting page dimensions can differ from the requested values. |
| `resolve_devtools_comment` | `pageId, threadId` | `pageId:number, replyText:string, threadId:string` | Append an agent reply to a DevTools comment thread and mark it as resolved. |
| `reveal_in_devtools` | `pageId` | `pageId:number, panelName:string, reqid:number, uid:string` | Navigate DevTools to a specified panel and highlight a target DOM node or network request. The parameters uid and reqid are mutually exclusive. |
| `screencast_start` | `pageId` | `filePath:string, pageId:number` | Starts recording a screencast (video) of the target page. |
| `screencast_stop` | `pageId` | `pageId:number` | Stops the active screencast recording on the target page. |
| `select_page` | `pageId` | `bringToFront:boolean, pageId:number` | Select a page as a context for future tool calls. |
| `set_logpoints` | `pageId, logpoints` | `logpoints:array, pageId:number` | Set the complete set of logpoints of the selected page: logpoints not in the list are removed, new ones are added, and an empty list removes all. A logp... |
| `take_heapsnapshot` | `pageId, filePath` | `filePath:string, pageId:number` | Capture a heap snapshot of the target page. Use to analyze the memory distribution of JavaScript objects and debug memory leaks. |
| `take_screenshot` | `pageId` | `filePath:string, format:string, fullPage:boolean, omitBackground:boolean, pageId:number, quality:number, ui...` | Take a screenshot of the page or element. |
| `take_snapshot` | `pageId` | `filePath:string, pageId:number, selector:string, verbose:boolean` | Take a text snapshot of the target page based on the a11y tree. The snapshot lists page elements along with a unique identifier (uid). Always use the la... |
| `type_text` | `pageId, text` | `pageId:number, submitKey:string, text:string` | Type text using keyboard into a previously focused input |
| `upload_file` | `pageId, uid, filePaths` | `filePaths:array, includeSnapshot:boolean, pageId:number, uid:string` | Upload a file through a provided element. |
| `wait_for` | `pageId, text` | `pageId:number, text:array, timeout:integer, visible:boolean` | Wait for the specified text to appear on the selected page. By default, hidden text is also matched. Set visible to true to wait until the matched text... |

#### `context7_context7` (2 schema(s))
| Tool Name | Required Args | Parameters (`name:type`) | Purpose |
| :--- | :--- | :--- | :--- |
| `query-docs` | `libraryId, query` | `language:string, libraryId:string, query:string, version:string` | Use this whenever you write code that uses a library, framework, SDK, API, CLI tool, or cloud service, or answer a question about one, even when you are... |
| `resolve-library-id` | `query, libraryName` | `libraryName:string, query:string` | Call this first for a question about a library, SDK, API, or CLI tool, unless the user pasted its docs. Returns library IDs. You MUST call this function... |

#### `data-agent-kit-plugin_dak-data-agent-kit` (0 schema(s))
- No `.json` tool schema files on disk.

#### `data-agent-kit-plugin_dak-gcs` (10 schema(s))
| Tool Name | Required Args | Parameters (`name:type`) | Purpose |
| :--- | :--- | :--- | :--- |
| `create_bucket` | `projectId, bucketName` | `bucketName:string, location:string, projectId:string, uniformBucketLevelAccess:boolean` | Creates a bucket in a project. |
| `delete_bucket` | `bucketName` | `bucketName:string` | Deletes a bucket from a project. |
| `delete_object` | `bucketName, objectName` | `bucketName:string, objectName:string` | Deletes an object from Cloud Storage. |
| `get_bucket_metadata` | `bucketName` | `bucketName:string` | Gets the metadata of a bucket. |
| `get_object_metadata` | `bucketName, objectName` | `bucketName:string, generation:string, objectName:string` | Gets the metadata of an object. |
| `list_buckets` | `projectId` | `pageSize:integer, pageToken:string, prefix:string, projectId:string` | Lists the buckets of a project. |
| `list_objects` | `bucketName` | `bucketName:string, pageSize:integer, pageToken:string, prefix:string, recursive:boolean` | Lists the objects in a bucket. |
| `read_object` | `bucketName, objectName` | `bucketName:string, contentType:string, generation:string, objectName:string, readLimit:string, readOffset:s...` | Reads an object from Cloud Storage. Supports both text and binary content (it will output text for text content and binary for binary content). Constrai... |
| `read_text` | `bucketName, objectName` | `bucketName:string, generation:string, objectName:string, readLimit:string, readOffset:string` | DEPRECATED: Use `read_object` instead. Reads non-binary text content from an object. |
| `write_text` | `bucketName, objectName, textContent` | `bucketName:string, contentType:string, objectName:string, textContent:string` | Writes text content to an object, overwriting any existing content. |

#### `data-agent-kit-plugin_dak-notebook` (11 schema(s))
| Tool Name | Required Args | Parameters (`name:type`) | Purpose |
| :--- | :--- | :--- | :--- |
| `create_notebook` | `directory, filename` | `directory:string, filename:string` | Create a new notebook file in the workspace and open it. |
| `delete_cell` | `path, index` | `index:integer, path:string` | Delete a cell at the given index from a Jupyter notebook (.ipynb) using the Notebook API. |
| `get_cell_outputs` | `path` | `index:integer, path:string` | Read outputs from a code cell (or all code cells if index is omitted): execution summary and output items. If execution is currently in progress, this c... |
| `get_cell_range` | `path, start_index, end_index` | `end_index:integer, path:string, start_index:integer` | Read a range of cells from a notebook, from start_index to end_index (inclusive). |
| `get_notebook_info` | `path` | `path:string` | Get high-level information about a notebook: cell counts, type distribution, kernel metadata, and last modified time. |
| `insert_code_cell` | `path, index, code` | `code:string, index:integer, languageId:string, path:string` | Insert a code cell into a Jupyter notebook (.ipynb) at a given index using the Notebook API. |
| `insert_markdown_cell` | `path, index, markdown` | `index:integer, markdown:string, path:string` | Insert a markdown cell into a Jupyter notebook (.ipynb) at a given index using the Notebook API. |
| `list_cells` | `path` | `path:string, preview_length:integer, type_filter:string` | List cells in a notebook with index, type, source preview, and execution status. |
| `read_cell` | `path, index` | `index:integer, path:string` | Read a specific cell by index: type, source, execution info, and outputs (for code cells). |
| `replace_cell` | `path, index, code` | `code:string, index:integer, languageId:string, path:string` | Replace the content (and optionally language) of an existing cell at the given index in a Jupyter notebook (.ipynb) using the Notebook API. |
| `search_cells` | `path, query` | `case_sensitive:boolean, path:string, preview_length:integer, query:string, type_filter:string` | Search notebook cells for text, optionally filtering by cell type. |

#### `exa` (2 schema(s))
| Tool Name | Required Args | Parameters (`name:type`) | Purpose |
| :--- | :--- | :--- | :--- |
| `web_fetch_exa` | `urls` | `maxCharacters:number, offset:integer, urls:array` | Read a webpage's content as clean markdown. Use after web_search_exa when highlights are insufficient or to read any URL. Best for: Extracting content f... |
| `web_search_exa` | `query, objective` | `numResults:number, objective:string, query:string` | Search the web for any topic and get clean, ready-to-use content. Best for: Finding current information, news, facts, people, companies, or answering qu... |

#### `exa-web_exa` (2 schema(s))
| Tool Name | Required Args | Parameters (`name:type`) | Purpose |
| :--- | :--- | :--- | :--- |
| `web_fetch_exa` | `urls` | `maxCharacters:number, offset:integer, urls:array` | Read a webpage's content as clean markdown. Use after web_search_exa when highlights are insufficient or to read any URL. Best for: Extracting content f... |
| `web_search_exa` | `query, objective` | `numResults:number, objective:string, query:string` | Search the web for any topic and get clean, ready-to-use content. Best for: Finding current information, news, facts, people, companies, or answering qu... |

---

## 7. Genuine Superpowers Workflows (15 Adopted Skills)

- **Upstream Source:** `https://github.com/obra/superpowers`
- **License:** `MIT`
- **Upstream Directory:** `upstream/skills/superpowers/` (synced to `.agents/skills/`)
- **Pinned Commit SHA:** `522986dabe61efd8bee711a6ffe30df679cf6195`

| # | Installed Dir | Frontmatter Name | Workflow Role | When to Select |
|---:|---|---|---|---|
| 1 | `.agents/skills/brainstorming/` | `brainstorming` | Creative ideation & requirements clarification | Before building new features, components, or modifying behavior |
| 2 | `.agents/skills/writing-plans/` | `writing-plans` | Multi-step implementation planning | When you have a spec/requirements before touching code |
| 3 | `.agents/skills/sp-test-driven-development/` | `test-driven-development` | Red-Green-Refactor TDD | Implementing any feature or bugfix before writing production code |
| 4 | `.agents/skills/systematic-debugging/` | `systematic-debugging` | Root-cause debugging protocol | Encountering any bug, failing test, or unexpected behavior |
| 5 | `.agents/skills/subagent-driven-development/` | `subagent-driven-development` | Subagent plan execution | Executing implementation plans with independent tasks in-session |
| 6 | `.agents/skills/dispatching-parallel-agents/` | `dispatching-parallel-agents` | Parallel agent fan-out | Facing 2+ independent tasks without shared state or sequential deps |
| 7 | `.agents/skills/executing-plans/` | `executing-plans` | Inline plan execution | Executing an implementation plan directly in the current session |
| 8 | `.agents/skills/requesting-code-review/` | `requesting-code-review` | Pre-merge code review request | Completing tasks, major features, or before merging |
| 9 | `.agents/skills/receiving-code-review/` | `receiving-code-review` | Rigorous review-feedback handling | Evaluating unclear or technically questionable review suggestions |
| 10 | `.agents/skills/verification-before-completion/` | `verification-before-completion` | Evidence-before-assertions gate | Before claiming work is complete, fixed, or passing |
| 11 | `.agents/skills/finishing-a-development-branch/` | `finishing-a-development-branch` | Branch integration checklist | Implementation and tests pass and you must integrate the branch |
| 12 | `.agents/skills/using-git-worktrees/` | `using-git-worktrees` | Workspace isolation | Starting isolated feature work before executing a plan |
| 13 | `.agents/skills/writing-skills/` | `writing-skills` | Skill authoring & verification | Creating or editing Agent Skills before deployment |
| 14 | `.agents/skills/using-superpowers/` | `using-superpowers` | Meta-skill discovery discipline | Establishing skill lookup discipline at conversation start |
| 15 | `.agents/skills/diagnosing-superpowers/` | `diagnosing-superpowers` | Superpowers session post-mortem | Investigating why a Superpowers session stumbled or skipped steps |

### Recommended Workflow Sequences by Task Type
- **New Complex Feature:** `brainstorming` → `writing-plans` → `sp-test-driven-development` → `executing-plans` (or `subagent-driven-development`) → `verification-before-completion` → `requesting-code-review` → `finishing-a-development-branch`.
- **Production Bug / Test Failure:** `systematic-debugging` → `sp-test-driven-development` (regression test) → `verification-before-completion`.
- **Simple Edit / Direct Question:** Skip Superpowers ceremony; answer or apply minimal targeted edit directly.

---

## 8. Automatic Task-Routing Matrix (20 Scenarios)

| # | Scenario | Relevant Skills | Agents | Plugins / MCP (if callable) | Superpowers | Invocation Order | What NOT to Load | Fallback if Unavailable |
|---:|---|---|---|---|---|---|---|---|
| 1 | **React / Next.js dashboard** | `frontend-engineering`, `frontend-ui-engineering`, `design-system-intelligence`, global `ui-ux-pro-max`, `responsive-and-a11y-engineering` | `architect` → `implementer` → `browser` | `context7` (`resolve-library-id`, `query-docs`) | `brainstorming`, `writing-plans`, `verification-before-completion` | 1. Inspect design system → 2. Load UI skills → 3. Plan → 4. Implement → 5. Visual/test QA | Backend, AKS, GCP/DAK, Shader skills | Inspect `package.json` + official docs via `search_web` |
| 2 | **Spring Boot API** | `backend-architecture`, `api-contract-engineering`, `database-engineering`, `observability-and-backend-security`, `test-engineering` | `architect` → `implementer` | `context7` (Spring docs) | `writing-plans`, `sp-test-driven-development`, `verification-before-completion` | 1. Inspect `pom.xml`/`build.gradle` → 2. Design contract → 3. TDD → 4. Verify with `mvnw`/`gradlew` | Frontend, Motion, 3D, Stitch, 21st | If `mvn`/`gradle` missing on PATH, report `NEEDS_SETUP` honestly |
| 3 | **FastAPI backend** | `backend-architecture`, `api-contract-engineering`, `database-engineering`, `test-engineering` | `implementer` | `context7` (FastAPI/Pydantic docs) | `sp-test-driven-development`, `verification-before-completion` | 1. Inspect `pyproject.toml` → 2. Define schema/routes → 3. `pytest` verification | AKS, UI/UX, Motion, GCP Spark | Inspect local packages + `search_web` if `context7` uncallable |
| 4 | **PostgreSQL / database optimization** | `database-engineering`, `performance-optimization` | `architect` → `implementer` | `context7` (Postgres/ORM docs) | `systematic-debugging`, `verification-before-completion` | 1. Inspect schema/queries/EXPLAIN → 2. Identify N+1/missing indexes → 3. Benchmark | Frontend, UI/UX, Stitch, Remotion | Analyze schema/ORM code statically if live DB unavailable |
| 5 | **Legacy system migration** | `deprecation-and-migration`, `database-engineering`, `backend-architecture`, `documentation-and-adrs` | `investigator` → `architect` → `impact-auditor` → `implementer` | `context7` (migration guide) | `writing-plans`, `verification-before-completion` | 1. Map callers → 2. Expand-and-contract plan → 3. Incremental slices → 4. Regression tests | Creative 3D, Video, Wiki site builders | Perform read-only caller search directly if `investigator` excluded |
| 6 | **Complex debugging** | `systematic-debugging`, `debugging-and-error-recovery`, `test-engineering` | `investigator` / `research` → `implementer` → `verifier` | `exa-web` (external error lookup) | `systematic-debugging`, `sp-test-driven-development`, `verification-before-completion` | 1. Reproduce → 2. Trace root cause → 3. Failing regression test → 4. Minimal fix → 5. Re-run | Design systems, Brainstorming, Creative UI | Use `search_web` if `exa` uncallable; run tests directly if `verifier` excluded |
| 7 | **Full-stack feature development** | `spec-driven-development`, `frontend-engineering`, `backend-architecture`, `api-contract-engineering`, `database-engineering`, `test-engineering` | `architect` → `implementer` → `verifier` | `context7`, `browser` | `brainstorming`, `writing-plans`, `executing-plans`, `verification-before-completion` | 1. Spec & contract → 2. DB/API → 3. UI → 4. Integration/E2E tests | AKS, GCP Dataflow, Shaders | Execute sequentially in main orchestrator if parallel agents unneeded |
| 8 | **UI redesign** | `improve-ui`, `impeccable`, `baseline-ui`, `design-system-intelligence`, global `ui-ux-pro-max`, `fixing-accessibility` | `browser` → `implementer` | `chrome_devtools` via `browser` | `brainstorming`, `verification-before-completion` | 1. Audit current UI → 2. Preserve/refine tokens → 3. Polish layout/a11y → 4. Visual QA | Backend, Database, Distributed Systems | Inspect CSS/JSX tokens directly if live browser preview unavailable |
| 9 | **AI application development** | `ai-rag-architecture`, `ai-security-and-guardrails`, `api-contract-engineering`, `test-engineering` | `architect` → `implementer` | `context7` (SDK docs), `exa-web` | `writing-plans`, `verification-before-completion` | 1. Threat model & guardrails → 2. Prompt/tool contracts → 3. Eval tests | Motion, 3D, Video, AKS | Use `search_web` if `context7`/`exa` tools uncallable |
| 10 | **GraphRAG implementation** | `ai-rag-architecture`, `foundry-iq`, `database-engineering`, `ai-security-and-guardrails` | `architect` → `implementer` | `context7`, `exa-web` | `writing-plans`, `sp-test-driven-development`, `verification-before-completion` | 1. Entity/chunking schema → 2. Hybrid retrieval + rerank → 3. Grounding evals | Frontend animation, Stitch, Remotion | Design locally against official patterns; disclose unverified live index calls |
| 11 | **Playwright / browser automation** | `playwright-e2e`, `browser-testing-with-devtools`, `visual-quality-assurance` | `browser`, `implementer` | `chrome_devtools` via `browser` | `systematic-debugging`, `verification-before-completion` | 1. Inspect locators/DOM → 2. Deterministic fixtures → 3. Run Playwright + inspect traces | Backend DB, AKS, GCP Spark | Run CLI `npx playwright test` if `browser` subagent unneeded |
| 12 | **Security review** | `security-engineering`, `security-and-hardening`, `supply-chain-security`, `ai-security-and-guardrails` | `impact-auditor` / `research` | None required (local static audit) | `requesting-code-review`, `verification-before-completion` | 1. Threat model (STRIDE) → 2. Input/auth/secret audit → 3. Lockfile/SCA → 4. Findings report | Creative UI, Motion, Video | Run static checks and `Select-String` secret scans directly |
| 13 | **Performance optimization** | `performance-optimization`, `fixing-motion-performance`, `database-engineering` | `investigator` → `implementer` | `chrome_devtools` via `browser` (traces) | `systematic-debugging`, `verification-before-completion` | 1. Profile/measure baseline → 2. Fix top bottleneck → 3. Re-measure delta | Wiki generators, Stitch, Brainstorming | Report static analysis vs. live profiling honestly if profiler unavailable |
| 14 | **Docker and deployment** | `cloud-and-containers`, `ci-cd-and-automation`, `shipping-and-launch`, `release-quality-gates` | `architect` → `implementer` | `context7` (Docker/K8s/CI docs) | `writing-plans`, `verification-before-completion` | 1. Multi-stage Dockerfile/CI → 2. Least-privilege & health checks → 3. Rollback plan | UI/UX, Shaders, Remotion | Validate Dockerfile/YAML syntax offline if Docker daemon not running |
| 15 | **Distributed systems** | `distributed-systems-and-messaging`, `observability-and-backend-security`, `cloud-and-containers`, `documentation-and-adrs` | `architect` → `impact-auditor` → `implementer` | `context7` (Kafka/NATS/OTel docs) | `brainstorming`, `writing-plans`, `verification-before-completion` | 1. Failure-mode & idempotency design → 2. Outbox/DLQ contracts → 3. OTel tracing | Frontend UI, Stitch, 21st | Use ADR + unit/contract tests when live cluster unavailable |
| 16 | **Test engineering** | `test-engineering`, `sp-test-driven-development`, `playwright-e2e`, `constraint-driven-development` | `implementer` → `verifier` | None required | `sp-test-driven-development`, `verification-before-completion` | 1. Risk-based test plan → 2. Deterministic fixtures → 3. Execute & verify real output | Design systems, Video, Cloud infra | Execute tests directly in main session if `verifier` excluded |
| 17 | **Technical documentation** | `documentation-and-adrs`, `wiki-page-writer`, `wiki-architect`, `wiki-changelog` | `research` | `context7` (if referencing external APIs) | `verification-before-completion` | 1. Inspect actual source/scripts → 2. Draft concise docs/ADRs → 3. Verify links & commands | TDD, Motion, Shaders, AKS | Verify all paths/links via PowerShell read-only scripts |
| 18 | **Code review** | `code-review-and-quality`, `requesting-code-review`, `security-and-hardening` | `impact-auditor` / `architect` | None required | `requesting-code-review`, `receiving-code-review` | 1. Inspect diff/callers/tests → 2. Check correctness, security, edge cases → 3. Prioritized findings | UI generation, Cloud provisioning | Perform multi-axis review directly in main session |
| 19 | **Refactoring** | `code-simplification`, `incremental-implementation`, `test-engineering` | `architect` → `implementer` | None required | `writing-plans`, `verification-before-completion` | 1. Confirm baseline tests pass → 2. Thin behavior-preserving slices → 3. Re-run tests | Brainstorming, New UI design, MCP research | Keep changes strictly scoped and verified per slice |
| 20 | **Production readiness assessment** | `shipping-and-launch`, `release-quality-gates`, `observability-and-instrumentation`, `security-engineering`, `accessibility-engineering` | `impact-auditor` → `verifier` | `chrome_devtools` via `browser` (optional) | `verification-before-completion` | 1. Security & secret boundary audit → 2. Test/build gates → 3. Rollback & observability check | Ideation, Experimental 3D/Shaders | Separate verified static checks from `NEEDS_RUNTIME_VERIFICATION` items |

---

## 9. Slash-Style Command Handbook

> **Important Distinction:** Antigravity Desktop has a specific set of **native user chat slash commands**. All other `/...` commands below are **natural-language routing conventions** (not native Antigravity commands) that tell Gemini which domain/workflow to prioritize.

### 9.1 Verified Native Antigravity Slash Commands

| Native Command | Purpose | Notes |
| :--- | :--- | :--- |
| `/goal` | Run a long-running, extra-thorough goal until fully achieved | User-only chat shortcut |
| `/compact` | Compact or summarize conversation context to free context window | User-only chat shortcut |
| `/schedule` | Run an instruction on a recurring schedule or one-time timer | User-only chat shortcut |
| `/browser` | Web browsing, searching, or interacting with web apps | Routes to `browser` subagent |
| `/plan` | Step-by-step planning before execution for complex tasks | User-only chat shortcut |
| `/grill-me` | Align on a plan via interactive interview to resolve design decisions | User-only chat shortcut |
| `/teamwork` | Coordinate a team of autonomous agents on a large project | User-only chat shortcut |
| `/learn` | Persist a correction or complex setup behavior for future tasks | User-only chat shortcut |
| `/boost` | Deep thinking, strategic planning, and rigorous verification | User-only chat shortcut |
| `/plugin` | Manage Antigravity plugins (triggers `plugin` built-in skill) | Native built-in trigger |
| `/automation` | Design/verify scheduled automations (triggers `automation` built-in skill) | Native built-in trigger |
| `/swarm` | Start an explicit multi-agent swarm session | Only when explicitly invoked by user |

### 9.2 Natural-Language Routing Shortcuts (Conventions Only)

| Shortcut Convention | Requested Behavior | Skills / Agents / Tools Selected | Example Prompt | Fallback |
| :--- | :--- | :--- | :--- | :--- |
| `/skills` | List relevant local/global skills for current repo | `Get-TaskResourceRoute.ps1`, `.agents/skills/` | `/skills for React accessibility` | Inspect `.agents/skills/` directly |
| `/agents` | Show discovered kit/Gravitas/built-in agents & runtime state | `.agents/AGENT-ACTIVATION.md`, `<subagents>` | `/agents status for this repo` | Report static definitions vs runtime |
| `/plugins` | Inspect installed Antigravity plugins | `~/.gemini/config/plugins/` | `/plugins installed and enabled` | Read `plugin.json` metadata |
| `/mcp` | Audit MCP server config vs live session tool availability | `Invoke-KitLifecycle.ps1 -Action AuditMcp`, `list_resources` | `/mcp check Context7 and Exa` | Distinguish config/resources from callable tools |
| `/superpowers` | Apply genuine `obra/superpowers` workflow | `brainstorming`, `writing-plans`, `sp-test-driven-development`, `systematic-debugging` | `/superpowers plan and TDD this feature` | Use core engineering lifecycle |
| `/code` | Scoped implementation following repo conventions | Domain skills + `implementer` | `/code add pagination to /api/users` | Implement directly in main session |
| `/review` | Multi-axis code review before merge | `code-review-and-quality`, `requesting-code-review`, `security-and-hardening` | `/review my uncommitted diff` | Review directly if `impact-auditor` excluded |
| `/debug` | Root-cause debugging + regression test | `systematic-debugging`, `debugging-and-error-recovery` | `/debug why AuthTest fails on Windows` | Inspect logs/code directly |
| `/refactor` | Behavior-preserving simplification | `code-simplification`, `incremental-implementation` | `/refactor reduce nesting in OrderService` | Run existing tests after each slice |
| `/test` | Design and execute deterministic tests | `test-engineering`, `sp-test-driven-development`, `playwright-e2e` | `/test add edge-case tests for parser` | Report any unrun test suites honestly |
| `/audit` | Security, dependency, or impact audit | `security-engineering`, `supply-chain-security`, `impact-auditor` | `/audit auth flow and .env boundaries` | Perform static audit directly |
| `/verify` | Evidence-based completion verification | `verification-before-completion`, `verifier` | `/verify all acceptance criteria pass` | Run validators directly and cite output |
| `/research` | External technical/framework documentation lookup | `research-intelligence`, `mcp-research-routing`, `context7`/`exa` if callable | `/research Next.js 15 caching changes` | Use `search_web` if MCP tools uncallable |
| `/frontend` | Frontend UI/UX, design system, and a11y work | `frontend-engineering`, `frontend-ui-engineering`, global `ui-ux-pro-max`, `responsive-and-a11y-engineering` | `/frontend build settings modal` | Use local skills if global unavailable |
| `/backend` | Backend architecture, API contracts, and resilience | `backend-architecture`, `api-contract-engineering`, `observability-and-backend-security` | `/backend design RFC 9457 error handler` | Inspect existing backend conventions first |
| `/database` | Schema design, query tuning, and zero-downtime migrations | `database-engineering`, `deprecation-and-migration` | `/database fix N+1 query in invoices` | Static SQL/ORM inspection if DB offline |
| `/security` | STRIDE threat model, OWASP, and secret hygiene | `security-engineering`, `security-and-hardening`, `ai-security-and-guardrails` | `/security check API input validation` | Static code/config review |
| `/ai` | LLM, RAG, GraphRAG, and guardrail engineering | `ai-rag-architecture`, `ai-security-and-guardrails`, `foundry-iq` | `/ai design hybrid search chunking` | Offline architecture & eval design |
| `/fullstack` | End-to-end spec → DB/API → UI → E2E verification | `spec-driven-development`, `frontend-engineering`, `backend-architecture`, `test-engineering`, `architect` → `implementer` | `/fullstack implement team invitations` | Execute sequentially in main orchestrator |
| `/production-ready` | Pre-launch checklist, security, observability, rollback | `shipping-and-launch`, `release-quality-gates`, `observability-and-instrumentation` | `/production-ready audit before release` | Report static vs runtime gaps honestly |
| `/performance` | Frontend CWV, motion, and backend/DB profiling | `performance-optimization`, `fixing-motion-performance`, `database-engineering` | `/performance reduce dashboard LCP` | Static bottleneck analysis if profiler absent |

### 9.3 Superpowers Skill Slash Commands (Native Antigravity `/<skill-name>` Triggers)

> **Verified Live in Antigravity Desktop:** Typing `/<skill-name>` (matching a skill's frontmatter `name`) is a **native Antigravity skill slash command** (e.g., `/using-superpowers` resolves directly to `.agents/skills/using-superpowers/SKILL.md` and instructs the agent to read and follow it). Any `/superpowers` umbrella syntax is a routing convention only.

| Native Skill Slash Command | Exact `SKILL.md` Path | Purpose | Example Prompt | Fallback |
| :--- | :--- | :--- | :--- | :--- |
| `/using-superpowers` | `.agents/skills/using-superpowers/SKILL.md` | Establish skill-first discovery discipline at session start | `/using-superpowers for this task` | Use `GEMINI.md` 10-step lifecycle |
| `/brainstorming` | `.agents/skills/brainstorming/SKILL.md` | Clarify requirements, constraints, and design options before coding | `/brainstorming a multi-tenant billing module` | Ask concise clarifying questions directly |
| `/writing-plans` | `.agents/skills/writing-plans/SKILL.md` | Break an approved spec into ordered, verifiable implementation steps | `/writing-plans for the auth refactor` | Draft concise numbered steps directly |
| `/test-driven-development` | `.agents/skills/sp-test-driven-development/SKILL.md` | Red-Green-Refactor TDD (note: shares frontmatter `name` with `.agents/skills/test-driven-development/SKILL.md`) | `/test-driven-development for the rate limiter` | Write regression test alongside minimal fix |
| `/systematic-debugging` | `.agents/skills/systematic-debugging/SKILL.md` | Root-cause investigation before proposing fixes | `/systematic-debugging why WebSocket reconnects loop` | Trace logs and callers directly |
| `/executing-plans` | `.agents/skills/executing-plans/SKILL.md` | Execute a written implementation plan inline in the current session | `/executing-plans for the checkout plan` | Apply incremental verified slices |
| `/subagent-driven-development` | `.agents/skills/subagent-driven-development/SKILL.md` | Dispatch independent plan tasks to subagents in-session | `/subagent-driven-development for API and UI tasks` | Execute sequentially if subagents unavailable |
| `/dispatching-parallel-agents` | `.agents/skills/dispatching-parallel-agents/SKILL.md` | Fan out 2+ independent tasks without shared state | `/dispatching-parallel-agents to investigate 3 services` | Run tasks sequentially in main session |
| `/using-git-worktrees` | `.agents/skills/using-git-worktrees/SKILL.md` | Create an isolated workspace/worktree before feature work | `/using-git-worktrees for payment v2` | Use `invoke_subagent(..., Workspace="branch")` |
| `/requesting-code-review` | `.agents/skills/requesting-code-review/SKILL.md` | Request pre-merge multi-axis code review against requirements | `/requesting-code-review before merge` | Run `code-review-and-quality` checklist |
| `/receiving-code-review` | `.agents/skills/receiving-code-review/SKILL.md` | Verify and evaluate review feedback before implementing changes | `/receiving-code-review on these PR comments` | Verify each suggestion against code/tests |
| `/verification-before-completion` | `.agents/skills/verification-before-completion/SKILL.md` | Run fresh verification commands and confirm output before claiming done | `/verification-before-completion before final report` | Run deterministic test commands directly |
| `/finishing-a-development-branch` | `.agents/skills/finishing-a-development-branch/SKILL.md` | Decide merge/PR/cleanup after implementation and tests pass | `/finishing-a-development-branch after tests pass` | Summarize verified state without pushing |
| `/writing-skills` | `.agents/skills/writing-skills/SKILL.md` | Author, edit, and verify a new or updated Agent Skill | `/writing-skills for Redis caching` | Follow `agy-customizations` skill format |
| `/diagnosing-superpowers` | `.agents/skills/diagnosing-superpowers/SKILL.md` | Post-mortem when a Superpowers session skipped steps or stalled | `/diagnosing-superpowers on the last session` | Inspect session transcript and step logs |

**Chained Native Skill Sequences:**
- **New Feature:** `/brainstorming` → `/writing-plans` → `/test-driven-development` → `/executing-plans` (or `/subagent-driven-development`) → `/verification-before-completion` → `/requesting-code-review` → `/finishing-a-development-branch`.
- **Bug / Regression:** `/systematic-debugging` → `/test-driven-development` → `/verification-before-completion`.

---

## 10. Practical Invocation Examples

1. **Loading a Local Skill (Progressive Disclosure):** Read only the needed `SKILL.md` via `read_file`:
   `read_file(Path="<REPO_ROOT>\\.agents\\skills\\systematic-debugging\\SKILL.md")`
2. **Reusing a Global Skill (No Local Copy):**
   `read_file(Path="C:\\Users\\<USER>\\.agents\\skills\\ui-ux-pro-max\\SKILL.md")`
3. **Context7 Library Documentation (Schema-Accurate — Requires `TOOL_REGISTERED=true`):**
   - Step 1: `resolve-library-id(libraryName="Next.js", query="App Router server actions")`
   - Step 2: `query-docs(libraryId="/vercel/next.js", query="App Router server actions and revalidation")`
   - *Current session note:* Tools are NOT registered in active session declarations (`list_resources(ServerName="context7_context7")` works, but `resolve-library-id`/`query-docs` cannot be invoked until Antigravity registers them).
4. **Exa Web Research (Schema-Accurate — Requires `TOOL_REGISTERED=true`):**
   - Search: `web_search_exa(query="Next.js 15 App Router engineering blog updates", objective="Find official Next.js release notes and caching changes", numResults=5)`
   - Fetch: `web_fetch_exa(url="https://nextjs.org/blog")`
   - *Current session note:* `list_resources(ServerName="exa-web_exa")` and `read_resource(ServerName="exa-web_exa", Uri="exa://tools/list")` work, but `web_search_exa`/`web_fetch_exa` are NOT registered in active session tool declarations.
5. **Chrome DevTools / Live Browser Inspection (Via Built-in `browser` Subagent):**
   `invoke_subagent(TypeName="browser", Role="Visual QA Inspector", Prompt="Open http://localhost:3000, capture console errors and layout screenshots at 1280x800 and 390x844, and report findings.")`
6. **Delegating Architecture to `architect` (Read-Only):**
   `invoke_subagent(TypeName="architect", Role="API Architect", Prompt="Review existing services and propose a backward-compatible RFC 9457 error contract. Do not edit files.")`
7. **Delegating Scoped Implementation to `implementer`:**
   `invoke_subagent(TypeName="implementer", Role="Backend Implementer", Prompt="Implement the approved pagination change in src/api/users.ts and add unit tests in tests/users.test.ts. Run npm test and report output.")`
8. **Requesting Gravitas Investigation & Verification:**
   When `investigator`, `impact-auditor`, or `verifier` are present in active `<subagents>`, invoke via `invoke_subagent(TypeName="verifier", Role="Acceptance Verifier", Prompt="...")`. If excluded by context budget, run deterministic verification directly and report the exclusion honestly.
9. **Running a Superpowers TDD Workflow:**
   Load `.agents/skills/sp-test-driven-development/SKILL.md` → write failing test first → observe failure → write minimal passing code → observe pass → refactor → load `verification-before-completion` before reporting done.
10. **Coordinating a Full-Stack Task (CLI Routing + Orchestration):**
    `powershell.exe -NoProfile -ExecutionPolicy Bypass -File ".\scripts\intelligence\Get-TaskResourceRoute.ps1" -Task "Build a React dashboard with FastAPI backend" -TargetPath "D:\Projects\MyApp"`

---

## 11. Security and Engineering Policies

- **Approval Gates (`.agents/rules/approval-policy.md`):** Require explicit user approval before destructive file/branch operations, dependency installations, schema/infra mutations, or external actions.
- **Reuse-First (`.agents/rules/reuse-first.md`):** Discover existing project utilities, components, and global skills before writing net-new code.
- **Non-Destructive Preservation:** Never overwrite existing user code, `GEMINI.md`, `AGENTS.md`, `.gravitas/`, or global `~/.gemini/` configuration.
- **Secret & Credential Hygiene (`.agents/rules/security.md`):** Never log, print, commit, or expose API keys, OAuth tokens, or credentials. Never place private server secrets in client-exposed variables (`VITE_*`, `NEXT_PUBLIC_*`, `PUBLIC_*`).
- **No Fabricated Evidence:** Never invent tool outputs, file paths, or test results. Report unexecuted or blocked checks honestly.
- **Git Safety:** Never run `git add`, `git commit`, or `git push` without explicit user approval.
- **Substantial Change Lifecycle:** Follow `Investigate → Plan → Approval → Implement → Audit → Verify` for multi-file or architectural changes.

---

## 12. Runtime Limitations and Capability Status

| Capability Area | Verified Status | Honest Runtime Limitation / Workaround |
| :--- | :--- | :--- |
| **Root `GEMINI.md` Auto-Loading** | `RESULT_VERIFIED` (Kit repo) | Verified live in `<user_rules>` for this workspace; freshly onboarded external repos require opening in a new Antigravity Desktop workspace (`NOT_TESTED` headlessly). |
| **139 Local + 8 Global + 20 Built-in + 31 Plugin Skills** | `DISCOVERED`, `INSTALLED` | All 198 `SKILL.md` files parsed with valid frontmatter (`0` empty). Live execution depends on progressive `read_file` loading per task. |
| **Kit Agents (`architect`, `implementer`)** | `DISCOVERED`, `INSTALLED`, `REGISTERED` | Visible in active `<subagents>`; live `invoke_subagent` round-trip `NOT_TESTED` in this read-only audit. |
| **Gravitas Native Hooks & Agents** | Hooks: `RESULT_VERIFIED`; Agents: `DISCOVERED` | Pre-tool read-before-write & stop-gate hooks verified live; `investigator`, `impact-auditor`, `verifier` were excluded from active `<subagents>` due to context budget limits. |
| **Context7 (`v1.0.1`) & Exa (`v1.0.0`) MCP** | `CONFIGURED`, `CONNECTED`, `RESOURCE_ACCESSIBLE` | **`BLOCKED` for live tool invocation:** `Eager:`/`Lazy:` lists are empty in `<mcp_servers>` and `0` MCP tools are registered in the active model toolset. Workaround: fall back to `search_web` and disclose limitation. |
| **Data Agent Kit (`v1.3.0`) MCP (`dak-*`)** | `INSTALLED`, `CONFIGURED` | 21 tool schemas on disk (`dak-gcs`: 10, `dak-notebook`: 11, `dak-data-agent-kit`: 0), `TOOL_REGISTERED=false` in active session. |
| **Chrome DevTools (`37` schemas)** | `DISCOVERED` | Accessed via built-in `browser` subagent rather than direct main-agent MCP calls. |
| **Java Build Tools (`mvn`, `gradle`)** | `BLOCKED` / `NEEDS_SETUP` | Not installed globally on `PATH` on this host unless project provides `mvnw.cmd`/`gradlew.bat`. |
