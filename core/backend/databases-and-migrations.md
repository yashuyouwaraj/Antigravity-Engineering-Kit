# Databases and Migrations

## Discovery Before Selection

Never recommend a new database engine or ORM without first inspecting existing schemas, models, migrations, connection configs, and query patterns. Preserve existing data stores unless scale, consistency, or capability gaps prove a change is necessary.

## Database Categories & Engines

- **Relational (ACID, structured schemas, joins):**
  - **PostgreSQL:** Default relational choice for general OLTP, JSONB, full-text search, and `pgvector` embeddings.
  - **MySQL:** Widely deployed OLTP; verify InnoDB usage, charset (`utf8mb4`), and strict SQL mode.
  - **SQL Server (MSSQL):** Enterprise Windows/.NET ecosystems; use T-SQL, snapshot isolation where appropriate.
  - **Oracle:** Enterprise legacy/ERP workloads; respect tablespace, sequence, and licensing boundaries.
  - **SQLite:** Embedded, local-first, edge, or test workloads; enable WAL mode for concurrent reads.
  - **Azure HorizonDB:** Managed PostgreSQL-compatible distributed/cloud-native option in Azure ecosystems where already adopted.
- **NoSQL (flexible schema, horizontal scale, low-latency KV):**
  - **MongoDB:** Document store for semi-structured aggregates; enforce schema validation and index coverage.
  - **Valkey / Redis:** In-memory key-value, cache, rate-limiter, and stream store (prefer BSD-3-Clause **Valkey** for new open-source deployments; see `references/upstream-sources.yaml` for Redis license boundaries).
  - **DynamoDB:** Serverless AWS single-table/key-value store; design access patterns upfront around partition/sort keys and GSIs.
  - **Cassandra:** Wide-column store for high-write, multi-region time-series/partitioned workloads; model queries per table.
- **Specialized Databases:**
  - **OpenSearch / Elasticsearch:** Full-text search, log analytics, faceted filtering (secondary index—not primary source of truth).
  - **ClickHouse:** Columnar OLAP for real-time analytical aggregations and event telemetry.
  - **Neo4j:** Property graph database for deep relationship traversal (fraud rings, dependency graphs).
  - **Vector & Time-Series Databases:** `pgvector`, Qdrant, Milvus for vector similarity; TimescaleDB, InfluxDB for time-series metrics.

## Schema Design & Indexing

- Normalize to 3NF for transactional integrity; denormalize deliberately only for measured read bottlenecks.
- Use explicit primary keys (UUIDv7/ULID for distributed monotonicity or `BIGINT` identity), foreign keys where referential integrity matters, and `NOT NULL` + `CHECK` constraints at the database level.
- **Indexing:** Index foreign keys, frequent filter/sort columns, and composite `(tenant_id, ...)` prefixes. Use partial/filtered indexes and `EXPLAIN (ANALYZE, BUFFERS)` to verify index usage; avoid over-indexing write-heavy tables.

## Transactions, Isolation Levels & Deadlocks

- Keep transactions short and bounded; never hold DB transactions open across external HTTP/RPC calls.
- **Isolation Levels:** Understand `READ COMMITTED` (Postgres default), `REPEATABLE READ` (MySQL InnoDB default), and `SERIALIZABLE`. Use optimistic locking (`version` column) or `SELECT ... FOR UPDATE` (`SKIP LOCKED` for queues) when preventing lost updates.
- **Deadlocks:** Acquire locks in a consistent deterministic order across tables/rows, keep lock scope minimal, and implement bounded retry on transient serialization/deadlock errors (`40001`, `40P01`).

## Connection Pooling

- Bounded connection pools are mandatory in production (`HikariCP`, `pgxpool`, `SQLAlchemy` pool, `Prisma`/PgBouncer, `Entity Framework` pooling).
- Size pools based on DB CPU/IOPS capacity—not arbitrary high numbers. Use PgBouncer or RDS Proxy for serverless/high-fanout workloads.

## Migrations & Rollback Safety

- Use versioned, forward-only migration tools: **Flyway**, **Liquibase**, **Alembic**, **Prisma Migrate**, **Drizzle Kit**, **golang-migrate**, **EF Core Migrations**.
- **Expand-and-Contract (Zero-Downtime Migrations):**
  1. **Expand:** Add nullable column/table or new index (`CREATE INDEX CONCURRENTLY` in Postgres) without breaking running code.
  2. **Backfill & Dual-Write:** Migrate data in bounded batches; deploy code reading/writing new structure.
  3. **Contract:** Enforce `NOT NULL` (using `NOT VALID` + `VALIDATE CONSTRAINT` in Postgres) and drop legacy columns only after old code is retired.
- Never run destructive `DROP TABLE` / `DROP COLUMN` or unindexed table locks in live production without an approved migration gate.

## Replication, Partitioning, Sharding & Backup/Recovery

- **Replication:** Read replicas for read-heavy scaling (account for replication lag on read-after-write).
- **Partitioning:** Native range/list/hash partitioning for large time-series or archival tables.
- **Sharding:** Last resort when vertical scaling and read replicas are exhausted; introduces cross-shard query and transaction complexity.
- **Backup & Recovery:** Automated PITR (Point-in-Time Recovery), encrypted snapshots, and periodic restore drills (untested backups are unverified).

## ORM and Query Tooling

- **Java:** Hibernate/JPA, jOOQ (type-safe SQL). **Node.js:** Prisma, Drizzle, TypeORM, Sequelize, Kysely. **Python:** SQLAlchemy, Django ORM, Psycopg. **Go:** `sqlc`, `pgx`, GORM. **.NET:** EF Core, Dapper. **Rust:** SQLx, Diesel.
- Prevent N+1 queries with eager loading/joins or DataLoader batching, and always parameterize queries to eliminate SQL injection.
