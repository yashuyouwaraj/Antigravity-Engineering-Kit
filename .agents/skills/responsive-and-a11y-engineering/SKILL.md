---
name: responsive-and-a11y-engineering
description: >-
  Use when designing, implementing, or auditing responsive layouts across viewports
  and WCAG 2.2 accessibility (keyboard navigation, focus management, forms, contrast,
  and reduced motion).
---

# Responsive & Accessibility Engineering

Build and verify interfaces that reflow cleanly from `320px` to `1440px+` and meet WCAG 2.2 Level A/AA practices.

## Six Representative Viewports

Always check layouts at:
`320px` (Small Mobile) | `414px` (Large Mobile) | `768px` (Tablet Portrait) | `1024px` (Small Laptop) | `1280px` (Desktop) | `1440px+` (Wide Desktop).

Verify: no horizontal overflow, no text clipping, no overlapping elements, usable mobile navigation, responsive images, and comfortable touch targets (`>= 44x44px` target, `>= 24x24px` WCAG 2.2 minimum).

## WCAG 2.2 Workflow

1. **Semantic HTML First:** Use native `<button>`, `<a href>`, `<nav>`, `<main>`, `<dialog>`, and heading hierarchy before `role` attributes.
2. **Keyboard Navigation:** Full `Tab`/`Shift+Tab` reachability, `Enter`/`Space` activation, `Escape` dismissal on dialogs/menus.
3. **Focus Management:** Visible `:focus-visible` outlines; trap and restore focus on modals/drawers.
4. **Accessible Forms:** Explicit `<label for>` (or `aria-label`/`aria-labelledby`), `aria-describedby` for errors/hints, `aria-invalid="true"`.
5. **Contrast:** `>= 4.5:1` normal text; `>= 3:1` large text and UI components.
6. **Reduced Motion:** Honor `@media (prefers-reduced-motion: reduce)`.

## Testing Boundary

Distinguish automated/static checks from manual assistive-technology testing. Never claim full WCAG compliance from automated or static checks alone.

## Progressive Reference

- Full specification: `core/frontend/responsive-and-accessibility.md`
