---
name: release-quality-gates
description: >-
  Design provider-agnostic CI/CD quality gates, aggregate test and security evidence without masking
  critical findings, evaluate risk-based release readiness, and verify rollback readiness.
---

# Release Quality Gates

Use this skill for CI/CD gate architecture, evidence aggregation, non-masking release-readiness scorecards, risk-based acceptance thresholds, and rollback verification.

## Core Invariants

- **Non-Masking Scorecard:** A high aggregate score MUST NEVER hide a blocking Critical/High security finding, leaked secret, or failing regression/contract gate.
- **Distinct Evidence States:** Keep `VERIFIED`, `STATIC_ONLY`, `UNVERIFIED`, `SKIPPED`, and `BLOCKED` strictly separate.
- **Core Reference:** See [`core/quality/ci-gates-and-release-readiness.md`](../../../core/quality/ci-gates-and-release-readiness.md) and [`core/quality/README.md`](../../../core/quality/README.md).

## Workflow

1. **Discover CI/Gate Configs (Read-Only):** Run `scripts/quality/Get-QualityProfile.ps1 -AsJson` to detect GitHub Actions, GitLab CI, Jenkins, Azure Pipelines, Buildkite, and quality-gate configs.
2. **Tiered Gate Design:** Separate fast critical PR gates (lint, typecheck, unit tests, fast SAST, secret scan) from merge/main gates (integration, contract, image/SBOM scan) and scheduled/pre-release gates (E2E, mutation, authorized DAST).
3. **Aggregate Evidence:** Normalize test results (JUnit/TRX/JSON) and security findings (SARIF), separating new regressions from pre-existing baseline debt.
4. **Evaluate Release & Rollback Readiness:** Confirm zero blocking conditions, verify retained previous artifact digests, backward-compatible DB migrations, and feature-flag/traffic rollback paths before release sign-off.
