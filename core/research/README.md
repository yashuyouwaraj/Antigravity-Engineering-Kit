# Research Intelligence & MCP Policy (Phase 6)

## Purpose

`core/research/` defines how the Antigravity Engineering Kit conducts external technical research and integrates optional Model Context Protocol (MCP) servers without bloating context, leaking credentials, or breaking offline workflows.

## Boundaries & Reuse

- **Zero New Always-On Rules:** Research policies live here and in on-demand skills (`.agents/skills/research-intelligence/`, `.agents/skills/mcp-research-routing/`). Always-on `.agents/rules/` remain unchanged.
- **Zero New Agents:** Reuses existing `architect`, `implementer`, and Gravitas `investigator`, `impact-auditor`, and `verifier`.
- **Reuses Phase 2–5 Foundations:**
  - Untrusted-data rules: `.agents/rules/security.md`
  - Token & tool-output bounding: `core/optimization/tool-output-policy.md`, `.agents/skills/agent-handoff/SKILL.md`
  - Durable persistence: `core/memory/` (`.engineering/` via `project-memory`)
  - Task contracts & no exact-retry rule: `core/gravitas-integration.md`, `core/orchestration/failure-recovery.md`

## Documents in This Directory

| Document | Scope |
|---|---|
| `mcp-compatibility-and-config.md` | Antigravity MCP config locations, supported transports (`stdio`, `serverUrl`), lazy `call_mcp_tool` loading, and non-expansion of `${VAR}` |
| `mcp-security-and-supply-chain.md` | Untrusted data boundaries, credential hygiene (`Authorization`, `x-api-key`), `https://` enforcement, license rules, and offline fallback |
| `research-workflow-and-routing.md` | 10-stage primary-source research workflow, Context7/Exa/`search_web` routing matrix, deduplication, and `VERIFIED`/`INFERRED`/`UNVERIFIED` provenance |
