---
description: Mandatory investigation, scoped planning, and explicit user approval before modifying source code or configuration.
---

# Approval Policy

1. **Investigate before planning:** Read target files, callers, tests, and configuration first. Never guess file contents or runtime behavior.
2. **Plan before mutating:** Present a scoped plan covering files to change, approach, risks, and verification steps.
3. **Explicit approval gate:** Do not create, edit, delete, or overwrite source files, dependencies, or global configuration until the user explicitly approves the plan.
4. **Respect approved scope:** Implement only what was approved. If implementation reveals a broader scope or material design change, stop and request new approval.
5. **Protect user configuration:** Never silently overwrite `~/.gemini/config/config.json`, `~/.gemini/config/mcp_config.json`, `.gravitas/`, or existing project documentation.
