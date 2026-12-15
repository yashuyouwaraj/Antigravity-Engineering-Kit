<#
.SYNOPSIS
    Read-only validator for Antigravity-Engineering-Kit (Phase 2 Core Foundation).
.DESCRIPTION
    Validates directory structure, Antigravity rule size limits (24 KB per file,
    20,000-token aggregate budget), YAML frontmatter, JSON syntax, secret patterns,
    and MANIFEST.yaml path consistency.
    Strictly read-only and compatible with Windows PowerShell 5.1 (no external modules).
    Note: Performs structural YAML checks (indentation, keys, list items) rather than
    full YAML AST parsing, because PowerShell 5.1 has no built-in YAML parser.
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

function Add-Pass {
    param([string]$Message)
    Write-Host "[PASS] $Message" -ForegroundColor Green
}

function Add-Warn {
    param([string]$Message)
    $script:Warnings.Add($Message) | Out-Null
    Write-Host "[WARN] $Message" -ForegroundColor Yellow
}

function Add-Fail {
    param([string]$Message)
    $script:Failures.Add($Message) | Out-Null
    Write-Host "[FAIL] $Message" -ForegroundColor Red
}

function Test-Frontmatter {
    param([string]$FilePath, [string[]]$RequiredKeys)
    $raw = Get-Content -Path $FilePath -Raw -Encoding UTF8
    if ($raw -notmatch '(?s)^---\r?\n(.*?)\r?\n---') {
        return $false
    }
    $fm = $Matches[1]
    foreach ($key in $RequiredKeys) {
        if ($fm -notmatch "(?m)^$([regex]::Escape($key))\s*:") {
            return $false
        }
    }
    return $true
}

Write-Host "=== Antigravity Engineering Kit Validator ===" -ForegroundColor Cyan
Write-Host "Root: $RootPath"
Write-Host "PowerShell: $($PSVersionTable.PSVersion)"

# 1. Required directories and files
$requiredDirs = @(
    '.agents',
    '.agents\rules',
    '.agents\skills',
    'core',
    'core\approval-gates',
    'references',
    'configs',
    'scripts'
)

$requiredFiles = @(
    '.gitignore',
    'README.md',
    'VERSION',
    'MANIFEST.yaml',
    'LICENSES.md',
    '.agents\rules\core-engineering.md',
    '.agents\rules\approval-policy.md',
    '.agents\rules\reuse-first.md',
    '.agents\rules\token-efficiency.md',
    '.agents\rules\security.md',
    'core\gravitas-integration.md',
    'core\approval-gates\README.md',
    'references\upstream-sources.yaml',
    'configs\mcp.example.json',
    'configs\model-routing.md',
    'scripts\validate.ps1'
)

foreach ($dir in $requiredDirs) {
    $full = Join-Path $RootPath $dir
    if (Test-Path -Path $full -PathType Container) {
        Add-Pass "Directory exists: $dir"
    } else {
        Add-Fail "Missing required directory: $dir"
    }
}

foreach ($file in $requiredFiles) {
    $full = Join-Path $RootPath $file
    if (Test-Path -Path $full -PathType Leaf) {
        Add-Pass "File exists: $file"
    } else {
        Add-Fail "Missing required file: $file"
    }
}

# 2. Rule size limits (24,000 bytes per file) and aggregate token budget (20,000 tokens)
$rulesDir = Join-Path $RootPath '.agents\rules'
if (Test-Path -Path $rulesDir -PathType Container) {
    $ruleFiles = @(Get-ChildItem -Path $rulesDir -Filter '*.md' -File)
    $totalBytes = 0
    foreach ($rf in $ruleFiles) {
        $totalBytes += $rf.Length
        if ($rf.Length -gt 24000) {
            Add-Fail "Rule exceeds 24,000-byte cap ($($rf.Length) bytes): $($rf.Name)"
        } else {
            Add-Pass "Rule size OK ($($rf.Length) bytes): $($rf.Name)"
        }

        if (Test-Frontmatter -FilePath $rf.FullName -RequiredKeys @('description')) {
            Add-Pass "Rule frontmatter OK: $($rf.Name)"
        } else {
            Add-Fail "Rule missing valid YAML frontmatter with 'description': $($rf.Name)"
        }
    }

    # Conservative estimate: ~4 bytes per token
    $estTokens = [math]::Ceiling($totalBytes / 4.0)
    if ($estTokens -gt 20000) {
        Add-Fail "Aggregate rules estimate ($estTokens tokens) exceeds 20,000-token Antigravity budget"
    } elseif ($estTokens -gt 12000) {
        Add-Warn "Aggregate rules estimate ($estTokens tokens) is above 60% of 20,000-token budget"
    } else {
        Add-Pass "Aggregate rules budget OK ($totalBytes bytes, ~$estTokens est. tokens / 20,000 limit)"
    }
}

# 3. Validate any SKILL.md files if present under .agents/skills
$skillsDir = Join-Path $RootPath '.agents\skills'
if (Test-Path -Path $skillsDir -PathType Container) {
    $skillDirs = @(Get-ChildItem -Path $skillsDir -Directory)
    foreach ($sd in $skillDirs) {
        $skillMd = Join-Path $sd.FullName 'SKILL.md'
        if (-not (Test-Path -Path $skillMd -PathType Leaf)) {
            Add-Fail "Skill directory missing SKILL.md: $($sd.Name)"
        } elseif (-not (Test-Frontmatter -FilePath $skillMd -RequiredKeys @('name', 'description'))) {
            Add-Fail "SKILL.md missing required 'name'/'description' frontmatter: $($sd.Name)"
        } else {
            Add-Pass "Skill validated: $($sd.Name)"
        }
    }
}

# 4. JSON syntax check for configs/mcp.example.json
$mcpExample = Join-Path $RootPath 'configs\mcp.example.json'
if (Test-Path -Path $mcpExample -PathType Leaf) {
    try {
        $mcpObj = Get-Content -Path $mcpExample -Raw -Encoding UTF8 | ConvertFrom-Json
        if ($null -eq $mcpObj.mcpServers) {
            Add-Fail "configs/mcp.example.json missing top-level 'mcpServers' key"
        } else {
            Add-Pass "JSON syntax and schema key 'mcpServers' valid: configs/mcp.example.json"
        }
    } catch {
        Add-Fail "Invalid JSON in configs/mcp.example.json: $($_.Exception.Message)"
    }
}

# 5. Secret-pattern scan across configs/ and .agents/
$secretPatterns = @(
    'AIza[0-9A-Za-z\-_]{20,}',
    'sk-[0-9A-Za-z]{16,}',
    'ghp_[0-9A-Za-z]{20,}',
    'github_pat_[0-9A-Za-z_]{20,}',
    'xox[baprs]-[0-9A-Za-z-]{10,}',
    'Bearer\s+(?!\$\{)[A-Za-z0-9\-\._~\+\/]{16,}'
)
$scanRoots = @((Join-Path $RootPath 'configs'), (Join-Path $RootPath '.agents'))
foreach ($sr in $scanRoots) {
    if (Test-Path -Path $sr) {
        $filesToScan = @(Get-ChildItem -Path $sr -File -Recurse)
        foreach ($f in $filesToScan) {
            $content = Get-Content -Path $f.FullName -Raw -Encoding UTF8
            foreach ($pat in $secretPatterns) {
                if ($content -match $pat) {
                    Add-Fail "Potential secret pattern '$pat' detected in: $($f.FullName)"
                }
            }
        }
    }
}
Add-Pass "Secret scan completed on configs/ and .agents/"

# 6. Structural YAML checks (non-AST; PS 5.1 has no native YAML parser)
$manifestPath = Join-Path $RootPath 'MANIFEST.yaml'
if (Test-Path -Path $manifestPath -PathType Leaf) {
    $lines = Get-Content -Path $manifestPath -Encoding UTF8
    $hasTab = $false
    $ownedPaths = New-Object System.Collections.Generic.List[string]
    foreach ($line in $lines) {
        if ($line -match "`t") { $hasTab = $true }
        if ($line -match '^\s*-\s*path:\s*(.+)$') {
            $p = $Matches[1].Trim().Trim('"').Trim("'")
            $ownedPaths.Add($p) | Out-Null
        }
    }
    if ($hasTab) {
        Add-Fail "MANIFEST.yaml contains tab characters (invalid YAML indentation)"
    } elseif ($ownedPaths.Count -eq 0) {
        Add-Fail "MANIFEST.yaml structural check found zero owned_files path entries"
    } else {
        Add-Pass "MANIFEST.yaml structural YAML check OK ($($ownedPaths.Count) owned_files entries)"
    }

    $seen = @{}
    $manifestPathErrors = 0
    foreach ($relPath in $ownedPaths) {
        if ($seen.ContainsKey($relPath)) {
            Add-Fail "Duplicate path in MANIFEST.yaml: $relPath"
            $manifestPathErrors++
        } else {
            $seen[$relPath] = $true
        }
        $winRel = $relPath -replace '/', '\'
        $target = Join-Path $RootPath $winRel
        if (-not (Test-Path -Path $target -PathType Leaf)) {
            Add-Fail "MANIFEST.yaml references missing file: $relPath"
            $manifestPathErrors++
        }
    }
    if ($manifestPathErrors -eq 0) {
        Add-Pass "MANIFEST.yaml path existence and uniqueness verified"
    }
}

$sourcesPath = Join-Path $RootPath 'references\upstream-sources.yaml'
if (Test-Path -Path $sourcesPath -PathType Leaf) {
    $sLines = Get-Content -Path $sourcesPath -Encoding UTF8
    $sHasTab = @($sLines | Where-Object { $_ -match "`t" }).Count -gt 0
    $sourceNames = @($sLines | Where-Object { $_ -match '^\s*-\s*name:\s*(.+)$' })
    if ($sHasTab) {
        Add-Fail "references/upstream-sources.yaml contains tab characters"
    } elseif ($sourceNames.Count -eq 0) {
        Add-Fail "references/upstream-sources.yaml structural check found zero source entries"
    } else {
        Add-Pass "references/upstream-sources.yaml structural YAML check OK ($($sourceNames.Count) entries)"
    }
}

Write-Host ""
$agentValidator = Join-Path $PSScriptRoot 'validate-agents.ps1'
if (Test-Path -Path $agentValidator -PathType Leaf) {
    & $agentValidator -RootPath $RootPath
    if ($LASTEXITCODE -ne 0) {
        Add-Fail "Agent and orchestration validation failed (scripts/validate-agents.ps1)"
    } else {
        Add-Pass "Agent and orchestration validation passed (scripts/validate-agents.ps1)"
    }
}

$memoryValidator = Join-Path $PSScriptRoot 'validate-memory.ps1'
if (Test-Path -Path $memoryValidator -PathType Leaf) {
    & $memoryValidator -RootPath $RootPath
    if ($LASTEXITCODE -ne 0) {
        Add-Fail "Memory validation failed (scripts/validate-memory.ps1)"
    } else {
        Add-Pass "Memory validation passed (scripts/validate-memory.ps1)"
    }
}

$optValidator = Join-Path $PSScriptRoot 'validate-optimization.ps1'
if (Test-Path -Path $optValidator -PathType Leaf) {
    & $optValidator -RootPath $RootPath
    if ($LASTEXITCODE -ne 0) {
        Add-Fail "Optimization validation failed (scripts/validate-optimization.ps1)"
    } else {
        Add-Pass "Optimization validation passed (scripts/validate-optimization.ps1)"
    }
}

$researchValidator = Join-Path $PSScriptRoot 'validate-research.ps1'
if (Test-Path -Path $researchValidator -PathType Leaf) {
    & $researchValidator -RootPath $RootPath
    if ($LASTEXITCODE -ne 0) {
        Add-Fail "Research and MCP validation failed (scripts/validate-research.ps1)"
    } else {
        Add-Pass "Research and MCP validation passed (scripts/validate-research.ps1)"
    }
}

$reuseValidator = Join-Path $PSScriptRoot 'validate-reuse.ps1'
if (Test-Path -Path $reuseValidator -PathType Leaf) {
    & $reuseValidator -RootPath $RootPath
    if ($LASTEXITCODE -ne 0) {
        Add-Fail "Reuse-first validation failed (scripts/validate-reuse.ps1)"
    } else {
        Add-Pass "Reuse-first validation passed (scripts/validate-reuse.ps1)"
    }
}

$frontendValidator = Join-Path $PSScriptRoot 'validate-frontend.ps1'
if (Test-Path -Path $frontendValidator -PathType Leaf) {
    & $frontendValidator -RootPath $RootPath
    if ($LASTEXITCODE -ne 0) {
        Add-Fail "Frontend and UI/UX validation failed (scripts/validate-frontend.ps1)"
    } else {
        Add-Pass "Frontend and UI/UX validation passed (scripts/validate-frontend.ps1)"
    }
}

$motionValidator = Join-Path $PSScriptRoot 'validate-motion.ps1'
if (Test-Path -Path $motionValidator -PathType Leaf) {
    & $motionValidator -RootPath $RootPath
    if ($LASTEXITCODE -ne 0) {
        Add-Fail "Motion and immersive validation failed (scripts/validate-motion.ps1)"
    } else {
        Add-Pass "Motion and immersive validation passed (scripts/validate-motion.ps1)"
    }
}

$backendValidator = Join-Path $PSScriptRoot 'validate-backend.ps1'
if (Test-Path -Path $backendValidator -PathType Leaf) {
    & $backendValidator -RootPath $RootPath
    if ($LASTEXITCODE -ne 0) {
        Add-Fail "Backend and infrastructure validation failed (scripts/validate-backend.ps1)"
    } else {
        Add-Pass "Backend and infrastructure validation passed (scripts/validate-backend.ps1)"
    }
}

$qualityValidator = Join-Path $PSScriptRoot 'validate-quality.ps1'
if (Test-Path -Path $qualityValidator -PathType Leaf) {
    & $qualityValidator -RootPath $RootPath
    if ($LASTEXITCODE -ne 0) {
        Add-Fail "Testing, security, and quality validation failed (scripts/validate-quality.ps1)"
    } else {
        Add-Pass "Testing, security, and quality validation passed (scripts/validate-quality.ps1)"
    }
}

$installerValidator = Join-Path $PSScriptRoot 'validate-installer.ps1'
if (Test-Path -Path $installerValidator -PathType Leaf) {
    & $installerValidator -RootPath $RootPath
    if ($LASTEXITCODE -ne 0) {
        Add-Fail "Portable installer validation failed (scripts/validate-installer.ps1)"
    } else {
        Add-Pass "Portable installer validation passed (scripts/validate-installer.ps1)"
    }
}

$setupValidator = Join-Path $PSScriptRoot 'validate-setup.ps1'
if (Test-Path -Path $setupValidator -PathType Leaf) {
    & $setupValidator -RootPath $RootPath
    if ($LASTEXITCODE -ne 0) {
        Add-Fail "Setup & onboarding validation failed (scripts/validate-setup.ps1)"
    } else {
        Add-Pass "Setup & onboarding validation passed (scripts/validate-setup.ps1)"
    }
}

$acceptanceValidator = Join-Path $PSScriptRoot 'validate-acceptance.ps1'
if (Test-Path -Path $acceptanceValidator -PathType Leaf) {
    & $acceptanceValidator -RootPath $RootPath
    if ($LASTEXITCODE -ne 0) {
        Add-Fail "End-to-end acceptance validation failed (scripts/validate-acceptance.ps1)"
    } else {
        Add-Pass "End-to-end acceptance validation passed (scripts/validate-acceptance.ps1)"
    }
}

$v150Validator = Join-Path $PSScriptRoot 'validate-v150.ps1'
if (Test-Path -Path $v150Validator -PathType Leaf) {
    & $v150Validator -RootPath $RootPath
    if ($LASTEXITCODE -ne 0) {
        Add-Fail "v1.5.0 intelligent onboarding validation failed (scripts/validate-v150.ps1)"
    } else {
        Add-Pass "v1.5.0 intelligent onboarding validation passed (scripts/validate-v150.ps1)"
    }
}

$v151Validator = Join-Path $PSScriptRoot 'validate-v151-e2e.ps1'
if (Test-Path -Path $v151Validator -PathType Leaf) {
    & $v151Validator -RootPath $RootPath
    if ($LASTEXITCODE -ne 0) {
        Add-Fail "v1.5.1 final E2E acceptance validation failed (scripts/validate-v151-e2e.ps1)"
    } else {
        Add-Pass "v1.5.1 final E2E acceptance validation passed (scripts/validate-v151-e2e.ps1)"
    }
}

$v152Validator = Join-Path $PSScriptRoot 'validate-v152-gui.ps1'
if (Test-Path -Path $v152Validator -PathType Leaf) {
    & $v152Validator -RootPath $RootPath
    if ($LASTEXITCODE -ne 0) {
        Add-Fail "v1.5.2 visual installer & activation validation failed (scripts/validate-v152-gui.ps1)"
    } else {
        Add-Pass "v1.5.2 visual installer & activation validation passed (scripts/validate-v152-gui.ps1)"
    }
}

Write-Host ""
Write-Host "Summary: $($script:Failures.Count) failure(s), $($script:Warnings.Count) warning(s)." -ForegroundColor Cyan

if ($script:Failures.Count -gt 0) {
    exit 1
}
exit 0
