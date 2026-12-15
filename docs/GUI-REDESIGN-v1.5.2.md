# Antigravity Engineering Kit v1.5.2 — WPF Installer Visual Redesign

## 1. Design System & Applied Skills

This redesign was grounded in the installed `ui-ux-pro-max` skill (`--design-system` Dark Mode OLED + `--stack wpf`), alongside `design-system`, `ui-styling`, and `design` guidance:

- **Theme Architecture (`scripts/gui/Kit-GuiTheme.xaml`):**
  - Dark-first OLED/developer palette (`BgCanvas: #0B1120`, `BgSurface: #111827`, `BgCard: #182235`, `AccentPrimary: #4F46E5`, `AccentSecondary: #38BDF8`, `Success: #22C55E`, `Warning: #F59E0B`, `Error: #EF4444`).
  - Dynamic Light Theme toggle (`Set-KitGuiThemeResources` in `scripts/gui/Kit-GuiViewModels.ps1`) using `DynamicResource` brush keys so Dark/Light switching updates the entire window live without restarting.
- **WPF Control Templates & Accessibility:**
  - Custom `ControlTemplate`s for Primary/Secondary/Ghost/Danger buttons, `ModernTextBoxStyle`, `ModernPasswordBoxStyle`, `ModernCheckBoxStyle`, `RadioCardStyle`, `ModernProgressBarStyle`, and `ModernComboBoxStyle`.
  - Keyboard focus rings (`FocusRingStyle`), `AutomationProperties.Name` labels on interactive inputs, `UseLayoutRounding="True"`, `SnapsToDevicePixels="True"`, and reduced-motion respect via `[System.Windows.SystemParameters]::ClientAreaAnimation`.

## 2. Application Shell & 14-Screen Architecture

- **Files:**
  - `scripts/gui/Kit-GuiTheme.xaml` — Reusable WPF `ResourceDictionary` (colors, typography, control templates).
  - `scripts/gui/Kit-GuiState.ps1` — 14-step state, descriptions, contextual help, and non-secret resume persistence (`.engineering\.kit-gui-resume.json`).
  - `scripts/gui/Kit-GuiViewModels.ps1` — Theme switcher, reusable card/badge builders, dependency/MCP projection helpers, and background `Runspace` installer (`Start-KitGuiAsyncInstall`).
  - `scripts/Start-KitInstallerGui.ps1` — Main 14-screen WPF shell preserving all 25 original control bindings plus 40 new layout/card controls (`65` bound controls total).

- **All 14 Redesigned Screens:**
  1. `1. Welcome` — Hero workspace card, key guarantees, Guided vs Advanced mode cards.
  2. `2. Project Directory` — Path input, Browse dialog, Create-if-missing checkbox, live existing-project & resume detection banner.
  3. `3. Environment Detection` — Tool cards (`git`, `node`, `npm`, `pnpm`, `python`, `java`, `docker`, etc.) with `Installed` / `Missing` / `Optional` badges.
  4. `4. Project Analysis` — Detected frameworks/languages, package managers/testing, scan performance, and AI infrastructure cards.
  5. `5. Profile Selection` — Radio-card selection for Recommended, Complete (`139` skills + global reuse), and Custom profiles.
  6. `6. Skills & Resources` — Searchable/filterable skill browser (`All Actions`, `INSTALL`, `GLOBAL_REUSED`, `BLOCKED`).
  7. `7. Dependency Resolution` — Profile dependency chain cards (`Selected` vs `Required Dependency`, `READY` / `BLOCKED`).
  8. `8. Credential Configuration` — Masked `PasswordBox` with Show/Hide toggle, Win32 Credential Manager + `.env*` options, zero-log/frontend-boundary notice.
  9. `9. MCP & Integrations` — Integration cards (`Context7 Docs`, `Exa Search`, `Chrome DevTools`) with config/auth status.
  10. `10. Multi-Agent Activation` — 6-role visual architecture distinguishing `ACTIVE_IN_RUNTIME`, `INSTALLED`, and `NEEDS_RUNTIME_VERIFICATION`.
  11. `11. Installation Review` — Pre-flight summary cards before `Install Now`.
  12. `12. Live Progress` — Non-blocking background `Runspace` + `DispatcherTimer` driving real backend stage percentages (`Install-Kit.ps1`, `Enable-KitMultiAgent.ps1`, `Set-KitCredentials.ps1`, `Test-KitAiReadiness.ps1`), 4 live task cards, expandable logs, Cancel, and Retry.
  13. `13. Verification & Readiness` — Evidence-backed pipeline stage cards (`install`, `configure`, `activate`, `connect`, `verify`, `ready`).
  14. `14. Completion Report` — Success banner, summary metrics, and quick actions (`Open Project Folder`, `Open AGENT-ACTIVATION.md`, `Finish`).

## 3. Verification & Visual QA Evidence

- **Headless XAML & Binding Check:** `Start-KitInstallerGui.ps1 -ValidateXamlOnly` -> `PASS` (`xaml_loaded: true`, `step_count: 14`, `controls_bound: 65`, `total_controls: 65`).
- **Full v1.5.2 Suite:** `scripts/validate-v152-gui.ps1` -> `ALL v1.5.2 VISUAL INSTALLER & ACTIVATION CHECKS PASSED` (all PS 5.1 AST checks + 4 end-to-end fixtures).
- **Rendered WPF Screenshots:** Captured all 14 screens via `-CaptureScreenshotsDir` against `D:\Antigravity-Test\V152-Acceptance` (`step-01.png` through `step-14.png`) and inspected them visually; fixed dark `ComboBox` templating, footer right-alignment, sidebar environment spacing, Step 4 `Get-ProjectProfile.ps1` object property extraction, and Step 13 card width for long status badges.
