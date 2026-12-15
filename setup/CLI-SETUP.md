# CLI & Toolchain Setup Guide (Windows 11)

Run `.\scripts\setup\Show-KitSetup.ps1 -TargetPath <repo>` to detect which tools are already installed. Do not install tools automatically without project need.

## Core Tools

- **Windows PowerShell 5.1+:** Built into Windows 11. Run scripts with `powershell -ExecutionPolicy Bypass -File <script>`.
- **Git:** Required for version control and `git bisect` (`systematic-debugging`). Verify: `git --version`.
- **Google Antigravity Desktop (`2.38.0+`):** Required to discover `.agents/skills/` and run MCP tools.

## Project Package Managers & Runtimes

- **Node.js & npm:** Required for `Magic UI`, `React Bits`, `Aceternity UI`, `@21st-dev/cli`, and `Playwright` E2E. Verify: `node --version; npm --version`.
- **pnpm / yarn / bun:** Optional alternatives if your project uses them (`pnpm --version`, `yarn --version`, `bun --version`).
- **Python 3.10+:** Required for Python/FastAPI/AI-RAG workloads (`python --version`).
- **Java JDK 17+:** Required for Spring Boot / Maven / Gradle (`java -version`).
- **Docker Desktop:** Required for containerized backends and Testcontainers (`docker --version`).

## 21st.dev Unified CLI (`@21st-dev/cli`)

- **Install globally (optional):** `npm install -g @21st-dev/cli` (or run on demand via `npx @21st-dev/cli@latest`).
- **Authenticate (optional, for AI/private registry):** `21st login`
- **Verify:** `npx @21st-dev/cli@latest --version`
- **Use:** `21st find "pricing table"`, `21st show <slug>`, `21st check src/components`
- **Update / Remove:** `npm update -g @21st-dev/cli` / `npm uninstall -g @21st-dev/cli`
