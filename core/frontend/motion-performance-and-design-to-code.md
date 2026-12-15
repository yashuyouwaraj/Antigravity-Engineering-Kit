# Motion, Performance & Design-to-Code

Phase 8 covers essential, performance-safe motion, Core Web Vitals optimization, and structured design-to-code translation.

---

## 1. Phase 8 Motion Fundamentals

### Included in Phase 8
- **CSS Transitions:** Hover, focus, active, and state-change micro-interactions (`150ms`–`300ms` with standard easing).
- **CSS Keyframes:** Subtle entrance/skeleton/pulse animations using GPU-composited properties.
- **Web Animations API (`element.animate()`):** Lightweight imperative micro-interactions when CSS classes alone are insufficient.
- **Motion Tokens:** Consuming or defining basic duration (`--duration-fast`, `--duration-normal`) and easing (`--ease-standard`) tokens.
- **Performance-Safe Properties:** Animate `transform` and `opacity` wherever possible; avoid animating layout-triggering properties (`width`, `height`, `top`, `left`, `margin`, `padding`).
- **Mandatory Reduced-Motion Support:** Wrap or override motion with `@media (prefers-reduced-motion: reduce)` (and `window.matchMedia('(prefers-reduced-motion: reduce)')` for Web Animations API).

### Deferred to Phase 9 (Out of Scope for Phase 8)
- Advanced GSAP choreography and ScrollTrigger timelines
- Lenis smooth-scroll orchestration
- WebGL shaders, Three.js, React Three Fiber (R3F), Theatre.js
- Immersive 3D scenes and scroll-driven storytelling

---

## 2. Frontend Performance & Core Web Vitals

| Metric | Target | Engineering Practices |
|---|---|---|
| **LCP** (Largest Contentful Paint) | `<= 2.5s` | Preload hero images/fonts, avoid render-blocking scripts, serve appropriately sized responsive images |
| **INP** (Interaction to Next Paint) | `<= 200ms` | Keep event handlers lean, avoid long main-thread tasks, virtualize large lists, debounce expensive filtering |
| **CLS** (Cumulative Layout Shift) | `<= 0.1` | Set explicit `width`/`height` or `aspect-ratio` on media, reserve space for async banners/skeletons, use `font-display: swap` |

Additional practices:
- Code-split heavy routes and below-the-fold widgets when supported by the framework.
- Avoid unnecessary re-renders and duplicate network requests.
- Do not install heavy external animation or runtime dependencies without an approved Phase 7 reuse evaluation.

---

## 3. Design-to-Code Workflow (Figma & Screenshots)

When translating a Figma design or reference screenshot into code:

1. **Profile First:** Run `Get-DesignSystemProfile.ps1` to map the repository's existing tokens, theme provider, and UI library.
2. **Extract Structure & Tokens:** Identify layout grid, spacing rhythm, typography scale, color roles, radii, and states (hover/focus/empty/error).
3. **Map to Existing Tokens:** Match visual values to existing semantic tokens (never hardcode raw hex/px values when a semantic token exists).
4. **Reuse Components:** Apply the 6-step component reuse check (`REUSE` / `EXTEND` / `ADAPT` / `BUILD`).
5. **Implement Responsive & Accessible:** Build for all 6 viewports (`320px`–`1440px+`), keyboard navigation, contrast, and reduced motion.
6. **Verify Visually:** Run the 10-step Visual QA workflow comparing the rendered result against the reference screenshot/design.
