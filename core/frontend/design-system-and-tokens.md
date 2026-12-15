# Design System & Token Discovery

Phase 8 discovers and preserves existing design systems before any UI code is written. When a repository already defines tokens, themes, or component libraries, those conventions take precedence over generic styling.

---

## 1. Design-System Profile Specification

`scripts/frontend/Get-DesignSystemProfile.ps1` outputs a compact profile (human-readable or JSON via `-AsJson`) with:

- `repository_root`: Resolved root path of the scanned repository.
- `discovery_source`: `memory-index` (reusing `.engineering/memory-index.json`) or `bounded-filesystem`.
- `frameworks`: Detected frontend frameworks/languages (`React`, `Next.js`, `Vue`, `Angular`, `Vite`, `TypeScript`, `JavaScript`).
- `styling_systems`: Detected styling approaches (`css-custom-properties`, `tailwind-config`, `tailwind-at-theme`, `css-modules`, `sass-variables`, `theme-provider`).
- `design_tokens`: Categorized token evidence (`colors`, `typography`, `font_weights`, `spacing`, `border_radii`, `shadows`, `breakpoints`, `z_index`, `motion`).
- `ui_libraries`: Detected component libraries (`shadcn/ui`, `Radix UI`, `Material UI`, `Chakra UI`, `Ant Design`, `Mantine`, `Headless UI`, `custom-component-library`).
- `animation_libraries`: Detected animation dependencies (`Framer Motion / Motion`, `GSAP`, `React Spring`, `Lenis`, `Three.js / React Three Fiber`).
- `relevant_component_paths`: Top-K bounded list of discovered component files.
- `relevant_config_paths`: Top-K bounded list of discovered styling/theme/package config files.
- `scan_stats`: `files_inspected`, `bytes_inspected`, `duration_ms`, `estimated_tokens` (`ceiling(bytes_inspected / 4)` — explicitly marked as an estimate, not provider-reported usage).
- `confidence` and `limitations`: Explicit evidence boundaries and any truncation/access limitations.

---

## 2. Three-Layer Token Architecture

When organizing or mapping tokens, distinguish three layers:

1. **Primitive Tokens:** Raw palette, scale, and font values (e.g., `--blue-600: #2563eb`, `--space-4: 1rem`).
2. **Semantic Tokens:** Purpose-bound aliases referencing primitives (e.g., `--color-bg-surface`, `--color-text-primary`, `--color-border-focus`).
3. **Component Tokens:** Scoped overrides for specific components (e.g., `--button-bg-primary`, `--dialog-z-index`).

Prefer consuming **semantic tokens** in components so themes (light/dark/brand) adapt without rewriting component CSS.

---

## 3. Discovery Sources

### CSS Custom Properties
- Inspect `.css`, `.scss`, `.sass` files for `:root`, `[data-theme]`, `.dark`, and `--<token-name>` declarations.
- Map tokens to categories by naming and value patterns:
  - **Colors:** `--color-*`, `--bg-*`, `--text-*`, `--border-*`, `--surface-*`, hex/rgb/hsl/oklch values.
  - **Typography & Weights:** `--font-*`, `--text-*size*`, `--leading-*`, `--font-weight-*`.
  - **Spacing:** `--space-*`, `--spacing-*`, `--gap-*`.
  - **Border Radii:** `--radius-*`, `--rounded-*`.
  - **Shadows:** `--shadow-*`, `--elevation-*`.
  - **Breakpoints:** `--breakpoint-*`, `--screen-*`, `@media (min-width: ...)`.
  - **Z-index:** `--z-*`, `--z-index-*`.
  - **Motion:** `--duration-*`, `--ease-*`, `--transition-*`, `--motion-*`.

### Tailwind Theme Discovery
- **Tailwind v3 / JS-TS Config:** `tailwind.config.js`, `tailwind.config.ts`, `tailwind.config.mjs`, `tailwind.config.cjs` (`theme.extend`, `colors`, `fontFamily`, `spacing`, `borderRadius`, `boxShadow`, `screens`, `zIndex`).
- **Tailwind v4 CSS-First Theme:** `@theme` blocks inside CSS files (e.g., `@theme { --color-brand: ...; --font-sans: ...; }`).

### Sass & CSS Modules
- **CSS Modules:** `*.module.css`, `*.module.scss` indicating scoped component styling.
- **Sass Variables:** `$color-*`, `$font-*`, `$spacing-*`, `$radius-*`, `$z-*` in `.scss`/`.sass` files.

### Theme Providers & UI Libraries
- **Theme Providers:** `ThemeProvider`, `NextThemesProvider`, `MuiThemeProvider`, `ChakraProvider`, `MantineProvider`, `ConfigProvider`.
- **UI Libraries:** Detected from `package.json` dependencies, `components.json` (shadcn/ui), and import/component patterns:
  - `shadcn/ui` (`components.json` or `@/components/ui/*` + `class-variance-authority` / `@radix-ui/*`)
  - `Radix UI` (`@radix-ui/react-*`)
  - `Material UI` (`@mui/material`)
  - `Chakra UI` (`@chakra-ui/react`)
  - `Ant Design` (`antd`)
  - `Mantine` (`@mantine/core`)
  - `Headless UI` (`@headlessui/react`)
  - `Custom Component Library` (local `components/ui/` or `src/components/` barrel exports)

---

## 4. Existing Design-System Preservation

- **Never** claim a token or library exists without file-backed evidence from the scan.
- **Never** overwrite or mutate existing token values (colors, radii, spacing, typography) unless explicitly requested and approved.
- **Extend, don't replace:** When a new UI element needs a variant, compose existing semantic tokens first before proposing a new token.
- **Greenfield fallback:** Only when no design system exists in the repository should you delegate palette, typography, and token generation to the global `ui-ux-pro-max` / `design-system` / `ui-styling` skills.
