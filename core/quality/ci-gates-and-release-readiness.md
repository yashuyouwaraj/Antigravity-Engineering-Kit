# CI Gates & Release Readiness

## 1. Provider-Agnostic CI/CD Quality Gates

Quality gates enforce objective standards regardless of CI provider:

- **GitHub Actions:** `.github/workflows/*.yml`
- **GitLab CI:** `.gitlab-ci.yml`
- **Jenkins:** `Jenkinsfile`
- **Azure Pipelines:** `azure-pipelines.yml`
- **Buildkite:** `.buildkite/pipeline.yml`

Design gate logic in portable scripts (PowerShell/shell/make/taskfile) invoked by the CI provider rather than locking business logic inside provider-specific YAML.

## 2. Fast Critical PR Gates vs. Optional Expensive Checks

| Gate Tier | When It Runs | Examples |
|---|---|---|
| **Fast PR Gate (< 5–10 min)** | Every pull request | Lint, typecheck, unit tests, fast SAST, secret scan, lockfile/license check |
| **Merge / Main Gate** | On merge to main/release | Integration tests, contract tests, container image build + Trivy/Grype scan, SBOM generation |
| **Scheduled / Pre-Release Gate** | Nightly or release candidate | Full E2E suite, mutation testing, load/resilience tests, authorized DAST against staging |

## 3. Evidence States (Must Remain Distinct)

Never collapse evidence states into a generic "green" status:

- **`VERIFIED`:** Observed execution output from a deterministic validator or test runner after the latest relevant edit.
- **`STATIC_ONLY`:** Configuration file or policy exists on disk (e.g., `.semgrep.yml`, `vitest.config.ts`), but execution was not observed.
- **`UNVERIFIED`:** Claimed or inferred without observed execution or complete baseline.
- **`SKIPPED`:** Intentionally bypassed due to scope, environment, or conditional trigger (must state reason).
- **`BLOCKED`:** Cannot execute due to missing credentials, missing authorization, network restriction, or environment failure.

## 4. Test Result, Security & Dependency Aggregation

- Normalize test results (JUnit XML, TRX, Go JSON) and security findings (SARIF) into a single structured summary.
- Separate **new findings introduced by the change** from **pre-existing baseline findings** so teams fix regressions immediately without hiding legacy debt.

## 5. Non-Masking Release-Readiness Scorecard

> [!IMPORTANT]
> **Non-Masking Rule:** A high aggregate quality score (e.g., 95/100) MUST NEVER hide a blocking security, integrity, or correctness failure.

Blocking conditions (hard `FAIL` regardless of score):

1. Any unmitigated **Critical** or **High** exploitable vulnerability or leaked secret.
2. Any failing **fast PR / regression / contract** gate.
3. Missing **SBOM / provenance / license check** on release artifacts where required by policy.
4. Any **unverified** release claim presented as verified.

## 6. Risk-Based Thresholds, Approval & Rollback Readiness

- **Risk-Based Thresholds:** Low-risk docs/internal tooling changes require lint + structural validation; high-risk auth/payment/schema changes require full integration, contract, security regression, and independent review (`VERDICT: PASS`).
- **Release Approval:** Require explicit sign-off for high-risk or production-impacting releases (`core/approval-gates/README.md`).
- **Rollback Readiness:** Before promoting a release, verify:
  - Previous artifact/tag digest is retained and deployable.
  - Database migrations are backward-compatible (expand-and-contract) or have tested down/mitigation steps.
  - Feature flags or traffic-shift controls allow rapid rollback without data loss.
