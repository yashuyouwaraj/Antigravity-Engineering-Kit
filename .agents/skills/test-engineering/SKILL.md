---
name: test-engineering
description: >-
  Design risk-based test strategies, plan test cases, select incremental tests via project memory,
  execute deterministic suites, classify failures, diagnose flaky tests, and interpret coverage
  without universal percentage mandates.
---

# Test Engineering

Use this skill for test strategy, test-case planning, incremental test selection, execution guidance, failure classification, flaky-test quarantine, and risk-based coverage interpretation.

## Boundaries & Reuse

- **Frontend / Motion QA:** Defer browser Visual QA, WCAG 2.2 accessibility, and 60fps/GPU budgets to `visual-quality-assurance`, `responsive-and-a11y-engineering`, and `immersive-performance-qa`.
- **Backend Contracts & Migrations:** Defer API schema design and DB migration safety to `api-contract-engineering` and `database-engineering`.
- **Core Reference:** See [`core/quality/test-strategy-and-execution.md`](../../../core/quality/test-strategy-and-execution.md) and [`core/quality/README.md`](../../../core/quality/README.md).

## Workflow

1. **Discover (Read-Only):** Run `scripts/quality/Get-QualityProfile.ps1 -AsJson` (or inspect `.engineering/memory-index.json`) to identify existing test frameworks, test directories, and coverage configs.
2. **Select Risk-Based Layers:** Choose the Pyramid or Testing Trophy balance based on blast radius and change risk. Never enforce arbitrary universal coverage percentages.
3. **Incremental Test Selection:** Map changed files to owning tests and callers via project memory: run targeted tests first, then neighborhood/contract tests, then regression suites.
4. **Deterministic Execution:** Use isolated `$env:TEMP` fixtures with `finally` cleanup, mocked/containerized external dependencies, and pinned seeds/clocks.
5. **Failure Classification & Quarantine:** Classify failures (Product Defect, Test/Fixture Bug, Environment Failure, Flaky Test), extract only failing assertions/stack traces, and quarantine confirmed flaky tests with an owner and SLA.
