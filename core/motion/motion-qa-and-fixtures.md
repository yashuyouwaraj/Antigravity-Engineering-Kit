# Motion QA & Fixture Specifications

This document defines the 10-step Motion QA workflow and the 20 isolated fixture tests validated by `scripts/validate-motion.ps1`.

---

## 1. Ten-Step Motion QA Workflow

1. **Profile Dependencies & Conflicts:** Run `scripts/motion/Get-MotionProfile.ps1` to detect declared, imported, and observed motion/3D packages, shader files, and competing engines.
2. **Verify Licensing Compliance:** Confirm GSAP no-compete applicability (flag visual/no-code builders) and `@theatre/studio` (AGPL-3.0) dev-only isolation.
3. **Check Single-Owner Invariant:** Verify no element/property is simultaneously driven by two engines (e.g., GSAP + Motion, or CSS transition + GSAP).
4. **Verify Lifecycle & Cleanup:** Confirm `gsap.context()` / `useGSAP`, Lenis `autoRaf: false` + `destroy()`, and Three.js `.dispose()` + context-loss handlers.
5. **Verify Scroll & Native Navigation:** Confirm keyboard scrolling, anchor links, nested scroll containers, and absence of Lenis + `ScrollSmoother` collision.
6. **Verify Reduced Motion & Static Fallbacks:** Confirm `prefers-reduced-motion`, `<MotionConfig reducedMotion="user">`, and non-WebGL / non-JS content visibility.
7. **Verify Adaptive Quality & WebGPU Fallback:** Confirm WebGL2 baseline, WebGPU feature-detection fallback, DPR clamping, and demand rendering where applicable.
8. **Static vs. Live Separation:** Label all source-code checks as static review; do not report FPS, draw calls, or memory metrics without live runtime telemetry.
9. **Live Browser Verification (When App Exists):** Use Antigravity's `browser` subagent + Chrome DevTools / Lighthouse / `renderer.info` / Spector.js to inspect frame pacing, CLS, and GPU disposal.
10. **Record Evidence:** Document verified vs. unverified/deferred checks with explicit tool boundaries.

---

## 2. Twenty Isolated Fixture Specifications

All 20 fixtures run under an isolated temporary directory in `$env:TEMP` and are cleaned up in `finally` by `scripts/validate-motion.ps1`.

| # | Fixture Name | Input / Scenario | Expected Outcome |
|---|---|---|---|
| 1 | `ExistingGsapDetected` | React fixture with `gsap` in `package.json` and `gsap.to(...)` in `src/` | Scanner reports `gsap` as declared + imported/observed |
| 2 | `ExistingMotionDetected` | React/Next fixture with `motion` and `framer-motion` fixtures | Scanner detects `motion` / `framer-motion` accurately |
| 3 | `LenisAndDeprecatedFlagged` | Fixture with `lenis` and separate fixture with `@studio-freight/lenis` | Scanner detects `lenis` and flags deprecated `@studio-freight/*` |
| 4 | `CompetingEnginesDetected` | Fixture importing both `gsap` and `motion/react` in same component | Scanner reports competing animation engine conflict |
| 5 | `GsapLifecycleChecked` | Fixture with `gsap.to` without `gsap.context`/`useGSAP` vs. proper cleanup | Missing cleanup flagged; proper `gsap.context()` passes |
| 6 | `ReducedMotionDetected` | Fixture with `prefers-reduced-motion` vs. fixture without it | Missing reduced-motion pattern flagged; present pattern recognized |
| 7 | `CriticalContentHiddenFlagged` | Fixture gating hero/content visibility behind `opacity: 0` animation | Flagged as critical-content-hidden risk |
| 8 | `MobileDegradationVerified` | Core docs + fixture check for coarse-pointer / mobile degradation rules | Mobile degradation rules present in `scroll-and-lenis.md` |
| 9 | `ThreeJsDetected` | Fixture with `three` dependency and scene source file | Scanner detects `three` as declared + imported |
| 10 | `R3fAndDreiDetected` | Fixture with `@react-three/fiber` and `@react-three/drei` | Scanner detects both R3F and Drei |
| 11 | `GpuDisposalAndContextLoss` | 3D fixture missing `.dispose()` / `webglcontextlost` vs. complete fixture | Missing disposal/context-loss flagged; complete fixture passes |
| 12 | `ShaderFilesAndBoundaries` | Fixture with `.glsl`, `.vert`, `.frag`, `.wgsl`, `.tsl` files | Scanner lists shader files and flags WebGPU-only `.wgsl` without fallback |
| 13 | `TheatreJsIsolationChecked` | Fixture with `@theatre/core` + `@theatre/studio` in production deps | Scanner flags `@theatre/studio` AGPL-3.0 production exposure |
| 14 | `RiveLottieMappingChecked` | Fixture with `@rive-app/react-canvas` and `lottie-react` | Scanner detects Rive and Lottie packages and maps use cases |
| 15 | `CoreFunctionalityIndependent` | Policy/fixture check confirming navigation/CTAs work without animation | Verified in `performance-a11y-and-adaptation.md` |
| 16 | `Phase8NonDuplication` | Check that Phase 8 skills/docs are preserved and not duplicated in Phase 9 | 4 Phase 8 skills intact; 5 Phase 9 skills distinct |
| 17 | `MotionQaWorkflowDocumented` | Check `core/motion/motion-qa-and-fixtures.md` contains 10-step workflow | 10-step workflow verified |
| 18 | `StaticVsLiveDistinguished` | Check docs & scanner distinguish static review from live runtime metrics | Explicitly distinguished; no fabricated FPS/memory |
| 19 | `GsapTheatreLicensesDocumented` | Check `references/upstream-sources.yaml` & `core/motion/README.md` | GSAP Standard No Charge/no-compete & Theatre.js AGPL-3.0 documented |
| 20 | `IntegratedPhase2To9Validation` | Full repo manifest, version, skill frontmatter, AST, and boundary checks | All Phase 2–9 checks pass with 0 failures |
