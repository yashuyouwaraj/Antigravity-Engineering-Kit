---
name: api-contract-engineering
description: >-
  Design, inspect, and evolve backend APIs (REST, GraphQL, gRPC, WebSockets, SSE, Webhooks)
  using contract-first OpenAPI/AsyncAPI/JSON Schema/Protobuf specs, backward compatibility,
  input validation, RFC 9457 typed errors, pagination, rate limiting, and idempotency.
---

# API Contract Engineering

Load this skill on demand when creating, modifying, versioning, or reviewing backend endpoints, schemas, or streaming/webhook contracts.

## Authoritative Reference

- [core/backend/api-contracts-and-validation.md](../../../core/backend/api-contracts-and-validation.md) — protocols, contract specs, versioning, pagination, idempotency, RFC 9457, authN/authZ boundaries.

## Workflow

1. **Inspect Existing Contracts:** Locate existing OpenAPI/Swagger, AsyncAPI, `.graphql`, `.proto`, and route/controller files via `scripts/backend/Get-BackendProfile.ps1 -TargetPath <repo> -AsJson`.
2. **Contract-First & Backward Compatibility:** Keep changes additive where possible; version breaking changes (`/v1`, `/v2`, Protobuf packages) and emit deprecation headers before removal.
3. **Boundary Validation & RFC 9457 Errors:** Validate all inputs at the API boundary and return `application/problem+json` (`type`, `title`, `status`, `detail`, `instance`) without leaking stack traces or secrets.
4. **Pagination, Idempotency & Rate Limits:** Use cursor/keyset pagination for large datasets, `Idempotency-Key` on non-idempotent mutations, and explicit rate-limit headers (`429`, `Retry-After`).
5. **AuthN/AuthZ Enforcement:** Enforce object-level and function-level authorization on every endpoint/resolver and verify HMAC signatures on webhooks.
6. **Contract Verification:** Pair changes with schema validation (Schemathesis/Spectral) or consumer-driven contract tests (Pact).
