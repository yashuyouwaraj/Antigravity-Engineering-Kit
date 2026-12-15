# API Contracts and Validation

## Contract-First Discipline

Always inspect existing routes, controllers, schemas, and contract specs before proposing or modifying endpoints. Never break existing consumers silently.

## API Styles & Protocols

- **REST:** Resource-oriented HTTP APIs with standard methods (`GET`, `POST`, `PUT`, `PATCH`, `DELETE`), semantic status codes (`200`, `201`, `202`, `204`, `400`, `401`, `403`, `404`, `409`, `422`, `429`, `500`, `503`), and explicit content negotiation (`application/json`, `application/problem+json`).
- **GraphQL:** Typed schema (`schema.graphql` / `.gql`), explicit query depth/complexity limits, DataLoader batching to prevent N+1 queries, and persisted queries for production hardening.
- **gRPC:** Strongly typed `.proto` contracts with HTTP/2 streaming, explicit deadlines/timeouts, and generated client/server stubs for internal service-to-service communication.
- **WebSockets:** Full-duplex persistent connections for real-time bidirectional state; requires heartbeat/ping-pong, reconnect backoff, and auth handshake validation.
- **Server-Sent Events (SSE):** Unidirectional server-to-client streaming over HTTP (ideal for progress feeds and AI token streaming); simpler than WebSockets when client-to-server messages use standard HTTP.
- **Webhooks:** Outbound event delivery to consumer URLs; requires HMAC signature verification (`X-Signature-*` + timestamp replay window), exponential backoff retries, and idempotent event IDs.

## Contract Specifications

- **OpenAPI (3.0 / 3.1):** Authoritative specification for REST endpoints, request/response schemas, security schemes, and error shapes.
- **JSON Schema:** Canonical structural validation for payloads, configuration, and event envelopes.
- **AsyncAPI:** Event-driven contract specification for Kafka, RabbitMQ, NATS, WebSockets, and webhook channels.
- **Protocol Buffers (proto3):** Binary wire contracts with field-number stability rules (never reuse retired field numbers; use `reserved`).

## Versioning & Backward Compatibility

- **Additive changes are safe:** Optional request fields, new response fields (when clients ignore unknown fields), new enum values only if clients handle defaults.
- **Breaking changes require versioning:** Removing/renaming fields, changing field types, tightening validation on existing fields, or altering auth/error semantics.
- **Strategies:** URI versioning (`/v1/...`), header/media-type versioning, or Protobuf package versioning (`v1`, `v2`). Maintain deprecation headers (`Deprecation`, `Sunset`) before removal.

## Pagination, Idempotency & Rate Limiting

- **Pagination:** Prefer **cursor/keyset pagination** (`cursor`, `limit`, `next_cursor`) for large or mutating datasets; use **offset/limit** only for small, bounded admin tables. Enforce max page size bounds.
- **Idempotency:** Support `Idempotency-Key` headers on non-idempotent mutations (`POST`, payment/order creation). Store key + request hash + response snapshot with a bounded TTL; return `409 Conflict` or `422` if the same key is reused with a different payload.
- **Rate Limiting:** Enforce per-user, per-tenant, and per-IP quotas using token bucket or sliding window algorithms. Return `429 Too Many Requests` with `Retry-After` and standard `RateLimit-*` headers.

## Validation & Typed Errors (RFC 9457)

- **Boundary Validation:** Validate all inputs (params, query, headers, body, env/config) at the edge using schema validators (Zod, Pydantic, Bean Validation, `go-playground/validator`, FluentValidation). Reject unknown/unexpected fields where strictness applies.
- **Typed Errors & RFC 9457 (`application/problem+json`):** Use structured Problem Details:
  - `type` (stable URI or error code identifier)
  - `title` (human-readable summary)
  - `status` (HTTP status code)
  - `detail` (instance-specific explanation, never leaking stack traces or secrets)
  - `instance` (request/trace correlation URI)
  - Extension members (e.g., `errors: [{ field, code, message }]` for validation failures).

## Contract Testing

- Verify producer and consumer alignment continuously using OpenAPI schema validation (e.g., Schemathesis, Spectral) and consumer-driven contracts (e.g., Pact) or Protobuf breaking-change checks (`buf breaking`).

## Authentication & Authorization Boundaries

- **Authentication (AuthN):** Verify identity at the gateway or middleware boundary (JWT/OIDC, OAuth2, session cookies, mTLS, API keys with scoped hashes). Never trust client-supplied user/tenant IDs without cryptographic or session proof.
- **Authorization (AuthZ):** Enforce object-level and function-level authorization (RBAC/ABAC/ReBAC) on every handler/resolver—preventing BOLA/IDOR and BFLA (OWASP API1/API5). Separate public, authenticated, and internal/admin routes explicitly.
