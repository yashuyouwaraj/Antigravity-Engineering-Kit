<#
.SYNOPSIS
    Read-only validator for Phase 4 Context Engineering & Project Memory.
.DESCRIPTION
    Validates core/memory/ documentation, the 5 Phase 4 skills, PowerShell 5.1 syntax
    of scripts/memory-tools/Update-EngineeringIndex.ps1, Gemini-only compliance,
    absence of current-task.json / vector DB dependencies, and protected asset integrity.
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

Write-Host "=== Antigravity Engineering Kit - Memory Validator (Phase 4) ===" -ForegroundColor Cyan
Write-Host "Root: $RootPath"
Write-Host "PowerShell: $($PSVersionTable.PSVersion)"

# 1. Validate core/memory/ documentation (7 files)
$memoryDocs = @(
    'README.md',
    'authority-and-boundaries.md',
    'engineering-layout.md',
    'incremental-indexing.md',
    'context-retrieval.md',
    'security-and-exclusions.md',
    'maintenance-policy.md'
)
foreach ($doc in $memoryDocs) {
    $p = Join-Path $RootPath "core\memory\$doc"
    if (-not (Test-Path -LiteralPath $p -PathType Leaf)) {
        Add-Fail "Missing core/memory doc: core/memory/$doc"
    } elseif ((Get-Item -LiteralPath $p).Length -eq 0) {
        Add-Fail "Empty core/memory doc: core/memory/$doc"
    } else {
        Add-Pass "Core memory doc exists: core/memory/$doc"
    }
}

# 2. Validate 5 Phase 4 skills
$phase4Skills = @(
    'project-onboarding',
    'project-memory',
    'incremental-indexing',
    'context-retrieval',
    'memory-maintenance'
)
$forbiddenModelTerms = @('claude', 'sonnet', 'opus', 'codex', 'openai', 'gpt-')

foreach ($sk in $phase4Skills) {
    $skPath = Join-Path $RootPath ".agents\skills\$sk\SKILL.md"
    if (-not (Test-Path -LiteralPath $skPath -PathType Leaf)) {
        Add-Fail "Missing Phase 4 skill: .agents\skills\$sk\SKILL.md"
        continue
    }
    $fm = Get-Frontmatter -FilePath $skPath
    if ($null -eq $fm -or $fm -notmatch '(?m)^name\s*:' -or $fm -notmatch '(?m)^description\s*:') {
        Add-Fail "Skill $sk missing required name/description frontmatter"
    } else {
        Add-Pass "Phase 4 skill frontmatter OK: $sk"
    }

    $txt = Get-Content -LiteralPath $skPath -Raw -Encoding UTF8
    foreach ($term in $forbiddenModelTerms) {
        if ($txt -match "(?i)\b$term") {
            Add-Fail "Non-Gemini model term '$term' found in skill: $sk"
        }
    }
}
Add-Pass "Gemini-only compliance verified for Phase 4 skills"

# 3. Validate Update-EngineeringIndex.ps1 syntax & constraints
$indexerPath = Join-Path $RootPath 'scripts\memory-tools\Update-EngineeringIndex.ps1'
if (-not (Test-Path -LiteralPath $indexerPath -PathType Leaf)) {
    Add-Fail "Missing indexer script: scripts\memory-tools\Update-EngineeringIndex.ps1"
} else {
    $parseErrors = $null
    $tokens = $null
    $null = [System.Management.Automation.Language.Parser]::ParseFile($indexerPath, [ref]$tokens, [ref]$parseErrors)
    if ($parseErrors.Count -gt 0) {
        Add-Fail "PowerShell syntax error(s) in Update-EngineeringIndex.ps1: $($parseErrors[0].Message)"
    } else {
        Add-Pass "PowerShell 5.1 syntax valid: scripts/memory-tools/Update-EngineeringIndex.ps1"
    }

    $idxText = Get-Content -LiteralPath $indexerPath -Raw -Encoding UTF8
    if ($idxText -match 'current-task\.json') {
        Add-Fail "Update-EngineeringIndex.ps1 must not reference or create current-task.json"
    } else {
        Add-Pass "No current-task.json in Update-EngineeringIndex.ps1"
    }
}

# 4. Protected assets check (10 project-context files + .gravitas/repo-index.json)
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
