# Antigravity Engineering Kit — Master Project Context

> **Purpose:** This is the recovery and handoff document for the Antigravity Engineering Kit. If an AI assistant loses conversation context, provide this file and the companion Markdown files in this folder. They describe the project's intent, architecture, proposed structure, skills catalogue, rules, integrations, roadmap, and current status.

**Project name:** Antigravity-Engineering-Kit  
**Target environment:** Windows 11, Google Antigravity Desktop  
**Model constraint:** Gemini models only  
**Primary goal:** Build a portable, reusable, self-maintaining engineering environment that can be selectively installed into existing and future repositories.

## 1. What we are building

We are building more than a folder of prompts or a collection of skills. The intended product is a **self-organizing engineering intelligence system** for Antigravity Desktop.

It should help an AI engineering team:
- Understand an unfamiliar repository before changing it.
- Preserve existing architecture and reuse existing components, services, schemas, tests, and dependencies.
- Investigate, plan, obtain approval, implement, independently audit, and verify.
- Load only the project context and skills relevant to the current task.
- Maintain concise, incremental project knowledge across long-running work.
- Use current technical documentation and external research when needed.
- Support frontend, UI/UX, animation, backend, databases, distributed systems, cloud, AI/RAG, testing, security, and observability.
- Install safely into multiple repositories without destroying or silently overwriting their configuration.
- Minimize unnecessary tokens, context reads, terminal output, agent spawns, MCP calls, and redundant work without sacrificing correctness.

## 2. Non-negotiable constraints

1. **Gemini only.** Do not add Codex or other coding-model dependencies.
2. **Windows 11 / Antigravity Desktop.** Verify all native formats and Windows compatibility before implementing.
3. **Investigate before planning.** Inspect the repository and current configuration before proposing changes.
4. **Approval before source changes.** Present the plan and wait for explicit user approval before modifying project source code.
5. **Reuse before build.** Search for existing functionality and patterns before creating new ones.
6. **Preserve working architecture.** Do not rewrite or migrate architecture without evidence and approval.
7. **One primary implementer by default.** Avoid concurrent writes to the same files.
8. **Evidence-based completion.** Do not claim something works unless it has been tested or otherwise verified.
9. **Progressive disclosure.** Do not load all skills and all project documentation into every task.
10. **Incremental memory.** Update only affected project knowledge; do not regenerate all documentation after every change.
11. **Protect user configuration.** Detect existing files and customizations; never silently overwrite them.
12. **Secrets stay out of repositories.** API keys and credentials belong in secure external configuration.
13. **No unnecessary complexity.** Do not introduce Kafka, Redis, microservices, MCP servers, new dependencies, or additional agents without a real requirement.
14. **Third-party provenance.** Track upstream URL, version/commit, license, local modifications, and installation status for imported skills or tools.

## 3. Read the companion files

| File | Purpose |
|---|---|
| `01-PROJECT-STRUCTURE.md` | Proposed repository tree and the role of each directory |
| `02-ARCHITECTURE-LAYERS.md` | System layers, data/context flow, agent responsibilities |
| `03-SKILLS-CATALOG.md` | Skills and skill-source catalogue, grouped by domain |
| `04-AGENTS-AND-WORKFLOWS.md` | Agent roles, permissions, handoffs, and engineering workflow |
| `05-POLICIES-AND-ENGINEERING-RULES.md` | Approval, reuse, safety, token, quality, and memory policies |
| `06-INTEGRATIONS-AND-UPSTREAM-SOURCES.md` | MCPs, optimization tools, upstream repositories, and validation notes |
| `07-ROADMAP-AND-PHASES.md` | The 12-phase delivery roadmap and exit criteria |
| `08-CURRENT-STATUS-AND-HANDOFF.md` | What has actually been decided, created, tested, and what comes next |
| `09-PROJECT-MEMORY-TEMPLATES.md` | Project-specific memory files to install into each target repository |

## 4. Important status distinction

The documents describe the **intended design and candidate sources**, not proof that every feature is implemented.

At the time this context pack was created:
- The project concept, requirements, proposed 12-phase roadmap, and proposed directory structure have been discussed.
- A separate `Antigravity-Engineering-Kit-Phases.md` roadmap document has been generated.
- This context pack is being created to preserve the design.
- The kit's actual implementation, Antigravity compatibility tests, upstream skill imports, MCP setup, installer, and end-to-end validation have **not yet been established as complete**.
- Candidate upstream repositories and integrations must be checked for current existence, exact skill names, licenses, compatibility, and maintenance before adoption.
- Do not describe a candidate skill as installed or a workflow as working unless repository files and tests confirm it.

## 5. How a future assistant should resume

When given this context pack:
1. Read this master file and `08-CURRENT-STATUS-AND-HANDOFF.md` first.
2. Read the other files needed for the requested task.
3. Treat the current repository contents and current Antigravity documentation as authoritative for implementation details.
4. Do not assume the previous assistant completed work that the status file marks as proposed or pending.
5. Continue from the next approved phase; do not restart or redesign everything without reason.
6. If implementation is requested, first audit the actual workspace and official Antigravity documentation, then present a scoped plan and wait for approval before source changes.

## 6. Product success definition

The kit is successful when:
- It works with supported native Antigravity formats on Windows.
- It can be installed safely into representative existing repositories.
- Agents consistently follow investigation → plan → approval → implementation → audit → verification.
- Relevant context and skills are retrieved on demand.
- Project memory stays useful and is checked against source-of-truth evidence.
- Reuse-first behavior reduces duplication and unnecessary changes.
- Token and tool efficiency are measured.
- The installer supports validation, updates, and safe rollback/uninstall.
- The system is documented well enough that a new assistant or developer can continue without relying on the original conversation.
