---
name: visual-quality-assurance
description: >-
  Use when verifying rendered UI in a browser, comparing screenshots against designs,
  checking responsive viewports, auditing console/network health, or reporting
  Visual QA evidence.
---

# Visual Quality Assurance

Execute the 10-step Visual QA workflow using Antigravity's built-in `browser` subagent without installing Playwright or adding global MCP servers.

## Ten-Step Workflow

1. **Confirm Target & Reference:** Identify route/URL, viewports, and reference design/screenshot.
2. **Delegate to `browser` Subagent:** Inspect the live rendered application via Antigravity's `browser` subagent (use project-local tooling only if already installed).
3. **Desktop Baseline (`1280px` / `1440px`):** Verify visual hierarchy, spacing, and token fidelity.
4. **Six-Viewport Sweep:** Check `320px`, `414px`, `768px`, `1024px`, `1280px`, `1440px` for overflow, clipping, overlaps, and nav usability.
5. **Interactive States:** Exercise clicks, forms, dialogs, tabs, loading, error, and empty states.
6. **Keyboard & Focus:** Test `Tab`/`Shift+Tab`, `Enter`/`Space`, `Escape`, and `:focus-visible` indicators.
7. **A11y & Reduced Motion:** Check labels, landmarks, contrast sanity, and `prefers-reduced-motion`.
8. **Console & Network:** Confirm zero uncaught console errors and zero failed critical requests.
9. **Screenshot Comparison:** Compare rendered output against baseline or reference design.
10. **Evidence Report:** Label browser-observed checks `VERIFIED` and unrun manual AT checks `UNVERIFIED`. Never claim live browser behavior from static source checks alone.

## Progressive Reference

- Full workflow & 15 fixture specs: `core/frontend/visual-qa-and-fixtures.md`
