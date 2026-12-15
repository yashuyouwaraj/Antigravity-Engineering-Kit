# UI/UX Reasoning & Frontend Architecture

Good frontend engineering starts with product context and component architecture before writing markup or styles.

---

## 1. Product-Context UI/UX Reasoning

Before designing or modifying a screen, establish:
1. **Information Hierarchy:** What is the primary user goal, primary action, and supporting context? Keep one clear focal point per view.
2. **Navigation Structure:** How does the user enter, orient (`breadcrumbs`, active states, headings), and exit?
3. **Layout Density:** Match density to domain (e.g., compact tables/inspectors for developer/admin tools; spacious cards/editorial flow for consumer/marketing pages).
4. **User Flows:** Map happy path, empty state, loading state, validation error state, and recovery path.
5. **Component Patterns:** Use standard, predictable patterns (dialogs, drawers, tabs, tables, forms) rather than inventing bespoke interactions.
6. **Interaction Feedback:** Every user action should produce immediate, clear feedback (hover/focus states, disabled/pending indicators, inline validation, toast/status announcements).

---

## 2. Eight-Dimension Design Evaluation

Evaluate UI proposals and implementations across eight dimensions:

| # | Dimension | Key Question |
|---|---|---|
| 1 | **Visual Hierarchy** | Is the primary action and key information immediately obvious? |
| 2 | **Clarity & Copy** | Are labels, headings, and error messages concise, specific, and jargon-free? |
| 3 | **Layout & Spacing** | Do alignment, grouping, and whitespace reinforce logical relationships? |
| 4 | **Responsiveness** | Does the layout adapt cleanly across `320px`–`1440px+` without overflow or clipping? |
| 5 | **Accessibility** | Are semantics, keyboard navigation, focus visibility, contrast, and labels intact? |
| 6 | **Interaction & Feedback** | Are loading, empty, error, hover, active, and disabled states handled? |
| 7 | **Consistency & Tokens** | Does the UI reuse existing repository tokens, variants, and component patterns? |
| 8 | **Performance & Craft** | Are assets sized, animations composited, and layout shifts prevented? |

---

## 3. Frontend Architecture Principles

### Component Composition
- Prefer small, single-responsibility components composed via `children`, slots, or compound subcomponents over monolithic "god components" with dozens of boolean flags.
- Separate presentational/UI primitives from domain-specific container components.

### State Ownership
- **Local UI state:** Keep ephemeral state (open/closed, input draft, hover/tab index) as close to the component as possible.
- **URL / Search-Param state:** Store shareable/bookmarkable state (filters, pagination, sort, active view) in the URL.
- **Server / Async state:** Use the project's established data-fetching/caching layer rather than duplicating server data in ad-hoc global stores.
- **Shared client state:** Lift or store globally only when multiple distant subtrees genuinely share mutable client state.

### Routing & Data Fetching
- Respect the repository's existing router and server/client component boundaries (e.g., Next.js App Router RSC vs `'use client'`, React Router loaders, Vue Router).
- Always model four async states explicitly: `loading`, `error` (with retry), `empty` (with next action), and `success`.

### Form Architecture
- Use the project's existing form/validation stack when present.
- Preserve native `<form>` submission (`onSubmit`) so Enter-key submission works naturally.
- Associate every input with an accessible label, inline validation message, and pending-submit state (preventing double submission).

### Component API Design
- Preserve backward compatibility when extending existing components: keep existing prop names, defaults, and event signatures intact.
- Forward `className`, `style`, and `ref` (where applicable) on UI primitives so callers can compose layout spacing cleanly.
- Use explicit, finite `variant` and `size` unions rather than arbitrary boolean combinations.

---

## 4. Reuse-First Component Decisions

Before creating any new component, execute this 6-step check and apply the Phase 7 decision model:

1. **Discover existing implementations** (via `Get-DesignSystemProfile.ps1` and `Find-ReusableAssets.ps1`).
2. **Inspect public interfaces** (props, slots, events, defaults).
3. **Inspect consumers** (where and how it is already used).
4. **Inspect paired tests** (existing unit/integration/a11y tests).
5. **Inspect styles and variants** (tokens, Tailwind classes, CSS modules).
6. **Apply Phase 7 decision:** `REUSE` | `EXTEND` | `ADAPT` | `BUILD` | `REJECT`, and document the rationale.
