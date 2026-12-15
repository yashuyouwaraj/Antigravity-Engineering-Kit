---
name: scroll-experience-engineering
description: >-
  Implement ScrollTrigger timelines, optional Lenis smooth scrolling, eight scroll storytelling
  patterns, single-loop GSAP ticker sync, mobile degradation, and native navigation preservation.
---

# Scroll Experience Engineering

On-demand Phase 9 skill for scroll-driven storytelling and smooth-scroll integration.

## Core Reference
- Full scroll & Lenis standards: [core/motion/scroll-and-lenis.md](../../../core/motion/scroll-and-lenis.md)

## Workflow
1. **Prefer Native First:** Use CSS Scroll-Driven Animations or `position: sticky` before adding JS scroll choreography.
2. **ScrollTrigger Rules:**
   - Drive effects from normalized `0..1` progress; scrub only GPU-composited properties (`transform`, `opacity`, `clip-path`).
   - Create `ScrollTrigger` instances inside `gsap.context()` / `useGSAP()` and call `ScrollTrigger.refresh()` after dynamic layout/font loads.
3. **Optional Lenis Integration:**
   - Flag deprecated `@studio-freight/lenis` and `@studio-freight/react-lenis`; use `lenis`.
   - **Never** combine Lenis with GSAP `ScrollSmoother`.
   - When pairing Lenis with GSAP: set `autoRaf: false`, forward `lenis.on('scroll', ScrollTrigger.update)`, drive `lenis.raf(time * 1000)` via `gsap.ticker.add(...)`, and clean up with `lenis.destroy()`.
4. **Preserve Native Navigation & Degrade Gracefully:**
   - Preserve keyboard scrolling, `#anchor` links, and nested scrollable containers (`data-lenis-prevent`).
   - Disable pinning, parallax, and Lenis inertia under `prefers-reduced-motion: reduce` and degrade horizontal/pinned tracks to vertical stacks on narrow or `(pointer: coarse)` devices.
