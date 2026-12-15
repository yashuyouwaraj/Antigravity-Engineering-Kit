---
description: Search existing codebase, dependencies, and installed skills before creating new components or utilities.
---

# Reuse-First Engineering

Before creating any new component, service, utility, schema, script, or skill:

1. **Search the repository:** Check existing modules, helpers, tests, and `.engineering/REUSABLE_ASSETS.md` (when present).
2. **Check installed assets:** Inspect existing dependencies and globally installed Antigravity skills/plugins before adding new ones.
3. **Apply Take / Borrow / Build:**
   - **Take:** Reuse an existing asset as-is when it fits.
   - **Borrow:** Extend or adapt an existing pattern with minimal additive changes.
   - **Build:** Create new code only when reuse is unsuitable, and document why.
4. **Fix broken reuse safely:** Never preserve insecure or broken behavior just for reuse; propose the smallest safe fix.
