# Gravitas Integration Architecture

## Discovery & Status

During Phase 1, the audit confirmed that `udaysharmadev/Gravitas` (MIT) is **already installed globally** on this machine as the `gravitas-native` plugin (`C:\Users\AMANY\.gemini\config\plugins\gravitas-native\`) and is actively managing `.gravitas/` session state.

## What `gravitas-native` Already Provides

Do **not** reinstall, overwrite, or duplicate these components in `Antigravity-Engineering-Kit`:

1. **Subagents:**
   - `investigator` — Read-only codebase reconnaissance.
   - `impact-auditor` — Independent diff, dependency, and regression review.
   - `verifier` — Independent acceptance-criteria and test verification.
2. **Runtime Hooks (`hooks.json`):**
   - `SessionStart`, `PreToolUse`, `PostToolUse`, `PostInvocation`, and `Stop` Python hooks enforcing contract scope, grounding before editing, evidence chains, and completion gating.
3. **Core Invariants (`rules/gravitas-invariants.md`):**
   - Read target/tests/callers before editing.
   - Stay within declared task scope.
   - Fresh validator pass after last relevant mutation.
   - No byte-identical retries of failed approaches.
   - Contract-gated completion and explicit uncertainty marking.

## How `Antigravity-Engineering-Kit` Layers on Top

The kit complements `gravitas-native` by adding the engineering layers Gravitas does not cover:

| Layer | Provided by `gravitas-native` | Added by `Antigravity-Engineering-Kit` |
|---|---|---|
| **User Approval** | Contract scope enforcement | Mandatory investigation → plan → **explicit user approval** before source changes (`.agents/rules/approval-policy.md`, `core/approval-gates/README.md`) |
| **Reuse Discipline** | — | Search-first Take / Borrow / Build policy (`.agents/rules/reuse-first.md`) |
| **Project Memory** | Session-scoped `.gravitas/` | Persistent `.engineering/` project index, architecture, decisions, and reusable asset catalogues (Phase 4) |
| **Domain Expertise** | Generic reliability | Curated Gemini-compatible skills, MCP research guides, and frontend/backend/testing packs (Phases 6–11) |
| **Role Extensions** | `investigator`, `impact-auditor`, `verifier` | Future `architect` and `implementer` roles (Phase 3), avoiding name collisions |
