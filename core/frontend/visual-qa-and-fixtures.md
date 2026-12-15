# Visual QA Workflow & Fixture Specifications

Phase 8 separates **live browser-based Visual QA** (executed via Antigravity's `browser` subagent) from **static temporary-fixture validation** (executed by `scripts/validate-frontend.ps1`). Never claim live browser behavior from static source-pattern checks alone.

---

## 1. Ten-Step Visual QA Workflow

1. **Confirm Target & Reference:** Identify the URL/route (e.g., `http://localhost:PORT`), target viewports, and any reference screenshot or design spec.
2. **Delegate to Browser Subagent:** Use Antigravity's built-in `browser` subagent to open and inspect the rendered page. Do **not** install Playwright or configure new global MCP servers.
3. **Desktop Baseline Capture (`1280px` / `1440px`):** Capture initial render and verify layout hierarchy, typography, and token fidelity.
4. **Six-Viewport Responsive Sweep:** Inspect `320px`, `414px`, `768px`, `1024px`, `1280px`, and `1440px` for horizontal overflow, clipping, overlapping elements, and nav usability.
5. **Interactive State Verification:** Exercise primary flows (clicks, form submission, dialogs, dropdowns, tabs, loading/error/empty states).
6. **Keyboard & Focus Audit:** Step through interactive elements with `Tab`/`Shift+Tab`, `Enter`/`Space`, and `Escape`; confirm visible focus rings and modal focus trapping/restoration.
7. **Accessibility & Reduced Motion Check:** Verify form labels, semantic headings/landmarks, contrast sanity, and `prefers-reduced-motion` behavior.
8. **Console & Network Check:** Confirm zero uncaught runtime console errors and zero failed critical asset/API requests.
9. **Screenshot Comparison:** Compare rendered screenshots against the reference design or baseline; note any spacing, alignment, color, or typography drift.
10. **Evidence Report:** Record observed pass/fail per step with `VERIFIED` (browser-observed) vs `UNVERIFIED` (e.g., manual screen reader not run) labels.

---

## 2. Fifteen Fixture-Based Test Specifications

`scripts/validate-frontend.ps1` executes 15 isolated temporary-fixture tests under `$env:TEMP` (cleaned up in `finally`):

| # | Test Name | Type | Assertion |
|---|---|---|---|
| 1 | **Detect existing CSS design tokens** | Scanner | `Get-DesignSystemProfile.ps1` detects `:root` CSS custom properties (colors, spacing, radii, typography, z-index, motion). |
| 2 | **Detect existing Tailwind configuration** | Scanner | Scanner detects `tailwind.config.js` / `@theme` and extracts theme/breakpoint signals. |
| 3 | **Discover existing Button component** | Scanner | Scanner discovers `Button` component path in a React/TS repository fixture. |
| 4 | **Identify a reusable component variant** | Scanner | Scanner/fixture identifies existing variant props/patterns (`primary`, `secondary`, `ghost`) for reuse-first inspection. |
| 5 | **Preserve component API compatibility** | Static fixture | Fixture verifies extending a component preserves existing prop names/defaults without breaking callers. |
| 6 | **Verify six responsive viewport definitions** | Doc & fixture | `core/frontend/responsive-and-accessibility.md` and skill define `320px`, `414px`, `768px`, `1024px`, `1280px`, `1440px`. |
| 7 | **Detect horizontal overflow patterns** | Static fixture | Fixture flags fixed-width overflow patterns (e.g., `width: 1200px` without `max-width`) in CSS/HTML fixtures. |
| 8 | **Validate keyboard accessibility signals** | Static fixture | Fixture distinguishes accessible `<button>`/`onKeyDown` from non-keyboard `<div onClick>` anti-patterns. |
| 9 | **Detect missing accessible form labels** | Static fixture | Fixture flags `<input>` elements lacking `<label for>`, wrapping `<label>`, or `aria-label`/`aria-labelledby`. |
| 10 | **Detect reduced-motion support** | Static fixture | Fixture detects `@media (prefers-reduced-motion: reduce)` presence vs missing reduced-motion handling. |
| 11 | **Detect screenshot fixture differences** | Static fixture | Fixture compares two synthetic image/byte fixtures and detects identical vs modified screenshot baselines. |
| 12 | **Detect existing animation-library dependencies** | Scanner | Scanner detects `framer-motion` / `gsap` / `lenis` in `package.json` accurately without false positives. |
| 13 | **Prevent duplication of global UI/UX Pro Max skills** | Kit check | `.agents/skills/` contains no duplicate global skill names (`ui-ux-pro-max`, `ui-styling`, `design-system`, `design`, `banner-design`, `slides`, `brand`). |
| 14 | **Verify supplied design token values remain unchanged** | Read-only check | Running `Get-DesignSystemProfile.ps1` on a token fixture leaves file SHA256 hashes completely unchanged. |
| 15 | **Verify Phase 2–8 integrated validation** | Integration | Scanner handles empty repos, excluded dirs (`node_modules`, `.git`), `-TopK`, secret exclusion (`.env`), and `core/frontend/` docs + skills pass kit checks. |
