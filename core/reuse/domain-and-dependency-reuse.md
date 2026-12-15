# Domain, Dependency, and Duplication Reuse Rules

This policy defines ecosystem-specific reuse guardrails for Frontend/Design Systems, Backend/Data services, Dependency manifests, and Duplication vs. Bounded-Context evaluation.

## 1. Frontend & Design-System Reuse

Before creating any UI component, layout, hook, stylesheet, or animation:

1. **Search Existing UI Assets:** Inspect components, layouts, page templates, custom hooks (`use*`), Context providers, form controls, validation schemas, API clients, themes, CSS variables (`--*`), Tailwind theme tokens, typography/color/spacing scales, and accessibility helpers.
2. **Check Installed Global Skills:** Check `~/.agents/skills/` (e.g., `ui-ux-pro-max`, `ui-styling`, `design-system`) before creating local styling or design-system skills.
3. **Variant-First Rule (`EXTEND` over Parallel Component):** If an existing component satisfies core layout/behavior but lacks a variant (size, tone, icon slot, disabled state), classify as `EXTEND` with an additive, backward-compatible prop rather than creating a parallel component.
4. **Token & Motion Consistency:** Reuse existing CSS custom properties, Tailwind theme config, and existing motion libraries; never introduce a competing styling or animation framework.

## 2. Backend & Data Reuse

Before creating any controller, route, service, middleware, query, or schema:

1. **Search Existing Services & Data Layer:** Inspect controllers/routers, services, middleware, auth/RBAC policies, ORM models/entities, SQL queries, migrations, repository helpers, event/queue handlers, caching wrappers, logging, error utilities, and shared validators.
2. **Bounded-Context Guard:** Do **not** couple or merge code across distinct bounded contexts (e.g., Billing vs. Identity, Shipping vs. Auth) solely because field names or helper shapes look similar. Cross-domain reuse requires either an explicit shared kernel or an `ADAPT` isolation wrapper; otherwise classify as `BUILD`.
3. **Schema & Endpoint Safety:** Prevent duplicate route registrations, duplicate ORM models targeting the same table, and destructive edits to applied migrations. Always verify callers and paired tests before extending shared backend services.

## 3. Dependency Reuse & Manifest Gate

Before recommending or installing any new package:

1. **Inspect Local Manifests First:** Check `package.json` (+ lockfiles), `pyproject.toml`, `requirements.txt`, `pom.xml`, `build.gradle`, `go.mod`, `Cargo.toml`, and `Dockerfile*`.
2. **Prefer Standard Library or Installed Direct Dependencies:** If the language/runtime standard library or an already-installed direct dependency solves the problem, classify as `REUSE` and do **not** add a new package.
3. **No Undeclared Transitive Imports:** Never import undeclared transitive dependencies directly unless explicitly promoted to direct dependencies and audited.
4. **New Dependency Gate:** Any net-new dependency must pass:
   - License check (`MIT`, `Apache-2.0`, `BSD` preferred; reject `AGPL-3.0`/`GPL`/`NONE`/`UNKNOWN` for bundled code).
   - Security advisory & maintenance check (escalate to Phase 6 `context7` / `search_web` only if local data is insufficient).
   - Windows/runtime compatibility and bundle/runtime overhead check.

## 4. Duplication Detection & Anti-Over-Abstraction

- **Lightweight Signals:** Compare normalized function/component names, route paths, validation rules (e.g., repeated email/input regex validators), dependency lists, and CSS token definitions using bounded text search and `Find-ReusableAssets.ps1`.
- **Distinguish Five Cases:**
  1. **Copy-paste defect** → Consolidate (`REUSE` / `EXTEND`).
  2. **Shared abstraction opportunity** (e.g., duplicated pure validation logic within the same domain) → Extract or reuse shared helper.
  3. **Intentional duplication** (e.g., decoupled test fixtures, versioned migrations) → Preserve intentionally.
  4. **Coincidental similarity** (same field names, different business rules) → Do **not** merge.
  5. **Independent bounded-context logic** → Keep isolated (`BUILD` or `ADAPT` wrapper).
- **Anti-Over-Abstraction Rule:** Never force unrelated domains through a premature shared abstraction based solely on textual similarity.
