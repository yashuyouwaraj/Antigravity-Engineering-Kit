---
name: token-budget-management
description: >-
  Measure context footprint (bytes, file counts, estimated tokens), compress session
  checkpoints, and route Gemini tiers efficiently without duplicating Gravitas state.
---

# Token Budget Management

Use this skill to track context budgets, compress long-session state, and select cost-effective Gemini model tiers.

## Measurement

Run `scripts/optimization/measure-context.ps1` to measure exact bytes, file counts, and estimated tokens (`ceiling(bytes / 4)`):

```powershell
powershell -ExecutionPolicy Bypass -File .\scripts\optimization\measure-context.ps1 -TargetPath .
```

Always report **measured** bytes/files separately from **estimated** tokens.

## Gemini Tier Discipline

Follow `configs/model-routing.md` and `core/orchestration/model-routing-policy.md`:
- Simple read-only lookups / summarization: `flash` / `flash_lite`
- Routine implementation: `inherit` (e.g., Gemini 4 Hydrogen)
- Architecture, security/impact audits, complex verification: `pro` (e.g., Gemini 4 Neon / Carbon)

## Session Continuity Compression

Before handoffs or when resuming interrupted work, summarize only verified deltas (`current_stage`, `completed_work`, `pending_work`, `file_ownership`, `blockers`, `last_verified_checkpoint`) per `core/orchestration/failure-recovery.md` without duplicating `.gravitas/sessions/`.
