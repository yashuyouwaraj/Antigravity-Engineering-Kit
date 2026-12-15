<#
.SYNOPSIS
    Read-only context footprint measurement and deterministic relevance ranker.
.DESCRIPTION
    Measures exact file counts, bytes, and estimated tokens (ceiling(bytes / 4))
    across kit layers and target repository files. When -Query is provided, ranks
    candidate files deterministically using Phase 5 scoring weights and compares
    unbounded baseline vs. Top-K selection.
    Compatible with Windows PowerShell 5.1 (no external modules).
#>

[CmdletBinding()]
param(
    [string]$TargetPath = '',
    [string]$Query = '',
    [string[]]$ExactPaths = @(),
    [int]$TopK = 5,
    [switch]$AsJson
)

Set-StrictMode -Version Latest
$ErrorActionPreference = 'Stop'

if ([string]::IsNullOrWhiteSpace($TargetPath)) {
    $TargetPath = Split-Path -Parent (Split-Path -Parent $PSScriptRoot)
}
$TargetPath = (Resolve-Path -LiteralPath $TargetPath).Path

function Get-EstTokens {
    param([long]$Bytes)
    return [int][math]::Ceiling($Bytes / 4.0)
}

function Normalize-Rel {
    param([string]$Rel)
    $p = $Rel.Trim() -replace '\\', '/'
    if ($p.StartsWith('./')) { $p = $p.Substring(2) }
    return $p
}

function Measure-Group {
    param([string]$BaseDir, [string]$Filter, [switch]$Recurse)
    if (-not (Test-Path -LiteralPath $BaseDir -PathType Container)) {
        return [ordered]@{ files = 0; bytes = [long]0; est_tokens = 0 }
    }
    $items = if ($Recurse) {
        @(Get-ChildItem -LiteralPath $BaseDir -Filter $Filter -Recurse -File -ErrorAction SilentlyContinue)
    } else {
        @(Get-ChildItem -LiteralPath $BaseDir -Filter $Filter -File -ErrorAction SilentlyContinue)
    }
    $sum = [long]0
    foreach ($it in $items) { $sum += $it.Length }
    return [ordered]@{
        files      = $items.Count
        bytes      = $sum
        est_tokens = (Get-EstTokens -Bytes $sum)
    }
}

# 1. Measure Kit Layers if present
$kitMetrics = [ordered]@{
    rules             = Measure-Group -BaseDir (Join-Path $TargetPath '.agents\rules') -Filter '*.md'
    agents            = Measure-Group -BaseDir (Join-Path $TargetPath '.agents\agents') -Filter '*.md'
    skills            = Measure-Group -BaseDir (Join-Path $TargetPath '.agents\skills') -Filter 'SKILL.md' -Recurse
    core_orchestration = Measure-Group -BaseDir (Join-Path $TargetPath 'core\orchestration') -Filter '*.md'
    core_memory       = Measure-Group -BaseDir (Join-Path $TargetPath 'core\memory') -Filter '*.md'
    core_optimization = Measure-Group -BaseDir (Join-Path $TargetPath 'core\optimization') -Filter '*.md'
}

# 2. Collect candidate repository files (prefer .engineering/memory-index.json if present)
$excludedSegs = @('.git', '.gravitas', '.engineering', 'node_modules', '.venv', 'venv', '__pycache__', 'dist', 'build', 'bin', 'obj', 'project-context')
$binaryExts = @('.exe', '.dll', '.png', '.jpg', '.jpeg', '.gif', '.ico', '.pdf', '.zip', '.gz', '.7z', '.bin', '.dat', '.woff', '.woff2')

$candidates = New-Object System.Collections.Generic.List[object]
$memIndexPath = Join-Path $TargetPath '.engineering\memory-index.json'
$usedIndex = $false

if (Test-Path -LiteralPath $memIndexPath -PathType Leaf) {
    try {
        $idxObj = Get-Content -LiteralPath $memIndexPath -Raw -Encoding UTF8 | ConvertFrom-Json
        if ($null -ne $idxObj.files) {
            foreach ($prop in $idxObj.files.PSObject.Properties) {
                $rel = Normalize-Rel -Rel $prop.Name
                $full = Join-Path $TargetPath ($rel -replace '/', '\')
                if (Test-Path -LiteralPath $full -PathType Leaf) {
                    $candidates.Add([pscustomobject]@{
                        rel  = $rel
                        full = $full
                        size = [long]$prop.Value.size_bytes
                    }) | Out-Null
                }
            }
            $usedIndex = $true
        }
    } catch {
        $usedIndex = $false
    }
}

if (-not $usedIndex) {
    $all = @(Get-ChildItem -LiteralPath $TargetPath -File -Recurse -ErrorAction SilentlyContinue)
    foreach ($f in $all) {
        $rel = Normalize-Rel -Rel ($f.FullName.Substring($TargetPath.Length).TrimStart('\', '/'))
        $segs = $rel -split '/'
        $skip = $false
        foreach ($s in $segs) {
            if ($excludedSegs -contains $s) { $skip = $true; break }
        }
        if ($skip) { continue }
        $ext = $f.Extension.ToLowerInvariant()
        if ($binaryExts -contains $ext) { continue }
        if ($f.Name -match '^\.env(\.|$)' -or $ext -in @('.pem', '.key', '.pfx', '.p12')) { continue }
        $candidates.Add([pscustomobject]@{
            rel  = $rel
            full = $f.FullName
            size = [long]$f.Length
        }) | Out-Null
    }
}

# 3. Git active changes (+20 signal)
$gitModified = New-Object 'System.Collections.Generic.HashSet[string]' ([System.StringComparer]::OrdinalIgnoreCase)
$gitCmd = Get-Command git -ErrorAction SilentlyContinue
if ($null -ne $gitCmd) {
    $prevPref = $ErrorActionPreference
    $ErrorActionPreference = 'Continue'
    $isTree = & git -C $TargetPath rev-parse --is-inside-work-tree 2>$null
    if ($LASTEXITCODE -eq 0 -and ($isTree -join '') -eq 'true') {
        $gs = & git -c core.quotepath=false -C $TargetPath status --porcelain 2>$null
        foreach ($line in $gs) {
            if ($line.Length -gt 3) {
                $p = Normalize-Rel -Rel $line.Substring(3).Trim('"')
                if ($p -match ' -> (.+)$') { $p = Normalize-Rel -Rel $Matches[1] }
                [void]$gitModified.Add($p)
            }
        }
    }
    $ErrorActionPreference = $prevPref
}

# 4. Deterministic Relevance Scoring
$tokens = @()
if (-not [string]::IsNullOrWhiteSpace($Query)) {
    $tokens = @($Query.ToLowerInvariant() -split '[^a-z0-9_\-\.]+' | Where-Object { $_.Length -ge 2 })
}
$exactSet = New-Object 'System.Collections.Generic.HashSet[string]' ([System.StringComparer]::OrdinalIgnoreCase)
foreach ($ep in $ExactPaths) {
    if (-not [string]::IsNullOrWhiteSpace($ep)) {
        [void]$exactSet.Add((Normalize-Rel -Rel $ep))
    }
}

$scored = New-Object System.Collections.Generic.List[object]
$baselineBytes = [long]0
foreach ($c in $candidates) {
    $baselineBytes += $c.size
    $score = 0
    $relLower = $c.rel.ToLowerInvariant()

    if ($exactSet.Contains($c.rel)) { $score += 100 }

    $pathMatched = $false
    foreach ($t in $tokens) {
        if ($relLower.Contains($t)) { $pathMatched = $true; break }
    }
    if ($pathMatched) { $score += 40 }

    if ($tokens.Count -gt 0 -and $c.size -le 524288) {
        try {
            $raw = [System.IO.File]::ReadAllText($c.full, [System.Text.Encoding]::UTF8).ToLowerInvariant()
            foreach ($t in $tokens) {
                if ($raw.Contains($t)) { $score += 35; break }
            }
        } catch {
            # Ignore unreadable files
        }
    }

    if ($relLower -match '(\.test\.|\.spec\.|test-|validate-)' -and ($pathMatched -or $exactSet.Contains($c.rel))) {
        $score += 25
    }
    if ($gitModified.Contains($c.rel)) { $score += 20 }
    if ($c.rel -eq 'README.md' -or $c.rel -eq '.engineering/architecture.md') { $score += 15 }

    $scored.Add([pscustomobject]@{
        path       = $c.rel
        score      = $score
        bytes      = $c.size
        est_tokens = (Get-EstTokens -Bytes $c.size)
    }) | Out-Null
}

$ranked = @($scored | Sort-Object @{Expression='score'; Descending=$true}, @{Expression='path'; Descending=$false})
$k = [math]::Max(1, [math]::Min($TopK, $ranked.Count))
$selected = if ($ranked.Count -gt 0) { @($ranked[0..($k - 1)]) } else { @() }

$selectedBytes = [long]0
foreach ($s in $selected) { $selectedBytes += $s.bytes }

$baselineEst = Get-EstTokens -Bytes $baselineBytes
$selectedEst = Get-EstTokens -Bytes $selectedBytes
$reductionPct = if ($baselineBytes -gt 0) { [math]::Round((($baselineBytes - $selectedBytes) / [double]$baselineBytes) * 100.0, 2) } else { 0.0 }

$result = [ordered]@{
    target_path         = $TargetPath
    used_memory_index   = $usedIndex
    telemetry_note      = 'Measured: files, bytes. Estimated: tokens = ceiling(bytes / 4.0).'
    kit_layers          = $kitMetrics
    baseline_full_repo  = [ordered]@{
        files      = $candidates.Count
        bytes      = $baselineBytes
        est_tokens = $baselineEst
    }
    optimized_top_k     = [ordered]@{
        k                = $selected.Count
        bytes            = $selectedBytes
        est_tokens       = $selectedEst
        byte_reduction_pct = $reductionPct
        selected         = $selected
    }
}

if ($AsJson) {
    $result | ConvertTo-Json -Depth 6
} else {
    Write-Host "=== Antigravity Context Measurement & Ranking ===" -ForegroundColor Cyan
    Write-Host "Target: $TargetPath (Index reused: $usedIndex)"
    Write-Host "Note: $($result.telemetry_note)"
    foreach ($layer in $kitMetrics.Keys) {
        $m = $kitMetrics[$layer]
        if ($m.files -gt 0) {
            Write-Host ("  {0,-20}: {1,2} files | {2,6} bytes | ~{3,5} est. tokens" -f $layer, $m.files, $m.bytes, $m.est_tokens)
        }
    }
    Write-Host ""
    Write-Host "Baseline (all candidates): $($candidates.Count) files | $baselineBytes bytes | ~$baselineEst est. tokens"
    Write-Host "Optimized (Top-$($selected.Count)):        $($selected.Count) files | $selectedBytes bytes | ~$selectedEst est. tokens ($reductionPct% byte reduction)"
    foreach ($s in $selected) {
        Write-Host ("  [score={0,3}] {1} ({2} bytes, ~{3} est. tokens)" -f $s.score, $s.path, $s.bytes, $s.est_tokens)
    }
}
exit 0
