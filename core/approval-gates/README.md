# Approval Gates Specification

## Purpose

While `gravitas-native` enforces runtime contract scope and evidence-backed completion, `Antigravity-Engineering-Kit` adds an explicit **human-in-the-loop approval gate** before any source code, configuration, or dependency mutation.

## Gate Flow

1. **Investigate (Read-Only):** Inspect workspace files, dependencies, tests, and configuration. No mutations permitted.
2. **Plan:** Produce a concise, file-by-file plan covering:
   - Exact files to create, modify, or delete
   - Reuse-first (Take / Borrow / Build) rationale
   - Risks, compatibility notes, and rollback path
   - Verification criteria
3. **User Approval Gate (STOP):** Present the plan and wait for explicit user approval.
4. **Scoped Implementation:** Execute only the approved plan. If a broader scope or material design change is required, stop and request re-approval.
5. **Independent Audit & Verification:** Run `impact-auditor` and read-only/test validators (`scripts/validate.ps1` and project tests) before reporting completion.

## Protected Assets (Never Auto-Modify)

- `~/.gemini/config/config.json`
- `~/.gemini/config/mcp_config.json`
- `~/.agents/skills/`
- `.gravitas/` runtime state
- Existing project documentation unless explicitly included in the approved plan
