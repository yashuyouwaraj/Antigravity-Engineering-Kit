# Backend QA and Fixtures

## Verification Philosophy

Backend correctness requires layered verification across static checks and live runtime execution. Always distinguish **static verification** (AST, schema validation, linting, type checking, manifest inspection) from **live verification** (executing tests against real or containerized dependencies).

## Testing Pyramid for Backends

1. **Unit Tests:** Fast, deterministic tests for domain logic, validators, state machines, and pure functions using **JUnit 5** (Java), **pytest** (Python), **Vitest / Jest** (Node.js/TypeScript), `go test` (Go), xUnit/NUnit (.NET), or `cargo test` (Rust). Mock only external network boundaries—avoid mocking your own database query semantics when integration tests are feasible.
2. **Integration Tests (Testcontainers):** Spin up ephemeral real databases, caches, and brokers (PostgreSQL, MySQL, MongoDB, Valkey/Redis, Kafka, RabbitMQ) via **Testcontainers** or Docker Compose to verify queries, transactions, serialization, and consumer/producer behavior.
3. **API & Contract Tests:**
   - **API Tests:** Exercise HTTP/GraphQL/gRPC handlers end-to-end (status codes, RFC 9457 error shapes, authN/authZ enforcement, pagination, idempotency keys).
   - **Contract Tests:** Use **Pact** for consumer-driven contract verification and **Schemathesis** (property-based testing against OpenAPI/GraphQL specs) to catch schema drift and edge-case 500s.
4. **Database & Migration Tests:** Verify forward migrations apply cleanly on an empty DB **and** on a seeded prior-version DB, confirm rollback/expand-contract safety, and check query plans (`EXPLAIN`) for critical paths.
5. **Load & Performance Testing Concepts:**
   - Tools: **k6** (JS-scripted, AGPL-3.0—keep unbundled), **Locust** (Python), **Gatling** (JVM/Scala/Java/Kotlin), **JMeter** (Java).
   - Measure p50/p95/p99 latency, throughput (RPS), error rate under target concurrency, connection pool saturation, and memory/GC stability (soak, spike, and stress profiles).

## Scanner Fixture Specifications (`scripts/validate-backend.ps1`)

Phase 10 validates `scripts/backend/Get-BackendProfile.ps1` using **isolated temporary fixtures** under `$env:TEMP` with guaranteed `finally` cleanup (never touching unrelated temp files or target repos).

Each fixture tests a specific detection capability and evidence classification:
- **Language/Framework Fixtures:** Java Spring Boot, Maven/Gradle, Node.js Express, NestJS, Python FastAPI, Django, Go service, .NET, Rust, Ruby/PHP reference.
- **Contract & Data Fixtures:** OpenAPI/AsyncAPI, GraphQL/Protobuf, relational DB + ORM, migrations + SQL, Kafka/RabbitMQ/NATS, Redis/Valkey + background jobs.
- **Infra & Observability Fixtures:** Docker/Kubernetes, Terraform/OpenTofu + CI/CD, OpenTelemetry + Prometheus/Grafana/Jaeger.
- **Safety & Boundary Fixtures:** Secret redaction & excluded directories, `.engineering/memory-index.json` map schema (`PSObject.Properties`), `-TopK`/`-MaxFiles` bounds, 5-level evidence classification (`declared_dependency`, `source_import`, `observed_implementation`, `config_presence`, `unverified_usage`), empty repository, and inaccessible path handling.

## Phase 11 QA Boundaries

Phase 10 defines backend testing patterns and validates its own scanner/docs via `validate-backend.ps1`. It does **not** implement Phase 11's cross-repo quality gate runner, automated SAST/DAST/SCA pipelines, or release sign-off orchestration.
