# Skills Catalogue & Upstream Skill Sources

> This is a **candidate catalogue**, not an installation manifest. Repository names are discovery sources. Exact skill folder names, `SKILL.md` contents, licenses, maintenance, and Antigravity compatibility must be inspected before import. Do not claim a skill is installed until it exists in the kit and passes validation.

## Skill design principles

1. One skill should have one clear job.
2. Use progressive disclosure: concise metadata/description first; detailed instructions only when relevant.
3. Prefer small, composable skills over huge all-in-one documents.
4. Avoid duplicate or conflicting skills.
5. Track upstream source, commit/tag, license, local changes, and validation status.
6. Do not blindly import hundreds of skills.
7. Adapt external skills to Gemini-only and Windows/Antigravity constraints.
8. Keep reusable knowledge in skill packs; keep project-specific facts in project memory.

## A. Core engineering workflow

| Skill name (proposed canonical name) | Purpose | Candidate source |
|---|---|---|
| `engineering-workflow` | Overall investigation-to-verification lifecycle | Kit-authored |
| `spec-driven-development` | Requirements, acceptance criteria, constraints | Addy Osmani Agent Skills |
| `planning-and-task-breakdown` | Plans, dependency order, milestones | Addy Osmani Agent Skills |
| `test-driven-development` | Test-first implementation where appropriate | Superpowers / Addy Osmani |
| `systematic-debugging` | Evidence-led root cause investigation | Superpowers / Addy Osmani |
| `code-review` | Review correctness, maintainability, security | Addy Osmani / Microsoft Skills |
| `doubt-driven-development` | Challenge assumptions and verify uncertain claims | Addy Osmani Agent Skills |
| `incremental-implementation` | Small, reviewable changes | Kit-authored |
| `error-recovery` | Diagnose and recover from failed tools/builds | Addy Osmani Agent Skills |
| `documentation-maintenance` | Keep technical docs accurate and incremental | Kit-authored |

Candidate repositories:
- https://github.com/addyosmani/agent-skills
- https://github.com/obra/superpowers
- https://github.com/microsoft/skills

## B. Repository onboarding and reuse

| Skill name | Purpose | Candidate source |
|---|---|---|
| `project-onboarding` | Build an evidence-based project map | https://github.com/jaceyi/agent-skills |
| `reuse-before-build` | Take / Borrow / Build decision process | https://github.com/Ai-Eastern/reuse-before-build |
| `dont-reinvent-the-wheel` | Search for existing solutions before creating | https://github.com/ShanedevPro/dont-reinvent-the-wheel-skill |
| `architecture-preservation` | Preserve working patterns and boundaries | Kit-authored |
| `dependency-audit` | Inspect dependencies before adding more | Kit-authored |
| `component-and-service-discovery` | Find reusable UI, services, APIs, utilities | Kit-authored |

## C. Context engineering and memory

| Skill name | Purpose | Candidate source |
|---|---|---|
| `context-fundamentals` | Context selection and boundaries | https://github.com/muratcankoylan/Agent-Skills-for-Context-Engineering |
| `context-optimization` | Reduce irrelevant context | Same |
| `context-compression` | Summarize without losing task-critical facts | Same |
| `filesystem-context` | Use files as structured external context | Same |
| `memory-systems` | Persistent, maintainable project memory | Same |
| `context-evaluation` | Evaluate retrieval quality | Same |
| `task-context-builder` | Build compact task-specific context | Kit-authored |
| `stale-context-detection` | Detect outdated/contradictory notes | Kit-authored |

Also evaluate:
- https://github.com/tmolavi/lean-agent-skills
- https://github.com/adityachauhan0/explore-index

## D. Frontend engineering

| Skill name | Purpose | Candidate source |
|---|---|---|
| `frontend-design` | High-quality interface design and implementation | https://github.com/anthropics/skills/tree/main/skills/frontend-design |
| `react-engineering` | React architecture and component practices | Microsoft Skills / curated sources |
| `nextjs-engineering` | Next.js routing, rendering, data patterns | Microsoft Skills / official docs |
| `typescript-engineering` | Type safety and maintainable TypeScript | Kit-authored / Microsoft Skills |
| `frontend-performance` | Rendering, bundle, and loading performance | Kit-authored |
| `responsive-design` | Responsive layouts and mobile behavior | UI/UX Pro Max / kit-authored |
| `component-architecture` | Reusable component design | Athertech / kit-authored |
| `state-management` | State boundaries and data flow | Kit-authored |
| `frontend-testing` | Component and browser tests | Playwright / Microsoft Skills |

Candidate sources:
- https://github.com/microsoft/skills
- https://github.com/athertech/Antigravity-skills
- https://github.com/ibelick/skills
- https://github.com/RitvikChunamari/rcs-frontend-skill

## E. UI/UX and accessibility

| Skill name | Purpose | Candidate source |
|---|---|---|
| `ui-ux-design` | Visual hierarchy, usability, interface patterns | https://github.com/nextlevelbuilder/ui-ux-pro-max-skill |
| `design-system-engineering` | Tokens, components, design consistency | Kit-authored |
| `visual-quality-review` | Evaluate spacing, typography, hierarchy, polish | https://github.com/pbakaus/impeccable |
| `accessibility` | Semantic HTML, keyboard, screen-reader support | Microsoft / Athertech |
| `forms-and-validation` | Accessible, robust form UX | Kit-authored |
| `visual-regression` | Screenshot-based visual comparisons | Playwright ecosystem |

Additional reference:
- Google Stitch Skills: https://github.com/google-labs-code/stitch-skills (validate integration requirements).
- UI component/reference libraries: React Bits https://www.reactbits.dev/ ; Magic UI https://magicui.design/ ; Aceternity UI https://ui.aceternity.com/ ; Fancy Components https://www.fancycomponents.dev/ ; 21st.dev https://21st.dev/.
- These are component/reference resources, not automatically Antigravity skills. Do not install all of them into every project.

## F. Motion and immersive interfaces

| Skill name | Purpose | Candidate source |
|---|---|---|
| `web-animation-design` | Motion design and implementation | https://github.com/vercel-labs/open-agents/tree/main/.agents/skills/web-animation-design |
| `awwwards-scroll-experiences` | Advanced scroll-led experiences | https://github.com/menervatripolska/awwwards-scroll-skills |
| `gsap-animation` | GSAP timelines and ScrollTrigger | https://github.com/gsap/gsap-skills (verify) |
| `smooth-scrolling` | Smooth scrolling integration and pitfalls | https://github.com/darkroomengineering/lenis |
| `threejs-3d` | Three.js and WebGL interfaces | https://github.com/pmndrs/react-three-fiber |
| `theatrejs-animation` | Timeline-based 3D/scene animation | https://www.theatrejs.com/ |
| `motion-accessibility-performance` | Reduced motion, GPU, mobile performance | Kit-authored |

Other discovery source:
- https://github.com/romanticamaj/awesome-ui-motion-skills
- https://github.com/greensock/GSAP

Avoid duplicate smooth-scroll engines and competing animation frameworks.

## G. Backend and API engineering

| Skill name | Purpose |
|---|---|
| `backend-architecture` | Service boundaries, modularity, reliability |
| `nodejs-engineering` | Node.js runtime and service practices |
| `express-nestjs` | Express/NestJS patterns |
| `java-spring-boot` | Java/Spring Boot services |
| `python-fastapi` | Python/FastAPI services |
| `api-design` | REST contracts, versioning, pagination, errors |
| `authentication-authorization` | Identity, sessions, tokens, access control |
| `validation-and-error-handling` | Input validation and consistent failures |
| `background-jobs` | Async work, scheduling, retries |
| `backend-performance` | Profiling, caching, throughput, latency |

Candidate sources:
- https://github.com/microsoft/skills
- https://github.com/kerwinarlan/backend-engineering-intelligence
- https://github.com/reddygopalkrishna/developer-agent-skills
- https://github.com/0xzahed/antigravity-skills

## H. Databases and data engineering

| Skill name | Purpose |
|---|---|
| `database-engineering` | Data modeling and relational/document database design |
| `postgresql` | PostgreSQL schema, query, index, operations |
| `mysql` | MySQL schema and query practices |
| `mongodb` | Document modeling, indexes, aggregation |
| `redis` | Caching, coordination, data structures |
| `sql-performance` | Query plans, indexing, optimization |
| `database-migrations` | Safe schema changes and rollback |
| `transactions-concurrency` | Isolation, locking, race conditions |
| `data-pipeline-engineering` | Reliable ingestion and transformation |

Candidate sources: Microsoft Skills, Developer Agent Skills, Antigravity Skill Vault. Verify actual skill directories before importing.

## I. Distributed systems and infrastructure

| Skill name | Purpose |
|---|---|
| `distributed-systems` | Failure modes, consistency, partitioning |
| `event-driven-architecture` | Events, brokers, consumers |
| `kafka-engineering` | Topics, partitions, consumer groups |
| `idempotency-and-retries` | Safe retries, deduplication |
| `outbox-and-saga-patterns` | Reliable cross-service workflows |
| `resilience-patterns` | Timeouts, circuit breakers, bulkheads |
| `docker` | Containers and reproducible environments |
| `cloud-devops` | AWS/Azure deployment patterns |
| `cicd` | Build, test, release pipelines |
| `infrastructure-as-code` | Reproducible infrastructure |
| `observability` | Logs, metrics, traces |
| `opentelemetry` | Instrumentation and trace context |

Candidate sources:
- https://github.com/microsoft/skills
- https://github.com/reddygopalkrishna/developer-agent-skills
- https://github.com/0xzahed/antigravity-skills

## J. AI, ML, RAG, and knowledge systems

| Skill name | Purpose |
|---|---|
| `ai-ml-engineering` | AI application architecture |
| `llm-integration` | Model API integration and reliability |
| `rag-engineering` | Retrieval-augmented generation |
| `graphrag` | Entity/relationship graph retrieval |
| `vector-search` | Embeddings and vector indexing |
| `hybrid-retrieval` | Vector, keyword/BM25, and graph retrieval |
| `evaluation-and-grounding` | Retrieval and answer quality evaluation |
| `ai-security` | Prompt injection, data boundaries, model safety |
| `azure-ai-foundry` | Azure AI Foundry integration |

Candidate sources:
- Microsoft Skills
- Antigravity Skill Vault
- Developer Agent Skills
- Kit-authored domain guidance based on current official documentation

## K. Testing, security, and quality

| Skill name | Purpose |
|---|---|
| `testing-verification` | Test strategy and evidence |
| `unit-integration-testing` | Unit and integration coverage |
| `api-contract-testing` | API behavior and compatibility |
| `playwright-e2e` | Browser end-to-end testing |
| `regression-testing` | Detect unintended breakage |
| `performance-testing` | Load and performance checks |
| `security-audit` | Security review |
| `owasp-threat-modeling` | Threat modeling and common web risks |
| `dependency-security` | Dependency and vulnerability review |
| `static-analysis` | Lint, type checks, static analysis |
| `independent-impact-audit` | Review changes independently of implementation |

Candidate sources:
- https://github.com/microsoft/playwright
- https://github.com/microsoft/playwright-mcp
- https://github.com/microsoft/skills
- https://github.com/obra/superpowers

Prefer Playwright's direct CLI/test runner when sufficient; use an MCP server only when it adds clear value.

## L. Additional skill-source discovery

These are optional discovery pools, not default installation targets:
- https://github.com/voltagent/awesome-agent-skills
- https://github.com/OpaceDigitalAgency/skills
- https://github.com/hoodini/ai-agents-skills
- https://github.com/T-Milind/design-skills
- https://github.com/addyosmani/agent-skills
- https://github.com/0xzahed/antigravity-skills

## Skill adoption record

For each selected skill, record:
- Canonical local name.
- Exact upstream repository and subdirectory.
- Upstream commit/tag/date.
- License and attribution requirements.
- Local modifications.
- Antigravity format compatibility test.
- Windows compatibility notes.
- Dependencies and token/context footprint.
- Status: proposed / inspected / approved / imported / validated / deprecated.

Do not turn this catalogue into an install-everything list. Start with a small core set and add skills when a real project task requires them.
