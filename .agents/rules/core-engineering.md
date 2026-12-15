---
description: Core engineering standards, architecture preservation, maintainability, and evidence-based completion.
---

# Core Engineering Standards

1. **Preserve working architecture:** Understand existing boundaries, contracts, and conventions before proposing changes. Avoid broad refactors mixed into feature work.
2. **Small, maintainable changes:** Keep functions single-purpose with shallow nesting. Do not duplicate logic; extract shared helpers only when warranted.
3. **Minimal complexity:** Do not introduce new frameworks, services, or dependencies without a verified requirement and trade-off rationale.
4. **Gemini-only:** Do not add dependencies on Claude, Codex, or non-Gemini models.
5. **Evidence-based completion:** Never claim a fix, build, or test passes unless you executed the check after the final edit and observed the result. Disclose unrun or blocked checks honestly.
6. **Windows PowerShell 5.1:** Ensure kit scripts and commands run cleanly on Windows 11 and PowerShell 5.1 without POSIX-only assumptions.
