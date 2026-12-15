---
name: context-retrieval
description: >-
  Load repository context deterministically using Tier 0-4 progressive disclosure
  without vector databases, embeddings, or unbounded file reads.
---

# Deterministic Context Retrieval

Use this skill to gather minimum-sufficient context for any engineering task using Gemini models and native Antigravity tools.

## Tier 0–4 Loading Protocol

1. **Tier 0 (Always-On):** `.agents/rules/*.md` and active `.gravitas/sessions/*/contract.json`.
2. **Tier 1 (Orientation):** Read `.engineering/memory-index.json` and `.engineering/architecture.md` to identify relevant directories and modules.
3. **Tier 2 (Domain Memory):** Read only relevant sections of `.engineering/conventions.md`, `decisions.md`, or `reusable-assets.md`.
4. **Tier 3 (Targeted Search):** Consult `.gravitas/repo-index.json` (read-only) and run targeted `rg -n` or PowerShell `Select-String` queries to locate exact symbols, callers, and tests.
5. **Tier 4 (Bounded File Reads):** Call `read_file` with `StartLine` and `EndLine` (<= 150 lines) on the target file, its tests, and its callers before editing.

## Constraints

- **No vector DB or embeddings:** Use deterministic path, metadata, and regex/ripgrep lookups only.
- **Refresh stale index:** Run `Update-EngineeringIndex.ps1` if external edits occurred before Tier 1 lookup.
- **Never read excluded secrets/binaries:** Respect `core/memory/security-and-exclusions.md`.
