# Component Libraries Setup Guide

All four component ecosystems require a **React + Tailwind CSS** (and typically **TypeScript** + `shadcn/ui` `components.json`) project in your target application repository.

**Reuse First:** Before installing any new component, check existing project components via `reuse-discovery` or `.\scripts\reuse\Find-ReusableAssets.ps1`.

| Library | License | Bundled in Kit? | Official Install Command |
|---|---|---|---|
| **Magic UI** (`magicuidesign/magicui`) | `MIT` | Yes (`81` `.tsx` components in `upstream/libraries/magicui/` under `creative-web`) | `npx shadcn@latest add "@magicui/border-beam"` (or copy from `upstream/libraries/magicui/registry/magicui/`) |
| **React Bits** (`DavidHDev/react-bits`) | `MIT + Commons Clause v1.0` | License & CLI guide (`upstream/libraries/react-bits/`) | `npx shadcn@latest add "@react-bits/SplitText-TS-TW"` or `npx jsrepo add github/DavidHDev/react-bits` |
| **Aceternity UI** (`ui.aceternity.com`) | **Proprietary Aceternity License** | Registry guide only (`upstream/libraries/aceternity-ui/`) | `npx shadcn@latest add "@aceternity/sparkles"` (after adding `@aceternity` to `components.json`) |
| **21st.dev** (`21st.dev`) | `Apache-2.0` (`skill`) / `ISC` (`magic-mcp`) | `5` skills + CLI/MCP guides (`upstream/libraries/21st-dev-ecosystem/`) | `npx @21st-dev/cli@latest find "<query>"` / `21st show <slug>` |

## License Restrictions
- **Magic UI:** MIT — free for commercial/non-commercial use with copyright notice preserved.
- **React Bits:** MIT + Commons Clause v1.0 — free to use in applications, websites, and products; prohibited from selling the library itself as a standalone product.
- **Aceternity UI:** Proprietary — install only via official `@aceternity` registry; do not bulk-redistribute source files.

## Verification in Your App Repo
1. Confirm the component file was added under `src/components/` (or configured alias).
2. Run TypeScript/build check: `npm run build` (or `npx tsc --noEmit`).
3. Visually inspect the rendered component in a browser (via `visual-quality-assurance` or `playwright-e2e`).
