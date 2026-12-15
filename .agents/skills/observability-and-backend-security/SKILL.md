---
name: observability-and-backend-security
description: >-
  Instrument backends with OpenTelemetry, Prometheus/Grafana metrics, Tempo/Jaeger tracing,
  Loki structured logging, SLI/SLO reliability, OWASP API Security protections, secret hygiene,
  and supply-chain/SBOM awareness while respecting Phase 11 boundaries.
---

# Observability and Backend Security

Load this skill on demand when adding telemetry, structured logging, SLI/SLO alerts, API security controls, or supply-chain/secret hygiene checks.

## Authoritative Reference

- [core/backend/cloud-containers-observability-and-security.md](../../../core/backend/cloud-containers-observability-and-security.md) — OpenTelemetry, Prometheus/Grafana/Jaeger/Loki/Tempo, OWASP API Security, supply-chain/SBOM, Phase 11 boundary.
- [core/backend/backend-qa-and-fixtures.md](../../../core/backend/backend-qa-and-fixtures.md) — backend verification and load-testing concepts.

## Workflow

1. **Discover Telemetry & Security Signals:** Use `scripts/backend/Get-BackendProfile.ps1 -TargetPath <repo> -AsJson` to detect OpenTelemetry, Prometheus, Grafana, Jaeger, Micrometer, auth middleware, and security scanners (Gitleaks, Trivy, Semgrep).
2. **OpenTelemetry Instrumentation:** Emit vendor-neutral OTel traces (W3C `traceparent`), golden-signal metrics (latency, traffic, errors, saturation), and structured JSON logs with `trace_id`/`span_id`.
3. **Zero-Secret Logging:** Never log tokens, passwords, API keys, PII, or full `Authorization` headers.
4. **OWASP API Security Controls:** Verify object-level (BOLA/IDOR) and function-level (BFLA) authorization, strict input/property binding, resource/rate limits, and SSRF protections.
5. **Supply-Chain & Phase 11 Boundary:** Enforce lockfiles and awareness of SBOM/provenance (Syft, Trivy, Grype, Gitleaks), while deferring full automated SAST/DAST/SCA gate orchestration to **Phase 11**.
