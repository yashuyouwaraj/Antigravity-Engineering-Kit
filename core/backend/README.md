# Phase 10 — Backend & Infrastructure Intelligence

## Overview

Phase 10 equips `Antigravity-Engineering-Kit` with a structured, read-only-first backend and infrastructure engineering layer for **Google Antigravity Desktop** on **Windows 11** (Windows PowerShell 5.1+, Gemini-only). It covers backend architecture, API contracts, databases and migrations, distributed systems and messaging, cloud/containers/observability/security, and backend QA/fixtures without duplicating Phase 1–9 foundations or absorbing Phase 11–12 scope.

## Backend Engineering Lifecycle

1. **Discover (`Get-BackendProfile.ps1` + `.engineering/` memory):** Reuse `.engineering/memory-index.json` when available (or run a bounded read-only filesystem scan) to identify runtimes, frameworks, API contracts, databases, brokers, caches, cloud/IaC configs, observability, and testing tools. Classify every finding by evidence level (`declared_dependency`, `source_import`, `observed_implementation`, `config_presence`, `unverified_usage`).
2. **Evaluate Reuse & Existing Architecture:** Apply Phase 7 reuse-first rules before introducing new frameworks, databases, ORMs, or brokers. Default to **KEEP EXISTING ARCHITECTURE** unless concrete requirements force a documented change.
3. **Design & Contract:** Define or inspect API contracts (OpenAPI, AsyncAPI, GraphQL, Protobuf), schema/migration impact, transaction boundaries, failure modes, and security/IAM boundaries.
4. **Implement & Verify:** Make scoped edits, preserve backward compatibility, and verify with unit, integration, contract, and migration tests appropriate to the stack.

## Architecture Decision Framework

Every architecture recommendation must evaluate:

- **Functional requirements** (latency, throughput, consistency, workflow complexity)
- **Operational complexity** (deployment, on-call burden, observability, failure recovery)
- **Team size & ownership** (Conway's Law, domain boundaries)
- **Deployment model** (single service, multi-service, serverless, hybrid)
- **Data ownership** (shared DB vs. schema-per-module vs. service-owned DB)
- **Failure isolation** (blast radius, graceful degradation)
- **Scalability & cost** (compute, I/O, managed service pricing)
- **Existing compatibility & maintenance burden**

### First-Class Architecture Styles

- **KEEP EXISTING ARCHITECTURE** (default when existing patterns are healthy and sufficient)
- **Modular Monolith** (first-class default for new or growing systems: strong module boundaries, single deployment unit, low operational overhead, clean extraction path if ever needed)
- **Layered Architecture** (presentation/API, application/service, domain, infrastructure)
- **Hexagonal (Ports & Adapters) & Clean Architecture** (dependency inversion around core domain logic)
- **Domain-Driven Design (DDD)** (bounded contexts, aggregates, domain events where domain complexity warrants it)
- **Event-Driven Architecture & CQRS** (only when decoupling, async throughput, or read/write scaling justifies eventual consistency)
- **Microservices** (never recommended by default; justify via independent scaling, compliance, or organizational boundaries)
- **Serverless** (event-triggered, spiky, or low-ops workloads)
- **Data-Oriented & Multi-Tenant Architecture** (explicit tenant isolation: shared DB + RLS, schema-per-tenant, or DB-per-tenant)

## Ecosystem Coverage

- **Core Support:** Java (Spring Boot, Spring Security, Hibernate/JPA, Maven/Gradle), Node.js/TypeScript (Express, NestJS, Fastify, Hono, Koa, Prisma, Drizzle, TypeORM, Sequelize), Python (FastAPI, Django, Flask, SQLAlchemy, Celery, Alembic), Go (Gin, Echo, Fiber, Chi, gRPC, sqlc, GORM).
- **Secondary Support:** .NET (ASP.NET Core, Entity Framework Core), Rust (Axum, Tokio, SQLx).
- **Reference Only:** Ruby (Rails), PHP (Laravel).

Framework-specific guidance lives in on-demand `.agents/skills/` and `core/backend/` documents—never in always-on rules.

## Reuse-First Requirements

- Inspect existing routes, controllers, services, schemas, ORMs, and middleware before adding dependencies.
- Never recommend Kubernetes, microservices, a new database, or a new message broker by default without inspecting the existing project and justifying operational cost.

## AI / RAG Integration Boundary

Phase 10 covers backend integration concerns for AI workloads only:
- Backend API endpoints, streaming responses (SSE/WebSockets), authN/authZ, rate limiting, and quotas around AI services.
- Vector database integration (e.g., pgvector) and queue-based document ingestion pipelines.
- Infrastructure, secrets handling, and observability (latency, token/cost telemetry) for AI endpoints.

Phase 10 explicitly **does not** absorb prompt engineering, agent orchestration, GraphRAG retrieval architecture, knowledge-fabric design, AI model selection, or LLM evaluation frameworks. All kit capabilities remain **Gemini-only**.

## Phase 11 and Phase 12 Boundaries

- **Phase 11 (Quality Gates & Comprehensive Security Verification):** Phase 10 documents OWASP API Security, supply-chain awareness, and backend QA/fixture patterns, but does **not** implement Phase 11's broad automated security scanning, SAST/DAST/SCA orchestration, or release quality gates.
- **Phase 12 (Portable PowerShell Installer & Release):** Phase 10 does **not** implement kit installation/distribution tooling.
