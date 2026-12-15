# Antigravity Engineering Kit

A portable, Gemini-only engineering intelligence kit for **Google Antigravity Desktop** on **Windows 11**.

## Purpose

`Antigravity-Engineering-Kit` provides a structured, non-destructive engineering layer—policies, approval gates, reuse-first discipline, progressive skills, project memory templates, and Windows PowerShell validation—that can be selectively installed into repositories without overwriting existing user or project configuration.

## Compatibility & Constraints

- **Operating System:** Windows 11 (Windows PowerShell 5.1+)
- **Platform:** Google Antigravity Desktop (`2.38.0+`)
- **Models:** **Gemini models only** (no Claude, Codex, or third-party coding-model dependencies)
- **Gravitas Integration:** Designed to layer cleanly on top of the `gravitas-native` plugin (`investigator`, `impact-auditor`, `verifier`, and runtime hooks) without duplicating or shadowing it.
- **Native Formats:** Uses `.agents/rules/*.md` and `.agents/skills/<name>/SKILL.md`. Legacy `.agents/workflows/*.md` files are intentionally omitted because Antigravity deprecated Markdown workflows in favor of Agent Skills and `run_workflow`.

## Installation Philosophy

- **Non-destructive:** Never overwrite `~/.gemini/config/config.json`, `~/.gemini/config/mcp_config.json`, `.gravitas/`, or existing project documentation.
- **Separation of concerns:** Machine-level MCP registrations and credentials stay outside repositories; project-level rules, skills, and `.engineering/` memory stay scoped to the target repo.
- **Progressive disclosure:** Keep always-on rules concise (< 24 KB per file, well within Antigravity's 20,000-token `defaultRulesBudget`) and load domain skills on demand.

## Foundation Structure (Phase 2)

- `.agents/rules/` — Concise, always-on Antigravity engineering rules
- `.agents/skills/` — Target directory for curated on-demand skills (populated in Phases 3+)
- `core/` — Approval gate specifications and `gravitas-native` integration architecture
- `references/` — Provenance and license register (`upstream-sources.yaml`)
- `configs/` — Safe MCP configuration examples and Gemini-only model routing
- `scripts/` — Read-only Windows PowerShell 5.1 validation tooling (`validate.ps1`)
- `docs/` — Phase status and handoff records

## Delivery Roadmap

| Phase | Name | Status |
|---:|---|---|
| 1 | Environment & Compatibility Audit | Completed |
| 2 | Core Foundation | In Progress |
| 3 | Agent Architecture & Orchestration | Planned |
| 4 | Context Engineering & Project Memory | Planned |
| 5 | Token Optimization | Planned |
| 6 | Research Intelligence & MCP | Planned |
| 7 | Reuse-First Engineering | Planned |
| 8–11 | Domain Skill Packs & Quality Gates | Planned |
| 12 | Portable PowerShell Installer & Release | Planned |
