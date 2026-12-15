# Agent Efficiency & Handoff Compression Policy

## 1. Spawning Thresholds

- **Root Session Alone (0 subagents):** Trivial, single-file, or 1–2 step tasks where target paths are already known.
- **Single Specialist (1 subagent):** Bounded read-only recon (`investigator` on `flash`), architecture review (`architect` on `pro`), or scoped edits (`implementer` on `inherit`).
- **Parallel Specialists:** Only for **disjoint** read-only investigations or disjoint `FILES OWNED` slices with `Workspace="branch"`/`"share"`. Never duplicate an investigation already completed in the root session.

## 2. Specialist Reuse & Model Tiers

Reuse existing roles (`architect`, `implementer`, `investigator`, `impact-auditor`, `verifier`) per [model-routing-policy.md](../orchestration/model-routing-policy.md):
- Use `flash` / `flash_lite` for bounded read-only sweeps and summarization.
- Use `inherit` (e.g., Gemini 4 Hydrogen) for routine implementation.
- Reserve `pro` (e.g., Gemini 4 Neon / Carbon) for architecture design, security/impact audits, and complex verification.

## 3. Compact Delta Handoffs

Avoid copying full investigation logs or file contents between agents. Keep the 12-field handoff (`agent-handoff/SKILL.md`) compressed to **verified deltas**:
- `CONTEXT`: 2–5 bulleted facts with exact `path#Lstart-Lend` citations and decisions already made.
- `SCOPE` / `FILES OWNED`: Exact paths only.
- `VERIFICATION`: Exact command(s) to run.
- Omit generic rule boilerplate already enforced by `.agents/rules/` and `gravitas-invariants.md`.

## 4. Session Continuity & Compression

For long or interrupted sessions, maintain a compact checkpoint (per [failure-recovery.md](../orchestration/failure-recovery.md)):
- Record only `current_stage`, `completed_work`, `pending_work`, `file_ownership`, `blockers`, and `last_verified_checkpoint`.
- Gravitas `.gravitas/sessions/<id>/` remains authoritative; never duplicate session state into `.engineering/`.
