# 3D, WebGL & Shaders

This document defines standards for Three.js, React Three Fiber (R3F), Drei, WebGL2 baselines, WebGPU progressive enhancement, postprocessing, GPU lifecycle management, and GLSL/TSL shaders.

---

## 1. Three.js, React Three Fiber & Drei

- **Three.js (`three`, MIT):** Use for imperative WebGL/WebGPU scenes or framework-agnostic 3D canvases.
- **React Three Fiber (`@react-three/fiber`, MIT):** Declarative React reconciler for Three.js; use for React applications to align 3D state with component lifecycles.
- **Drei (`@react-three/drei`, MIT):** Reuse proven helpers (`Environment`, `OrbitControls`, `useGLTF`, `Html`, `Instances`) instead of reimplementing loaders or controls.
- **Postprocessing (`postprocessing`, `@react-three/postprocessing`):** Keep passes minimal (bloom, vignette, tone mapping). Disable or reduce passes under `Balanced` and `Reduced` quality profiles.

---

## 2. WebGL2 Baseline & WebGPU Progressive Enhancement

- **WebGL2 Baseline:** WebGL2 must remain a supported baseline across desktop and mobile browsers.
- **WebGPU Progressive Enhancement:** Never assume `navigator.gpu` is available or that WebGPU adapter creation succeeds. Feature-detect WebGPU (`navigator.gpu` + `requestAdapter()`) and fall back cleanly to WebGL2, and from WebGL2 to a static image/SVG + semantic HTML fallback.

---

## 3. Asset Loading & Scene Lifecycle

- **Lazy Loading:** Code-split 3D canvas bundles (`React.lazy` / dynamic `import()`) so non-3D routes and initial page load are not blocked by Three.js/R3F bundles.
- **Asset Optimization:**
  - Compress meshes with Draco or Meshopt where appropriate.
  - Use compressed textures (KTX2 / Basis) or power-of-two WebP/AVIF textures sized to display resolution.
  - Reuse geometries and materials across meshes; use `InstancedMesh` for repeated objects.
- **Frame-Loop Control:** Use `frameloop="demand"` in R3F (or conditional `requestAnimationFrame` in vanilla Three.js) for static, configurator, or idle scenes; invalidate only on camera/state change.
- **DPR Clamping:** Clamp `devicePixelRatio` (e.g., `[1, 2]` on Full, `[1, 1.5]` on Balanced, `1` on Reduced) to avoid excessive fill-rate cost on 3x/4x displays.

---

## 4. GPU Resource Disposal & Context Loss

### Explicit Disposal
Dispose every GPU resource owned by the application when unmounting or replacing assets:
- `geometry.dispose()`
- `material.dispose()` (and any bound `texture.dispose()` maps: `map`, `normalMap`, `roughnessMap`, `envMap`, etc.)
- `renderTarget.dispose()`
- `renderer.dispose()` (only when tearing down the entire canvas)

### React StrictMode Double-Mount Guard
In React 18/19 StrictMode, effects mount, unmount, and remount immediately in development. Do **not** dispose shared/cached module-level assets (like `useGLTF` cached geometries) during a component unmount if other mounts or the StrictMode remount still reference them; dispose only component-owned instances or clear caches intentionally on route/app teardown.

### Context Loss & Restoration
Listen for `webglcontextlost` (call `event.preventDefault()` to allow recovery) and `webglcontextrestored` on the `<canvas>` element. Display the static fallback if context cannot be restored.

---

## 5. Shaders: GLSL & TSL

- **GLSL (`.glsl`, `.vert`, `.frag`):**
  - Specify explicit float precision (`precision mediump float;` or `highp` only where required, e.g., world-space coordinates/noise).
  - Pass time, resolution, pointer, and theme colors via `uniforms`; pass interpolated vertex attributes via `varying` (or `in`/`out` in GLSL ES 3.00).
  - Keep fragment shaders branch-light; avoid expensive loops or multi-octave 3D noise per pixel on mobile.
- **TSL (Three.js Shading Language, `.tsl`) & WGSL (`.wgsl`):**
  - Use TSL node-based shaders when targeting cross-backend compatibility (WebGL2 + WebGPU) in modern Three.js.
  - Treat raw `.wgsl` as WebGPU-only and always pair it with a GLSL/WebGL2 or static fallback.
- **Static Fallback:** Every shader-driven hero or background must remain readable and visually coherent when WebGL is disabled or reduced motion is active (e.g., CSS gradient + static poster).
