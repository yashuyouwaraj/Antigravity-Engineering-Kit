# 21st.dev Component Ecosystem

- **Skills:** `upstream/skills/21st-dev/` (`21st-dev/skill`, Apache-2.0, pinned `b4a32b12f7ed89c510b64e2eb67ada97ce0d2b83`)
- **CLI:** `@21st-dev/cli` (`https://github.com/21st-dev/cli`, pinned `66909f29d5ca7245496b00909cae50bfa9972731`)
- **MCP Server:** `21st-dev/magic-mcp` (ISC, pinned `4c9de1cef4d47d37a5a5a02880c93e4a8c3b0847`)

## CLI Workflows (Windows 11 / PowerShell 5.1)

```powershell
npx @21st-dev/cli@latest find "pricing table"
npx @21st-dev/cli@latest show <component-slug>
npx @21st-dev/cli@latest check src/components
```

For MCP integration, see `upstream/integrations/21st-magic-mcp/`.
