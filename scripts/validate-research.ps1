<#
.SYNOPSIS
    Read-only validator for Phase 6 Research Intelligence & MCP.
.DESCRIPTION
    Validates core/research/ documentation, Phase 6 skills, MCP example config
    (serverUrl, https://, legacy transport rejection, Authorization & x-api-key
    placeholder hygiene), Gemini-only compliance, and protected project-context/.
    Compatible with Windows PowerShell 5.1 (no external modules).
#>

[CmdletBinding()]
param(
    [string]$RootPath = '',
    [string]$McpConfigPath = ''
)

Set-StrictMode -Version Latest
$ErrorActionPreference = 'Stop'

if ([string]::IsNullOrWhiteSpace($RootPath)) {
    $RootPath = Split-Path -Parent $PSScriptRoot
}
if ([string]::IsNullOrWhiteSpace($McpConfigPath)) {
    $McpConfigPath = Join-Path $RootPath 'configs\mcp.example.json'
}

$script:Failures = New-Object System.Collections.Generic.List[string]
$script:Warnings = New-Object System.Collections.Generic.List[string]

function Add-Pass { param([string]$Message) Write-Host "[PASS] $Message" -ForegroundColor Green }
function Add-Warn { param([string]$Message) $script:Warnings.Add($Message) | Out-Null; Write-Host "[WARN] $Message" -ForegroundColor Yellow }
function Add-Fail { param([string]$Message) $script:Failures.Add($Message) | Out-Null; Write-Host "[FAIL] $Message" -ForegroundColor Red }

function Get-Frontmatter {
    param([string]$FilePath)
    $raw = Get-Content -LiteralPath $FilePath -Raw -Encoding UTF8
    if ($raw -match '(?s)^---\r?\n(.*?)\r?\n---') {
        return $Matches[1]
    }
    return $null
}

Write-Host "=== Antigravity Engineering Kit - Research & MCP Validator (Phase 6) ===" -ForegroundColor Cyan
Write-Host "Root: $RootPath"
Write-Host "PowerShell: $($PSVersionTable.PSVersion)"

# 1. Validate core/research/ docs (4 files)
$researchDocs = @(
    'README.md',
    'mcp-compatibility-and-config.md',
    'mcp-security-and-supply-chain.md',
    'research-workflow-and-routing.md'
)
foreach ($doc in $researchDocs) {
    $p = Join-Path $RootPath "core\research\$doc"
    if (-not (Test-Path -LiteralPath $p -PathType Leaf)) {
        Add-Fail "Missing core/research doc: core/research/$doc"
    } elseif ((Get-Item -LiteralPath $p).Length -eq 0) {
        Add-Fail "Empty core/research doc: core/research/$doc"
    } else {
        Add-Pass "Research doc exists: core/research/$doc"
    }
}

# 2. Validate Phase 6 skills & Gemini-only compliance
$phase6Skills = @('research-intelligence', 'mcp-research-routing')
$forbiddenModelTerms = @('claude', 'sonnet', 'opus', 'codex', 'openai', 'gpt-')

foreach ($sk in $phase6Skills) {
    $skPath = Join-Path $RootPath ".agents\skills\$sk\SKILL.md"
    if (-not (Test-Path -LiteralPath $skPath -PathType Leaf)) {
        Add-Fail "Missing Phase 6 skill: .agents\skills\$sk\SKILL.md"
        continue
    }
    $fm = Get-Frontmatter -FilePath $skPath
    if ($null -eq $fm -or $fm -notmatch '(?m)^name\s*:' -or $fm -notmatch '(?m)^description\s*:') {
        Add-Fail "Skill $sk missing required name/description frontmatter"
    } else {
        Add-Pass "Phase 6 skill frontmatter OK: $sk"
    }

    $txt = Get-Content -LiteralPath $skPath -Raw -Encoding UTF8
    if ($txt -notmatch 'search_web') {
        Add-Fail "Skill $sk missing offline search_web fallback documentation"
    } else {
        Add-Pass "Offline search_web fallback documented: $sk"
    }

    foreach ($term in $forbiddenModelTerms) {
        if ($txt -match "(?i)\b$term") {
            Add-Fail "Non-Gemini model term '$term' found in skill: $sk"
        }
    }
}
Add-Pass "Gemini-only compliance verified for Phase 6 skills"

# 3. Validate MCP config template (serverUrl, https://, legacy rejection, placeholder hygiene)
if (-not (Test-Path -LiteralPath $McpConfigPath -PathType Leaf)) {
    Add-Fail "Missing MCP config file: $McpConfigPath"
} else {
    try {
        $mcpObj = Get-Content -LiteralPath $McpConfigPath -Raw -Encoding UTF8 | ConvertFrom-Json
        if ($null -eq $mcpObj.mcpServers) {
            Add-Fail "MCP config missing top-level 'mcpServers' object: $McpConfigPath"
        } else {
            $serverProps = @($mcpObj.mcpServers.PSObject.Properties)
            if ($serverProps.Count -eq 0) {
                Add-Fail "MCP config 'mcpServers' has zero server entries"
            }
            foreach ($sp in $serverProps) {
                $sName = $sp.Name
                $sVal = $sp.Value
                $keys = @($sVal.PSObject.Properties | ForEach-Object { $_.Name })

                # Reject legacy/invalid transport keys
                foreach ($badKey in @('url', 'httpUrl', 'sseUrl')) {
                    if ($keys -contains $badKey) {
                        Add-Fail "Server '$sName' uses unsupported/legacy field '$badKey' (must use 'serverUrl')"
                    }
                }

                $isStdio = ($keys -contains 'command')
                if (-not $isStdio) {
                    if (-not ($keys -contains 'serverUrl')) {
                        Add-Fail "Remote server '$sName' missing required 'serverUrl' field"
                    } else {
                        $sUrl = [string]$sVal.serverUrl
                        if ($sUrl -notmatch '^https://') {
                            Add-Fail "Server '$sName' serverUrl must start with 'https://': $sUrl"
                        } else {
                            Add-Pass "Server '$sName' uses HTTPS serverUrl: $sUrl"
                        }
                    }
                }

                # Header credential placeholder hygiene
                if ($keys -contains 'headers' -and $null -ne $sVal.headers) {
                    foreach ($hp in @($sVal.headers.PSObject.Properties)) {
                        $hName = $hp.Name
                        $hVal = [string]$hp.Value
                        if ($hName -match '(?i)^authorization$') {
                            if ($hVal -notmatch '^Bearer\s+\$\{[A-Za-z0-9_]+\}$') {
                                Add-Fail "Server '$sName' Authorization header must use 'Bearer `${PLACEHOLDER}' format, found non-placeholder value"
                            } else {
                                Add-Pass "Server '$sName' Authorization placeholder hygiene OK"
                            }
                        } elseif ($hName -match '(?i)^x-api-key$') {
                            if ($hVal -notmatch '^\$\{[A-Za-z0-9_]+\}$') {
                                Add-Fail "Server '$sName' x-api-key header must use '`${PLACEHOLDER}' format, found non-placeholder value"
                            } else {
                                Add-Pass "Server '$sName' x-api-key placeholder hygiene OK"
                            }
                        }
                    }
                }
            }
        }
    } catch {
        Add-Fail "Invalid JSON in MCP config ($McpConfigPath): $($_.Exception.Message)"
    }
}

# 4. Validate upstream-sources.yaml Phase 6 entries
$srcPath = Join-Path $RootPath 'references\upstream-sources.yaml'
if (Test-Path -LiteralPath $srcPath -PathType Leaf) {
    $srcTxt = Get-Content -LiteralPath $srcPath -Raw -Encoding UTF8
    if ($srcTxt -match 'name:\s*context7' -and $srcTxt -match 'name:\s*exa-mcp-server') {
        Add-Pass "references/upstream-sources.yaml includes context7 and exa-mcp-server"
    } else {
        Add-Fail "references/upstream-sources.yaml missing context7 or exa-mcp-server"
    }
}

# 5. Protected project-context/ check
$pcDir = Join-Path $RootPath 'project-context'
if (Test-Path -LiteralPath $pcDir -PathType Container) {
    $pcFiles = @(Get-ChildItem -LiteralPath $pcDir -File)
    if ($pcFiles.Count -eq 10) {
        Add-Pass "Protected project-context/ has 10 files"
    } else {
        Add-Warn "project-context/ file count is $($pcFiles.Count) (expected 10)"
    }
}

Write-Host ""
Write-Host "Summary: $($script:Failures.Count) failure(s), $($script:Warnings.Count) warning(s)." -ForegroundColor Cyan

if ($script:Failures.Count -gt 0) {
    exit 1
}
exit 0
