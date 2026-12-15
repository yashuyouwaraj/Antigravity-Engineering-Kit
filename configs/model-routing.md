# Gemini-Only Model Routing Guide

Verified against Google Antigravity documentation (`https://antigravity.google/docs/models.md` and `subagents.md`) on **2026-12-15**.

## Policy

- **Gemini models only.** Do not select or configure Claude (`Claude Sonnet 5.5`, `Claude Opus 5.5`) or Codex models in Antigravity settings, Orchestrator Settings, or custom agent definitions.
- **Tiered routing:** Match model reasoning depth to task complexity to control token cost and latency.

## Available Gemini Tiers in Antigravity

| Tier / Option | Plan Availability | Thinking Levels | Best Used For |
|---|---|---|---|
| **Gemini 4 Hydrogen** | Free, Plus, Pro, Ultra, Enterprise (Default) | `Low`, `Medium` (default), `High`, `Extra` | Everyday implementation, targeted edits, test execution, fast subagent sweeps |
| **Gemini 4 Neon** | Google AI Pro (paid/eligible trial), Ultra, Enterprise | `Low`, `Medium`, `High`, `Extra` | Complex architecture, multi-file debugging, high-risk planning |
| **Gemini 4 Carbon** | Google AI Pro (paid/eligible trial), Ultra, Enterprise | `Low`, `Medium`, `High` | Deep reasoning, planning, and review |
| **Orchestrator** | Google AI Pro (paid/eligible trial), Ultra, Enterprise | Configured per planner/executor | Pairs a stronger Gemini planner (`Neon`/`Carbon`) with a faster Gemini executor (`Hydrogen`) in one conversation |

## Custom Subagent Tier Mapping

In `.agents/agents/*.md` frontmatter (`model:` field) and `invoke_subagent` calls:

- `inherit`: Default; inherits the active conversation's Gemini model.
- `flash`: Lightweight/fast Gemini tier for read-only reconnaissance, simple checks, or bounded file searches.
- `pro`: Stronger Gemini reasoning tier for architecture review, security auditing, or complex verification.

Do not hardcode deprecated or non-Gemini model identifiers in kit files.
