---
name: frontend-engineering
description: >-
  Use when planning or implementing frontend features, UI architecture, component reuse,
  performance optimization, Phase 8 motion fundamentals, or design-to-code workflows.
---

# Frontend Engineering

End-to-end frontend engineering lifecycle grounded in repository discovery, component reuse, and performance-safe implementation.

## Lifecycle

1. **Profile First:** Run `scripts/frontend/Get-DesignSystemProfile.ps1` (read-only) to identify frameworks, styling systems, tokens, UI libraries, and existing components.
2. **Reason in Product Context:** Define information hierarchy, navigation, layout density, and all four async states (`loading`, `error`, `empty`, `success`). Evaluate across the 8 dimensions in `core/frontend/ui-ux-and-architecture.md`. Avoid generic "AI slop" layouts, ungrounded color palettes, and gratuitous decorative chrome—anchor visual choices in intentional typography, spacing rhythm, and contrast.
3. **Reuse Before Building:** Before creating a component:
   - Discover existing implementations, public APIs, consumers, paired tests, and variants.
   - Apply the Phase 7 decision (`REUSE`, `EXTEND`, `ADAPT`, `BUILD`, `REJECT`) and preserve backward-compatible prop APIs.
4. **Implement Cleanly:**
   - Keep state ownership minimal (local UI -> URL params -> server cache -> shared client state) and avoid unnecessary client-side state or effects for derived data.
   - Prefer semantic HTML, keyboard-accessible interactive controls, and explicit `type` / `aria-*` attributes before adding custom ARIA wrappers.
   - Use Phase 8 motion only: CSS transitions, CSS keyframes, Web Animations API, basic motion tokens, `transform`/`opacity` compositing, and `prefers-reduced-motion`.
   - Defer advanced GSAP choreography, Lenis, WebGL, Three.js, React Three Fiber, and Theatre.js to Phase 9.
5. **Design-to-Code:** Map Figma/screenshot specs to existing semantic tokens and reused components rather than hardcoding raw values.
6. **Optimize Core Web Vitals:** Protect LCP (`<= 2.5s`), INP (`<= 200ms`), and CLS (`<= 0.1`).

## Progressive References

- Architecture & 8-dimension UI/UX: `core/frontend/ui-ux-and-architecture.md`
- Motion, CWV & design-to-code: `core/frontend/motion-performance-and-design-to-code.md`
- Phase 8 boundaries & global delegation: `core/frontend/README.md`
