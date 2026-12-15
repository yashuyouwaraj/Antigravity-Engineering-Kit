---
name: creative-3d-engineering
description: >-
  Engineer Three.js, React Three Fiber, and Drei scenes with WebGL2 baselines, WebGPU progressive
  fallbacks, lazy loading, demand rendering, GPU disposal, and React StrictMode safety.
---

# Creative 3D Engineering

On-demand Phase 9 skill for interactive 3D scenes on the web.

## Core Reference
- Full 3D & WebGL/WebGPU standards: [core/motion/3d-webgl-and-shaders.md](../../../core/motion/3d-webgl-and-shaders.md)

## Workflow
1. **Baseline & Progressive Fallback:** Target **WebGL2** as the baseline. Treat **WebGPU** strictly as progressive enhancement (`navigator.gpu` + `requestAdapter()`) with automatic fallback to WebGL2 and a static image/SVG + semantic HTML fallback.
2. **Code-Split & Optimize Assets:**
   - Lazy-load 3D routes/canvases via dynamic `import()`.
   - Reuse geometries/materials, use `InstancedMesh` for repeated geometry, and compress meshes (Draco/Meshopt) and textures (KTX2/WebP).
3. **Control Frame Loop & DPR:**
   - Use `frameloop="demand"` (R3F) or conditional RAF for idle/static scenes.
   - Clamp DPR (`[1, 2]` Full, `[1, 1.5]` Balanced, `1` Reduced).
4. **Enforce GPU Disposal & Context-Loss Handling:**
   - Explicitly `.dispose()` application-owned geometries, materials, textures, and render targets.
   - Guard shared/cached assets against React StrictMode double-mount disposal.
   - Handle `webglcontextlost` (`event.preventDefault()`) and `webglcontextrestored`, falling back to static media if unrecoverable.
