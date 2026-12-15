# Fresh Repository Onboarding Checklist

- [ ] Run `.\scripts\setup\Show-KitSetup.ps1 -TargetPath "<repo>"` to inspect environment, global skills, and plugins.
- [ ] Select appropriate profile(s) from `setup/PROFILES.md`.
- [ ] Run `.\scripts\Install-Kit.ps1 -TargetPath "<repo>" -Profiles <profiles> -ResolveDependencies -DryRun`.
- [ ] Run `.\scripts\Install-Kit.ps1 -TargetPath "<repo>" -Profiles <profiles> -ResolveDependencies`.
- [ ] Verify installation integrity: `.\scripts\Test-KitInstallation.ps1 -TargetPath "<repo>"`.
- [ ] (Optional) Configure desired MCP servers in `~/.gemini/config/mcp_config.json` per `setup/MCP-SETUP.md` (no `${VAR}` placeholders).
- [ ] (Optional) Install project component libraries (`Magic UI`, `React Bits`, `Aceternity UI`) via `npx shadcn@latest add` in `<repo>` and run `npm run build`.
- [ ] Run `.\scripts\setup\Test-KitResources.ps1 -TargetPath "<repo>"` and confirm expected `INSTALLED` / `DISCOVERED` / `CONFIGURED` statuses.
- [ ] Open or restart the workspace session in Antigravity Desktop so `.agents/skills/` are discovered.
