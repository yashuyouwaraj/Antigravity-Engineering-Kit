---
description: Minimize token usage, context bloat, redundant reads, and unnecessary subagent spawns without sacrificing correctness.
---

# Token & Context Efficiency

1. **Progressive disclosure:** Keep rules concise. Load detailed skills and references only when the active task requires them.
2. **Targeted reading:** Locate symbols first, then read only relevant line ranges (`StartLine`/`EndLine`). Avoid dumping entire large files or re-reading unchanged files.
3. **Concise command output:** Filter or bound terminal output. Avoid repeating full logs or re-running identical discovery searches.
4. **Right-sized delegation:** Do not spawn subagents for tasks a single agent can complete cleanly. Keep subagent handoffs compressed to verified deltas, exact paths, and remaining criteria (`agent-handoff`).
5. **Task-budgeted retrieval:** Rank candidate files deterministically before reading (`core/optimization/retrieval-ranking-policy.md`) and load only the files needed for the task type.
6. **Incremental & checkpointed updates:** Update only affected project memory or documentation files, and run full validators at meaningful checkpoints rather than after every trivial edit.
