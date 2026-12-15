# Aceternity UI (`ui.aceternity.com`)

- **Official Registry:** `https://ui.aceternity.com/r/{name}.json`
- **License:** Proprietary Aceternity License (`https://ui.aceternity.com/terms`)
- **Integration Model:** Official shadcn CLI registry workflow (proprietary source files are intentionally NOT bulk-redistributed in this repository).

## Installation in Target Projects (Windows 11 / PowerShell 5.1)

Add `@aceternity` to `components.json`:
```json
{
  "registries": {
    "@aceternity": "https://ui.aceternity.com/r/{name}.json"
  }
}
```

Install components directly from the official registry:
```powershell
npx shadcn@latest add "@aceternity/sparkles"
```
