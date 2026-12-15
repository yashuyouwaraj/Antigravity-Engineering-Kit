---
name: playwright-e2e
description: >-
  Use when authoring, debugging, or maintaining deterministic Playwright end-to-end
  browser tests, locator strategies, fixtures, and failure trace diagnostics.
---

# Playwright E2E Testing

Author reliable, fast, non-flaky end-to-end browser tests with Playwright on Windows 11. Complements `visual-quality-assurance` (live UI inspection) and `test-engineering` (test pyramid strategy).

## Core Practices

1. **Resilient Locators (User-Facing First):**
   - Prefer `page.getByRole(...)`, `page.getByLabel(...)`, `page.getByPlaceholder(...)`, `page.getByText(...)`, and `page.getByTestId(...)`.
   - Avoid brittle CSS/XPath selectors tied to styling classes or DOM depth.
2. **Web-First Assertions (Zero Arbitrary Sleeps):**
   - Use auto-retrying assertions (`await expect(locator).toBeVisible()`, `toHaveText()`, `toHaveURL()`).
   - Never use `page.waitForTimeout(...)` for synchronization; wait on network responses, URL transitions, or visible UI states.
3. **Isolation & Determinism:**
   - Each test must own its test data/state (fresh `BrowserContext`, isolated storageState, or API seeding) so tests run safely in parallel.
   - Mock external third-party APIs with `page.route(...)` when testing UI error/empty/loading states; keep real integration smoke tests clearly separated.
4. **Page Objects & Reusable Fixtures:**
   - Extract repeated navigation and auth setup into Playwright `test.extend(...)` fixtures or small Page Object helpers; avoid over-abstracting simple flows.
5. **Diagnostics & Windows 11 Execution:**
   - Configure `trace: 'on-first-retry'`, `screenshot: 'only-on-failure'`, and `video: 'retain-on-failure'` in `playwright.config.*`.
   - Run targeted specs from PowerShell 5.1 via `npx playwright test tests/e2e/<spec>.spec.ts --reporter=list` and inspect traces with `npx playwright show-trace <path-to-trace.zip>`.
