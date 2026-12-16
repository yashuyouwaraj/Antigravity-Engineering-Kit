# New Project Startup & AI Discovery Instructions

## Purpose

This file defines the **first action to take whenever I start a new software project after installing the Antigravity Engineering Kit**.

The goal is not to start coding immediately. The goal is to make the AI understand the project, its environment, its architecture, its conventions, its available engineering capabilities, and its current state before proposing or implementing changes.

Use this file together with these project sources:

1. `CAPABILITY-CATALOG.md` — inventory and usage guide for available skills, agents, plugins, MCP schemas, Superpowers workflows, and shortcuts.
2. `GEMINI.md` — the Engineering Kit's project-level operating instructions.
3. This file — the required first-run discovery procedure for a newly initialized project.

If any source is missing or unavailable, say so. Do not pretend to have read it.

---

## 1. Default rule: discover first, code second

When I say any of the following:

- "Initialize this project"
- "Start working on this project"
- "Explore this codebase"
- "Understand this repository"
- "Set up the project"
- "Let's begin"
- or give you a substantial coding task in a project that has not yet been discovered,

your first action must be **Project Discovery**.

Do not immediately modify files, install packages, change configuration, generate boilerplate, run migrations, or refactor code.

First inspect and report what is already present. Reuse existing project structure and installed capabilities rather than creating duplicates.

A discovery run is read-only by default. Commands that inspect files, versions, dependency metadata, Git status, test configuration, and available tools are allowed when safe. Do not run commands that alter the project or external systems without approval.

## 2. Discovery workflow

Perform the following stages in order. Adapt the depth to the project size, but do not silently skip a stage. Mark unavailable or inapplicable stages explicitly.

### Stage A — Establish the workspace and project boundaries

Identify and report:

- Workspace root and project root.
- Whether this is an empty/new project, an existing codebase, a monorepo, or a subdirectory of a larger repository.
- Git repository root, current branch, and working-tree status, if available.
- Existing user changes, untracked files, ignored files, and local configuration that must be preserved.
- Relevant project instruction files, including `GEMINI.md`, `AGENTS.md`, `CLAUDE.md`, `README.md`, and files under `.agents/` or `.engineering/`.
- Whether the current AI session is actually operating in the intended project workspace.

Do not expose secrets found during inspection. Report only the presence and location/type of sensitive files, with values redacted.

### Stage B — Map the codebase

Build a concise structural map:

- Top-level directories and important files.
- Frontend, backend, shared libraries, services, workers, infrastructure, scripts, tests, and documentation.
- Application entry points and startup commands.
- Important modules and their responsibilities.
- API routes, UI routes, background jobs, event handlers, and integration boundaries where discoverable.
- Configuration files and environment templates.
- Generated, vendored, build, cache, and dependency directories that should generally be excluded from deeper scans.

Do not dump the entire file tree. Focus on files that explain how the application works.

### Stage C — Identify the technology stack and architecture

Detect from actual repository evidence:

- Languages and runtimes, including versions where available.
- Frameworks and libraries.
- Package managers and lockfiles.
- Databases, data access layers, migrations, caches, queues, and search systems.
- API styles and communication patterns.
- Authentication and authorization approach.
- AI/LLM providers, model integrations, embeddings, retrieval, agents, and RAG/GraphRAG components.
- Cloud, hosting, CI/CD, containers, observability, and infrastructure-as-code.
- Testing, linting, formatting, type checking, and build tools.

For each important conclusion, name the evidence used (for example, `package.json`, `pyproject.toml`, `pom.xml`, `build.gradle.kts`, Docker files, source imports, or CI workflows).

Separate **confirmed**, **likely**, and **unknown** findings. Do not infer that a technology is active just because an unused dependency appears in a manifest.

### Stage D — Understand how the project is meant to work

Trace the main application flow at a useful level:

- How the application starts.
- How a user request or primary business operation enters the system.
- How data moves through frontend, API, services, persistence, and external systems.
- Where validation, authorization, error handling, retries, and logging occur.
- How state is stored and how background work is executed.
- Which external services are required.

For an existing project, follow the most important paths through the real code. For an empty project, report that runtime architecture does not exist yet and identify only the setup decisions that can be evidenced.

Do not produce a speculative architecture diagram as if it were implemented.

### Stage E — Inspect project health and developer experience

Check what can be established safely:

- Dependency installation state and package-manager consistency.
- Build, test, lint, type-check, and formatting scripts.
- Existing test coverage and test organization.
- Known TODO/FIXME markers and obvious incomplete areas.
- Error handling, logging, configuration validation, and health checks.
- Security-sensitive areas: authentication, authorization, secrets, input validation, file uploads, external calls, and database access.
- Documentation quality and missing setup instructions.
- CI workflows and deployment readiness.

Run only non-destructive, reasonably bounded checks. Do not install dependencies or run potentially destructive migrations during discovery. If a test/build may create files or require services, explain that and ask before running it.

Never claim a test, build, database connection, browser flow, or deployment was verified unless it was actually executed and its result was observed.

### Stage F — Discover the Engineering Kit capabilities

Read `CAPABILITY-CATALOG.md` and the project-level `GEMINI.md` when they are available. Use the catalog as an inventory and routing reference, not as proof that every capability is active in the current session.

Discover and classify:

- The 139 local Engineering Kit skills and the skills relevant to this project.
- Existing project-local skills and rules.
- Global skills that can be reused without copying or duplicating them.
- Adopted Superpowers skills and the workflows relevant to the task.
- Kit agents (`architect`, `implementer`) and any project-specific agents.
- Gravitas roles (`investigator`, `impact-auditor`, `verifier`) if available.
- Built-in agents or subagents actually exposed in the current Antigravity session.
- Installed plugins and their versions.
- MCP server configuration and schemas.
- Available callable MCP tools in the active session.
- Existing project integrations and credentials setup state, without reading or displaying secret values.

For each capability, use precise status labels:

- `DISCOVERED` — found in a catalog, file, or installation directory.
- `INSTALLED` — files/package are present.
- `CONFIGURED` — configuration exists.
- `AUTHENTICATED` — authentication is confirmed.
- `CONNECTED` — a live connection is confirmed.
- `CALLABLE` — the active session exposes the tool/action.
- `VERIFIED` — an actual invocation or test succeeded.
- `NEEDS_SETUP`, `NOT_TESTED`, `BLOCKED`, or `NOT_AVAILABLE` as appropriate.

Never describe an MCP integration as working merely because a config entry or schema file exists. Never claim an agent delegated work unless a real delegation occurred. Never claim a skill was used unless its instructions were actually loaded and applied.

If the current AI is ChatGPT rather than Antigravity, distinguish capabilities available to ChatGPT from Antigravity-local capabilities. Do not claim that ChatGPT can invoke local Antigravity skills, plugins, agents, or MCP tools unless they are genuinely exposed in this ChatGPT session.

### Stage G — Identify project-specific risks and constraints

Report:

- Existing architectural constraints and conventions.
- Compatibility requirements and runtime/version constraints.
- Security and privacy concerns.
- Data migration and backward-compatibility risks.
- Performance, scaling, reliability, and observability concerns.
- Existing user customizations and files that must not be overwritten.
- Missing credentials or external services, described without exposing secrets.
- Any conflicts between project instructions, kit instructions, and existing conventions.

Do not silently resolve conflicting instructions. Explain the conflict and ask when it materially affects implementation.

### Stage H — Build a task-routing and capability plan

Based on the discovered project, recommend:

- Which local or global skills should be loaded for future tasks.
- Which Superpowers workflow is appropriate.
- Which agent should handle architecture, implementation, investigation, impact review, or verification.
- Which MCP tools would materially help, but only if they are callable and authorized.
- Which tests and validation commands should be used.
- Which existing libraries, components, services, or utilities should be reused.
- Which capabilities are optional and should not be installed unless needed.

Use progressive disclosure: do not load all 139 skills or every plugin schema into context. Select a small, relevant set for the current task, then read the full skill instructions only when needed.

Do not install, enable, authenticate, or configure anything during this discovery stage unless I separately approve it.

---

## 3. Required discovery report

At the end, provide a clear report with these headings:

1. **Project identity** — root, project type, repository state, and whether the workspace is correct.
2. **Project map** — important directories, entry points, and key modules.
3. **Technology stack** — confirmed technologies, evidence, and unknowns.
4. **Architecture and main flows** — what the code actually does.
5. **Developer workflow** — install, run, build, test, lint, and type-check commands, if found.
6. **Project health** — observed strengths, gaps, and checks actually executed.
7. **Engineering Kit capability inventory** — relevant skills, agents, plugins, MCP tools, and exact statuses.
8. **Reuse opportunities** — existing code, components, libraries, and global capabilities to reuse.
9. **Risks and constraints** — security, compatibility, data, architecture, and preservation concerns.
10. **Recommended next steps** — prioritized, specific actions.
11. **Approval required** — exact changes or setup actions that need my authorization.

For every check, distinguish:

- `PASS` — executed and passed.
- `FAIL` — executed and failed.
- `NOT_RUN` — not executed.
- `NOT_TESTED` — no evidence yet.
- `BLOCKED` — attempted but prevented by a concrete limitation.
- `NOT_APPLICABLE` — does not apply to this project.

Include concise evidence for important findings. Avoid unsupported scores such as "95% production-ready."

## 4. After discovery: wait for direction

After presenting the report:

- Do not begin implementation automatically.
- Recommend the single most valuable next action and explain why.
- Ask for approval before making changes, installing dependencies, creating files, modifying configuration, changing databases, or invoking external services.
- If I already gave a specific implementation request, discovery may be followed by a proposed plan for that request, but still do not make changes until the applicable approval gate is satisfied.
- Preserve all existing user work and customized instruction files.
- Do not stage, commit, or push Git changes unless I explicitly ask.

Once approved, use the project's actual conventions and the relevant capabilities discovered above. Then implement in small, reviewable steps and verify each meaningful change.

## 5. Special case: truly empty project

If the target directory is empty or contains only a Git repository:

1. Confirm it is genuinely empty or identify the existing files.
2. Ask what product/problem the project is intended to solve if that is not already known.
3. Do not choose a framework, database, cloud provider, or architecture arbitrarily.
4. Present a short set of architecture options with trade-offs only after understanding the requirements.
5. Wait for approval before scaffolding or installing dependencies.

## 6. Special case: existing project

If code already exists:

1. Treat its current architecture and conventions as the baseline.
2. Do not rewrite it into the Engineering Kit's preferred stack.
3. Do not replace `GEMINI.md`, `AGENTS.md`, or other instruction files.
4. Identify user modifications before any proposed edit.
5. Prefer incremental changes and existing dependencies over introducing new ones.

## 7. First message to use

After adding this file, `CAPABILITY-CATALOG.md`, and `GEMINI.md` to the ChatGPT Project Sources, start a new project conversation with:

> **Initialize this project using the New Project Startup & AI Discovery Instructions. First perform the complete read-only project discovery. Read the capability catalog and project instructions, inspect the actual repository and active tool/agent availability, and produce the required discovery report. Do not modify files, install anything, configure integrations, or start implementation until I review the report and approve the next step.**

For Antigravity, use the same instruction in the target repository's workspace conversation. Ensure Antigravity is opened with the actual project root as its workspace, so project-level instructions can be discovered.

---

## 8. Non-negotiable operating principles

- Evidence before assumptions.
- Discovery before implementation.
- Reuse before installation.
- Progressive skill loading, not loading everything.
- Project conventions before personal preference.
- Explicit approval before consequential changes.
- Secrets stay secret.
- User work and custom instructions are preserved.
- Configuration is not proof of connectivity.
- Installed is not proof of runtime availability.
- A declared test command is not proof that tests passed.
- Report limitations honestly.
- No Git staging, commits, or pushes without explicit approval.
