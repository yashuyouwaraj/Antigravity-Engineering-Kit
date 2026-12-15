---
name: distributed-systems-and-messaging
description: >-
  Design event-driven architectures, select message brokers (Kafka, RabbitMQ, NATS,
  Redis/Valkey Streams, SQS/SNS, Service Bus, Pub/Sub), implement transactional outbox/inbox,
  Sagas, CQRS, idempotent consumers, DLQs, circuit breakers, caching, and background jobs
  only when synchronous designs are insufficient.
---

# Distributed Systems and Messaging

Load this skill on demand when designing asynchronous workflows, message-broker integrations, caching layers, background workers, or resilience patterns.

## Authoritative Reference

- [core/backend/distributed-systems-and-messaging.md](../../../core/backend/distributed-systems-and-messaging.md) — when distributed patterns are unnecessary, brokers, outbox/inbox, Sagas, CQRS, delivery guarantees, resilience, caching.

## Workflow

1. **Challenge Complexity First:** Confirm a simple synchronous transaction/HTTP call is insufficient before introducing brokers, CQRS, event sourcing, or distributed locks.
2. **Reuse Existing Brokers & Caches:** Inspect `scripts/backend/Get-BackendProfile.ps1 -TargetPath <repo> -AsJson` output for existing Kafka, RabbitMQ, NATS, Redis/Valkey, SQS/SNS, Service Bus, Pub/Sub, Celery, or BullMQ signals.
3. **Guarantee Honest Delivery:** Assume **at-least-once** delivery; pair **Transactional Outbox** with **Idempotent Consumers (Inbox)** rather than claiming unverified global exactly-once processing.
4. **Resilience & Flow Control:** Configure bounded retries with jittered exponential backoff, Dead-Letter Queues (DLQs), circuit breakers, bulkheads, backpressure, and load shedding.
5. **Caching & Background Jobs:** Prefer BSD-3-Clause **Valkey** for new open-source cache infrastructure, mitigate cache stampedes with TTL jitter/singleflight, and keep background jobs idempotent and timeout-bounded.
