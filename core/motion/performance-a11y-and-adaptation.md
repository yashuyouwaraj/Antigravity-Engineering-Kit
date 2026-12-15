# Performance, Accessibility & Adaptive Quality

This document defines configurable performance budgets, the four adaptive quality profiles, privacy-conscious capability detection, and motion-specific accessibility requirements.

---

## 1. Configurable Performance Budgets

Projects should configure explicit budgets appropriate to their target audience. Baseline guidelines:

| Dimension | Recommended Target / Constraint | Enforcement Mechanism |
|---|---|---|
| **Frame Pacing** | Target `60fps` (`<= 16.6ms` frame budget; `<= 8ms` JS main-thread work per frame) | Avoid layout thrashing; keep `ScrollTrigger`/RAF callbacks lean |
| **Draw Calls** | `<= 100` (Balanced) / `<= 50` (Mobile/Reduced) per frame | Geometry merging, `InstancedMesh`, texture atlases |
| **Texture Memory** | `<= 64–128 MB` GPU texture budget | KTX2 compression, max `1024px–2048px` textures, dispose unused maps |
| **3D Model Payload** | `<= 1–3 MB` initial compressed GLB; lazy-load secondary assets | Draco/Meshopt compression, dynamic `import()` |
| **DPR Clamping** | Max `2` (Full), `1.5` (Balanced), `1` (Reduced) | `dpr={[1, 1.5]}` / `renderer.setPixelRatio(Math.min(dpr, cap))` |
| **Render Loop** | Demand rendering (`frameloop="demand"`) when scene is idle | Pause RAF when tab hidden (`visibilitychange`) or canvas offscreen (`IntersectionObserver`) |

### Measurement Tools (Static vs. Live)
- **Static Review:** Inspects code for disposal, DPR clamping, lazy loading, and reduced-motion hooks. **Never claims live FPS or memory telemetry.**
- **Live Runtime Measurement:** Use Chrome DevTools Performance/Memory panels, Lighthouse, Three.js `renderer.info` (`calls`, `triangles`, `textures`, `geometries`), **Spector.js** (Apache-2.0) for WebGL draw-call inspection, and Antigravity's `browser` subagent. Do not install external tools into the kit.

---

## 2. Four Adaptive Quality Profiles

| Profile | Target Environment | Rendering & Motion Behavior |
|---|---|---|
| **Full** | Capable desktop, fine pointer (`(pointer: fine)`), adequate GPU, no reduced motion | Full 60fps timelines, WebGL2/WebGPU progressive effects, full postprocessing, DPR up to `2` |
| **Balanced** | Mid-tier laptop/tablet | Reduced postprocessing (e.g., no heavy DOF/SSAO), DPR clamped to `1.5`, moderate particle/instance counts |
| **Reduced** | Mobile, coarse pointer (`(pointer: coarse)`), low memory, or `prefers-reduced-motion: reduce` | Disable pinning/parallax/heavy shaders; 2D/CSS transitions or simplified static-camera 3D; DPR `1` |
| **Static Fallback** | No WebGL/WebGL2, strict reduced motion, constrained hardware, or context loss | Render static high-res image/SVG + semantic HTML; zero WebGL context allocated |

### Privacy-Conscious Capability Detection
- Use standard CSS media queries and non-invasive APIs: `prefers-reduced-motion`, `pointer: coarse | fine`, `navigator.hardwareConcurrency` (advisory), `navigator.deviceMemory` (advisory, Chromium-only), and WebGL2/WebGPU feature detection.
- **Never fingerprint users** (do not hash WebGL renderer strings, canvas pixels, or GPU vendor IDs for tracking) and never assume `deviceMemory` or `navigator.gpu` exists in all browsers.

---

## 3. Motion Accessibility (WCAG 2.2 Extension)

Preserves all Phase 8 WCAG 2.2 requirements (`core/frontend/responsive-and-accessibility.md`) and adds motion-specific safeguards:

### WCAG Requirements vs. UX Recommendations
- **WCAG 2.3.3 (Animation from Interactions — AAA, strongly recommended baseline):** Respect `prefers-reduced-motion: reduce` across CSS, WAAPI, Motion (`<MotionConfig reducedMotion="user">`), GSAP (`gsap.matchMedia()`), Lenis, and 3D render loops.
- **WCAG 2.2.2 (Pause, Stop, Hide — A):** Provide visible pause/stop controls for continuous auto-playing animations, carousels, or looping 3D/Lottie backgrounds lasting > 5 seconds.
- **WCAG 2.3.1 (Three Flashes or Below Threshold — A):** Never flash content more than **3 times per second**.
- **Core Content Independence:** Never gate navigation, primary text, CTAs, or form controls behind scroll-reveal `opacity: 0` or WebGL canvas readiness. Content must remain readable and interactive if animation or WebGL fails.
- **Canvas & Keyboard Semantics:** Provide `aria-label` or `role="img"` + accessible fallback text/DOM summary for decorative or informational `<canvas>` elements; keep keyboard focus visible and stable (never hijack `Tab` or scroll focus).

### Verification Boundary
- **Automated / Static Checks:** Can detect `prefers-reduced-motion` queries, `<MotionConfig>`, `aria-label`, and static fallbacks.
- **Manual Assistive-Technology Checks:** Screen-reader announcements (NVDA/JAWS/VoiceOver), cognitive motion comfort, and live keyboard traversal require manual/live testing. Never claim full WCAG compliance from static source checks alone.
