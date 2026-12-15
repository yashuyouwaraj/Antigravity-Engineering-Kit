# Choreography & Timelines

This document defines engineering standards for timeline orchestration, declarative UI motion, native browser animation, specialized vector/cinematic runtimes, and strict animation ownership.

---

## 1. Animation Ownership & Lifecycle Cleanup

- **Single-Owner Invariant:** Only one engine may mutate a given CSS property (`transform`, `opacity`, `clip-path`, etc.) on an element at any time. Mixing CSS transitions with GSAP/WAAPI on the same property causes fighting and jank.
- **Deterministic Cleanup:** Every imperative animation, event listener, `requestAnimationFrame` callback, and `IntersectionObserver` must be torn down on component unmount or route change.
- **React StrictMode Safety:** React 18/19 StrictMode double-invokes effects in development. Setup and cleanup must be idempotent.

---

## 2. Native Browser Animation (Tier 2)

Prefer native APIs before adding JS animation runtimes:
- **WAAPI (`element.animate()`):** Use for imperative one-shot or state-driven animations; cancel via `Animation.cancel()` on unmount and check `prefers-reduced-motion` first.
- **CSS Scroll-Driven Animations (`animation-timeline: scroll()` / `view()`):** Zero-main-thread scroll effects where supported; guard with `@supports (animation-timeline: view())` and ensure content remains visible without it.
- **View Transitions API (`document.startViewTransition`):** Progressive enhancement for route/DOM state transitions; always provide a synchronous fallback when unsupported or when reduced motion is active.

---

## 3. Declarative React Motion (Tier 3)

### Motion (`motion/react`) & Legacy `framer-motion`
- **Best For:** Component mount/unmount (`AnimatePresence`), layout animations (`layout`, `layoutId`), gesture-driven interactions (`whileHover`, `whileTap`, `drag`), and spring physics.
- **Reuse Rule:** If `framer-motion` is already installed, reuse it instead of adding `motion` alongside it. For greenfield React projects, prefer `motion` (`motion/react`).
- **Reduced Motion:** Wrap the application root in `<MotionConfig reducedMotion="user">` so declarative springs/transforms automatically respect OS reduced-motion settings.

### React Spring & AutoAnimate
- **React Spring (`react-spring` / `@react-spring/*`):** Physics-based interpolation for continuous gesture/data-driven UI; avoid combining with GSAP on the same DOM nodes.
- **AutoAnimate (`@formkit/auto-animate`):** Zero-config list/accordion DOM reflow animations; do not attach to containers already managed by Motion `layout` or GSAP `Flip`.

---

## 4. GSAP Timeline Choreography (Tier 4)

### Best-Fit Use Cases
- Multi-step sequenced timelines (`gsap.timeline()`), staggered reveals, `ScrollTrigger`, `Flip` layout transitions, `SplitText`, and `Observer`.

### React Integration & Cleanup
- Always scope GSAP selectors and animations inside `gsap.context(() => { ... }, containerRef)` and call `ctx.revert()` in the `useEffect` cleanup, **or** use `useGSAP()` from `@gsap/react` with `{ scope: containerRef }`.
- Never use global `document.querySelectorAll` inside React components without a scoped ref; this leaks animations across unmounted routes.
- Kill orphaned `ScrollTrigger` instances and timelines on unmount; `ctx.revert()` handles both automatically when created inside the context.

### Licensing Safeguard
- GSAP uses the **Standard "No Charge" License** with a **no-compete restriction** (prohibiting use in visual/no-code animation builders). Always check target project type before recommending GSAP.

---

## 5. Anime.js

- **Best For:** Lightweight framework-agnostic SVG morphing, path drawing, and staggered DOM timelines when GSAP is not already present and its license is preferred (`MIT`).
- **Cleanup:** Store timeline/animation references and call `.pause()` / remove targets on teardown.

---

## 6. Specialized Runtimes (Tier 6)

### Theatre.js (`@theatre/core` & `@theatre/studio`)
- **Use Case:** Frame-accurate keyframed cinematics, camera paths, and multi-track timeline choreography (often paired with Three.js / R3F).
- **Licensing Isolation:** `@theatre/core` is **Apache-2.0**; `@theatre/studio` is **AGPL-3.0**.
  - Never include `@theatre/studio` in production bundles (`import.meta.env.DEV` / dynamic dev-only import, and exclude from production dependencies).
  - Never bundle Theatre.js Studio into this kit.
  - Note: Dev-only usage does not automatically eliminate all legal obligations; flag AGPL-3.0 for human review when applicable.

### Rive & Lottie (`lottie-web`, `lottie-react`, dotLottie)
- **Rive:** Use for interactive, state-machine-driven vector animations (e.g., reactive mascots, complex stateful icons). Dispose Rive instances on unmount.
- **Lottie / dotLottie:** Use for linear, designer-exported After Effects vector animations. Prefer `dotLottie` or lazy-loaded `lottie-web` light builds to avoid bundle bloat; respect reduced motion by pausing or showing the static poster frame.
- **Boundary:** Never introduce Rive or Lottie for simple spinners, hover states, or icon transitions that CSS/SVG can handle natively.
