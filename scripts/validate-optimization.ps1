<#
.SYNOPSIS
    Read-only validator for Phase 5 Token Optimization & Context Efficiency.
.DESCRIPTION
    Validates core/optimization/ documentation, Phase 5 skills, token-efficiency.md
    conciseness (< 2,000 bytes), agent-handoff delta compression, measure-context.ps1
    PowerShell 5.1 syntax, Gemini-only compliance, and protected asset integrity.
    Compatible with Windows PowerShell 5.1 (no external modules).
#>

[CmdletBinding()]
param(
    [string]$RootPath = ''
)

Set-StrictMode -Version Latest
$ErrorActionPreference = 'Stop'

if ([string]::IsNullOrWhiteSpace($RootPath)) {
    $RootPath = Split-Path -Parent $PSScriptRoot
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

Write-Host "=== Antigravity Engineering Kit - Optimization Validator (Phase 5) ===" -ForegroundColor Cyan
Write-Host "Root: $RootPath"
Write-Host "PowerShell: $($PSVersionTable.PSVersion)"

# 1. Validate core/optimization/ docs (5 files)
$optDocs = @(
    'README.md',
    'retrieval-ranking-policy.md',
    'agent-efficiency-policy.md',
    'tool-output-policy.md',
    'measurement-framework.md'
)
foreach ($doc in $optDocs) {
    $p = Join-Path $RootPath "core\optimization\$doc"
    if (-not (Test-Path -LiteralPath $p -PathType Leaf)) {
        Add-Fail "Missing core/optimization doc: core/optimization/$doc"
    } elseif ((Get-Item -LiteralPath $p).Length -eq 0) {
        Add-Fail "Empty core/optimization doc: core/optimization/$doc"
    } else {
        Add-Pass "Optimization doc exists: core/optimization/$doc"
    }
}

# 2. Validate Phase 5 skills
$phase5Skills = @('context-optimization', 'token-budget-management')
$forbiddenModelTerms = @('claude', 'sonnet', 'opus', 'codex', 'openai', 'gpt-')

foreach ($sk in $phase5Skills) {
    $skPath = Join-Path $RootPath ".agents\skills\$sk\SKILL.md"
    if (-not (Test-Path -LiteralPath $skPath -PathType Leaf)) {
        Add-Fail "Missing Phase 5 skill: .agents\skills\$sk\SKILL.md"
        continue
    }
    $fm = Get-Frontmatter -FilePath $skPath
    if ($null -eq $fm -or $fm -notmatch '(?m)^name\s*:' -or $fm -notmatch '(?m)^description\s*:') {
        Add-Fail "Skill $sk missing required name/description frontmatter"
    } else {
        Add-Pass "Phase 5 skill frontmatter OK: $sk"
    }

    $txt = Get-Content -LiteralPath $skPath -Raw -Encoding UTF8
    foreach ($term in $forbiddenModelTerms) {
        if ($txt -match "(?i)\b$term") {
            Add-Fail "Non-Gemini model term '$term' found in skill: $sk"
        }
    }
}
Add-Pass "Gemini-only compliance verified for Phase 5 skills"

# 3. Validate token-efficiency.md conciseness and agent-handoff delta rules
$tePath = Join-Path $RootPath '.agents\rules\token-efficiency.md'
if (Test-Path -LiteralPath $tePath -PathType Leaf) {
    $teLen = (Get-Item -LiteralPath $tePath).Length
    if ($teLen -gt 2000) {
        Add-Fail "token-efficiency.md exceeds 2,000-byte conciseness cap ($teLen bytes)"
    } else {
        Add-Pass "token-efficiency.md conciseness OK ($teLen bytes)"
    }
}

$ahPath = Join-Path $RootPath '.agents\skills\agent-handoff\SKILL.md'
if (Test-Path -LiteralPath $ahPath -PathType Leaf) {
    $ahTxt = Get-Content -LiteralPath $ahPath -Raw -Encoding UTF8
    if ($ahTxt -match 'Delta-Handoff Compression') {
        Add-Pass "Delta-Handoff Compression rules present in agent-handoff/SKILL.md"
    } else {
        Add-Fail "Missing Delta-Handoff Compression section in agent-handoff/SKILL.md"
    }
}

# 4. Validate measure-context.ps1 syntax & constraints
$mcPath = Join-Path $RootPath 'scripts\optimization\measure-context.ps1'
if (-not (Test-Path -LiteralPath $mcPath -PathType Leaf)) {
    Add-Fail "Missing measurement script: scripts\optimization\measure-context.ps1"
} else {
    $parseErrors = $null
    $tokens = $null
    $null = [System.Management.Automation.Language.Parser]::ParseFile($mcPath, [ref]$tokens, [ref]$parseErrors)
    if ($parseErrors.Count -gt 0) {
        Add-Fail "PowerShell syntax error(s) in measure-context.ps1: $($parseErrors[0].Message)"
    } else {
        Add-Pass "PowerShell 5.1 syntax valid: scripts/optimization/measure-context.ps1"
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
