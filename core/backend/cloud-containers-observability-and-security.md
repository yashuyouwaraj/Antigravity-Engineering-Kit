# Cloud, Containers, Observability, and Security

## Cloud Providers & Boundaries

Preserve the repository's existing cloud provider (**AWS**, **Azure**, **Google Cloud**) and CI/CD platform unless migration is explicitly approved. Never activate credentials, provision live cloud resources, or mutate production environments during discovery or code generation.

- **IAM & Least Privilege:** Scope service accounts/roles to minimal actions and resources (no `*` wildcards in production policies). Prefer short-lived workload identity (OIDC federation, IRSA, Workload Identity) over static long-lived keys.
- **Network Boundaries:** Isolate private data stores (databases, caches, internal brokers) in private subnets/VPCs; expose only gateways/load balancers publicly with TLS 1.2+/1.3, security groups, and WAF/rate-limiting rules.
- **Secrets Management:** Never commit secrets, `.env` files, or private keys. Use cloud secret managers (AWS Secrets Manager/SSM, Azure Key Vault, GCP Secret Manager) or Vault/SOPS with rotation policies.

## Containers & Orchestration

- **Docker:** Multi-stage builds, pinned base image digests/versions, minimal runtime images (distroless/alpine where compatible), non-root `USER`, `.dockerignore`, and explicit `HEALTHCHECK` / graceful `SIGTERM` handling.
- **Docker Compose:** Local development and integration-test orchestration (databases, brokers, observability stack) with explicit healthchecks and named volumes.
- **Kubernetes, Helm & Kustomize:** Never recommend Kubernetes by default for small teams or single-service apps. When Kubernetes is already adopted, enforce resource `requests`/`limits`, `livenessProbe`/`readinessProbe`, `PodDisruptionBudget`, non-root `securityContext`, and clean **Helm** charts or **Kustomize** overlays.

## Infrastructure as Code (IaC) & CI/CD

- **Terraform & OpenTofu:** Declarative IaC with remote state locking, environment separation, and `plan` review before `apply`. Note licensing: **OpenTofu** is **MPL-2.0**; **Terraform** >= 1.6 uses **BSL 1.1** (see `references/upstream-sources.yaml`).
- **Pulumi & Ansible:** General-purpose language IaC (Pulumi) and configuration management/provisioning (Ansible—external GPL CLI boundary; never bundle).
- **CI/CD & Release Strategies:** Automated lint, build, unit/integration tests, and immutable artifact promotion. Support **rolling updates**, **blue/green**, and **canary** deployments with automated rollback triggers and feature flags for decoupled releases.

## Observability (OpenTelemetry & Telemetry Stack)

Instrument backends with vendor-neutral **OpenTelemetry (OTel)** SDKs and Collectors:
- **Metrics (Prometheus + Grafana):** Golden signals (latency histograms, traffic/RPS, error rate, saturation) and business/queue-depth metrics.
- **Distributed Tracing (Tempo / Jaeger):** Propagate W3C `traceparent` across HTTP, gRPC, and async message headers to trace end-to-end spans.
- **Structured Logging (Loki / JSON logs):** Emit machine-parseable JSON logs containing `timestamp`, `level`, `service`, `trace_id`, `span_id`, and `request_id`. **Never log passwords, tokens, API keys, PII, or full Authorization headers.**
- **Operational Reliability:** Define SLIs/SLOs, error budgets, graceful shutdown (drain in-flight requests and close DB/broker pools), and actionable runbook alerts.

## Backend Security & Supply Chain (Phase 11 Boundary)

- **OWASP API Security Top 10 Awareness:** Guard against BOLA/IDOR (API1), Broken Authentication (API2), Broken Object Property Level Authorization (API3), Unrestricted Resource Consumption (API4), BFLA (API5), SSRF (API7), Security Misconfiguration (API8), and Improper Inventory Management (API9).
- **Supply-Chain Security, SBOM & Provenance:** Pin dependencies via lockfiles (`package-lock.json`, `poetry.lock`, `go.sum`, `Cargo.lock`, Gradle/Maven locks), generate SBOMs (e.g., Syft), scan vulnerabilities/secrets (e.g., Trivy, Grype, Gitleaks, Semgrep), and verify artifact provenance (SLSA/Sigstore).
- **Phase 11 Boundary:** Phase 10 provides scanner discovery and security design guidance; comprehensive automated SAST/DAST/SCA orchestration and release quality gates belong to **Phase 11**.
