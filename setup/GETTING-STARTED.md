# Getting Started & Real-World Onboarding Walkthroughs

## Quickstart (Fresh Repository)

### Option A: One-Command Intelligent Onboarding (Recommended)
```powershell
# 1. Preview detected stack & recommended profiles (zero mutations)
powershell -ExecutionPolicy Bypass -File .\scripts\onboarding\Start-KitOnboarding.ps1 -TargetPath "D:\Projects\MyApp" -DryRun

# 2. Run guided onboarding (interactive approval prompt)
powershell -ExecutionPolicy Bypass -File .\scripts\onboarding\Start-KitOnboarding.ps1 -TargetPath "D:\Projects\MyApp"

# 3. Inspect project health dashboard & route a task
powershell -ExecutionPolicy Bypass -File .\scripts\dashboard\Get-KitHealthDashboard.ps1 -TargetPath "D:\Projects\MyApp"
powershell -ExecutionPolicy Bypass -File .\scripts\intelligence\Get-TaskResourceRoute.ps1 -Task "Build a responsive React UI" -TargetPath "D:\Projects\MyApp"
```

### Option B: Manual Profile Selection
```powershell
# 1. Inspect your environment and target repo (read-only)
powershell -ExecutionPolicy Bypass -File .\scripts\setup\Show-KitSetup.ps1 -TargetPath "D:\Projects\MyApp"

# 2. Preview installation (no files written)
powershell -ExecutionPolicy Bypass -File .\scripts\Install-Kit.ps1 -TargetPath "D:\Projects\MyApp" -Profiles frontend,creative-web -ResolveDependencies -DryRun

# 3. Install selected profiles
powershell -ExecutionPolicy Bypass -File .\scripts\Install-Kit.ps1 -TargetPath "D:\Projects\MyApp" -Profiles frontend,creative-web -ResolveDependencies

# 4. Verify installed files and resource readiness
powershell -ExecutionPolicy Bypass -File .\scripts\Test-KitInstallation.ps1 -TargetPath "D:\Projects\MyApp"
powershell -ExecutionPolicy Bypass -File .\scripts\setup\Test-KitResources.ps1 -TargetPath "D:\Projects\MyApp"
```

After installation, open `D:\Projects\MyApp` in **Antigravity Desktop** (or start a new session) so Antigravity loads the root `GEMINI.md` orchestration guide (installed with `core`, or preserved byte-for-byte with a `.engineering/GEMINI.kit-reference.md` reference if your repository already had a custom `GEMINI.md` or `AGENTS.md`) and discovers `.agents/skills/*/SKILL.md`.

### Example Prompts in Antigravity Desktop (Automatic Orchestration)
With `GEMINI.md` in place, you do not need to name skills, plugins, or agents explicitly—ordinary prompts work automatically:
- *"Build a modern SaaS dashboard."* (routes to frontend, UI/UX, design system, accessibility, and testing skills)
- *"Fix this production API bug."* (routes to systematic debugging, backend/framework skills, and verification)
- *"Optimize these PostgreSQL queries."* (routes to database engineering and performance skills)
- *"Research the latest Next.js App Router patterns."* (uses Context7/Exa when callable in the active session, or reports unavailable tools honestly)

---

## 6 Real-World Stack Walkthroughs

### 1. React / Next.js Creative Portfolio
- **Profiles:** `frontend,motion,creative-web` (`-ResolveDependencies` adds `core`)
- **Skills Available:** `frontend-engineering`, `motion-engineering`, `scroll-experience-engineering`, `impeccable`, `awwwards`, `jury`, `baseline-ui`, `fixing-motion-performance`, `21st`, `stitch-react-components`
- **Libraries & CLIs:** Node.js + npm/pnpm, `shadcn`, `Magic UI`, `React Bits`, `Aceternity UI`, `@21st-dev/cli`
- **Optional MCPs:** `magic-21st`, `stitch`, `context7`
- **Sequence:**
  1. `.\scripts\Install-Kit.ps1 -TargetPath <repo> -Profiles frontend,motion,creative-web -ResolveDependencies`
  2. Install desired UI components in `<repo>` via `npx shadcn@latest add "@magicui/border-beam"` or `"@react-bits/..."`
  3. Verify build: `npm run build` and `.\scripts\setup\Test-KitResources.ps1 -TargetPath <repo>`

### 2. Full-Stack MERN Application
- **Profiles:** `frontend,backend,quality,engineering` (`-ResolveDependencies` adds `core`, `agents`)
- **Skills Available:** `frontend-engineering`, `backend-architecture`, `api-contract-engineering`, `database-engineering`, `test-engineering`, `playwright-e2e`, `systematic-debugging`, `spec-driven-development`, `code-review-and-quality`
- **Libraries & CLIs:** Node.js, npm, Playwright (`npx playwright test`), optional Docker
- **Optional MCPs:** `github`, `context7`
- **Sequence:**
  1. `.\scripts\Install-Kit.ps1 -TargetPath <repo> -Profiles frontend,backend,quality,engineering -ResolveDependencies`
  2. Run `.\scripts\backend\Get-BackendProfile.ps1` and `.\scripts\frontend\Get-DesignSystemProfile.ps1`
  3. Verify with `.\scripts\Test-KitInstallation.ps1 -TargetPath <repo>` and your app's `npm test`

### 3. Java / Spring Boot Backend
- **Profiles:** `backend,quality,engineering` (`-ResolveDependencies` adds `core`, `agents`)
- **Skills Available:** `backend-architecture`, `api-contract-engineering`, `database-engineering`, `security-engineering`, `supply-chain-security`, `release-quality-gates`, `systematic-debugging`, `code-review-and-quality`
- **Libraries & CLIs:** Java JDK 17+, Maven/Gradle, Docker (optional Testcontainers)
- **Optional MCPs:** `github`, `context7`
- **Sequence:**
  1. `.\scripts\Install-Kit.ps1 -TargetPath <repo> -Profiles backend,quality,engineering -ResolveDependencies`
  2. Verify Java & Maven/Gradle via `.\scripts\setup\Show-KitSetup.ps1 -TargetPath <repo>`
  3. Run `.\mvnw.cmd test` (or `.\gradlew.bat test`) and `.\scripts\setup\Test-KitResources.ps1 -TargetPath <repo>`

### 4. Python / FastAPI Application
- **Profiles:** `backend,quality,ai` (`-ResolveDependencies` adds `core`)
- **Skills Available:** `backend-architecture`, `api-contract-engineering`, `database-engineering`, `test-engineering`, `security-engineering`, `ai-rag-architecture`, `ai-security-and-guardrails`
- **Libraries & CLIs:** Python 3.10+, `pytest`, `ruff`, `bandit`
- **Optional MCPs:** `context7`, `exa`
- **Sequence:**
  1. `.\scripts\Install-Kit.ps1 -TargetPath <repo> -Profiles backend,quality,ai -ResolveDependencies`
  2. Verify Python via `.\scripts\setup\Show-KitSetup.ps1 -TargetPath <repo>`
  3. Run `pytest` and `.\scripts\setup\Test-KitResources.ps1 -TargetPath <repo>`

### 5. AI / RAG / GraphRAG Application
- **Profiles:** `ai,research,quality` (`-ResolveDependencies` adds `core`)
- **Skills Available:** `ai-rag-architecture`, `ai-security-and-guardrails`, `foundry-iq`, `research-intelligence`, `mcp-research-routing`, `security-engineering`, `systematic-debugging`
- **Libraries & CLIs:** Python/Node.js, vector/search SDKs, optional Azure CLI
- **Optional MCPs:** `firecrawl`, `exa`, `context7`
- **Sequence:**
  1. `.\scripts\Install-Kit.ps1 -TargetPath <repo> -Profiles ai,research,quality -ResolveDependencies`
  2. Configure `firecrawl` or `exa` in `~/.gemini/config/mcp_config.json` per [MCP-SETUP.md](MCP-SETUP.md)
  3. Verify with `.\scripts\setup\Test-KitResources.ps1 -TargetPath <repo>`

### 6. Distributed Systems & Infrastructure Project
- **Profiles:** `backend,infrastructure,quality,integrations` (`-ResolveDependencies` adds `core`)
- **Skills Available:** `distributed-systems-and-messaging`, `cloud-and-containers`, `observability-and-backend-security`, `aks-troubleshooting`, `aks-cost-optimization`, `assess-observability-health`, `connect-observability`, `release-quality-gates`
- **Libraries & CLIs:** Docker, kubectl, Terraform/OpenTofu, Azure CLI (as needed)
- **Optional MCPs:** `github`
- **Sequence:**
  1. `.\scripts\Install-Kit.ps1 -TargetPath <repo> -Profiles backend,infrastructure,quality,integrations -ResolveDependencies`
  2. Verify Docker/Git via `.\scripts\setup\Show-KitSetup.ps1 -TargetPath <repo>`
  3. Verify installation via `.\scripts\Test-KitInstallation.ps1 -TargetPath <repo>`
