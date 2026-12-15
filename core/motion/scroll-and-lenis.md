# Scroll & Lenis Engineering

This document defines standards for ScrollTrigger choreography, scroll storytelling patterns, optional Lenis smooth scrolling, single-loop ticker synchronization, mobile degradation, and native scroll preservation.

---

## 1. ScrollTrigger, Pinning & Scrubbing

- **Scroll Progress:** Drive progress bars, parallax offsets, and timeline scrubbing from normalized `0..1` progress values rather than raw pixel thresholds that break across viewports.
- **Pinning (`pin: true`):** Reserve explicit layout space (`pinSpacing: true` by default) to prevent following sections from colliding; call `ScrollTrigger.refresh()` after dynamic image/font loads or layout shifts.
- **Scrubbing (`scrub: true | number`):** Keep scrubbed animations GPU-composited (`transform`, `opacity`, `clip-path`). Never scrub layout-triggering properties (`height`, `width`, `top`, `left`).
- **Cleanup:** Create `ScrollTrigger` instances inside `gsap.context()` / `useGSAP()` or explicitly call `trigger.kill()` on teardown.

---

## 2. Eight Scroll Storytelling Patterns

| # | Pattern | Mechanism | Degradation / Guardrail |
|---|---|---|---|
| 1 | **Progress-Driven Reveal** | Elements enter via `transform`/`opacity` keyed to viewport intersection or scroll progress | Keep content `opacity: 1` by default if JS fails or reduced motion is active |
| 2 | **Sticky Narrative** | `position: sticky` media column paired with scrolling prose steps | Stack vertically on narrow viewports (`< 768px`) |
| 3 | **Pinned Chapter Sequence** | Section pins while internal timeline advances through discrete chapters | Unpin on reduced motion or coarse pointer; render chapters stacked |
| 4 | **Horizontal Scroll Track** | Vertical scroll translates a wide horizontal track (`xPercent`) | Degrade to vertical stack or native horizontal swipe on mobile |
| 5 | **Parallax Depth Layers** | Foreground/background layers move at differential `translate3d` speeds | Disable or flatten (`0` offset) under `prefers-reduced-motion: reduce` |
| 6 | **Scroll-Linked Media / Frame Scrub** | Video currentTime, canvas frames, or 3D camera progress bound to scroll | Throttle/interpolate smoothly; show static poster frame when reduced |
| 7 | **Section Synchronization** | Active chapter indicator / nav pill updates as sections cross thresholds | Preserve clickable anchor links (`#section-id`) and keyboard focus |
| 8 | **SVG Path / Mask Progression** | `stroke-dashoffset` or `clip-path` advances with scroll | Ensure final state or readable fallback is visible without scroll JS |

---

## 3. Lenis Smooth Scrolling

Lenis (`lenis`, MIT) is **optional**. Never add Lenis unless smooth-scroll inertia is an explicit design requirement.

### Deprecated Package Rule
- Flag `@studio-freight/lenis` and `@studio-freight/react-lenis` as **deprecated**. Use `lenis` (or `lenis/react`).

### Single-Loop GSAP Ticker Synchronization
When combining Lenis with GSAP `ScrollTrigger`:
1. Configure Lenis with `autoRaf: false` so Lenis does **not** run its own `requestAnimationFrame` loop.
2. Forward Lenis scroll events to `ScrollTrigger.update`:
   `lenis.on('scroll', ScrollTrigger.update)`
3. Drive `lenis.raf(time * 1000)` from `gsap.ticker.add(...)` and disable lag smoothing (`gsap.ticker.lagSmoothing(0)`) if needed to prevent jumps.
4. On teardown, remove the ticker callback and call `lenis.destroy()`.

### Forbidden Combination
- **Never combine Lenis with GSAP `ScrollSmoother`.** Running two smooth-scroll controllers simultaneously causes scroll hijacking, desynchronized coordinates, and broken anchor navigation.

---

## 4. Native Scrolling Preservation & Mobile Degradation

- **Native Scroll Invariants:**
  - Preserve keyboard scrolling (`Space`, `PageDown`, `ArrowDown`, `Home`, `End`).
  - Preserve anchor navigation (`#id` links and `scrollIntoView`).
  - Preserve nested scrollable containers (modals, code blocks, drawers) using `data-lenis-prevent` or native overflow isolation.
- **Reduced Motion:** Disable Lenis smooth-scroll inertia and pinning when `prefers-reduced-motion: reduce` is active; fall back to instant native scrolling.
- **Mobile & Coarse-Pointer Degradation:** On narrow viewports or `(pointer: coarse)`, disable heavy horizontal pinning and multi-layer parallax in favor of native vertical scrolling or CSS scroll-snap.
