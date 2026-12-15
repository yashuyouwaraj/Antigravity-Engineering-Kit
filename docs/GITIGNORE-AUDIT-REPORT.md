# `.gitignore` Audit & Update Report (`v1.5.1`)

**Repository:** `Antigravity-Engineering-Kit`
**Version:** `1.5.1` (Feature development frozen; maintenance-only)
**Date:** `2026-12-15`

---

## 1. Previous Ignore-Rule Assessment

The previous `.gitignore` (`31` lines) covered core secrets (`.env`, `.env.*`, `!.env.example`, `*.key`, `*.pem`, `*.pfx`, `*.p12`, `*credentials*.json`, `*secrets*.json`), machine-local MCP configs (`mcp_config.json`, `configs/mcp.local.json`, `!configs/*.example.*`), basic runtime/cache paths (`.gravitas/`, `.explore/`, `*.log`, `*.tmp`, `*.bak`, `__pycache__/`, `*.pyc`, `node_modules/`), and minimal OS/editor noise (`Thumbs.db`, `Desktop.ini`, `.DS_Store`, `.vscode/*.local`).

**Gaps identified:**
- Missing macOS/Linux OS artifacts (`._*`, `.Spotlight-V100`, `.Trashes`, `.Trash-*`, `*~`) and lowercase `desktop.ini`.
- Missing IDE workspace rules (`.vscode/*` with shared-config exceptions, `.idea/`, `*.iml`, `.vs/`, `*.suo`, `*.user`, `*.swp`, `*.swo`).
- Missing `.env.template` and `.env.sample` exceptions, and SSH private key patterns (`id_rsa*`, `id_ed25519*`).
- Missing frontend/Node build & cache directories (`.next/`, `.nuxt/`, `.output/`, `dist/`, `build/`, `.vite/`, `.turbo/`, `.parcel-cache/`, `.eslintcache`, `.stylelintcache`, package-manager debug logs).
- Missing Python virtualenvs, caches, and build artifacts (`.pytest_cache/`, `.mypy_cache/`, `.ruff_cache/`, `.venv/`, `venv/`, `*.egg-info/`, `.eggs/`, `wheels/`, `*$py.class`).
- Missing Java build outputs (`target/`, `.gradle/`, `*.class`).
- Missing test/acceptance output artifacts (`coverage/`, `*.lcov`, `playwright-report/`, `test-results/`, `blob-report/`, `.playwright-mcp/`).
- Missing temporary directories and old/temp suffixes (`*.old`, `tmp/`, `temp/`).
- Missing granular `.engineering/` and `.agents/` local-state exclusions (`.engineering/.kit-backups/`, `.engineering/.kit-transaction.json`, `.engineering/.kit-lock`, `.engineering/memory-index.json`, `.engineering/ONBOARDING-REPORT.md`, `.agents/*.local`, `.agents/state/`).

## 2. New Rules Added

- **OS:** `desktop.ini`, `._*`, `.Spotlight-V100`, `.Trashes`, `.Trash-*`
- **IDE & Editor:** `.vscode/*` with `!.vscode/settings.json`, `!.vscode/extensions.json`, `!.vscode/tasks.json`, `!.vscode/launch.json`, `.idea/`, `*.iml`, `.vs/`, `*.suo`, `*.user`, `*.swp`, `*.swo`, `*~`
- **Runtime & Secrets:** `!.env.template`, `!.env.sample`, `id_rsa*`, `id_ed25519*`
- **Node.js & Frontend:** `.next/`, `.nuxt/`, `.output/`, `dist/`, `build/`, `.vite/`, `.turbo/`, `.parcel-cache/`, `.eslintcache`, `.stylelintcache`, `npm-debug.log*`, `yarn-debug.log*`, `pnpm-debug.log*`
- **Python:** `*.py[cod]`, `*$py.class`, `.pytest_cache/`, `.mypy_cache/`, `.ruff_cache/`, `.venv/`, `venv/`, `*.egg-info/`, `.eggs/`, `wheels/`
- **Java:** `target/`, `.gradle/`, `*.class` (preserving `pom.xml`, `build.gradle*`, and `mvnw*`/`gradlew*` wrappers)
- **Test & Acceptance:** `coverage/`, `*.lcov`, `playwright-report/`, `test-results/`, `blob-report/`, `.playwright-mcp/`
- **Temp & Logs:** `*.old`, `tmp/`, `temp/`
- **Local Antigravity & Engineering State:** `.agents/*.local`, `.agents/state/`, `.engineering/.kit-backups/`, `.engineering/.kit-transaction.json`, `.engineering/.kit-lock`, `.engineering/memory-index.json`, `.engineering/ONBOARDING-REPORT.md`

## 3. Rules Preserved

All valid existing rules were preserved:
`.env`, `.env.*`, `!.env.example`, `*.key`, `*.pem`, `*.pfx`, `*.p12`, `*credentials*.json`, `*secrets*.json`, `mcp_config.json`, `configs/mcp.local.json`, `!configs/*.example.*`, `.gravitas/`, `.explore/`, `*.log`, `*.tmp`, `*.bak`, `__pycache__/`, `node_modules/`, `Thumbs.db`, `Desktop.ini`, `.DS_Store`, `.vscode/*.local`.

## 4. Redundant Rules Removed

- `*.pyc` was replaced by `*.py[cod]`, which covers `.pyc`, `.pyo`, and `.pyd` compiled Python files in a single standard rule.

## 5. Sensitive-File Protection Results

Verified with `git check-ignore -v`:
- `.env` → ignored (`.gitignore:32:.env`)
- `.env.local` → ignored (`.gitignore:33:.env.*`)
- `.env.production.local` → ignored (`.gitignore:33:.env.*`)
- `.env.example` → trackable (`!.env.example`)
- `.env.template` → trackable (`!.env.template`)
- `.env.sample` → trackable (`!.env.sample`)
- `private.key` → ignored (`.gitignore:37:*.key`)
- `cert.pem` → ignored (`.gitignore:38:*.pem`)
- `id_rsa` → ignored (`.gitignore:41:id_rsa*`)
- `my_credentials.json` → ignored (`.gitignore:43:*credentials*.json`)
- `mcp_config.json` → ignored (`.gitignore:45:mcp_config.json`)
- `configs/mcp.example.json` → trackable (not ignored)

## 6. Critical Directory Verification

Verified with `git check-ignore -v` (all returned trackable / not ignored):
- `.agents/skills/frontend-engineering/SKILL.md`
- `upstream/skills/impeccable/SKILL.md`
- `upstream/libraries/21st-dev-ecosystem/README.md`
- `upstream/manifests/upstream-registry.json`
- `setup/resource-registry.json`
- `scripts/validate.ps1`
- `docs/FINAL-RELEASE-REPORT-v1.5.1.md`
- `intelligence/recommendation-rules.json`
- `project-context/01-PROJECT-STRUCTURE.md`
- `VERSION`, `MANIFEST.yaml`, `README.md`

## 7. Manifest Tracking Verification

- All `1,610` paths in `MANIFEST.yaml` were piped through `git check-ignore --stdin`: **`0` ignored paths**.
- `git ls-files -ci --exclude-standard`: **`0` ignored tracked files**.
- `git status --short --ignored`: only `!! .gravitas/` is ignored in the working tree.

## 8. `git check-ignore` Evidence Summary

- `git diff --cached --name-only`: empty (`0` staged files).
- `git log -1 --oneline`: `f157016 release: Antigravity-Engineering-Kit v1.0.0` (`0` new commits).

## 9. Remaining Recommendations

- Keep `docs/GITIGNORE-AUDIT-REPORT.md` as documentation only (not added to `MANIFEST.yaml` or `kit-profiles.json`, preserving the frozen `1,610`-file distribution manifest).
- If future maintenance introduces shared `.vscode/settings.json` or `.vscode/extensions.json`, they are already whitelisted and ready to track.
