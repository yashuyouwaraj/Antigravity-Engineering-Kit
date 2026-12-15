# Acceptance Hardening & Release Consistency Report (`v1.4.1`, Phase 17)

## 1. Status Classification Key
- **PASS:** Executed and verified against real outputs.
- **FAIL:** Executed and failed.
- **BLOCKED:** Cannot execute due to external prerequisite/policy.
- **NEEDS_SETUP:** Required local/external tool or credential is absent.
- **NOT_RUN:** Intentionally not executed.

---

## 2. Version Consistency (`PASS`)

All authoritative and derived release metadata consistently report `1.4.1`, while preserving historical release docs and all `807` `file_sha256` entries in `upstream-registry.json`:
- `VERSION`: `1.4.1`
- `MANIFEST.yaml`: `version: 1.4.1`, `phase: 17`, `1,596` unique `owned_files`
- `scripts/installer/kit-profiles.json`: `kit_version: "1.4.1"`
- `setup/resource-registry.json`: `kit_version: "1.4.1"`, `phase: 17`
- `upstream/manifests/upstream-registry.json`: `kit_version: "1.4.1"`
- Verified automatically by `scripts/validate-setup.ps1` Fixture 6 (`Release version parity`).

---

## 3. Browser Rendering Acceptance (`PASS`)

Executed against an isolated React + TypeScript + Vite application in `$env:TEMP\agk-v141-browser` (`core,frontend,creative-web` installed) with `Magic UI` (`aurora-text.tsx`), `React Bits` (`BlurText.tsx`), and `Aceternity UI` (`background-gradient.tsx`), using the locally cached Playwright Chromium binary without modifying global Chrome or Edge settings:
- **Tool Versions:** `playwright-core` `1.66.0`, Chromium `156.0.8078.4`
- **Build Command:** `tsc --noEmit && vite build` (`BUILD EXIT: 0`, `259 ms`)
- **Browser Test (`node verify-browser.mjs` against `npx vite preview --port 4175`):**
  - `console_errors`: `0` (`[]`)
  - `page_errors`: `0` (`[]`)
  - DOM assertions: `has_magicui: true`, `has_react_bits: true`, `has_aceternity: true`
  - Desktop viewport (`1280x800`): `desktop_overflow_px: 0`, screenshot `desktop.png` (`22,406` bytes)
  - Mobile viewport (`390x844`): `mobile_overflow_px: 0`, screenshot `mobile.png` (`21,137` bytes)
- **Automated Regression:** `scripts/validate-acceptance.ps1` Acceptance 9 (`Playwright Chromium browser readiness`) verifies cached Chromium `--headless --version`.

---

## 4. Java Build Readiness (`PASS` for Detection / `NEEDS_SETUP` for Missing Maven & Gradle)

- **Host Tooling Detected (`Show-KitSetup.ps1`):**
  - `java`: `true` (`25.0.4.1`)
  - `javac`: `true` (`25.0.4.1`)
  - `mvn`: `false` (`NOT_FOUND`)
  - `gradle`: `false` (`NOT_FOUND`)
- **Readiness Behavior (`Test-KitResources.ps1` & `validate-acceptance.ps1` Acceptance 8):**
  - Spring Boot `pom.xml` without `mvn` or `mvnw.cmd` -> reports `java_build_readiness.status = NEEDS_SETUP` (never claims Maven dependency resolution succeeded).
  - Adding `mvnw.cmd` -> transitions `java_build_readiness.status = INSTALLED`.
  - Direct `javac` / `java` execution (`AppTest.java` -> `JAVA_OK`) remains `PASS` in Acceptance 3.

---

## 5. MCP Readiness & Status Transitions (`PASS` for Model / `OPTIONAL`–`NEEDS_SETUP` on Host)

- **Status Model:** `CONFIGURED -> AUTHENTICATED -> CONNECTED -> VERIFIED` (plus `INCLUDED`, `INSTALLED`, `DISCOVERED`, `OPTIONAL`, `NEEDS_SETUP`, `BLOCKED`, `DEFERRED`).
- **Host Status (`Show-KitSetup.ps1` / `Test-KitResources.ps1`):** `configured_mcp_servers: []` in `~/.gemini/config/mcp_config.json`; all `6` MCP integrations (`github-mcp`, `firecrawl-mcp`, `21st-magic-mcp`, `stitch-mcp`, `context7-mcp`, `exa-mcp`) report `OPTIONAL` (or `NEEDS_SETUP` when `integrations` profile is installed without config). Live `CONNECTED`/`VERIFIED` execution is **`NOT_RUN`** (no external credentials added).
- **Automated Regression (`scripts/validate-setup.ps1` Fixtures 3, 5, 7):** Verified `CONFIGURED` (anonymous `context7`), `AUTHENTICATED` (non-placeholder auth with secret redaction), `NEEDS_SETUP` (unexpanded `${VAR}` or legacy `url`), `CONNECTED`, and `VERIFIED`.

---

## 6. Validation, Integrity & Git Safety

- **Targeted & Full Suites (`scripts/validate.ps1`):**
  - `scripts/validate-installer.ps1`: `37/37` fixtures (`0` failures)
  - `scripts/validate-setup.ps1`: `7/7` fixtures (`0` failures)
  - `scripts/validate-acceptance.ps1`: `9/9` fixtures (`0` failures)
  - PowerShell 5.1 AST checks: `0` parse errors across all `.ps1` scripts
- **Protected-File Integrity:** `18/18` protected baseline files (`10` `project-context/`, `5` `.agents/rules/`, `2` `.agents/agents/`, `configs/mcp.example.json`) matched baseline SHA256 hashes (`0` mismatches).
- **Upstream Hash Integrity:** `807/807` file hashes in `upstream/manifests/upstream-registry.json` verified (`0` mismatches).
- **Git Safety:** `0` staged files, `0` new commits.

---

## 7. Remaining Limitations

1. Global `mvn` and `gradle` are not installed on this Windows 11 host (`java_build_readiness` reports `NEEDS_SETUP` for Maven/Gradle projects lacking `mvnw.cmd`/`gradlew.bat`).
2. Live external MCP connections (`CONNECTED`/`VERIFIED`) remain `NOT_RUN` until the user configures credentials/OAuth in `~/.gemini/config/mcp_config.json`.
