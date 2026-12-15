---
name: cloud-and-containers
description: >-
  Guide cloud architecture (AWS, Azure, GCP), IAM least privilege, network boundaries,
  Docker multi-stage builds, Docker Compose, Kubernetes/Helm/Kustomize, Terraform/OpenTofu,
  Pulumi, Ansible, CI/CD pipelines, and safe release strategies without activating credentials.
---

# Cloud and Containers

Load this skill on demand when authoring Dockerfiles, Compose files, Kubernetes manifests, IaC modules, CI/CD workflows, or cloud deployment designs.

## Authoritative Reference

- [core/backend/cloud-containers-observability-and-security.md](../../../core/backend/cloud-containers-observability-and-security.md) — cloud providers, IAM, containers, IaC licensing boundaries, CI/CD, release strategies.

## Workflow

1. **Preserve Existing Cloud & CI/CD:** Inspect detected Docker, Kubernetes, IaC, and CI/CD files via `scripts/backend/Get-BackendProfile.ps1 -TargetPath <repo> -AsJson`; keep the existing provider unless migration is explicitly approved.
2. **Container Hardening:** Use multi-stage Docker builds, pinned image versions, non-root `USER`, `.dockerignore`, `HEALTHCHECK`, and graceful `SIGTERM` shutdown.
3. **Right-Sized Orchestration:** Never recommend Kubernetes by default; when already used, enforce resource `requests`/`limits`, probes, `PodDisruptionBudget`, and non-root `securityContext`.
4. **IaC & Licensing Awareness:** Enforce remote state locking and `plan` before `apply`. Respect licensing (**OpenTofu** MPL-2.0 vs **Terraform** BSL 1.1; **Ansible** GPL external CLI boundary).
5. **IAM, Network & Secrets:** Use OIDC/workload identity over static keys, isolate data stores in private subnets, and store secrets in managed secret stores—never in repo files.
6. **Safe Releases:** Prefer rolling, blue/green, or canary deployments with automated rollback triggers. Never activate cloud credentials or mutate live infra.
