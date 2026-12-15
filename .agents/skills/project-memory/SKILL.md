---
name: project-memory
description: >-
  Read and update persistent .engineering/ project memory (architecture, conventions,
  decisions, reusable assets) without duplicating Gravitas session state.
---

# Project Memory

Use this skill when recording or consulting durable repository knowledge in `.engineering/`.

## Authority & Boundaries

- **Gravitas owns:** Active task contracts, session state (`.gravitas/sessions/`), and `.gravitas/repo-index.json`.
- **`.engineering/` owns:** Long-lived repository knowledge (`architecture.md`, `conventions.md`, `decisions.md`, `reusable-assets.md`) and incremental file metadata (`memory-index.json`, `index-state.json`).
- **Never create `current-task.json`.**

## Update Rules

1. **Incremental edits only:** Update only the specific section or entry affected by your change. Never regenerate unrelated files.
2. **Append-only ADRs:** Add new architectural decisions to `.engineering/decisions.md` with date, context, decision, and consequences. Mark superseded entries rather than deleting history.
3. **Reuse catalog:** Record shared helpers, scripts, and patterns in `.engineering/reusable-assets.md` to support `.agents/rules/reuse-first.md`.
4. **Zero secrets:** Never store credentials, tokens, or private configuration in `.engineering/`.
