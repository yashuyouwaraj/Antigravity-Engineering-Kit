# Upstream Compatibility Patches

All unmodified upstream skill files are stored verbatim under `upstream/skills/` with SHA256 hashes recorded in `upstream/manifests/upstream-registry.json`.

When syncing into `.agents/skills/` for Google Antigravity Desktop (Gemini-only, Windows 11, PowerShell 5.1):

1. **YAML Frontmatter Normalization:** `scripts/validate.ps1` requires `name` and `description` keys in YAML frontmatter. Any upstream `SKILL.md` missing `name` or `description` receives a minimal frontmatter header in `.agents/skills/<skill>/SKILL.md` while `upstream/skills/` remains untouched.
2. **v1.1.0 Migration Supplements:** Local Windows 11 / Gravitas guidance from the replaced v1.1.0 skills (`spec-driven-development`, `systematic-debugging`, `code-review`) is preserved as supplemental notes in `upstream/patches/v1.1.0-migration-supplements.md` rather than overwriting upstream `SKILL.md` files.
3. **Claude/Codex Phrasing:** Upstream skills that mention `/slash` commands or bash helpers remain readable as guidance; Antigravity activates them via `.agents/skills/<name>/SKILL.md` and executes commands in Windows PowerShell 5.1.
