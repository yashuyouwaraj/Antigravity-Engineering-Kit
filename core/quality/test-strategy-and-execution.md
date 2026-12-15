# Test Strategy & Execution

## 1. Risk-Based Testing Philosophy

Testing effort must scale with **blast radius, change frequency, and failure cost**—not arbitrary universal coverage percentages.

- **Never prescribe universal coverage thresholds** (e.g., "80% everywhere"). High-risk modules (auth, payments, parsers, state machines, migrations) warrant deep behavioral and boundary coverage; trivial glue code or generated bindings do not.
- **Avoid duplicating domain QA:** Frontend visual/accessibility/responsive QA belongs to `visual-quality-assurance` and `responsive-and-a11y-engineering` (Phase 8); motion/WebGL budgets belong to `immersive-performance-qa` (Phase 9); backend DB/API contract patterns belong to `core/backend/backend-qa-and-fixtures.md` (Phase 10).

## 2. Testing Pyramid & Testing Trophy

Select the structural balance that matches the system:

- **Testing Pyramid:** Many fast, isolated unit tests at the base; focused integration/contract tests in the middle; minimal, high-value E2E tests at the top. Best for algorithmic, library, and backend-heavy services.
- **Testing Trophy:** Emphasizes static analysis (types, linters) + integration tests over heavily mocked unit tests. Best for UI-driven web apps and API-composition layers where mocking everything hides real integration bugs.

## 3. Core & Advanced Test Types

| Test Type | Purpose | Typical Scope |
|---|---|---|
| **Unit** | Verify pure logic, edge cases, and invariants in isolation | Single function/class |
| **Integration** | Verify real boundaries (DB, cache, filesystem, queue) | Module + local/containerized dependency |
| **API & Contract** | Verify HTTP/gRPC/event schemas and consumer-provider compatibility (OpenAPI, Pact, Schemathesis) | Service boundary |
| **End-to-End (E2E)** | Verify critical user journeys across full stack (Playwright, Cypress) | Critical paths only |
| **Regression & Smoke** | Confirm fixed bugs stay fixed; fast post-deploy health checks | Targeted / critical endpoints |
| **Acceptance** | Verify user/contract acceptance criteria against observable behavior | Feature / release level |
| **Property-Based** | Generate randomized inputs to test invariants (Hypothesis, fast-check) | Parsers, serializers, state machines |
| **Mutation Testing** | Inject faults (mutants) to measure test suite effectiveness (Stryker, mutmut) | Critical domain logic |
| **Fuzz, Concurrency & Resilience** | Uncover crashes, race conditions, deadlocks, timeouts, and partial-failure behavior (k6, Locust, chaos/fault injection) | Parsers, concurrent workers, distributed boundaries |

## 4. Incremental Test Selection via Project Memory

When `.engineering/memory-index.json` is present:

1. Inspect changed files and map them to owning modules, tests, and callers (`core/memory/context-retrieval.md`).
2. Run **targeted** tests for the modified module first.
3. Expand to **neighborhood** (callers, contract tests) if shared abstractions or public APIs changed.
4. Run **regression / full CI** suites before release or when cross-cutting config changes.

## 5. Deterministic Execution & Fixtures

- **Hermetic fixtures:** Create temporary test directories under `$env:TEMP` (or OS temp) with unique IDs and `try { ... } finally { Cleanup }` blocks; never pollute the repository workspace.
- **No external network dependencies in unit/integration suites:** Mock or containerize external APIs; pin clocks/seeds for deterministic ordering.
- **Clean state:** Reset databases, caches, and environment variables between tests.

## 6. Test Failure Classification & Log Extraction

Classify every failure before editing code:

1. **Product Defect:** Implementation violates specification or invariant.
2. **Test / Fixture Bug:** Outdated assertion, race condition in test setup, or environment assumption.
3. **Environment / Infrastructure Failure:** Missing runtime, port collision, disk/permission issue, or upstream outage.
4. **Flaky Test:** Non-deterministic pass/fail without code changes.

**Failure-focused log extraction:** Extract only the failing test name, assertion diff, stack trace top frames, and exit code. Never dump full passing logs into agent context (`core/optimization/`).

## 7. Flaky-Test Identification & Quarantine

- Track repeated non-deterministic failures across identical commits.
- **Quarantine policy:** Tag/isolate confirmed flaky tests with an owner and tracking issue so they do not mask real regressions, while keeping a strict SLA to fix or delete them—never silently ignore failing assertions.

## 8. Stack-Specific Tooling References

- **JavaScript / TypeScript:** Vitest, Jest, Playwright, Cypress, Stryker, fast-check.
- **Python:** pytest, Hypothesis, Schemathesis, mutmut.
- **Java / Kotlin:** JUnit 5, Testcontainers, REST Assured, PITest.
- **Go:** `go test` (`-race`), Testcontainers-go, `go test -fuzz`.
- **.NET:** xUnit, NUnit, MSTest, Verify.
- **Rust:** `cargo test`, `proptest`, `cargo-fuzz`.
- **PowerShell:** Pester, Windows PowerShell 5.1 AST parser (`System.Management.Automation.Language.Parser`).
