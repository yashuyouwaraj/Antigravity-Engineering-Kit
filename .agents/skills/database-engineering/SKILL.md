---
name: database-engineering
description: >-
  Inspect existing databases, ORMs, schemas, and migrations; optimize queries and indexes;
  design safe transactions, isolation levels, connection pools, and zero-downtime
  expand-and-contract migrations across PostgreSQL, MySQL, SQL Server, Oracle, SQLite,
  MongoDB, Valkey/Redis, DynamoDB, Cassandra, OpenSearch, ClickHouse, Neo4j, and vector DBs.
---

# Database Engineering

Load this skill on demand when designing schemas, writing queries/ORM models, tuning indexes/pools, or authoring database migrations.

## Authoritative Reference

- [core/backend/databases-and-migrations.md](../../../core/backend/databases-and-migrations.md) — engines, schema design, indexing, transactions, deadlocks, pooling, expand-and-contract migrations, ORMs.

## Workflow

1. **Discover Existing Data Layer:** Inspect detected ORMs, migration directories, SQL files, and DB configs via `scripts/backend/Get-BackendProfile.ps1 -TargetPath <repo> -AsJson` before suggesting a new database or ORM.
2. **Schema & Index Design:** Enforce DB-level constraints (`NOT NULL`, `FOREIGN KEY`, `CHECK`), index foreign keys and tenant/filter predicates, and verify plans with `EXPLAIN (ANALYZE, BUFFERS)`.
3. **Transactions & Concurrency:** Keep transactions short (never across external network calls), choose appropriate isolation levels, order locks deterministically, and handle transient deadlock retries.
4. **Connection Pooling:** Configure bounded pools (`HikariCP`, `pgxpool`, `SQLAlchemy`, PgBouncer) sized to database capacity.
5. **Zero-Downtime Migrations:** Use forward-only versioned migrations (Flyway, Liquibase, Alembic, Prisma, Drizzle, `golang-migrate`, EF Core) with **expand-and-contract**; never run destructive unguarded locks in live production.
6. **Query Safety:** Parameterize all queries and eliminate N+1 patterns via eager loading or batching.
