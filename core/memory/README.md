# Context Engineering & Project Memory Architecture

Phase 4 introduces persistent, deterministic, and non-destructive project memory for `Antigravity-Engineering-Kit` on Windows 11 (PowerShell 5.1+, Gemini-only).

## Design Goals

1. **Zero Redundancy with Gravitas:** `gravitas-native` remains the sole authority for active task contracts, session state, and `.gravitas/repo-index.json`.
2. **Deterministic Retrieval:** Context is loaded progressively across Tiers 0–4 using exact file metadata, structural indexes, and bounded line reads—without vector databases, embeddings, or external runtimes.
3. **Incremental & Transactional:** `Update-EngineeringIndex.ps1` tracks committed, staged, unstaged, untracked, renamed, and deleted Git changes (with SHA256 fallback for non-Git repos) using `.tmp` staging, lockfiles, and crash recovery.
4. **Non-Destructive:** Existing `.engineering/` user-authored notes are never overwritten. Secrets, credentials, private keys, and binary files are excluded.

## Core Memory Documents

| Document | Purpose |
|---|---|
| [authority-and-boundaries.md](./authority-and-boundaries.md) | Gravitas vs. `.engineering/` authority, `.gravitas/repo-index.json` reuse, no `current-task.json` |
| [engineering-layout.md](./engineering-layout.md) | `.engineering/` directory structure, schemas, and human vs. tool ownership |
| [incremental-indexing.md](./incremental-indexing.md) | Git change detection, SHA256 non-Git fallback, transactional writes, crash recovery |
| [context-retrieval.md](./context-retrieval.md) | Deterministic Tier 0–4 context loading protocol |
| [security-and-exclusions.md](./security-and-exclusions.md) | Secret, credential, private-key, and binary exclusion rules |
| [maintenance-policy.md](./maintenance-policy.md) | Pruning, integrity validation, branch-switch handling, and recovery |
