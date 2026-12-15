# Proposed Project Structure

> This is the **target structure**, not a claim that all directories already exist. Validate native Antigravity conventions before implementation. Avoid storing duplicate copies of the same skill in multiple locations.

```text
Antigravity-Engineering-Kit/
├── README.md
├── INSTALL.md
├── CONTRIBUTING.md
├── CHANGELOG.md
├── VERSION
├── MANIFEST.yaml
├── LICENSES.md
│
├── .agents/                         # Native Antigravity project-level assets (verify format)
│   ├── rules/
│   │   ├── core-engineering.md
│   │   ├── approval-policy.md
│   │   ├── reuse-first.md
│   │   ├── token-efficiency.md
│   │   ├── agent-coordination.md
│   │   ├── file-ownership.md
│   │   ├── security.md
│   │   ├── testing.md
│   │   └── documentation.md
│   ├── skills/                      # Only selected, installable skills; verify SKILL.md format
│   │   └── <skill-name>/
│   │       └── SKILL.md
│   └── workflows/                   # Native workflow format must be verified
│       ├── investigate-project.md
│       ├── plan-feature.md
│       ├── implement-feature.md
│       ├── audit-changes.md
│       └── verify-delivery.md
│
├── agents/                          # Our role definitions; map to supported native format
│   ├── tech-lead.md
│   ├── investigator.md
│   ├── architect.md
│   ├── implementer.md
│   ├── impact-auditor.md
│   └── verifier.md
│
├── core/                            # Kit-authored policies and orchestration logic
│   ├── gravitas/
│   ├── orchestration/
│   ├── approval-gates/
│   ├── reuse-first/
│   ├── context-management/
│   └── quality-gates/
│
├── skill-packs/                     # Source catalogue/staging; not a second runtime copy
│   ├── engineering/
│   ├── frontend/
│   ├── ui-ux/
│   ├── animation/
│   ├── backend/
│   ├── databases/
│   ├── distributed-systems/
│   ├── cloud-devops/
│   ├── ai-ml-rag/
│   ├── testing/
│   └── security/
│
├── intelligence/
│   ├── context-engine/
│   │   ├── context-loader.md
│   │   ├── relevance-ranking.md
│   │   ├── context-pruning.md
│   │   └── task-context-builder.md
│   ├── project-memory/
│   │   ├── memory-schema.yaml
│   │   ├── memory-update-policy.md
│   │   ├── memory-validation.md
│   │   └── knowledge-index.md
│   ├── knowledge-maintenance/
│   │   ├── incremental-updates.md
│   │   ├── stale-context-detection.md
│   │   └── consistency-checks.md
│   ├── context7/
│   ├── exa/
│   ├── github/
│   └── firecrawl/
│
├── optimization/
│   ├── rtk/
│   ├── explore-index/
│   ├── context-engineering/
│   └── experimental/
│
├── references/
│   ├── component-libraries.md
│   ├── design-inspiration.md
│   ├── animation-libraries.md
│   ├── engineering-repositories.md
│   └── upstream-sources.yaml
│
├── templates/                       # Templates copied/generated into target projects
│   ├── PROJECT_INDEX.md
│   ├── ARCHITECTURE.md
│   ├── CURRENT_STATE.md
│   ├── REUSABLE_ASSETS.md
│   ├── COMPONENT_CATALOG.md
│   ├── API_CATALOG.md
│   ├── DECISIONS.md
│   ├── TESTING.md
│   └── KNOWN_ISSUES.md
│
├── configs/
│   ├── mcp.example.json
│   ├── model-routing.md
│   ├── windows.md
│   └── project-install.yaml
│
├── scripts/
│   ├── install.ps1
│   ├── update.ps1
│   ├── validate.ps1
│   ├── uninstall.ps1
│   ├── audit-project.ps1
│   └── generate-project-memory.ps1
│
├── tests/
│   ├── installation/
│   ├── rules/
│   ├── skills/
│   ├── orchestration/
│   └── compatibility/
│
└── docs/
    ├── architecture.md
    ├── getting-started.md
    ├── orchestration.md
    ├── token-optimization.md
    ├── reuse-first-engineering.md
    ├── security.md
    ├── compatibility.md
    └── troubleshooting.md
```

## Directory responsibilities

- `.agents/`: Native project-level Antigravity assets only, after verifying exact supported format and discovery behavior.
- `agents/`: Human-readable role specifications and source definitions. Installer may transform/package them into a native format if Antigravity supports one.
- `core/`: Policies and kit-authored logic. This is not automatically an Antigravity-native directory.
- `skill-packs/`: Curated source catalogue and staging area. Avoid duplicating installed skill contents here; track source metadata and install selected skills into the native runtime location.
- `intelligence/`: Context retrieval, project memory, knowledge maintenance, and research integration guidance.
- `optimization/`: Terminal/context optimization tools and benchmarks.
- `references/`: Upstream repositories, libraries, inspiration sources, and license/source records.
- `templates/`: Reusable templates that the installer selectively copies into each project.
- `configs/`: Safe example configuration only. Never store real secrets.
- `scripts/`: Windows PowerShell lifecycle and audit tooling.
- `tests/`: Tests for kit behavior, installation, compatibility, and policy enforcement.
- `docs/`: Human-facing documentation.

## Installation boundaries

**Repository-level installation**
- Selected rules, skills, and supported workflows.
- Project-specific `.engineering/` memory files.
- A small manifest indicating kit version and installed components.

**Machine/user-level setup**
- MCP server registration and global Antigravity settings, only where supported.
- RTK or other machine utilities.
- Credentials stored in an approved secure location, not inside the repository.

Do not blindly copy the whole kit into every repository. The installer should select components based on project technology, user choice, and compatibility checks.

## Native-format warning

The names `.agents/rules`, `.agents/skills`, and `.agents/workflows` are proposed locations based on the working design. Before implementing, verify current official Antigravity documentation for:
- Exact rule file format and scope.
- Exact skill directory and `SKILL.md` requirements.
- Workflow file format and invocation behavior.
- Custom subagent support and configuration schema.
- MCP configuration path and supported transport.
- Whether settings are global, workspace-level, or project-level.

Do not invent native capabilities or schemas.
