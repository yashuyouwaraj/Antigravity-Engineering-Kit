# Distributed Systems and Messaging

## When Distributed Patterns Are Unnecessary

**Default to simple synchronous designs.** Do not introduce message brokers, event sourcing, CQRS, Sagas, or distributed locks when a single database transaction and synchronous HTTP/RPC call satisfy latency, availability, and consistency requirements. Distributed messaging adds eventual consistency, operational monitoring, schema evolution, and partial-failure debugging overhead.

Introduce async/distributed patterns only when justified by:
- Long-running work (> HTTP request timeout) or bursty traffic smoothing.
- Cross-service decoupling where downstream availability must not block upstream writes.
- Fan-out to multiple independent consumers or durable event replay.

## Brokers & Streaming Platforms

- **Apache Kafka:** High-throughput, partitioned, durable commit log with consumer-group replay and ordering per partition key.
- **RabbitMQ:** AMQP broker with flexible routing (exchanges, bindings, queues), per-message ACKs, and priority/delay patterns.
- **NATS (Core & JetStream):** Lightweight, low-latency pub/sub and request/reply; JetStream adds durable streams and consumer groups.
- **Redis / Valkey Streams:** Lightweight append-only streams with consumer groups when Redis/Valkey is already in the stack.
- **Cloud-Managed Queues/PubSub:** **AWS SQS/SNS** (fan-out + durable queue), **Azure Service Bus** (enterprise queues/topics/sessions), **Google Cloud Pub/Sub** (global at-least-once event ingestion).

## Architecture Patterns

- **Event-Driven Architecture (EDA):** Emit domain/integration events after state commits; version event schemas (AsyncAPI/Protobuf/JSON Schema).
- **Event Sourcing:** Store immutable state-change events as the source of truth; use **only** when full auditability, temporal replay, or complex domain projections justify the steep operational cost.
- **CQRS (Command Query Responsibility Segregation):** Separate write models from read projections; **unnecessary** for standard CRUD—adopt only when read/write workloads or models diverge sharply.
- **Saga Pattern:** Coordinate multi-step distributed workflows via **choreography** (event reactions) or **orchestration** (central coordinator) with explicit **compensating actions** for rollback.
- **Transactional Outbox & Inbox:**
  - **Outbox:** Persist domain state + outbox event in the **same** local ACID transaction, then relay to the broker (polling or CDC like Debezium) to guarantee at-least-once publication without dual-write loss.
  - **Inbox / Idempotent Consumer:** Record processed `message_id` / `idempotency_key` in the consumer's DB transaction to deduplicate redeliveries.

## Delivery Guarantees & Honesty

- Most brokers provide **at-least-once** delivery (or at-most-once if unacked).
- **Never claim global "exactly-once" processing** without defining the exact scope (e.g., Kafka transactional read-process-write within Kafka, or at-least-once delivery + idempotent consumer state).

## Reliability, Flow Control & Background Jobs

- **Ordering:** Guaranteed only within a single partition/session key (e.g., `tenant_id` or `order_id`), never globally across partitions.
- **DLQs (Dead-Letter Queues):** Route poison messages after bounded retries with failure metadata, alerting, and a safe replay tool.
- **Retries & Backoff:** Exponential backoff with full jitter on transient failures; never retry non-retryable `4xx`/validation errors.
- **Circuit Breakers & Bulkheads:** Fail fast when downstream dependencies degrade (closed -> open -> half-open) and isolate thread/connection pools per dependency so one slow downstream cannot starve the whole service.
- **Backpressure, Rate Limiting & Load Shedding:** Bound queue depths, reject excess load early (`429` / `503`), and drop low-priority work under saturation.
- **Eventual Consistency:** Design UIs and APIs explicitly for async state (`202 Accepted`, status polling, webhooks, SSE).
- **Distributed Locks:** Use fencing tokens / lease TTLs (e.g., DB advisory locks, etcd/Consul, or carefully scoped Redis/Valkey locks) only when single-writer coordination is strictly required; remember lease expiry can overlap with GC pauses without fencing tokens.
- **Cache Strategies:** Cache-aside (read-through), write-through, TTL + jitter (preventing thundering herds/stampedes via singleflight/coalescing), and explicit invalidation on writes.
- **Background Jobs:** Dedicated worker queues (Celery, BullMQ, Sidekiq, Hangfire, Temporal/Cloud Tasks) with idempotent job payloads, timeouts, and observability.
