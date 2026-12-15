---
name: motion-engineering
description: >-
  Select motion engines, enforce single-owner animation architecture, coordinate GSAP, Motion,
  native browser APIs, Theatre.js, Rive, and Lottie, and manage React lifecycle cleanup without
  duplicating Phase 8 fundamentals.
---

# Motion Engineering

On-demand Phase 9 skill for selecting and orchestrating motion systems in Gemini-powered Antigravity workflows.

## Core References (Load on Demand)
- Engine selection matrix & Phase 8/10–12 boundaries: [core/motion/README.md](../../../core/motion/README.md)
- Timelines, ownership, cleanup, and specialized runtimes: [core/motion/choreography-and-timelines.md](../../../core/motion/choreography-and-timelines.md)
- Phase 8 baseline (CSS transitions, keyframes, WAAPI, tokens): [core/frontend/motion-performance-and-design-to-code.md](../../../core/frontend/motion-performance-and-design-to-code.md)

## Workflow
1. **Profile First:** Run `scripts/motion/Get-MotionProfile.ps1 -TargetPath "."` to inspect existing dependencies, conflicts, and license flags before adding any package.
2. **Select Lowest Sufficient Tier:**
   - Tier 1 (Phase 8): CSS transitions/keyframes, basic WAAPI, basic motion tokens.
   - Tier 2: CSS Scroll-Driven Animations, View Transitions API, CSS Motion Path.
   - Tier 3: `motion/react` (or existing `framer-motion`) for layout, `AnimatePresence`, gestures, springs; wrap root in `<MotionConfig reducedMotion="user">`.
   - Tier 4: `gsap` for complex timelines, staggers, `Flip`, `SplitText`, `ScrollTrigger`; scope with `gsap.context()` or `useGSAP()` and call `ctx.revert()` on unmount.
   - Tier 6: `@theatre/core` (cinematics), Rive (state-machine vectors), Lottie/dotLottie (linear vectors) only when CSS/SVG is insufficient.
3. **Enforce Single-Owner Rule:** Never let two engines mutate the same property on the same element simultaneously.
4. **Check Licensing:**
   - GSAP uses the **Standard "No Charge" License** (not MIT) with a **no-compete restriction**; flag visual/no-code builder targets for legal review.
   - Isolate `@theatre/studio` (**AGPL-3.0**) to dev-only usage; never include it in production bundles.
