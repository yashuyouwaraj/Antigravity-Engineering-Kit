---
name: backend-architecture
description: >-
  Select and preserve backend architecture (KEEP EXISTING ARCHITECTURE, modular monolith,
  layered, hexagonal, clean, DDD), evaluate reuse-first options, and record architecture
  decisions across Java/Spring, Node.js, Python, Go, .NET, and Rust.
---

# Backend Architecture

Load this skill on demand when designing, refactoring, or auditing backend service boundaries, module structure, or framework choices.

## Authoritative Reference

- [core/backend/README.md](../../../core/backend/README.md) — lifecycle, architecture decision matrix, ecosystem coverage, AI/RAG & Phase 11/12 boundaries.

## Workflow

1. **Discover First:** Run `scripts/backend/Get-BackendProfile.ps1 -TargetPath <repo> -AsJson` (or read `.engineering/memory-index.json`) before proposing any structural change.
2. **Evaluate `KEEP EXISTING ARCHITECTURE`:** Default to preserving healthy existing patterns. Never recommend microservices or Kubernetes by default.
3. **Prefer Modular Monolith:** For new or evolving systems, favor a **modular monolith** with explicit domain boundaries, clean/hexagonal ports & adapters, or DDD bounded contexts where domain complexity justifies it.
4. **Reuse-First Check:** Inspect existing services, DI containers, middleware, and shared utilities (e.g., `scripts/reuse/Find-ReusableAssets.ps1`) before adding new packages.
5. **Document Decisions:** Record non-trivial architectural trade-offs (functional fit, operational complexity, team size, data ownership, failure isolation, cost) as concise ADRs in `.engineering/decisions.md`.

## Constraints

- **Gemini-only:** Do not introduce non-Gemini model dependencies.
- **AI/RAG Boundary:** Handle only backend API/vector-DB/streaming/auth integration; defer prompt/agent/GraphRAG design.
