# Responsive Design & Accessibility (WCAG 2.2)

Phase 8 treats responsiveness and accessibility as core engineering requirements, not post-hoc polish.

---

## 1. Six Representative Viewports

Verify layouts and interactive flows across six standard viewport widths:

| Viewport | Class | Typical Target |
|---|---|---|
| `320px` | Small Mobile | Compact smartphones, minimum reflow width (WCAG 1.4.10 Reflow) |
| `414px` | Large Mobile | Modern smartphones in portrait |
| `768px` | Tablet Portrait | Tablets, split-screen windows |
| `1024px` | Tablet Landscape / Small Laptop | Compact laptops, collapsed/compact nav transition |
| `1280px` | Standard Desktop | Typical laptop/desktop viewport |
| `1440px` (or wider) | Wide Desktop | Large monitors; verify max-width containers and line lengths |

---

## 2. Responsive Engineering Checks

At each of the six viewports, check:
1. **Horizontal Overflow:** `scrollWidth <= clientWidth` on `document.documentElement`; avoid fixed pixel widths (`width: 800px`) on layout containers without `max-width: 100%` or responsive breakpoints.
2. **Text Clipping & Truncation:** Ensure headings, buttons, and table cells wrap or truncate cleanly without hiding critical labels or overlapping neighbors.
3. **Overlapping Elements:** Check sticky headers, floating action buttons, badges, and modals for z-index or positioning collisions.
4. **Navigation Usability:** Verify mobile menus/drawers open, close, trap/restore focus, and remain reachable.
5. **Responsive Images & Media:** Use `max-width: 100%`, explicit aspect ratios/dimensions to prevent CLS, and `srcset`/`sizes` where appropriate.
6. **Touch Targets:** Interactive controls on touch/mobile viewports should meet at least `44x44px` comfortable hit area (and WCAG 2.2 `2.5.8` Target Size Minimum `24x24px` CSS pixels).

---

## 3. WCAG 2.2 Workflow (Level A & AA)

### Semantic HTML First
- Use native elements (`<button>`, `<a href>`, `<nav>`, `<main>`, `<header>`, `<footer>`, `<h1>`–`<h6>`, `<table>`, `<dialog>`) before reaching for `role` attributes.
- Never use clickable `<div>` or `<span>` elements as substitutes for `<button>` or `<a>`.

### Keyboard Navigation
- Every interactive control must be reachable via `Tab` / `Shift+Tab` in logical DOM order.
- Buttons activate on `Enter` and `Space`; links activate on `Enter`.
- Modals, popovers, and menus dismiss on `Escape`.
- Composite widgets (tabs, menus, listboxes) support arrow-key navigation where appropriate.

### Focus Management & Visibility
- Never remove focus outlines (`outline: none`) without providing a clear, high-contrast `:focus-visible` indicator.
- When opening a modal/dialog, move focus inside it; while open, contain `Tab` navigation; when closed, restore focus to the trigger element.

### Accessible Forms
- Every form control must have an explicit programmatic label (`<label for="...">`, wrapping `<label>`, or `aria-label`/`aria-labelledby` when a visible label is inappropriate).
- Associate error messages and helper text with `aria-describedby` and mark invalid fields with `aria-invalid="true"`.
- Group related controls (radio groups, checkboxes) with `<fieldset>` and `<legend>`.

### Contrast
- **Normal text:** Minimum `4.5:1` contrast ratio against background.
- **Large text (`>= 18pt` / `24px`, or `>= 14pt` / `18.66px` bold) & UI components / focus rings:** Minimum `3:1` contrast ratio.

### Dialogs, Menus & Screen-Reader Semantics
- Use `aria-expanded`, `aria-controls`, `aria-haspopup`, and `aria-current="page"` accurately.
- Use `aria-live="polite"` (or `role="status"`) for non-blocking updates and `role="alert"` for urgent errors.

### Reduced Motion
- Respect `@media (prefers-reduced-motion: reduce)` by disabling or minimizing non-essential transitions, transforms, and keyframe animations.

---

## 4. Automated vs. Manual Testing Boundaries

- **Automated / Static Checks** (linters, DOM contrast/ARIA audits, static fixture scans) catch missing `alt` attributes, missing form labels, invalid ARIA roles, and contrast ratios on static states.
- **Manual & Assistive-Technology Testing** is required for logical reading order, screen-reader announcement quality (NVDA/JAWS/VoiceOver), complex keyboard flows, focus restoration, and cognitive clarity.
- **Never claim full WCAG 2.2 compliance solely from automated or static checks.** Always state the exact scope tested and mark manual AT verification as `UNVERIFIED` if not performed.
