---
name: design-system-intelligence
description: >-
  Use when discovering, mapping, or preserving an existing repository design system,
  tokens, Tailwind theme, CSS variables, or UI library, or when delegating greenfield
  visual direction to global UI/UX skills.
---

# Design System Intelligence

Discover and preserve repository design systems before introducing new tokens, styles, or component libraries.

## Workflow

1. **Run the Read-Only Scanner:**
   ```powershell
   powershell -NoProfile -ExecutionPolicy Bypass -File .\scripts\frontend\Get-DesignSystemProfile.ps1 -TargetPath "." -TopK 10 -AsJson
   ```
   The scanner reuses `.engineering/memory-index.json` when available, excludes `.git`/`node_modules`/secrets, and never modifies target files.
2. **Map Three Token Layers:**
   - **Primitive:** Raw palette/scale values.
   - **Semantic:** Purpose-bound aliases (`--color-bg-surface`, `--color-text-primary`).
   - **Component:** Scoped component overrides.
   Prefer semantic tokens in new UI code.
3. **Preserve Existing Systems:**
   - Never claim a token or UI library exists without scan evidence.
   - Never overwrite existing token values or restyle an established design system without explicit user approval.
4. **Delegate Greenfield Direction:**
   - If the repository has no established design system and needs palette, typography, or brand direction, delegate to the globally installed skills (`ui-ux-pro-max`, `design-system`, `ui-styling`, `design`, `brand`) rather than duplicating their guidance.

## Progressive References

- Token & library specification: `core/frontend/design-system-and-tokens.md`
- Scanner implementation: `scripts/frontend/Get-DesignSystemProfile.ps1`
