# Antigravity Engineering Kit (`v1.5.2`)

A portable, non-destructive, **Gemini-only** AI engineering environment for **Google Antigravity Desktop** on **Windows 11**.

> **Release Status:** `v1.5.2` (Phase 20) is the final planned feature release. Future updates are maintenance-only (bug fixes, security patches, compatibility updates, upstream resource maintenance, and regression fixes).

---

## Table of Contents

- [A. Project Overview](#a-project-overview)
- [B. Features and Capabilities](#b-features-and-capabilities)
- [C. Requirements](#c-requirements)
- [D. Installation and Startup](#d-installation-and-startup)
- [E. GUI Installer Walkthrough (14 Steps)](#e-gui-installer-walkthrough-14-steps)
- [F. Credential Configuration](#f-credential-configuration)
- [G. MCP Integrations](#g-mcp-integrations)
- [H. Multi-Agent Architecture](#h-multi-agent-architecture)
- [I. Skills and Resource Usage](#i-skills-and-resource-usage)
- [J. Validation and Testing](#j-validation-and-testing)
- [K. Lifecycle and Maintenance](#k-lifecycle-and-maintenance)
- [L. Troubleshooting](#l-troubleshooting)
- [M. Version and Release Information](#m-version-and-release-information)
- [Original Foundation, Profiles & Delivery Roadmap (Preserved)](#original-foundation-profiles--delivery-roadmap-preserved)
  - [Installation Philosophy](#installation-philosophy)
  - [Foundation Structure (Phases 2–12)](#foundation-structure-phases-212)
  - [Portable Installer Usage (Phase 12)](#portable-installer-usage-phase-12)
  - [Delivery Roadmap (Phases 1–20)](#delivery-roadmap-phases-120)
  - [Release v1.5.2 Freeze, Upstream & Verification Notes](#release-v152-freeze-upstream--verification-notes)
- [Detailed Guides and References](#detailed-guides-and-references)

---

## A. Project Overview

**Antigravity Engineering Kit** is a reusable, portable engineering intelligence layer designed for **Google Antigravity Desktop** (`2.38.0+`) on **Windows 11**. It equips new or existing repositories with structured engineering rules, approval gates, reuse-first discovery, on-demand domain skills, project memory templates, and Windows PowerShell 5.1 validation tooling.

### Core Design Principles

- **Windows 11 & Windows PowerShell 5.1 Native:** Runs without external PowerShell modules or automatic network access.
- **Gemini-Only Environment:** Built exclusively for Google Gemini models in Antigravity Desktop—no Claude, Codex, or third-party model dependencies.
- **Portable & Selective Installation:** Install only the profiles your repository needs (`frontend`, `backend`, `ai`, `quality`, etc.) or `full-kit` into any new or existing repository.
- **Non-Destructive by Default:** Never overwrites `~/.gemini/config/config.json`, `~/.gemini/config/mcp_config.json`, `.gravitas/`, or developer-owned files. User-modified kit files are preserved via 3-way SHA256 checks.
- **Native Antigravity Formats:** Uses `.agents/rules/*.md`, `.agents/skills/<name>/SKILL.md`, and `.agents/agents/*.md`. Legacy `.agents/workflows/*.md` files are omitted in favor of Agent Skills and `run_workflow`.

---

## B. Features and Capabilities

Verified against the current `v1.5.2` repository:

- **139 Engineering Skills (`.agents/skills/`):** On-demand skills spanning orchestration, project memory, token optimization, research intelligence & MCP routing, reuse discovery & evaluation, frontend & UI/UX, motion/3D/shaders, backend & infrastructure, and testing/security/quality assurance.
- **5 Engineering Rules (`.agents/rules/`):** Concise, always-on rules (`approval-policy.md`, `core-engineering.md`, `reuse-first.md`, `security.md`, `token-efficiency.md`) sized within Antigravity's `defaultRulesBudget`.
- **2 Kit-Defined Agents (`.agents/agents/`):** `architect` and `implementer`, layered cleanly alongside `gravitas-native` roles without shadowing them.
- **Global Skill Reuse:** Automatically detects and reuses globally installed skills (such as `ui-ux-pro-max`, `design-system`, `ui-styling`) under `~/.agents/skills/` to avoid unnecessary duplication.
- **Project Detection & Intelligent Onboarding:** Read-only repository scanner (`scripts/intelligence/Get-ProjectProfile.ps1`) and adaptive recommender (`scripts/intelligence/Get-ProfileRecommendations.ps1`) supporting React/Next.js, MERN, Java/Spring Boot, Python/FastAPI, and AI/GraphRAG stacks.
- **Skill Recommendation & Task Routing:** `scripts/intelligence/Get-TaskResourceRoute.ps1` routes engineering tasks across 9 intents (`ui`, `debugging`, `api`, `database`, `rag`, `security`, `distributed-systems`, `browser-testing`, `spec`) to the minimal relevant skill and agent set.
- **Frontend & UI/UX Engineering Resources:** Design system profiling (`scripts/frontend/Get-DesignSystemProfile.ps1`), motion profiling (`scripts/motion/Get-MotionProfile.ps1`), accessibility, metadata, and shadcn/ui / 21st / Stitch / Magic UI workflows.
- **Backend & Infrastructure Resources:** Backend architecture profiling (`scripts/backend/Get-BackendProfile.ps1`), API contract engineering, database expand-and-contract migrations, distributed messaging, and cloud/container workflows.
- **Testing, Debugging, Security & Quality Workflows:** Quality profiling (`scripts/quality/Get-QualityProfile.ps1`), systematic debugging, Playwright E2E, STRIDE threat modeling, supply-chain security, and release quality gates.
- **Multi-Agent Discovery & Activation:** `scripts/activation/Enable-KitMultiAgent.ps1` discovers repository, kit, and `gravitas-native` agent definitions and generates `.agents/AGENT-ACTIVATION.md`.
- **Optional MCP Integrations:** Opt-in configuration templates and audit checks for Context7, Exa, Firecrawl, GitHub MCP, 21st Magic, and Google Stitch.
- **Credential Management:** `scripts/credentials/Set-KitCredentials.ps1` using Win32 `advapi32.dll` P/Invoke (`CredWriteW` / `CredReadW` / `CredDeleteW`) for Windows Credential Manager plus framework-aware `.env` / `.env.local` protection.
- **Installer GUI with 14 Wizard Steps:** Native Windows 11 WPF installer (`scripts/Start-KitInstallerGui.ps1`) with Guided and Advanced modes, live background progress, cancel/retry, and non-secret resume persistence.
- **Installation Validation, Health Dashboard & Lifecycle Management:** Offline validator (`scripts/Test-KitInstallation.ps1`), readiness verifier (`scripts/activation/Test-KitAiReadiness.ps1`), health dashboard (`scripts/dashboard/Get-KitHealthDashboard.ps1`), and lifecycle manager (`scripts/lifecycle/Invoke-KitLifecycle.ps1`).
- **Safe Installation, Backups, Rollback & User-File Preservation:** Transactional locking, automatic backups (configurable retention), failure rollback, path-traversal/junction rejection, and 3-way SHA256 user-edit preservation.

---

## C. Requirements

### Required Prerequisites

| Requirement | Details |
| :--- | :--- |
| **Operating System** | Windows 11 |
| **IDE / AI Runtime** | Google Antigravity Desktop (`2.38.0+`, Gemini-only) |
| **Shell** | Windows PowerShell 5.1 (`powershell.exe`, built into Windows 11) |
| **Filesystem Permissions** | Read access to the kit directory and read/write access to the target project directory (and Windows Credential Manager if storing optional credentials in the Windows Vault) |

### Optional Integrations & Conditional Tools

| Component | When Required |
| :--- | :--- |
| **Node.js (`node` / `npm` / `npx`)** | Only when your target project uses Node/JavaScript/TypeScript or when running `npx`-based stdio MCP servers (such as 21st Magic MCP) |
| **External API Credentials** | **Completely optional** for core kit installation; only needed for opt-in external services or authenticated MCP servers |
| **MCP Services** | Optional global integrations configured in `~/.gemini/config/mcp_config.json` (see [Section G](#g-mcp-integrations) and [setup/MCP-SETUP.md](setup/MCP-SETUP.md)) |
| **Project Build Tools (`mvn`, `gradle`, `python`, `docker`)** | Only when building or running those respective target project stacks |

---

## D. Installation and Startup

### Quick Launch (GUI Installer)

1. Open **Windows PowerShell** (`powershell.exe`).
2. Navigate to the kit repository:
   ```powershell
   Set-Location "D:\Full Stack\Project\Antigravity-Engineering-Kit"
   ```
3. Launch the native Windows 11 WPF GUI installer using the reusable relative command:
   ```powershell
   powershell.exe -NoProfile -STA -ExecutionPolicy Bypass -File ".\scripts\Start-KitInstallerGui.ps1"
   ```
   Or launch directly from any working directory using the full path:
   ```powershell
   powershell.exe -NoProfile -STA -ExecutionPolicy Bypass -File "D:\Full Stack\Project\Antigravity-Engineering-Kit\scripts\Start-KitInstallerGui.ps1"
   ```
4. Complete the 14-step wizard (selecting **Guided** or **Advanced** mode).
5. Select your target project directory (or create a new folder).
6. Verify the installation on the **Verification & Readiness** and **Completion Report** screens (or via CLI using `Test-KitInstallation.ps1`).

### Startup & Validation Options (`Start-KitInstallerGui.ps1`)

Verified parameters in `scripts/Start-KitInstallerGui.ps1`:

- **Validate XAML & control bindings headlessly (without keeping the UI open):**
  ```powershell
  powershell.exe -NoProfile -STA -ExecutionPolicy Bypass -File ".\scripts\Start-KitInstallerGui.ps1" -ValidateXamlOnly
  ```
- **Pre-fill a target repository path:**
  ```powershell
  powershell.exe -NoProfile -STA -ExecutionPolicy Bypass -File ".\scripts\Start-KitInstallerGui.ps1" -InitialTargetPath "D:\Projects\MyApp"
  ```
- **Capture rendered screenshots of all 14 steps into a directory (for visual QA):**
  ```powershell
  powershell.exe -NoProfile -STA -ExecutionPolicy Bypass -File ".\scripts\Start-KitInstallerGui.ps1" -InitialTargetPath "D:\Projects\MyApp" -CaptureScreenshotsDir "D:\Temp\KitScreenshots"
  ```

### CLI Alternative (Guided Onboarding & Direct Profile Install)

If you prefer a terminal workflow instead of the GUI:

```powershell
# 1. Preview adaptive recommendations (zero mutations)
powershell.exe -NoProfile -ExecutionPolicy Bypass -File ".\scripts\onboarding\Start-KitOnboarding.ps1" -TargetPath "D:\Projects\MyApp" -DryRun

# 2. Run guided onboarding (prompts for approval, or pass -ApproveRecommendations)
powershell.exe -NoProfile -ExecutionPolicy Bypass -File ".\scripts\onboarding\Start-KitOnboarding.ps1" -TargetPath "D:\Projects\MyApp"

# Or install specific profiles directly:
powershell.exe -NoProfile -ExecutionPolicy Bypass -File ".\scripts\Install-Kit.ps1" -TargetPath "D:\Projects\MyApp" -Profiles frontend,backend -ResolveDependencies
```

See [setup/GETTING-STARTED.md](setup/GETTING-STARTED.md) and [setup/PROFILES.md](setup/PROFILES.md) for stack walkthroughs and profile details.

---

## E. GUI Installer Walkthrough (14 Steps)

`scripts/Start-KitInstallerGui.ps1` orchestrates the kit's CLI engines through a 14-step WPF wizard with **Dark** and **Light** theme support:

| Step | Screen | What It Does |
|---:|---|---|
| **1** | **Welcome** | Displays workspace guarantees and lets you choose **Guided** mode (recommended defaults) or **Advanced** mode (full profile/skill/integration control). |
| **2** | **Project Directory** | Enter or browse for the target repository path, optionally check *Create if missing*, and detect existing kit installations or saved `.engineering\.kit-gui-resume.json` state. |
| **3** | **Environment Detection** | Checks local tools (`git`, `node`, `npm`, `pnpm`, `python`, `java`, `docker`, etc.) with `Installed`, `Missing`, and `Optional` badges. |
| **4** | **Project Analysis** | Runs `Get-ProjectProfile.ps1` to display detected languages, frameworks, package managers, testing tools, and AI infrastructure. |
| **5** | **Profile Selection** | Choose **Recommended** (stack-adaptive), **Complete** (`139` kit skills + global skill reuse), or **Custom** profile selection. |
| **6** | **Skills & Resources** | Searchable/filterable skill browser (`All Actions`, `INSTALL`, `GLOBAL_REUSED`, `BLOCKED`) powered by `Resolve-KitSkillReuse.ps1`. |
| **7** | **Dependency Resolution** | Shows resolved profile dependencies (`Selected` vs `Required Dependency`) and `READY` / `BLOCKED` status. |
| **8** | **Credential Configuration** | Optional masked `PasswordBox` (with Show/Hide toggle) to store credentials in Windows Credential Manager and/or framework-appropriate `.env`/`.env.local`. **You can skip this step completely.** |
| **9** | **MCP & Integrations** | Displays global MCP integrations (`Context7 Docs`, `Exa Search`, `Chrome DevTools`) with configuration/auth status and `ConfigureNow` / `Skip` / `ConfigureLater` / `Remove` choices. |
| **10** | **Multi-Agent Activation** | Visualizes the 6-role agent architecture, distinguishing `ACTIVE_IN_RUNTIME`, `INSTALLED`, and `NEEDS_RUNTIME_VERIFICATION`, with an option to skip activation. |
| **11** | **Installation Review** | Pre-flight summary of target path, selected profiles, skill counts, credential/MCP choices, and agent activation before clicking **Install Now**. |
| **12** | **Live Progress** | Runs `Install-Kit.ps1`, `Enable-KitMultiAgent.ps1`, `Set-KitCredentials.ps1`, and `Test-KitAiReadiness.ps1` in a background `Runspace` with 4 live task cards, expandable logs, **Cancel**, and **Retry**. |
| **13** | **Verification & Readiness** | Displays the `INSTALL → CONFIGURE → ACTIVATE → CONNECT → VERIFY → READY` pipeline status cards from `Test-KitAiReadiness.ps1`. |
| **14** | **Completion Report** | Summarizes installed counts and provides quick actions: **Open Project Folder**, **Open AGENT-ACTIVATION.md**, and **Finish**. |

> **Resume & Cancellation:** Non-secret wizard state is saved to `<TargetRepo>\.engineering\.kit-gui-resume.json` so an interrupted setup can be resumed from the **Project Directory** step. Secrets are **never** written to resume files.

---

## F. Credential Configuration

**API keys are completely optional for core kit installation.** Installing with zero credentials is fully supported and must never block core rules, skills, agents, or local workflows.

### Options During Setup

1. **Skip Credentials:** Leave credentials skipped in GUI Step 8 (or omit `Set-KitCredentials.ps1` in CLI). Core kit features work 100% offline.
2. **Configure Later:** Install the kit now and run `scripts/credentials/Set-KitCredentials.ps1` whenever an integration requires a key.
3. **Optional Integration-Specific Credentials:** Store keys only for opt-in services you actively use.

### Security Architecture (`scripts/credentials/Set-KitCredentials.ps1`)

- **Windows Credential Manager (Win32 P/Invoke):** Uses `advapi32.dll` (`CredWriteW`, `CredReadW`, `CredDeleteW`, `CredFree`) via `Add-Type`—never passes secrets as `cmdkey.exe` command-line arguments.
- **Framework-Aware Environment Files:** Automatically selects `.env.local` for Next.js / Vite projects or `.env` for FastAPI / Express / Spring Boot projects, with restricted Windows ACLs.
- **`.env.example` Placeholders:** Generates non-secret placeholders (e.g., `<YOUR_OPENAI_API_KEY>`) without writing real secret values.
- **`.gitignore` & Git-Tracking Protection:** Verifies the target `.env*` file is ignored by `.gitignore` and not tracked by Git.
- **Secret Redaction:** Console and JSON outputs redact secret values and report only status flags (`VALUE_PROVIDED`, `FORMAT_VALID`, `STORED_SECURELY`, `ENV_CONFIGURED`, `APPLICATION_CAN_READ`).
- **Frontend Secret Boundaries:** Explicitly blocks writing server/private secrets to public client-exposed prefixes (`VITE_*`, `NEXT_PUBLIC_*`) with `SECURITY_BOUNDARY_VIOLATION`.

### Credential Lifecycle Commands

```powershell
# Store a credential in Windows Credential Manager and framework-aware .env/.env.local
powershell.exe -NoProfile -ExecutionPolicy Bypass -File ".\scripts\credentials\Set-KitCredentials.ps1" -TargetPath "D:\Projects\MyApp" -Action Set -VariableName "OPENAI_API_KEY" -StoreInWindowsVault -WriteEnvFile

# Validate / Rotate / VerifyAppRead / Remove
powershell.exe -NoProfile -ExecutionPolicy Bypass -File ".\scripts\credentials\Set-KitCredentials.ps1" -TargetPath "D:\Projects\MyApp" -Action Validate -VariableName "OPENAI_API_KEY"
powershell.exe -NoProfile -ExecutionPolicy Bypass -File ".\scripts\credentials\Set-KitCredentials.ps1" -TargetPath "D:\Projects\MyApp" -Action Rotate -VariableName "OPENAI_API_KEY" -StoreInWindowsVault -WriteEnvFile
powershell.exe -NoProfile -ExecutionPolicy Bypass -File ".\scripts\credentials\Set-KitCredentials.ps1" -TargetPath "D:\Projects\MyApp" -Action VerifyAppRead -VariableName "OPENAI_API_KEY"
powershell.exe -NoProfile -ExecutionPolicy Bypass -File ".\scripts\credentials\Set-KitCredentials.ps1" -TargetPath "D:\Projects\MyApp" -Action Remove -VariableName "OPENAI_API_KEY" -StoreInWindowsVault -WriteEnvFile
```

See [setup/AUTH-AND-ENV-GUIDE.md](setup/AUTH-AND-ENV-GUIDE.md) for the full credential matrix.

---

## G. MCP Integrations

**Model Context Protocol (MCP)** allows Antigravity Desktop to connect to external documentation, search, browser, or platform services.

### Global vs. Per-Project Scope

MCP integrations are **globally installed** at the Antigravity Desktop / user level (`~/.gemini/config/mcp_config.json` and `~/.gemini/config/plugins/`)—they are **not** copied into every target repository. Installing the `integrations` profile in a repository only copies reference fragments under `upstream/integrations/`.

### Configuration vs. Authentication vs. Connection vs. Execution

1. **Configured (`CONFIGURED`):** Valid entry exists in `~/.gemini/config/mcp_config.json` using `"serverUrl"` (Streamable HTTP) or `"command"`/`"args"` (Stdio), with no unexpanded `${VAR}` placeholders.
2. **Authenticated (`AUTHENTICATED`):** Required OAuth session or token is present.
3. **Connected (`CONNECTED`):** Antigravity Desktop connects to the MCP server and can list its resources (`list_resources` / `read_resource`).
4. **Verified Tool Execution (`VERIFIED`):** The MCP tools (`resolve-library-id`, `query-docs`, `web_search_exa`, `web_fetch_exa`, etc.) are registered in the active model session's toolset and execute successfully.

### Current Global Integration Status (Verified Honestly)

- **Context7 (`v1.0.1`):**
  - Official OAuth endpoint configured (`https://mcp.context7.com/mcp/oauth` in `~/.gemini/config/mcp_config.json`; plugin config uses `https://mcp.context7.com/mcp`).
  - MCP resource access verified (`list_resources` returns `skill://context7-mcp/SKILL.md`).
  - Tool schemas (`resolve-library-id.json`, `query-docs.json`) are present on disk under `~/.gemini/antigravity/mcp/context7_context7/`.
  - **Limitation:** Callable tool execution is **not yet verified** in the active session because Antigravity Desktop has not registered the tools (`Eager:` / `Lazy:`) into the active model session's tool declarations.
- **Exa (`v1.0.0`):**
  - Endpoint configured (`https://mcp.exa.ai/mcp`).
  - Includes 2 skills (`exa-web-search`, `exa-fetch`) and 1 rule (`AGENTS.md`).
  - MCP resource access verified (`list_resources` returns `exa://tools/list` and `skill://search/SKILL.md`; `read_resource` on `exa://tools/list` advertises `web_search_exa` and `web_fetch_exa` as `"enabled": true`).
  - **Limitation:** Callable tool execution is **not yet verified** in the active session because Antigravity Desktop has not registered the tools into the active model session's tool declarations.

### Adding, Auditing, and Removing MCP Integrations Safely

- **Add:** Merge only the desired `"mcpServers"` block into `$env:USERPROFILE\.gemini\config\mcp_config.json` (see [setup/MCP-SETUP.md](setup/MCP-SETUP.md) and `configs/mcp.example.json`), then restart Antigravity Desktop.
- **Audit:**
  ```powershell
  powershell.exe -NoProfile -ExecutionPolicy Bypass -File ".\scripts\lifecycle\Invoke-KitLifecycle.ps1" -TargetPath "D:\Projects\MyApp" -Action AuditMcp
  ```
- **Remove:** Delete the specific server entry from `$env:USERPROFILE\.gemini\config\mcp_config.json` and restart Antigravity Desktop.

---

## H. Multi-Agent Architecture

The kit defines and coordinates a multi-agent workflow without modifying or shadowing `gravitas-native`:

| Agent Role | Source | Responsibility |
| :--- | :--- | :--- |
| **Main Antigravity Orchestrator** | Antigravity Runtime | Primary coordinator; investigates, plans, delegates, and enforces approval gates. |
| **Architect** | `.agents/agents/architect.md` (Kit) | Read-only systems architect for design analysis, reuse evaluation, API/component specs, and migration risk assessment. |
| **Implementer** | `.agents/agents/implementer.md` (Kit) | Scoped implementation engineer executing approved plans within declared file ownership and running targeted verification tests. |
| **Gravitas `investigator`** | `gravitas-native` Plugin | Root-cause and codebase investigation role (global plugin). |
| **Gravitas `impact-auditor`** | `gravitas-native` Plugin | Blast-radius and dependency impact review role (global plugin). |
| **Gravitas `verifier`** | `gravitas-native` Plugin | Independent post-edit verification role (global plugin). |

### Discovery vs. Runtime Invocation

`scripts/activation/Enable-KitMultiAgent.ps1` generates `.agents/AGENT-ACTIVATION.md` and explicitly distinguishes five stages:

1. **Agent Definition Discovery:** Confirming `.agents/agents/*.md` and `gravitas-native` plugin files exist on disk.
2. **Agent Installation / Availability:** Recording `INSTALLED` (kit agents) or `NATIVE_PLUGIN_DETECTED` (`gravitas-native`).
3. **Runtime Invocation:** Actually calling `invoke_subagent` inside a live Antigravity Desktop session.
4. **Successful Delegation:** Receiving a completed, scoped response from the subagent.
5. **Independent Verification:** Confirming changes via tests/validators after delegation.

> **Important:** `gravitas-native` runtime availability depends on the active Antigravity Desktop environment and plugin state. Static file discovery (`INSTALLED` / `NATIVE_PLUGIN_DETECTED`) does not guarantee every discovered agent can be invoked in every session (`NEEDS_RUNTIME_VERIFICATION`).

---

## I. Skills, `GEMINI.md` Orchestration, and Resource Usage

The kit includes a central root instruction file ([GEMINI.md](GEMINI.md)) as part of the `core` profile. When you open an onboarded repository in Google Antigravity Desktop, Antigravity automatically discovers `GEMINI.md` (walking up from your working directory to the repository root) and applies it alongside `.agents/rules/*.md`.

### How Automatic Orchestration Works

- **Automatic Task Classification:** Ordinary natural-language prompts (e.g., *"Build a modern SaaS dashboard"*, *"Fix this API bug"*, *"Optimize database queries"*) are classified across 12+ domains simultaneously without requiring you to name skills or plugins.
- **3-Level Progressive Skill Loading:** Antigravity injects only skill names and descriptions at session start. `GEMINI.md` instructs Gemini to read only the relevant `SKILL.md` files on demand (**never loading all 139 skills into every conversation**).
- **Global Skill Reuse:** Prioritizes existing project resources, then global skills (`~/.agents/skills/`, such as `ui-ux-pro-max`), then kit skills (`.agents/skills/`), avoiding duplicate installations.
- **Superpowers Discovery:** Uses genuine installed Superpowers workflows (`brainstorming`, `systematic-debugging`, `test-driven-development`, `writing-plans`, `executing-plans`, `verification-before-completion`, `requesting-code-review`) when warranted, without forcing ceremony on simple questions.
- **MCP & Agent Honesty:** Distinguishes configured/resource-accessible MCP servers from callable session tools and static agent definitions from live `invoke_subagent` execution.

### Existing Instruction Preservation & Safe Merge

- **Clean repo:** `core` installs canonical `GEMINI.md` into the target root.
- **Existing `GEMINI.md` or `AGENTS.md`:** Preserved byte-for-byte (`PRESERVED`, `MERGE_RECOMMENDED`, or `CONFLICT`). Onboarding writes `.engineering/GEMINI.kit-reference.md` so you can review or run an explicit user-approved merge (`Invoke-KitInstructionMerge -ApproveMerge`, which creates a backup first).
- **Updating & Removing:** `Invoke-KitLifecycle.ps1` uses 3-way SHA256 checks (`USER_MODIFIED` files are never overwritten during `Repair`/`Update`), and `Uninstall-Kit.ps1` only removes unmodified kit-owned `GEMINI.md` files (preserving ambiguous or user-owned instructions).
- **Verifying Instruction Readiness:** Run `scripts/activation/Test-KitAiReadiness.ps1 -TargetPath "<repo>"` (or check GUI Step 4/11/13) to inspect `instruction_resolution.status` (`VERIFIED`, `INSTALLED`, `PRESERVED`, `USER_MODIFIED`, `MERGE_RECOMMENDED`, `CONFLICT`, `NEEDS_SETUP`), then open the workspace in a fresh Antigravity Desktop session to verify live loading.

### Recommended Workflow Inside Antigravity

1. **Understand the task:** Clarify intent, constraints, and target files.
2. **Discover relevant skills:** Use `scripts/intelligence/Get-TaskResourceRoute.ps1 -Task "<task>" -TargetPath "<repo>"` or Antigravity's skill descriptions to identify only matching skills.
3. **Load only relevant instructions:** Read only the `SKILL.md` files needed for the active task.
4. **Reuse global skills when available:** Prefer globally installed skills (e.g., `ui-ux-pro-max` under `~/.agents/skills/`) rather than duplicating them locally.
5. **Avoid unnecessary duplication:** Check `scripts/reuse/Find-ReusableAssets.ps1` and existing project utilities before creating new code.
6. **Delegate to available agents:** Route architecture review to `architect`, scoped edits to `implementer`, and verification to `verifier` when available.
7. **Verify completed work:** Run deterministic project tests and kit validators before claiming completion.

---

## J. Validation and Testing

### Validation Scripts

| Script | Purpose |
| :--- | :--- |
| `scripts/validate.ps1` | Master read-only validator: directory structure, rule size/token budgets (`24 KB` per file, `20,000` tokens total), YAML frontmatter, JSON syntax, secret scanning, and `MANIFEST.yaml` consistency. |
| `scripts/validate-quality.ps1` | Phase 11 isolated fixture validator for `Get-QualityProfile.ps1`, read-only invariants, and PS 5.1 AST checks. |
| `scripts/validate-installer.ps1` | Phase 12 isolated fixture validator for `Install-Kit.ps1`, `Uninstall-Kit.ps1`, `Test-KitInstallation.ps1`, rollback, and security boundaries. |
| `scripts/validate-v150.ps1` | v1.5.0 validator for Project Intelligence, adaptive recommendations, task routing, onboarding, lifecycle actions, and health dashboard. |
| `scripts/validate-v151-e2e.ps1` | v1.5.1 end-to-end validator across 5 project stacks, adversarial safety tests, routing categories, and lifecycle actions. |
| `scripts/validate-v152-gui.ps1` | v1.5.2 validator for WPF XAML loading, non-secret resume state, 139-skill resolution, Win32 Credential Manager P/Invoke, multi-agent activation, and readiness checks. |

### Running Validation

```powershell
# Run the master validator
powershell.exe -NoProfile -ExecutionPolicy Bypass -File ".\scripts\validate.ps1"

# Run the v1.5.2 GUI & activation validator
powershell.exe -NoProfile -ExecutionPolicy Bypass -File ".\scripts\validate-v152-gui.ps1"

# Validate an installed target repository offline
powershell.exe -NoProfile -ExecutionPolicy Bypass -File ".\scripts\Test-KitInstallation.ps1" -TargetPath "D:\Projects\MyApp" -Json
```

### Latest Reported Validation Results

*(Historical results reported prior to this documentation-only update; not re-executed during README editing.)*

| Suite / Check | Latest Reported Result |
| :--- | :--- |
| Quality (`validate-quality.ps1`) | **30/30** |
| Installer (`validate-installer.ps1`) | **37/37** |
| v1.5.0 (`validate-v150.ps1`) | **11/11** |
| v1.5.1 E2E (`validate-v151-e2e.ps1`) | **11/11** |
| v1.5.2 GUI (`validate-v152-gui.ps1`) | **9/9** |
| GUI Controls Bound | **68/68** |
| GUI Wizard Screens Rendered | **14/14** |

---

## K. Lifecycle and Maintenance

Use `scripts/lifecycle/Invoke-KitLifecycle.ps1` (supports `-TargetPath`, `-Action`, `-McpConfigPath`, `-Json`) and `scripts/Install-Kit.ps1` / `scripts/Uninstall-Kit.ps1` to maintain an installed repository:

| Task | Command |
| :--- | :--- |
| **Check installation status** | `powershell.exe -NoProfile -ExecutionPolicy Bypass -File ".\scripts\lifecycle\Invoke-KitLifecycle.ps1" -TargetPath "D:\Projects\MyApp" -Action Status` |
| **Verify installed resources** | `powershell.exe -NoProfile -ExecutionPolicy Bypass -File ".\scripts\lifecycle\Invoke-KitLifecycle.ps1" -TargetPath "D:\Projects\MyApp" -Action Verify` |
| **Repair missing/corrupted kit files** | `powershell.exe -NoProfile -ExecutionPolicy Bypass -File ".\scripts\lifecycle\Invoke-KitLifecycle.ps1" -TargetPath "D:\Projects\MyApp" -Action Repair` |
| **Update resources (preserves user edits)** | `powershell.exe -NoProfile -ExecutionPolicy Bypass -File ".\scripts\lifecycle\Invoke-KitLifecycle.ps1" -TargetPath "D:\Projects\MyApp" -Action Update` |
| **Audit MCP configuration** | `powershell.exe -NoProfile -ExecutionPolicy Bypass -File ".\scripts\lifecycle\Invoke-KitLifecycle.ps1" -TargetPath "D:\Projects\MyApp" -Action AuditMcp` |
| **Inspect orphaned files** | `powershell.exe -NoProfile -ExecutionPolicy Bypass -File ".\scripts\lifecycle\Invoke-KitLifecycle.ps1" -TargetPath "D:\Projects\MyApp" -Action Orphans` |
| **View project health dashboard** | `powershell.exe -NoProfile -ExecutionPolicy Bypass -File ".\scripts\dashboard\Get-KitHealthDashboard.ps1" -TargetPath "D:\Projects\MyApp"` |
| **Remove kit safely (unmodified files only)** | `powershell.exe -NoProfile -ExecutionPolicy Bypass -File ".\scripts\lifecycle\Invoke-KitLifecycle.ps1" -TargetPath "D:\Projects\MyApp" -Action Remove` |
| **Restore from backup** | `powershell.exe -NoProfile -ExecutionPolicy Bypass -File ".\scripts\Install-Kit.ps1" -TargetPath "D:\Projects\MyApp" -RestoreBackup "<backup-id>"` |

### How User Modifications Are Preserved

`Invoke-KitLifecycle.ps1` performs a **3-way SHA256 comparison** (`installed_sha256` vs `disk_sha256` vs `kit_source_sha256`). Any kit-managed file modified by you on disk (`user_modified`) is **never** silently overwritten during `Repair`, `Update`, or `Remove` (unless `-Force` is explicitly passed to `Uninstall-Kit.ps1`, which still creates a backup first).

### Visual Uninstaller, Project-Local Launcher & Git Hygiene

- **One-Click Project-Local Launcher (`Uninstall-Antigravity-Engineering-Kit.cmd`):** Every installed repository receives `Uninstall-Antigravity-Engineering-Kit.cmd` and a self-contained 10-step WPF visual uninstaller (`scripts/Start-KitUninstallerGui.ps1`). Double-click the `.cmd` file in Windows Explorer (or run `powershell.exe -NoProfile -STA -ExecutionPolicy Bypass -File ".\scripts\Start-KitUninstallerGui.ps1" -InitialTargetPath "D:\Projects\MyApp"`) to inspect inventory, user modifications, dry-run preview, backup retention, and `.gitignore` cleanup before confirming removal. It works even if the project was moved or the original Kit checkout was deleted.
- **Git Hygiene (`.gitignore` Managed Section):** `Install-Kit.ps1` idempotently adds a delimited block (`# BEGIN ANTIGRAVITY ENGINEERING KIT - MANAGED` … `# END ANTIGRAVITY ENGINEERING KIT - MANAGED`) ignoring only Kit-managed launcher/state/backup/report paths (`Uninstall-Antigravity-Engineering-Kit.cmd`, `scripts/Start-KitUninstallerGui.ps1`, `scripts/Uninstall-Kit.ps1`, `scripts/gui/Kit-GuiTheme.xaml`, `.engineering/kit-installation.json`, `.engineering/.kit-transaction.json`, `.engineering/.kit-install.lock`, `.engineering/.kit-gui-resume.json`, `.engineering/.kit-backups/`, `.engineering/ONBOARDING-REPORT.md`, `.engineering/GEMINI.kit-reference.md`). Existing `.gitignore` rules, source code, `.env.example`, and user `.agents/` / `.engineering/` assets are never hidden. If any Kit-managed path is already tracked in Git, the installer reports it with `git rm --cached` remediation guidance without modifying the Git index. On uninstall, only the managed `.gitignore` block is removed.

See [setup/UPDATES-AND-MAINTENANCE.md](setup/UPDATES-AND-MAINTENANCE.md) for full details.

---

## L. Troubleshooting

1. **PowerShell execution policy blocks `.ps1` scripts:**
   - Always pass `-ExecutionPolicy Bypass` (e.g., `powershell.exe -NoProfile -STA -ExecutionPolicy Bypass -File ".\scripts\Start-KitInstallerGui.ps1"`).
2. **WPF GUI fails to launch without `-STA`:**
   - Windows Presentation Foundation requires a Single-Threaded Apartment. Always include `-STA` when launching `Start-KitInstallerGui.ps1`.
3. **`$card` encoding / Windows PowerShell 5.1 compatibility errors:**
   - PowerShell 5.1 reads `.ps1` files without a UTF-8 BOM using the system ANSI code page, so smart quotes, em-dashes, or non-ASCII characters in strings can corrupt AST parsing (for example, causing `$card` block parse errors). Keep custom scripts pure ASCII (or UTF-8 with BOM) and verify with `.\scripts\validate-v152-gui.ps1`.
4. **GUI fails to load or bind controls:**
   - Run `powershell.exe -NoProfile -STA -ExecutionPolicy Bypass -File ".\scripts\Start-KitInstallerGui.ps1" -ValidateXamlOnly` to verify XAML loading and control bindings headlessly.
5. **Credential configuration errors (`SECURITY_BOUNDARY_VIOLATION` or missing `.env`):**
   - Never use `VITE_*` or `NEXT_PUBLIC_*` for private API secrets. Ensure the target path is a valid local directory (not a UNC path, traversal `..`, or NTFS junction).
6. **MCP authentication (`401 Unauthorized`) or connection failures:**
   - Antigravity does **not** expand `${VAR}` placeholders in `~/.gemini/config/mcp_config.json`—it sends `${VAR}` literally. Replace placeholders with your real token in user-local `mcp_config.json` or use an `/mcp/oauth` endpoint. Do **not** delete your global configuration or all plugins as a generic fix.
7. **MCP tools missing from a new conversation:**
   - Confirm the server is in `~/.gemini/config/mcp_config.json`, restart Antigravity Desktop, and check `Test-KitResources.ps1` / `Invoke-KitLifecycle.ps1 -Action AuditMcp`. If `list_resources` works but no `Eager:`/`Lazy:` tools appear in the session toolset, the Antigravity host runtime has not registered that server's tools in the active model session.
8. **Exa plugin installation directory lock (`Access is denied`):**
   - Antigravity Desktop or a background sidecar process may hold a lock on `~/.gemini/config/plugins/exa-web/`. Close Antigravity Desktop completely before updating or repairing that plugin directory; do not wipe unrelated global configs.
9. **Agent discovered on disk but not invokable at runtime:**
   - `Enable-KitMultiAgent.ps1` verifies definition files (`INSTALLED` / `NATIVE_PLUGIN_DETECTED`), whereas runtime `invoke_subagent` depends on Antigravity Desktop's active session and `gravitas-native` plugin state. Start a fresh Antigravity session in the target workspace and test delegation directly.
10. **Missing project dependencies (`NEEDS_SETUP` for `mvn`, `gradle`, `node`, `python`):**
    - Install the missing runtime on `PATH` or add the project's wrapper (`mvnw.cmd` / `gradlew.bat`).
11. **Installation rollback and resume:**
    - If an install is interrupted, `Install-Kit.ps1` rolls back failed transactions automatically, and the GUI saves non-secret progress to `.engineering\.kit-gui-resume.json` so you can click **Resume** on Step 2. You can also restore any prior snapshot via `Install-Kit.ps1 -TargetPath "<repo>" -RestoreBackup "<backup-id>"`.

See [setup/TROUBLESHOOTING.md](setup/TROUBLESHOOTING.md) for additional troubleshooting steps.

---

## M. Version and Release Information

- **Current Version:** `1.5.2` (see [VERSION](VERSION) and [MANIFEST.yaml](MANIFEST.yaml))
- **Release Milestone:** Phase 20 — Final Visual Installer Freeze
- **Roadmap Policy:** `v1.5.2` is the **final planned feature release**. No `v1.6.0` feature roadmap is planned.
- **Future Scope:** Maintenance-only (`1.5.x` patches limited to bug fixes, security fixes, compatibility updates, upstream resource updates, and regression/documentation fixes).
- **Compatibility Guarantees (`1.x`):** Preserves `.engineering/kit-installation.json` schema `1.0`, Windows PowerShell 5.1 compatibility, Gemini-only model constraints, and non-destructive `Preserve` collision defaults.

---

## Original Foundation, Profiles & Delivery Roadmap (Preserved)

### Installation Philosophy

- **Non-destructive:** Never overwrite `~/.gemini/config/config.json`, `~/.gemini/config/mcp_config.json`, `.gravitas/`, or existing project documentation.
- **Separation of concerns:** Machine-level MCP registrations and credentials stay outside repositories; project-level rules, skills, and `.engineering/` memory stay scoped to the target repo.
- **Progressive disclosure:** Keep always-on rules concise (< 24 KB per file, well within Antigravity's 20,000-token `defaultRulesBudget`) and load domain skills on demand.

### Foundation Structure (Phases 2–12)

- `.agents/agents/` — Kit-unique Antigravity custom agents (`architect`, `implementer`)
- `.agents/rules/` — Concise, always-on Antigravity engineering rules
- `.agents/skills/` — On-demand skills across Phases 3–11 (orchestration, project memory, token optimization, research intelligence & MCP routing, reuse discovery & evaluation, frontend & UI/UX, motion & 3D/shaders, backend & infrastructure, and testing/security/quality assurance)
- `core/` — Approval gate specifications, `gravitas-native` integration, `installer/`, `orchestration/`, `memory/`, `optimization/`, `research/`, `reuse/`, `frontend/`, `motion/`, `backend/`, and `quality/` policies
- `references/` — Provenance and license register (`upstream-sources.yaml`)
- `configs/` — Safe MCP configuration examples and Gemini-only model routing
- `scripts/` — Windows PowerShell 5.1 installer (`Install-Kit.ps1`, `Uninstall-Kit.ps1`, `Test-KitInstallation.ps1`, `installer/`) and read-only validation, measurement & discovery tooling (`validate.ps1`, `validate-*.ps1`)
- `docs/` — Phase status and handoff records

### Portable Installer Usage (Phase 12)

- **Supported Environment:** Windows 11, Windows PowerShell 5.1 (`5.1+`), zero external package dependencies, no automatic network access.
- **Selective Profiles:** `core`, `agents`, `memory`, `optimization`, `research`, `reuse`, `frontend`, `motion`, `backend`, `quality`, `ai`, `creative-web`, `engineering`, `infrastructure`, `integrations`, and the `full-kit` bundle (`scripts/installer/kit-profiles.json`).
- **Dry-Run Preflight:**
  ```powershell
  powershell -ExecutionPolicy Bypass -File scripts/Install-Kit.ps1 -TargetPath "C:\path\to\repo" -Profiles frontend -ResolveDependencies -DryRun
  ```
- **Selective Install (with Dependency Resolution):**
  ```powershell
  powershell -ExecutionPolicy Bypass -File scripts/Install-Kit.ps1 -TargetPath "C:\path\to\repo" -Profiles frontend,backend -ResolveDependencies
  ```
- **Full-Kit Install:**
  ```powershell
  powershell -ExecutionPolicy Bypass -File scripts/Install-Kit.ps1 -TargetPath "C:\path\to\repo" -Profiles full-kit
  ```
- **Transactional Update (Preserving User & Modified Files by Default):**
  ```powershell
  powershell -ExecutionPolicy Bypass -File scripts/Install-Kit.ps1 -TargetPath "C:\path\to\repo" -Update
  ```
- **Restore from Backup:**
  ```powershell
  powershell -ExecutionPolicy Bypass -File scripts/Install-Kit.ps1 -TargetPath "C:\path\to\repo" -RestoreBackup "<backup-id>"
  ```
- **Offline Installation Validation (no original kit checkout required):**
  ```powershell
  powershell -ExecutionPolicy Bypass -File scripts/Test-KitInstallation.ps1 -TargetPath "C:\path\to\repo" -Json
  ```
- **Safe Uninstall (removes only unmodified kit-managed files):**
  ```powershell
  powershell -ExecutionPolicy Bypass -File scripts/Uninstall-Kit.ps1 -TargetPath "C:\path\to\repo"
  ```
- **Security Boundaries:** Rejects path traversal (`..`), UNC paths, drive-relative paths, alternate data streams, NTFS junctions/reparse points, self-targeting, `$env:USERPROFILE`, `~/.gemini`, and `~/.agents`; never reads/copies `.env*`, `*.pem`, `*.key`, `id_rsa*`, or `mcp_config.json`; never executes scripts from target repositories. See [core/installer/README.md](core/installer/README.md).

### Delivery Roadmap (Phases 1–20)

| Phase | Name | Status |
|---:|---|---|
| 1 | Environment & Compatibility Audit | Completed |
| 2 | Core Foundation | Completed |
| 3 | Agent Architecture & Orchestration | Completed |
| 4 | Context Engineering & Project Memory | Completed |
| 5 | Token Optimization | Completed |
| 6 | Research Intelligence & MCP | Completed |
| 7 | Reuse-First Engineering | Completed |
| 8 | Frontend & UI/UX Intelligence | Completed |
| 9 | Motion & Immersive Engineering | Completed |
| 10 | Backend & Infrastructure Intelligence | Completed |
| 11 | Testing, Security & Quality Assurance | Completed |
| 12 | Portable PowerShell Installer & Release | Completed |
| 13–17 | Upstream Ecosystem, Setup Hub & Acceptance | Completed |
| 18 | Intelligent Onboarding, Lifecycle & Dashboard (`v1.5.0`) | Completed |
| 19 | Final Integration, E2E Acceptance & Project Freeze (`v1.5.1`) | Completed |
| 20 | Visual Installer, Skill Reuse, Multi-Agent Activation & Credential Security (`v1.5.2`) | Completed (Frozen) |

### Release v1.5.2 Freeze, Upstream & Verification Notes

- **Release Version:** `1.5.2` (Phase 20: `1,618` manifest-owned paths — Native Windows 11 WPF Visual Installer `scripts/Start-KitInstallerGui.ps1` with Guided/Advanced modes, reuse-first 139-skill & global `ui-ux-pro-max` resolution, multi-agent activation, Win32 Credential Manager P/Invoke + framework-aware `.env`/`.env.local` security, and Project AI Readiness verification; see [docs/FINAL-RELEASE-REPORT-v1.5.2.md](docs/FINAL-RELEASE-REPORT-v1.5.2.md) and [setup/README.md](setup/README.md))
- **Feature Freeze:** `v1.5.2` is frozen; CLI (`Start-KitOnboarding.ps1`, `Install-Kit.ps1`) and GUI (`Start-KitInstallerGui.ps1`) remain supported. No `v1.6.0` feature roadmap is planned.
- **Setup & Onboarding (`setup/` & `scripts/setup/`):** Every fresh repository installing `core` receives `setup/resource-registry.json`, onboarding guides, 6 real-world stack walkthroughs, and read-only PowerShell 5.1 tools (`Show-KitSetup.ps1`, `Test-KitResources.ps1`, `Get-KitSetupGuide.ps1`).
- **Upstream Management:** Pinned upstream skill trees, component libraries, opt-in MCP integrations, compatibility patches, and SHA256 integrity manifests live under `upstream/` (`upstream/manifests/upstream-registry.json`) with synced Antigravity skills under `.agents/skills/`.
- **External Adoption Verification:** Verified end-to-end in isolated disposable repositories under `$env:TEMP` (`scripts/validate-acceptance.ps1`, `scripts/validate-installer.ps1`, `scripts/validate-setup.ps1`), plus live React/Vite+TS component compilation and Playwright Chromium rendering (`1280x800` & `390x844`, `0` console/page errors, `0` overflow).
- **Known Limitations:** `mvn` and `gradle` are not installed globally on PATH on this host (reported honestly as `NEEDS_SETUP` unless `mvnw.cmd`/`gradlew.bat` is present); external MCP servers (`GitHub`, `Firecrawl`, `21st Magic`, `Stitch`, `Context7`, `Exa`) remain `OPTIONAL`/`NEEDS_SETUP` until configured in user-local `~/.gemini/config/mcp_config.json`.
- **Maintenance & Compatibility Policy:** Semantic versioning (`MAJOR.MINOR.PATCH`); `1.x` preserves `.engineering/kit-installation.json` schema `1.0`, Windows PowerShell 5.1 compatibility, Gemini-only model constraints, and non-destructive `Preserve` collision defaults.

---

## Detailed Guides and References

- [setup/README.md](setup/README.md) — Setup & Onboarding Hub
- [setup/GETTING-STARTED.md](setup/GETTING-STARTED.md) — Quickstart & 6 real-world stack walkthroughs
- [setup/PROFILES.md](setup/PROFILES.md) — All 15 installation profiles and dependency graph
- [setup/RESOURCE-CATALOG.md](setup/RESOURCE-CATALOG.md) — Full catalog of skills, libraries, CLIs, and MCPs
- [setup/MCP-SETUP.md](setup/MCP-SETUP.md) — Safe Antigravity MCP configuration
- [setup/AUTH-AND-ENV-GUIDE.md](setup/AUTH-AND-ENV-GUIDE.md) — Credentials, OAuth, and secret hygiene
- [setup/TROUBLESHOOTING.md](setup/TROUBLESHOOTING.md) — Focused troubleshooting reference
- [setup/UPDATES-AND-MAINTENANCE.md](setup/UPDATES-AND-MAINTENANCE.md) — Updates, backups, and safe uninstall
- [core/installer/README.md](core/installer/README.md) — Installer architecture and security boundaries
- [docs/FINAL-RELEASE-REPORT-v1.5.2.md](docs/FINAL-RELEASE-REPORT-v1.5.2.md) — v1.5.2 Final Release Report
- [docs/GUI-REDESIGN-v1.5.2.md](docs/GUI-REDESIGN-v1.5.2.md) — WPF Installer 14-screen design and visual QA report
- [docs/REAL-WORLD-ACCEPTANCE-v1.5.2.md](docs/REAL-WORLD-ACCEPTANCE-v1.5.2.md) — Isolated real-world acceptance report
