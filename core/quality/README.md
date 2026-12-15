# Phase 11 — Testing, Security & Quality Assurance

## 1. Overview & Architecture

Phase 11 equips `Antigravity-Engineering-Kit` with a structured, read-only-first **Testing, Security & Quality Assurance** layer for **Google Antigravity Desktop** on **Windows 11** (Windows PowerShell 5.1+, Gemini-only). It unifies test engineering, application security (SAST/DAST/IAST/secrets), software supply-chain security (SCA, SBOM, provenance, signing, license compliance), and provider-agnostic CI/CD release-readiness gates.

All quality discovery is strictly read-only by default. Active security scanning, mutating test runs, or external binary execution require explicit user authorization and non-production target confirmation.

## 2. Module Responsibilities

| Module | Responsibility |
|---|---|
| `core/quality/test-strategy-and-execution.md` | Risk-based testing, pyramid/trophy models, test types, property/mutation/fuzz/resilience testing, memory-indexed test selection, failure triage, and flaky-test quarantine |
| `core/quality/security-and-sast-dast.md` | Secure SDLC, STRIDE threat modeling, OWASP Top 10 / ASVS / API Security, SAST/DAST/IAST/secret scanning, container/IaC scan boundaries, and authorized testing |
| `core/quality/supply-chain-and-compliance.md` | Lockfile integrity, SCA, CycloneDX/SPDX SBOMs, SLSA provenance, Cosign signing, dependency confusion defense, and license compliance automation |
| `core/quality/ci-gates-and-release-readiness.md` | Provider-agnostic CI/CD gates, fast PR vs. expensive checks, evidence states, non-masking scorecard, release approval, and rollback readiness |
| `scripts/quality/Get-QualityProfile.ps1` | Strictly read-only, zero-execution repository quality profile scanner with bounded traversal and secret redaction |
| `scripts/validate-quality.ps1` | Isolated `$env:TEMP` fixture validator (30+ fixtures) and PowerShell 5.1 AST verifier |

## 3. Relationship to Phases 1–10 & Reuse Map

Phase 11 reuses existing kit foundations rather than duplicating them:

- **Phase 1–3 (Rules, Approval Gates & Gravitas Orchestration):** Enforces `.agents/rules/security.md`, `.agents/rules/approval-policy.md`, `core/approval-gates/README.md`, and `gravitas-invariants.md` (evidence-backed verification, no self-review as completion proof).
- **Phase 4 (Project Memory):** Reuses `.engineering/memory-index.json` (`PSObject.Properties` map schema) for incremental test selection and bounded repository discovery.
- **Phase 5–6 (Optimization & Research):** Uses `core/optimization/` token-budgeting and `references/upstream-sources.yaml` primary-source verification rules.
- **Phase 7 (Reuse-First & License Gates):** Reuses Phase 7's license classification gates (`MIT`, `Apache-2.0`, `BSD-2-Clause`, `BSD-3-Clause`, `ISC`, `MPL-2.0`, `GPL`, `AGPL`, custom) and `scripts/reuse/Find-ReusableAssets.ps1` conventions, alongside Phase 10's upstream source-available distinctions (`SSPL-1.0`, `BSL-1.1`).
- **Phase 8–9 (Frontend & Motion QA):** Defers browser Visual QA, WCAG 2.2 accessibility, and 60fps motion/GPU budgets to `.agents/skills/visual-quality-assurance/SKILL.md`, `responsive-and-a11y-engineering`, and `immersive-performance-qa`.
- **Phase 10 (Backend & Infrastructure):** Defers API contract design, database migration safety, and OpenTelemetry/Prometheus instrumentation to `.agents/skills/api-contract-engineering/`, `database-engineering`, and `observability-and-backend-security`.

## 4. Quality Engineering Lifecycle

1. **Discover (Read-Only):** Run `scripts/quality/Get-QualityProfile.ps1` (reusing `.engineering/memory-index.json` when present) to inventory test frameworks, coverage configs, CI/CD providers, lockfiles, and security/supply-chain configs without executing binaries or reading lockfile bodies.
2. **Assess Risk & Plan:** Select risk-proportionate test layers, threat-model boundaries (STRIDE), and supply-chain checks.
3. **Execute & Verify (Authorized):** Run targeted unit/integration/contract/security tests in isolated or non-production environments. Classify every finding accurately (`VERIFIED`, `STATIC_ONLY`, `UNVERIFIED`, `SKIPPED`, `BLOCKED`).
4. **Gate & Release:** Evaluate non-masking CI/CD release-readiness gates; block release on any unmitigated critical/high security finding regardless of aggregate score.

## 5. On-Demand Skills & Supporting Documents

### Skills

- [`test-engineering`](../../.agents/skills/test-engineering/SKILL.md) — Test strategy, incremental selection, execution, failure classification, flaky-test quarantine, coverage interpretation.
- [`security-engineering`](../../.agents/skills/security-engineering/SKILL.md) — Threat modeling, secure SDLC, SAST/DAST orchestration, secret scanning, vulnerability triage.
- [`supply-chain-security`](../../.agents/skills/supply-chain-security/SKILL.md) — SCA, lockfile integrity, SBOMs, provenance/signing, dependency confusion, license enforcement.
- [`release-quality-gates`](../../.agents/skills/release-quality-gates/SKILL.md) — CI/CD gate design, evidence aggregation, non-masking release readiness, rollback checks.

### Supporting Documents

- [Test Strategy & Execution](./test-strategy-and-execution.md)
- [Security & SAST/DAST](./security-and-sast-dast.md)
- [Supply Chain & Compliance](./supply-chain-and-compliance.md)
- [CI Gates & Release Readiness](./ci-gates-and-release-readiness.md)

## 6. Safety & Approval Boundaries

- **Read-Only Discovery:** `Get-QualityProfile.ps1` executes zero external binaries, makes zero network calls, and never exposes secret values.
- **Active Security Testing:** DAST, fuzzing, or exploit verification against live targets requires explicit user authorization and confirmed non-production targets.
- **No Unverified Claims:** Static config presence (`STATIC_ONLY`) must never be reported as a passing security scan (`VERIFIED`).
