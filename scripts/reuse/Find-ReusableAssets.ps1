<#
.SYNOPSIS
    Read-only reuse asset discovery scanner and deterministic reuse decision engine (Phase 7).
.DESCRIPTION
    Reuses .engineering/memory-index.json (when present) as the file-discovery foundation
    without creating a duplicate index or assuming symbol-level AST capabilities.
    Strictly read-only: never modifies .engineering/reusable-assets.md or any project memory.
    Compatible with Windows PowerShell 5.1 (no external modules).
#>

[CmdletBinding()]
param(
    [string]$TargetPath = '',
    [string]$Query = '',
    [ValidateSet('all', 'frontend', 'backend', 'data', 'infra', 'general', 'dependency')]
    [string]$Category = 'all',
    [int]$TopK = 10,
    [switch]$DetectDuplicates,
    [switch]$AsJson,

    # Deterministic Reuse Decision Engine mode
    [switch]$EvaluateDecision,
    [string]$CandidateName = '',
    [int]$FunctionalMatch = 0,
    [int]$InterfaceCompatibility = 0,
    [int]$TestConfidence = 0,
    [int]$Maintainability = 0,
    [int]$IntegrationEffort = 0,
    [switch]$SecurityFailed,
    [switch]$LicenseFailed,
    [switch]$CompatibilityFailed,
    [switch]$BoundedContextMismatch,
    [switch]$RequiresExtension,
    [switch]$InterfaceMismatch,
    [switch]$AdapterFeasible
)

Set-StrictMode -Version Latest
$ErrorActionPreference = 'Stop'

function Clamp-Int {
    param([int]$Value, [int]$Min, [int]$Max)
    if ($Value -lt $Min) { return $Min }
    if ($Value -gt $Max) { return $Max }
    return $Value
}

function Invoke-ReuseDecisionEngine {
    param(
        [string]$CandidateName = '',
        [int]$FunctionalMatch = 0,
        [int]$InterfaceCompatibility = 0,
        [int]$TestConfidence = 0,
        [int]$Maintainability = 0,
        [int]$IntegrationEffort = 0,
        [bool]$SecurityFailed = $false,
        [bool]$LicenseFailed = $false,
        [bool]$CompatibilityFailed = $false,
        [bool]$BoundedContextMismatch = $false,
        [bool]$RequiresExtension = $false,
        [bool]$InterfaceMismatch = $false,
        [bool]$AdapterFeasible = $false
    )

    $f = Clamp-Int -Value $FunctionalMatch -Min 0 -Max 35
    $i = Clamp-Int -Value $InterfaceCompatibility -Min 0 -Max 20
    $t = Clamp-Int -Value $TestConfidence -Min 0 -Max 20
    $m = Clamp-Int -Value $Maintainability -Min 0 -Max 15
    $e = Clamp-Int -Value $IntegrationEffort -Min 0 -Max 10
    $total = $f + $i + $t + $m + $e

    $classification = 'BUILD'
    $gateOverride = 'none'
    $reason = 'No suitable reuse candidate (score below threshold 45).'

    # Hard override gates always take precedence over numerical score
    if ($SecurityFailed) {
        $classification = 'REJECT'
        $gateOverride = 'security'
        $reason = 'Hard gate override: security vulnerability or unsafe pattern detected.'
    } elseif ($LicenseFailed) {
        $classification = 'REJECT'
        $gateOverride = 'license'
        $reason = 'Hard gate override: incompatible or missing license.'
    } elseif ($CompatibilityFailed) {
        $classification = 'REJECT'
        $gateOverride = 'compatibility'
        $reason = 'Hard gate override: runtime, OS, or platform compatibility failure.'
    } elseif ($BoundedContextMismatch) {
        if ($AdapterFeasible -and $total -ge 45) {
            $classification = 'ADAPT'
            $gateOverride = 'bounded-context-isolate'
            $reason = 'Bounded-context guard: direct reuse/extension blocked; wrap behind an isolation adapter.'
        } else {
            $classification = 'BUILD'
            $gateOverride = 'bounded-context-decouple'
            $reason = 'Bounded-context guard: direct reuse/extension blocked; keep domain logic decoupled.'
        }
    } else {
        if ($total -lt 45) {
            $classification = 'BUILD'
            $reason = "Score $total/100 is below 45; build minimal justified implementation."
        } elseif ($InterfaceMismatch) {
            if ($AdapterFeasible) {
                $classification = 'ADAPT'
                $reason = "Interface mismatch detected (score $total/100); wrap with thin adapter/facade."
            } else {
                $classification = 'BUILD'
                $reason = "Interface mismatch cannot be cleanly adapted (score $total/100); build new implementation."
            }
        } elseif ($total -ge 80 -and -not $RequiresExtension) {
            $classification = 'REUSE'
            $reason = "Score $total/100 (>= 80) and all hard gates pass; reuse existing asset as-is."
        } elseif ($total -ge 60) {
            $classification = 'EXTEND'
            $reason = "Score $total/100; extend existing asset with minimal backward-compatible changes."
        } else {
            $classification = 'ADAPT'
            $reason = "Score $total/100 (45-59); adapt existing asset via thin wrapper."
        }
    }

    return [ordered]@{
        candidate      = $CandidateName
        score          = $total
        classification = $classification
        gate_override  = $gateOverride
        reason         = $reason
        breakdown      = [ordered]@{
            functional_match        = $f
            interface_compatibility = $i
            test_confidence         = $t
            maintainability         = $m
            integration_effort      = $e
        }
        gates          = [ordered]@{
            security_failed          = $SecurityFailed
            license_failed           = $LicenseFailed
            compatibility_failed     = $CompatibilityFailed
            bounded_context_mismatch = $BoundedContextMismatch
            requires_extension       = $RequiresExtension
            interface_mismatch       = $InterfaceMismatch
            adapter_feasible         = $AdapterFeasible
        }
    }
}

if ($EvaluateDecision) {
    $decision = Invoke-ReuseDecisionEngine `
        -CandidateName $CandidateName `
        -FunctionalMatch $FunctionalMatch `
        -InterfaceCompatibility $InterfaceCompatibility `
        -TestConfidence $TestConfidence `
        -Maintainability $Maintainability `
        -IntegrationEffort $IntegrationEffort `
        -SecurityFailed ([bool]$SecurityFailed) `
        -LicenseFailed ([bool]$LicenseFailed) `
        -CompatibilityFailed ([bool]$CompatibilityFailed) `
        -BoundedContextMismatch ([bool]$BoundedContextMismatch) `
        -RequiresExtension ([bool]$RequiresExtension) `
        -InterfaceMismatch ([bool]$InterfaceMismatch) `
        -AdapterFeasible ([bool]$AdapterFeasible)

    if ($AsJson) {
        Write-Output ($decision | ConvertTo-Json -Depth 6)
    } else {
        Write-Host "Candidate:      $($decision.candidate)"
        Write-Host "Score:          $($decision.score)/100"
        Write-Host "Classification: $($decision.classification)"
        Write-Host "Gate Override:  $($decision.gate_override)"
        Write-Host "Reason:         $($decision.reason)"
    }
    exit 0
}

if ([string]::IsNullOrWhiteSpace($TargetPath)) {
    $TargetPath = Split-Path -Parent (Split-Path -Parent $PSScriptRoot)
}
$TargetPath = (Resolve-Path -LiteralPath $TargetPath).Path

if ($TopK -lt 1) { $TopK = 1 }

$excludedDirs = @(
    '.git', '.gravitas', '.engineering', 'node_modules', '.venv', 'venv',
    '__pycache__', 'dist', 'build', 'bin', 'obj', 'out', '.next', 'target'
)

$binaryExtensions = @(
    '.exe', '.dll', '.so', '.dylib', '.pdb', '.lib', '.a', '.o', '.obj',
    '.bin', '.dat', '.png', '.jpg', '.jpeg', '.gif', '.bmp', '.ico', '.webp',
    '.svgz', '.pdf', '.zip', '.tar', '.gz', '.7z', '.rar', '.woff', '.woff2',
    '.ttf', '.eot', '.mp3', '.mp4', '.wav', '.avi', '.mov', '.sqlite', '.db',
    '.nupkg', '.whl', '.pyc', '.class', '.jar'
)

function Normalize-RelPath {
    param([string]$RelPath)
    $p = $RelPath.Trim()
    if ($p.StartsWith('.\') -or $p.StartsWith('./')) {
        $p = $p.Substring(2)
    }
    return ($p -replace '\\', '/')
}

function Test-IsExcludedRelPath {
    param([string]$RelPath)
    $norm = Normalize-RelPath -RelPath $RelPath
    $segments = $norm -split '/'
    foreach ($seg in $segments) {
        if ($excludedDirs -contains $seg) { return $true }
    }
    $fileName = $segments[$segments.Length - 1]
    $ext = [System.IO.Path]::GetExtension($fileName).ToLowerInvariant()
    if ($binaryExtensions -contains $ext) { return $true }
    if ($fileName -match '^\.env(\.|$)') { return $true }
    if ($fileName -match '\.(pem|key|pfx|p12|jks|kdbx|keystore|crt|secret|secrets)$') { return $true }
    if ($fileName -match '^id_(rsa|ed25519|ecdsa|dsa)') { return $true }
    if ($fileName -match '^(secrets?|credentials?)\.(json|ya?ml|toml|ini|xml|txt|env|conf)$') { return $true }
    if ($fileName -match '^\.(npmrc|pypirc|netrc|dockercfg)$') { return $true }
    return $false
}

function Get-FileCategory {
    param([string]$RelPath)
    $lower = $RelPath.ToLowerInvariant()
    $fileName = [System.IO.Path]::GetFileName($lower)
    $ext = [System.IO.Path]::GetExtension($lower)

    if ($fileName -in @('package.json', 'pyproject.toml', 'requirements.txt', 'pom.xml', 'build.gradle', 'go.mod', 'cargo.toml')) {
        return 'dependency'
    }
    if ($fileName -match '^dockerfile' -or $fileName -match '^docker-compose' -or $fileName -eq 'jenkinsfile' -or $ext -eq '.tf' -or $lower -match '(^|/)(k8s|charts|\.github/workflows)/') {
        return 'infra'
    }
    if ($fileName -eq 'schema.prisma' -or $ext -eq '.sql' -or $lower -match '(^|/)(migrations|models|entities|prisma)/') {
        return 'data'
    }
    if ($ext -in @('.tsx', '.jsx', '.vue', '.css', '.scss') -or $lower -match '(^|/)(components|hooks|styles|themes|tokens)/') {
        return 'frontend'
    }
    if ($lower -match '(^|/)(services|controllers|routes|api|middleware|handlers)/' -or $ext -in @('.java', '.go', '.py')) {
        return 'backend'
    }
    return 'general'
}

function Test-IsTestFile {
    param([string]$RelPath)
    $lower = $RelPath.ToLowerInvariant()
    $name = [System.IO.Path]::GetFileName($lower)
    if ($name -match '\.(test|spec)\.[a-z0-9]+$') { return $true }
    if ($name -match '^test_.*\.(py|js|ts)$') { return $true }
    if ($name -match '_test\.go$') { return $true }
    if ($name -match '^validate-.*\.ps1$') { return $true }
    if ($lower -match '(^|/)(__tests__|tests|test)/') { return $true }
    return $false
}

function Get-QueryTokens {
    param([string]$Text)
    if ([string]::IsNullOrWhiteSpace($Text)) { return @() }
    $raw = [regex]::Split($Text, '[^A-Za-z0-9]+') | Where-Object { $_.Length -ge 2 }
    $tokens = New-Object System.Collections.Generic.List[string]
    foreach ($r in $raw) {
        $lo = $r.ToLowerInvariant()
        if (-not $tokens.Contains($lo)) {
            $tokens.Add($lo) | Out-Null
        }
    }
    return @($tokens.ToArray())
}

function Get-ExtractedSymbols {
    param([string]$Content)
    $symbols = New-Object System.Collections.Generic.List[string]
    $patterns = @(
        '(?m)^\s*export\s+(?:default\s+)?(?:async\s+)?(?:function|const|class)\s+([A-Za-z_][A-Za-z0-9_]*)',
        '(?m)^\s*(?:async\s+)?function\s+([A-Za-z_][A-Za-z0-9_-]*)',
        '(?m)^\s*def\s+([A-Za-z_][A-Za-z0-9_]*)\s*\(',
        '(?m)^\s*func\s+(?:\([^)]*\)\s*)?([A-Za-z_][A-Za-z0-9_]*)\s*\(',
        '(?m)^\s*(?:public|export)\s+(?:class|interface)\s+([A-Za-z_][A-Za-z0-9_]*)'
    )
    foreach ($pat in $patterns) {
        $matches = [regex]::Matches($Content, $pat)
        foreach ($m in $matches) {
            $sym = $m.Groups[1].Value
            if (-not [string]::IsNullOrWhiteSpace($sym) -and -not $symbols.Contains($sym)) {
                $symbols.Add($sym) | Out-Null
            }
        }
    }
    return @($symbols.ToArray())
}

function Get-ManifestDependencies {
    param([string]$RelPath, [string]$Content)
    $deps = New-Object System.Collections.Generic.List[string]
    $fileName = [System.IO.Path]::GetFileName($RelPath).ToLowerInvariant()

    if ($fileName -eq 'package.json') {
        try {
            $pkg = $Content | ConvertFrom-Json
            foreach ($section in @('dependencies', 'devDependencies', 'peerDependencies')) {
                $prop = $pkg.PSObject.Properties[$section]
                if ($null -ne $prop -and $null -ne $prop.Value) {
                    foreach ($dp in @($prop.Value.PSObject.Properties)) {
                        if (-not $deps.Contains($dp.Name)) {
                            $deps.Add($dp.Name) | Out-Null
                        }
                    }
                }
            }
        } catch {
            # Ignore malformed JSON in read-only scan
        }
    } elseif ($fileName -eq 'pyproject.toml') {
        $matches = [regex]::Matches($Content, '"([A-Za-z0-9_.-]+)(?:[>=<!~\s\[][^"]*)?"')
        foreach ($m in $matches) {
            $d = $m.Groups[1].Value
            if ($d.Length -ge 2 -and -not $deps.Contains($d)) {
                $deps.Add($d) | Out-Null
            }
        }
    } elseif ($fileName -eq 'requirements.txt') {
        foreach ($line in ($Content -split "`r?`n")) {
            $trim = $line.Trim()
            if ($trim -eq '' -or $trim.StartsWith('#')) { continue }
            if ($trim -match '^([A-Za-z0-9_.-]+)') {
                $d = $Matches[1]
                if (-not $deps.Contains($d)) { $deps.Add($d) | Out-Null }
            }
        }
    } elseif ($fileName -eq 'go.mod') {
        $matches = [regex]::Matches($Content, '(?m)^\s*([a-zA-Z0-9._-]+/[a-zA-Z0-9._/-]+)\s+v[0-9]')
        foreach ($m in $matches) {
            $d = $m.Groups[1].Value
            if (-not $deps.Contains($d)) { $deps.Add($d) | Out-Null }
        }
    }
    return @($deps.ToArray())
}

# 1. Check canonical and legacy reusable-assets registry path (read-only)
$canonicalRegistry = Join-Path $TargetPath '.engineering\reusable-assets.md'
$legacyRegistry = Join-Path $TargetPath '.engineering\REUSABLE_ASSETS.md'
$assetRegistryPath = $null
if (Test-Path -LiteralPath $canonicalRegistry -PathType Leaf) {
    $assetRegistryPath = '.engineering/reusable-assets.md'
} elseif (Test-Path -LiteralPath $legacyRegistry -PathType Leaf) {
    $assetRegistryPath = '.engineering/REUSABLE_ASSETS.md'
}

# 2. Load file inventory from .engineering/memory-index.json (single index foundation) or fallback scan
$indexPath = Join-Path $TargetPath '.engineering\memory-index.json'
$indexSource = 'filesystem-scan'
$indexedFiles = New-Object System.Collections.Generic.List[string]

if (Test-Path -LiteralPath $indexPath -PathType Leaf) {
    try {
        $idxObj = Get-Content -LiteralPath $indexPath -Raw -Encoding UTF8 | ConvertFrom-Json
        if ($null -ne $idxObj.files) {
            $indexSource = 'engineering-memory-index'
            foreach ($prop in @($idxObj.files.PSObject.Properties)) {
                $rel = Normalize-RelPath -RelPath $prop.Name
                $st = ''
                if ($null -ne $prop.Value.PSObject.Properties['status']) {
                    $st = [string]$prop.Value.status
                }
                if ($st -eq 'deleted') { continue }
                if (Test-IsExcludedRelPath -RelPath $rel) { continue }
                $full = Join-Path $TargetPath ($rel -replace '/', '\')
                if (Test-Path -LiteralPath $full -PathType Leaf) {
                    $indexedFiles.Add($rel) | Out-Null
                }
            }
        }
    } catch {
        $indexSource = 'filesystem-scan'
        $indexedFiles.Clear()
    }
}

if ($indexSource -eq 'filesystem-scan') {
    $rootPrefix = $TargetPath.TrimEnd('\') + '\'
    $allFiles = @(Get-ChildItem -LiteralPath $TargetPath -Recurse -File -ErrorAction SilentlyContinue)
    foreach ($fi in $allFiles) {
        if (-not $fi.FullName.StartsWith($rootPrefix, [System.StringComparison]::OrdinalIgnoreCase)) { continue }
        $rel = Normalize-RelPath -RelPath $fi.FullName.Substring($rootPrefix.Length)
        if (Test-IsExcludedRelPath -RelPath $rel) { continue }
        if ($fi.Length -gt (512 * 1024)) { continue }
        $indexedFiles.Add($rel) | Out-Null
    }
}

$sortedFiles = @($indexedFiles.ToArray() | Sort-Object)
$testFiles = @($sortedFiles | Where-Object { Test-IsTestFile -RelPath $_ })
$queryTokens = @(Get-QueryTokens -Text $Query)
$queryLower = $Query.Trim().ToLowerInvariant()

$filesInspected = 0
$bytesInspected = [long]0
$candidates = New-Object System.Collections.Generic.List[object]
$symbolLocations = @{}

foreach ($rel in $sortedFiles) {
    $full = Join-Path $TargetPath ($rel -replace '/', '\')
    $cat = Get-FileCategory -RelPath $rel
    $isTest = Test-IsTestFile -RelPath $rel

    if ($Category -ne 'all' -and $cat -ne $Category) {
        continue
    }

    $content = ''
    try {
        $fi = Get-Item -LiteralPath $full -ErrorAction Stop
        if ($fi.Length -gt (512 * 1024)) { continue }
        $content = [System.IO.File]::ReadAllText($full, [System.Text.Encoding]::UTF8)
        $filesInspected++
        $bytesInspected += $fi.Length
    } catch {
        continue
    }

    $symbols = @(Get-ExtractedSymbols -Content $content)
    if ($DetectDuplicates -and -not $isTest -and $cat -ne 'dependency') {
        foreach ($sym in $symbols) {
            if (-not $symbolLocations.ContainsKey($sym)) {
                $symbolLocations[$sym] = New-Object System.Collections.Generic.List[string]
            }
            if (-not $symbolLocations[$sym].Contains($rel)) {
                $symbolLocations[$sym].Add($rel) | Out-Null
            }
        }
    }

    # Dependency manifest handling
    if ($cat -eq 'dependency') {
        $deps = @(Get-ManifestDependencies -RelPath $rel -Content $content)
        foreach ($dep in $deps) {
            $depLower = $dep.ToLowerInvariant()
            $score = 0
            if ([string]::IsNullOrWhiteSpace($queryLower)) {
                $score = 30
            } elseif ($depLower -eq $queryLower) {
                $score = 100
            } elseif ($depLower.Contains($queryLower)) {
                $score = 70
            } else {
                foreach ($tk in $queryTokens) {
                    if ($depLower.Contains($tk)) { $score += 40 }
                }
            }
            if ($score -gt 0) {
                $candidates.Add([ordered]@{
                    path            = $rel
                    category        = 'dependency'
                    dependency_name = $dep
                    relevance_score = $score
                    matched_symbols = @($dep)
                    paired_tests    = @()
                    is_test         = $false
                }) | Out-Null
            }
        }
        continue
    }

    # Source file scoring
    $relLower = $rel.ToLowerInvariant()
    $stemLower = [System.IO.Path]::GetFileNameWithoutExtension($relLower)
    $contentLower = $content.ToLowerInvariant()

    $score = 0
    $matchedSymbols = New-Object System.Collections.Generic.List[string]

    if ([string]::IsNullOrWhiteSpace($queryLower)) {
        if ($symbols.Count -gt 0) {
            $score = 20
        }
    } else {
        if ($stemLower -eq $queryLower) {
            $score += 100
        }
        foreach ($tk in $queryTokens) {
            if ($relLower.Contains($tk)) {
                $score += 40
            }
            if ($contentLower.Contains($tk)) {
                $score += 35
            }
        }
        foreach ($sym in $symbols) {
            $symLower = $sym.ToLowerInvariant()
            $hit = ($symLower -eq $queryLower) -or $symLower.Contains($queryLower)
            if (-not $hit) {
                foreach ($tk in $queryTokens) {
                    if ($symLower.Contains($tk)) { $hit = $true; break }
                }
            }
            if ($hit) {
                $score += 35
                $matchedSymbols.Add($sym) | Out-Null
            }
        }
    }

    if ($score -le 0) { continue }

    # Discover paired test files
    $paired = New-Object System.Collections.Generic.List[string]
    if (-not $isTest -and $stemLower.Length -ge 2) {
        foreach ($tf in $testFiles) {
            $tfName = [System.IO.Path]::GetFileName($tf).ToLowerInvariant()
            if ($tfName -match "^$([regex]::Escape($stemLower))\.(test|spec)\." -or
                $tfName -match "^test_$([regex]::Escape($stemLower))\." -or
                $tfName -match "^$([regex]::Escape($stemLower))_test\." -or
                $tfName -match "^validate-$([regex]::Escape($stemLower))\.ps1$") {
                $paired.Add($tf) | Out-Null
            }
        }
        if ($paired.Count -gt 0) {
            $score += 25
        }
    }

    if ($indexSource -eq 'engineering-memory-index') {
        $score += 10
    }

    $candidates.Add([ordered]@{
        path            = $rel
        category        = $cat
        dependency_name = $null
        relevance_score = $score
        matched_symbols = @($matchedSymbols.ToArray())
        paired_tests    = @($paired.ToArray() | Sort-Object)
        is_test         = $isTest
    }) | Out-Null
}

# Deterministic sort: descending relevance_score, ascending path
$ranked = @($candidates.ToArray() | Sort-Object -Property @{ Expression = { -1 * [int]$_.relevance_score } }, @{ Expression = { [string]$_.path } })
if ($ranked.Count -gt $TopK) {
    $ranked = @($ranked[0..($TopK - 1)])
}

$duplicates = New-Object System.Collections.Generic.List[object]
if ($DetectDuplicates) {
    foreach ($sym in ($symbolLocations.Keys | Sort-Object)) {
        $locs = @($symbolLocations[$sym].ToArray() | Sort-Object)
        if ($locs.Count -ge 2) {
            $duplicates.Add([ordered]@{
                symbol = $sym
                count  = $locs.Count
                files  = $locs
            }) | Out-Null
        }
    }
}

$estTokens = [math]::Ceiling($bytesInspected / 4.0)

$result = [ordered]@{
    target_path         = $TargetPath
    query               = $Query
    category            = $Category
    top_k               = $TopK
    index_source        = $indexSource
    asset_registry_path = $assetRegistryPath
    read_only           = $true
    telemetry           = [ordered]@{
        files_inspected  = $filesInspected
        bytes_inspected  = $bytesInspected
        estimated_tokens = $estTokens
        candidate_count  = $ranked.Count
    }
    candidates          = $ranked
    duplicates          = @($duplicates.ToArray())
}

if ($AsJson) {
    Write-Output ($result | ConvertTo-Json -Depth 6)
} else {
    Write-Host "=== Reuse Asset Discovery (Read-Only) ===" -ForegroundColor Cyan
    Write-Host "Target: $TargetPath | Index: $indexSource | Query: '$Query' | Category: $Category | TopK: $TopK"
    if ($null -ne $assetRegistryPath) {
        Write-Host "Asset Registry: $assetRegistryPath"
    }
    Write-Host "Telemetry: $filesInspected files, $bytesInspected bytes (~$estTokens est. tokens), $($ranked.Count) candidate(s)"
    foreach ($c in $ranked) {
        $label = if ($null -ne $c.dependency_name) { "$($c.path) [dep: $($c.dependency_name)]" } else { $c.path }
        $testsInfo = if ($c.paired_tests.Count -gt 0) { " | tests: $($c.paired_tests -join ', ')" } else { '' }
        Write-Host ("  [{0,3}] ({1}) {2}{3}" -f $c.relevance_score, $c.category, $label, $testsInfo)
    }
    if ($DetectDuplicates) {
        Write-Host "Duplicate Symbols: $($duplicates.Count)"
        foreach ($d in $duplicates) {
            Write-Host "  - $($d.symbol) ($($d.count) files): $($d.files -join ', ')"
        }
    }
}
exit 0
