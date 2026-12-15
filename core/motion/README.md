# Phase 9 — Motion & Immersive Engineering

Phase 9 extends `Antigravity-Engineering-Kit` with disciplined motion choreography, scroll storytelling, 3D/WebGL/shader engineering, adaptive quality profiles, accessibility safeguards, and Motion QA for Windows 11 and Google Antigravity Desktop (Gemini models only).

---

## 1. Layered Motion Architecture & Engine Selection Matrix

Use the lightest tier that satisfies the requirement. Never introduce a heavier runtime when a lower tier suffices.

| Tier | Engine / Standard | Best-Fit Use Cases | Key Ownership & Guardrails |
|---|---|---|---|
| **Tier 1** | **Phase 8 Foundations** (`core/frontend/motion-performance-and-design-to-code.md`) | Hover/focus transitions, simple keyframes, WAAPI micro-interactions, basic `--duration-*` / `--ease-*` tokens | Reused from Phase 8; never duplicated in Phase 9 |
| **Tier 2** | **Native Browser Motion** (CSS Scroll-Driven Animations, View Transitions API, CSS Motion Path, WAAPI) | Progressive scroll reveals, route/view transitions, path-following without JS runtime cost | Feature-detect (`CSS.supports`, `document.startViewTransition`); provide static fallback |
| **Tier 3** | **Declarative React Motion** (`motion/react`; legacy `framer-motion` if already installed) | Layout transitions, `AnimatePresence`, shared `layoutId`, gestures, spring physics | Prefer `motion` for new React apps; reuse `framer-motion` when already present |
| **Tier 4** | **Timeline Choreography** (`gsap`, ScrollTrigger, Flip, SplitText, Observer) | Multi-step timelines, staggers, pinned/scrubbed scroll narratives, complex sequencing | Single-owner rule; React cleanup via `gsap.context()` or `@gsap/react` (`useGSAP`) |
| **Tier 5** | **3D & Shaders** (`three`, `@react-three/fiber`, `@react-three/drei`, `postprocessing`, GLSL/TSL) | Interactive 3D scenes, procedural shaders, particle/surface effects | WebGL2 baseline; WebGPU is progressive enhancement only; explicit GPU disposal |
| **Tier 6** | **Specialized Assets** (`@theatre/core`, Rive, Lottie / dotLottie) | Keyframed cinematics (Theatre.js), interactive state-machine vectors (Rive), linear vector animations (Lottie) | Never use when CSS/SVG suffices; isolate `@theatre/studio` (AGPL-3.0) to dev-only |

### Single-Owner Rule
Never let two animation engines control the same animated property on the same DOM element or 3D object simultaneously (e.g., Motion `animate={{ x }}` and GSAP `gsap.to(el, { x })` on the same node). Every animated element/property must have exactly one owner.

---

## 2. Motion Engineering Lifecycle

1. **Profile First:** Run `scripts/motion/Get-MotionProfile.ps1` (and Phase 8 `Get-DesignSystemProfile.ps1`) to inventory existing motion/3D packages, shader files, conflicts, and licensing flags.
2. **Reuse & Evaluate (Phase 7):** Apply `REUSE` / `EXTEND` / `ADAPT` / `BUILD` / `REJECT` before adding any new animation or 3D dependency.
3. **Select Tier & Owner:** Pick the lowest-cost tier from the Engine Selection Matrix and assign a single owner per animated target.
4. **Design Degradation & A11y First:** Define `prefers-reduced-motion`, coarse-pointer/mobile degradation, and static HTML/image fallbacks before writing timeline or shader code.
5. **Implement with Lifecycle Cleanup:** Enforce `gsap.context()` / `useGSAP`, `AbortController`, Lenis `destroy()`, and Three.js `.dispose()`.
6. **Verify via Motion QA:** Execute static checks and, when a live app exists, runtime browser profiling (separating static review from live telemetry).

---

## 3. Phase Boundaries

### Phase 8 Boundary (Preserved, Not Duplicated)
- CSS transitions, CSS keyframes, basic WAAPI, basic motion tokens, Core Web Vitals (`LCP`, `INP`, `CLS`), and WCAG 2.2 baseline live in `core/frontend/`.
- Phase 9 builds on top of Phase 8 without duplicating its rules or skills.

### Phase 10–12 Boundaries (Out of Scope)
- **Phase 10:** Backend, API, database, and data-layer engineering.
- **Phase 11:** Testing strategy, security hardening, and CI/CD pipelines.
- **Phase 12:** Portable PowerShell installer, updater, and release packaging.

---

## 4. Licensing & Reuse-First Principles

- **GSAP:** Governed by the **Standard "No Charge" License** (not MIT/unrestricted open source). Includes a **no-compete restriction** prohibiting use in visual/no-code animation builders or competing web design tools. Never bundle GSAP source into this kit; flag visual-builder target projects for human legal review.
- **Theatre.js:** `@theatre/core` is **Apache-2.0**; `@theatre/studio` is **AGPL-3.0**. Never bundle `@theatre/studio` into the kit or production builds. Keep Studio strictly isolated to explicitly approved development-only workflows, and never claim dev-only usage automatically eliminates all legal obligations.
- **Other Packages:** Record exact licenses (`MIT`, `Apache-2.0`, etc.) in `references/upstream-sources.yaml`. Do not infer that hosted editors, fonts, 3D models, or plugins share the runtime package license.
- **Reuse-First Policy:** Reuse already-installed libraries (e.g., existing `framer-motion` or `three`) rather than installing competing equivalents.
