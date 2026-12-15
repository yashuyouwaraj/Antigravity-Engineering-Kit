---
name: shader-engineering
description: >-
  Author and review GLSL and TSL shaders, vertex/fragment pipelines, uniforms, varyings, procedural
  noise, precision qualifiers, GPU performance budgets, and static fallbacks.
---

# Shader Engineering

On-demand Phase 9 skill for GLSL, TSL, and WGSL shader development.

## Core Reference
- Shader & 3D standards: [core/motion/3d-webgl-and-shaders.md](../../../core/motion/3d-webgl-and-shaders.md)

## Workflow
1. **Choose Shader Representation:**
   - Use **GLSL** (`.glsl`, `.vert`, `.frag`) for WebGL2 custom `ShaderMaterial` / `RawShaderMaterial`.
   - Use **TSL** (`.tsl`, Three.js Shading Language) for cross-backend WebGL2 + WebGPU node graphs.
   - Treat **WGSL** (`.wgsl`) as WebGPU-only and always pair with a WebGL2/GLSL or static fallback.
2. **Precision & Pipeline Discipline:**
   - Declare explicit float precision (`precision mediump float;`, reserving `highp` for world-space/time/noise precision needs).
   - Keep `uniforms` minimal and typed; pass interpolated data via `varying` (`in`/`out` in GLSL ES 3.00).
3. **Optimize Fragment Cost:** Avoid dynamic branching and multi-octave 3D/4D noise loops per fragment on mobile/Reduced profiles; bake static textures or use simpler 2D gradients where possible.
4. **Require Static Fallback:** Ensure foreground typography, contrast, and layout remain legible and accessible via CSS/static poster when WebGL/shaders or motion are disabled.
