---
name: immersive-performance-qa
description: >-
  Execute the 10-step Motion QA workflow, enforce adaptive quality profiles, verify frame/draw-call
  budgets, audit GPU disposal and reduced-motion accessibility, and separate static from live checks.
---

# Immersive Performance QA

On-demand Phase 9 skill for verifying motion performance, adaptive quality, GPU lifecycle, and accessibility.

## Core References
- Performance, A11y & 4 Quality Profiles: [core/motion/performance-a11y-and-adaptation.md](../../../core/motion/performance-a11y-and-adaptation.md)
- 10-Step Motion QA & 20 Fixtures: [core/motion/motion-qa-and-fixtures.md](../../../core/motion/motion-qa-and-fixtures.md)

## Workflow
1. **Run Motion Profile Scanner:** Execute `scripts/motion/Get-MotionProfile.ps1 -TargetPath "."` to surface competing engines, missing reduced-motion/disposal signals, deprecated Lenis, and license warnings.
2. **Audit Adaptive Quality Profiles:** Verify `Full`, `Balanced`, `Reduced`, and `Static Fallback` behavior using privacy-conscious capability detection (never fingerprint GPU strings).
3. **Verify Motion Accessibility:**
   - Confirm `prefers-reduced-motion: reduce`, pause/stop controls for continuous motion > 5s, <= 3 flashes/sec, accessible `<canvas>` semantics, and core content visibility without animation/WebGL.
4. **Distinguish Static vs. Live Evidence:**
   - Static source review verifies patterns only; **never** fabricate FPS, memory, or draw-call numbers.
   - For live apps, measure with Antigravity's `browser` subagent, Chrome DevTools, Lighthouse, `renderer.info`, and Spector.js (Apache-2.0) without installing external tools into the kit.
