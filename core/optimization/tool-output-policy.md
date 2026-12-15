# Tool-Call & Output Optimization Policy

## 1. Minimize Redundant Tool Calls

- **Locate before reading:** Use `rg -n` or PowerShell `Select-String` once to find exact line numbers, then call `read_file` with `StartLine` and `EndLine`.
- **No repeat reads:** Do not re-read unchanged files in the same session.
- **No redundant directory scans:** Consult `.engineering/memory-index.json` or `.gravitas/repo-index.json` before running recursive `Get-ChildItem`.

## 2. Bound Command & File Output

- **Filter before printing:** Select only relevant columns/lines (e.g., `Select-Object -First 30`, `git status --short`, `git diff --stat`).
- **Never dump large JSON files:** Query specific keys via `ConvertFrom-Json` instead of printing full `memory-index.json` or `MANIFEST.yaml`.
- **Structured summaries:** Report pass/fail counts, exact file paths, and line ranges rather than repeating verbose logs.

## 3. Checkpoint Validation Discipline

- During rapid multi-file edits, run the narrowest relevant check (e.g., `scripts/validate-optimization.ps1` or syntax check) rather than the full suite after every single file.
- Before reporting completion or updating status docs, **always** run the full `scripts/validate.ps1` suite and report verbatim results.
- **Hard Rule:** Never suppress errors, warnings, or failing test output to save tokens.
