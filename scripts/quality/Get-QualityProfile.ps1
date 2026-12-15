<#
.SYNOPSIS
    Read-only Testing, Security & Quality Profile scanner for Phase 11.
.DESCRIPTION
    Discovers ecosystems, test frameworks, test directories/files, coverage configs,
    CI/CD providers, lockfiles (presence and path only, without reading bodies),
    SAST/DAST/SCA/secret-scanning configs, SBOM/provenance configs, dependency audit
    configs, and quality-gate configs.
    Reuses .engineering/memory-index.json when present (supporting PSObject.Properties
    map schema and defensive array fallback); otherwise performs a bounded filesystem scan.
    Strictly read-only, executes zero external binaries, makes zero network calls,
    never exposes secret values, and is Windows PowerShell 5.1 compatible.
#>

[CmdletBinding()]
param(
    [string]$TargetPath = '',
    [int]$TopK = 10,
    [int]$MaxFiles = 250,
    [int]$MaxFileBytes = 262144,
    [switch]$AsJson
)

Set-StrictMode -Version Latest
$ErrorActionPreference = 'Stop'

$stopwatch = [System.Diagnostics.Stopwatch]::StartNew()

if ([string]::IsNullOrWhiteSpace($TargetPath)) {
    $TargetPath = (Get-Location).Path
}
if ($TopK -lt 1) { $TopK = 1 }
if ($MaxFiles -lt 1) { $MaxFiles = 1 }
if ($MaxFileBytes -lt 1024) { $MaxFileBytes = 1024 }

$limitations = New-Object System.Collections.Generic.List[string]
$warnings = New-Object System.Collections.Generic.List[string]
$inaccessiblePaths = New-Object System.Collections.Generic.List[string]

function New-EmptyResult {
    param(
        [string]$RepoRoot,
        [string]$ProjectName,
        [string[]]$Limits,
        [string[]]$Warns,
        [string[]]$Inaccessible,
        [int]$DurationMs
    )
    return [ordered]@{
        project_identity       = [ordered]@{
            name               = $ProjectName
            repository_root    = $RepoRoot
        }
        discovery_source       = 'none'
        detected_ecosystems    = @()
        test_frameworks        = @()
        test_directories       = @()
        test_files             = @()
        coverage_configs       = @()
        ci_providers           = @()
        lockfiles              = @()
        security_tools         = @()
        sast_dast_sca_configs  = @()
        sbom_provenance        = @()
        dependency_audit       = @()
        quality_gates          = @()
        evidence_classification = [ordered]@{
            overall_state      = 'UNVERIFIED'
            executed_scanners  = $false
            lockfile_bodies_read = $false
            notes              = 'Static discovery only; configured tools have not been executed.'
        }
        scan_stats             = [ordered]@{
            files_inspected    = 0
            files_skipped      = 0
            bytes_inspected    = 0
            duration_ms        = $DurationMs
            bounded            = $true
            truncated          = $false
            max_files          = $MaxFiles
            max_file_bytes     = $MaxFileBytes
            top_k              = $TopK
        }
        inaccessible_paths     = $Inaccessible
        warnings               = $Warns
        limitations            = $Limits
    }
}

if (-not (Test-Path -LiteralPath $TargetPath -PathType Container)) {
    $limitations.Add("TargetPath does not exist or is not a directory: $TargetPath") | Out-Null
    $stopwatch.Stop()
    $empty = New-EmptyResult -RepoRoot $TargetPath -ProjectName '' -Limits $limitations.ToArray() -Warns @() -Inaccessible @() -DurationMs ([int]$stopwatch.ElapsedMilliseconds)
    if ($AsJson) {
        $empty | ConvertTo-Json -Depth 7
    } else {
        Write-Host "Quality Profile: TargetPath not found ($TargetPath)" -ForegroundColor Yellow
    }
    exit 0
}

$resolvedRoot = (Resolve-Path -LiteralPath $TargetPath).Path
$projectName = Split-Path -Leaf $resolvedRoot

$excludedDirNames = @{
    '.git'          = $true
    'node_modules'  = $true
    'dist'          = $true
    'build'         = $true
    'target'        = $true
    'bin'           = $true
    'obj'           = $true
    'out'           = $true
    '.next'         = $true
    '.nuxt'         = $true
    '.output'       = $true
    'coverage'      = $true
    '.cache'        = $true
    '.gravitas'     = $true
    '.engineering'  = $true
    '__pycache__'   = $true
    '.venv'         = $true
    'venv'          = $true
    '.gradle'       = $true
    '.m2'           = $true
    'vendor'        = $true
    '.terraform'    = $true
    '.pytest_cache' = $true
    '.tox'          = $true
    '.mypy_cache'   = $true
    '.ruff_cache'   = $true
}

$lockfileNames = @{
    'package-lock.json'  = 'npm'
    'pnpm-lock.yaml'     = 'pnpm'
    'yarn.lock'          = 'yarn'
    'bun.lockb'          = 'bun'
    'poetry.lock'        = 'poetry'
    'uv.lock'            = 'uv'
    'pipfile.lock'       = 'pipenv'
    'go.sum'             = 'go'
    'cargo.lock'         = 'cargo'
    'packages.lock.json' = 'nuget'
    'gemfile.lock'       = 'bundler'
    'composer.lock'      = 'composer'
    'gradle.lockfile'    = 'gradle'
}

$binaryExtensions = @{
    '.exe' = $true; '.dll' = $true; '.so' = $true; '.dylib' = $true; '.bin' = $true
    '.jar' = $true; '.war' = $true; '.ear' = $true; '.class' = $true; '.pyc' = $true
    '.png' = $true; '.jpg' = $true; '.jpeg' = $true; '.gif' = $true; '.ico' = $true
    '.webp' = $true; '.woff' = $true; '.woff2' = $true; '.ttf' = $true; '.eot' = $true
    '.zip' = $true; '.tar' = $true; '.gz' = $true; '.7z' = $true; '.pdf' = $true
    '.lockb' = $true
}

function Test-IsSecretFile {
    param([string]$RelPath, [string]$FileName)
    $lowerName = $FileName.ToLowerInvariant()
    $lowerPath = $RelPath.ToLowerInvariant()
    if ($lowerName -eq '.env' -or $lowerName.StartsWith('.env.')) {
        if ($lowerName -eq '.env.example' -or $lowerName -eq '.env.sample' -or $lowerName -eq '.env.template') {
            return $false
        }
        return $true
    }
    $ext = [System.IO.Path]::GetExtension($lowerName)
    if ($ext -in @('.pem', '.key', '.pfx', '.p12', '.jks', '.keystore', '.kdbx')) { return $true }
    if ($lowerName -match '^(id_rsa|id_ed25519|id_ecdsa|credentials(\..*)?|secrets?(\..*)?|\.npmrc|\.pypirc|\.netrc)$') {
        if ($lowerName -eq '.npmrc') {
            # .npmrc can be a legitimate registry config; we allow checking its path for dependency_audit without exposing tokens
            return $false
        }
        return $true
    }
    if ($lowerPath -match '(^|/)secrets?(/|$)') { return $true }
    return $false
}

function Test-HasExcludedSegment {
    param([string]$RelPath)
    $parts = $RelPath -split '/'
    for ($i = 0; $i -lt ($parts.Count - 1); $i++) {
        if ($excludedDirNames.ContainsKey($parts[$i].ToLowerInvariant())) {
            return $true
        }
    }
    return $false
}

function Get-RelativeUnixPath {
    param([string]$BasePath, [string]$FullPath)
    $baseNorm = $BasePath.TrimEnd('\', '/')
    if ($FullPath.StartsWith($baseNorm, [System.StringComparison]::OrdinalIgnoreCase)) {
        $rel = $FullPath.Substring($baseNorm.Length).TrimStart('\', '/')
        return ($rel -replace '\\', '/')
    }
    return ($FullPath -replace '\\', '/')
}

# Collections with deduplication
$seenSignals = @{}
$ecosystems = New-Object System.Collections.Generic.List[string]
$testFrameworks = New-Object System.Collections.Generic.List[object]
$testDirs = New-Object System.Collections.Generic.List[string]
$testFiles = New-Object System.Collections.Generic.List[string]
$coverageConfigs = New-Object System.Collections.Generic.List[object]
$ciProviders = New-Object System.Collections.Generic.List[object]
$lockfiles = New-Object System.Collections.Generic.List[object]
$securityTools = New-Object System.Collections.Generic.List[object]
$sastDastSca = New-Object System.Collections.Generic.List[object]
$sbomProvenance = New-Object System.Collections.Generic.List[object]
$dependencyAudit = New-Object System.Collections.Generic.List[object]
$qualityGates = New-Object System.Collections.Generic.List[object]

function Add-UniqueString {
    param([System.Collections.Generic.List[string]]$List, [string]$Value)
    if (-not [string]::IsNullOrWhiteSpace($Value) -and -not $List.Contains($Value)) {
        $List.Add($Value) | Out-Null
    }
}

function Add-Signal {
    param(
        [System.Collections.Generic.List[object]]$List,
        [string]$Category,
        [string]$Name,
        [string]$Path,
        [string]$EvidenceState = 'STATIC_ONLY',
        [string]$SignalType = 'config_presence'
    )
    $key = "$Category::$Name::$Path"
    if (-not $seenSignals.ContainsKey($key)) {
        $seenSignals[$key] = $true
        $List.Add([ordered]@{
            name           = $Name
            path           = $Path
            evidence_state = $EvidenceState
            signal_type    = $SignalType
        }) | Out-Null
    }
}

function Read-SafeTextBounded {
    param([string]$FullPath, [long]$FileLength)
    if ($FileLength -gt $MaxFileBytes) {
        return $null
    }
    try {
        return [System.IO.File]::ReadAllText($FullPath, [System.Text.Encoding]::UTF8)
    } catch [System.UnauthorizedAccessException] {
        $inaccessiblePaths.Add((Get-RelativeUnixPath -BasePath $resolvedRoot -FullPath $FullPath)) | Out-Null
        return $null
    } catch [System.IO.IOException] {
        $inaccessiblePaths.Add((Get-RelativeUnixPath -BasePath $resolvedRoot -FullPath $FullPath)) | Out-Null
        return $null
    }
}

# Step 1: Discover candidate paths (Memory Index first, then bounded FS scan)
$discoverySource = 'filesystem_scan'
$candidateRelPaths = New-Object System.Collections.Generic.List[string]
$filesSkipped = 0
$truncated = $false

$memIndexPath = Join-Path $resolvedRoot '.engineering\memory-index.json'
$usedMemoryIndex = $false

if (Test-Path -LiteralPath $memIndexPath -PathType Leaf) {
    try {
        $rawMem = [System.IO.File]::ReadAllText($memIndexPath, [System.Text.Encoding]::UTF8)
        if (-not [string]::IsNullOrWhiteSpace($rawMem)) {
            $memObj = $rawMem | ConvertFrom-Json
            if ($null -ne $memObj) {
                $extracted = New-Object System.Collections.Generic.List[string]
                $filesProp = $memObj.PSObject.Properties['files']
                $entriesProp = $memObj.PSObject.Properties['entries']
                $targetProp = $null
                if ($null -ne $filesProp -and $null -ne $filesProp.Value) {
                    $targetProp = $filesProp.Value
                } elseif ($null -ne $entriesProp -and $null -ne $entriesProp.Value) {
                    $targetProp = $entriesProp.Value
                }

                if ($null -ne $targetProp) {
                    if ($targetProp -is [System.Array]) {
                        foreach ($item in $targetProp) {
                            if ($item -is [string]) {
                                $extracted.Add(($item -replace '\\', '/')) | Out-Null
                            } elseif ($null -ne $item.PSObject.Properties['path']) {
                                $stProp = $item.PSObject.Properties['status']
                                if ($null -ne $stProp -and [string]$stProp.Value -eq 'deleted') { continue }
                                $extracted.Add(([string]$item.path -replace '\\', '/')) | Out-Null
                            }
                        }
                    } else {
                        # Actual map/object schema using PSObject.Properties
                        foreach ($prop in $targetProp.PSObject.Properties) {
                            if (-not [string]::IsNullOrWhiteSpace($prop.Name)) {
                                if ($null -ne $prop.Value -and $null -ne $prop.Value.PSObject.Properties['status'] -and [string]$prop.Value.status -eq 'deleted') {
                                    continue
                                }
                                $extracted.Add(($prop.Name -replace '\\', '/')) | Out-Null
                            }
                        }
                    }
                }

                if ($extracted.Count -gt 0) {
                    $usedMemoryIndex = $true
                    $discoverySource = 'memory_index'
                    foreach ($ep in ($extracted | Sort-Object -Unique)) {
                        if (-not (Test-HasExcludedSegment -RelPath $ep)) {
                            $candidateRelPaths.Add($ep) | Out-Null
                        }
                    }
                } else {
                    $warnings.Add('Memory index present but contained no file entries; falling back to filesystem scan.') | Out-Null
                }
            }
        } else {
            $warnings.Add('Memory index is empty; falling back to filesystem scan.') | Out-Null
        }
    } catch {
        $warnings.Add("Malformed memory index (.engineering/memory-index.json); falling back to filesystem scan: $($_.Exception.Message)") | Out-Null
    }
}

if (-not $usedMemoryIndex) {
    $dirQueue = New-Object System.Collections.Generic.Queue[string]
    $dirQueue.Enqueue($resolvedRoot)

    while ($dirQueue.Count -gt 0 -and $candidateRelPaths.Count -lt $MaxFiles) {
        $currDir = $dirQueue.Dequeue()
        try {
            $subDirs = @(Get-ChildItem -LiteralPath $currDir -Directory -Force -ErrorAction Stop | Sort-Object Name)
            foreach ($sd in $subDirs) {
                if (($sd.Attributes -band [System.IO.FileAttributes]::ReparsePoint) -ne 0) {
                    $filesSkipped++
                    continue
                }
                if ($excludedDirNames.ContainsKey($sd.Name.ToLowerInvariant())) {
                    continue
                }
                $relDir = Get-RelativeUnixPath -BasePath $resolvedRoot -FullPath $sd.FullName
                if ($sd.Name -match '^(tests?|__tests__|specs?|e2e)$') {
                    Add-UniqueString -List $testDirs -Value $relDir
                }
                $dirQueue.Enqueue($sd.FullName)
            }

            $filesInDir = @(Get-ChildItem -LiteralPath $currDir -File -Force -ErrorAction Stop | Sort-Object Name)
            foreach ($f in $filesInDir) {
                if ($candidateRelPaths.Count -ge $MaxFiles) {
                    $truncated = $true
                    $filesSkipped++
                    break
                }
                $relFile = Get-RelativeUnixPath -BasePath $resolvedRoot -FullPath $f.FullName
                $candidateRelPaths.Add($relFile) | Out-Null
            }
        } catch [System.UnauthorizedAccessException] {
            $inaccessiblePaths.Add((Get-RelativeUnixPath -BasePath $resolvedRoot -FullPath $currDir)) | Out-Null
        } catch [System.IO.IOException] {
            $inaccessiblePaths.Add((Get-RelativeUnixPath -BasePath $resolvedRoot -FullPath $currDir)) | Out-Null
        }
    }
    if ($dirQueue.Count -gt 0) {
        $truncated = $true
    }
}

# Step 2: Inspect bounded candidate files (strictly read-only, no lockfile body reads, no secret exposure)
$filesInspected = 0
$bytesInspected = 0

$sortedCandidates = @($candidateRelPaths | Sort-Object -Unique)
foreach ($rel in $sortedCandidates) {
    if ($filesInspected -ge $MaxFiles) {
        $truncated = $true
        $filesSkipped++
        continue
    }

    # Enforce root path containment (reject rooted paths and '..' traversal)
    if ([System.IO.Path]::IsPathRooted($rel) -or @($rel -split '/' | Where-Object { $_ -eq '..' }).Count -gt 0) {
        $filesSkipped++
        continue
    }
    $winRel = $rel -replace '/', '\'
    $full = [System.IO.Path]::GetFullPath((Join-Path $resolvedRoot $winRel))
    $rootPrefix = $resolvedRoot.TrimEnd('\') + '\'
    if (-not $full.StartsWith($rootPrefix, [System.StringComparison]::OrdinalIgnoreCase)) {
        $filesSkipped++
        continue
    }
    if (-not (Test-Path -LiteralPath $full -PathType Leaf)) {
        $filesSkipped++
        continue
    }

    $fileName = [System.IO.Path]::GetFileName($full)
    $lowerName = $fileName.ToLowerInvariant()
    $lowerRel = $rel.ToLowerInvariant()
    $ext = [System.IO.Path]::GetExtension($lowerName)

    # Track test directories from memory-index paths too
    $parentRel = ($rel -replace '/[^/]+$', '')
    if ($parentRel -ne $rel -and $parentRel -match '(^|/)(tests?|__tests__|specs?|e2e)$') {
        Add-UniqueString -List $testDirs -Value $parentRel
    }

    # Secret file exclusion
    if (Test-IsSecretFile -RelPath $rel -FileName $fileName) {
        $filesSkipped++
        $warnings.Add("Excluded sensitive/secret file from content inspection: $rel") | Out-Null
        continue
    }

    # Lockfile presence & path ONLY (never read lockfile bodies)
    if ($lockfileNames.ContainsKey($lowerName)) {
        $eco = $lockfileNames[$lowerName]
        Add-Signal -List $lockfiles -Category 'lockfile' -Name $eco -Path $rel -EvidenceState 'UNVERIFIED' -SignalType 'lockfile_presence'
        $filesInspected++
        continue
    }

    # Binary extension skip
    if ($binaryExtensions.ContainsKey($ext)) {
        $filesSkipped++
        continue
    }

    $fileInfo = $null
    try {
        $fileInfo = Get-Item -LiteralPath $full -Force -ErrorAction Stop
        if (($fileInfo.Attributes -band [System.IO.FileAttributes]::ReparsePoint) -ne 0) {
            $filesSkipped++
            continue
        }
    } catch {
        $inaccessiblePaths.Add($rel) | Out-Null
        $filesSkipped++
        continue
    }

    $filesInspected++

    # Test file detection by path/name
    if ($lowerName -match '\.(test|spec)\.(js|jsx|ts|tsx|mjs|cjs)$' -or
        $lowerName -match '^test_.*\.py$' -or
        $lowerName -match '_test\.py$' -or
        $lowerName -match '_test\.go$' -or
        $lowerName -match 'test(s)?\.java$' -or
        $lowerName -match 'test(s)?\.cs$' -or
        $lowerName -match '\.tests\.ps1$') {
        Add-UniqueString -List $testFiles -Value $rel
    }

    # Ecosystem manifests
    if ($lowerName -eq 'package.json') {
        Add-UniqueString -List $ecosystems -Value 'nodejs'
        $raw = Read-SafeTextBounded -FullPath $full -FileLength $fileInfo.Length
        if ($null -ne $raw) {
            $bytesInspected += $fileInfo.Length
            try {
                $pkg = $raw | ConvertFrom-Json
                $depMap = @{}
                foreach ($section in @('dependencies', 'devDependencies', 'peerDependencies')) {
                    $pSec = $pkg.PSObject.Properties[$section]
                    if ($null -ne $pSec -and $null -ne $pSec.Value) {
                        foreach ($dp in $pSec.Value.PSObject.Properties) {
                            $depMap[$dp.Name.ToLowerInvariant()] = $true
                        }
                    }
                }
                if ($depMap.ContainsKey('vitest')) { Add-Signal -List $testFrameworks -Category 'test_framework' -Name 'vitest' -Path $rel -EvidenceState 'STATIC_ONLY' -SignalType 'manifest_dependency' }
                if ($depMap.ContainsKey('jest')) { Add-Signal -List $testFrameworks -Category 'test_framework' -Name 'jest' -Path $rel -EvidenceState 'STATIC_ONLY' -SignalType 'manifest_dependency' }
                if ($depMap.ContainsKey('@playwright/test') -or $depMap.ContainsKey('playwright')) { Add-Signal -List $testFrameworks -Category 'test_framework' -Name 'playwright' -Path $rel -EvidenceState 'STATIC_ONLY' -SignalType 'manifest_dependency' }
                if ($depMap.ContainsKey('cypress')) { Add-Signal -List $testFrameworks -Category 'test_framework' -Name 'cypress' -Path $rel -EvidenceState 'STATIC_ONLY' -SignalType 'manifest_dependency' }
                if ($depMap.ContainsKey('mocha')) { Add-Signal -List $testFrameworks -Category 'test_framework' -Name 'mocha' -Path $rel -EvidenceState 'STATIC_ONLY' -SignalType 'manifest_dependency' }
                if ($depMap.ContainsKey('@stryker-mutator/core')) { Add-Signal -List $testFrameworks -Category 'test_framework' -Name 'stryker' -Path $rel -EvidenceState 'STATIC_ONLY' -SignalType 'manifest_dependency' }
                if ($depMap.ContainsKey('eslint')) { Add-Signal -List $qualityGates -Category 'quality_gate' -Name 'eslint' -Path $rel -EvidenceState 'STATIC_ONLY' -SignalType 'manifest_dependency' }
                if ($depMap.ContainsKey('c8') -or $depMap.ContainsKey('nyc')) { Add-Signal -List $coverageConfigs -Category 'coverage' -Name 'c8/nyc' -Path $rel -EvidenceState 'STATIC_ONLY' -SignalType 'manifest_dependency' }
            } catch {
                $warnings.Add("Malformed JSON in $rel; skipped dependency parsing.") | Out-Null
            }
        } else {
            $limitations.Add("Skipped reading oversized file ($($fileInfo.Length) bytes > $MaxFileBytes): $rel") | Out-Null
        }
        continue
    }

    if ($lowerName -in @('pyproject.toml', 'setup.cfg', 'pytest.ini', 'requirements.txt', 'requirements-dev.txt')) {
        Add-UniqueString -List $ecosystems -Value 'python'
        $raw = Read-SafeTextBounded -FullPath $full -FileLength $fileInfo.Length
        if ($null -ne $raw) {
            $bytesInspected += $fileInfo.Length
            if ($lowerName -eq 'pytest.ini' -or $raw -match '\[tool\.pytest' -or $raw -match '(?m)^pytest\b') {
                Add-Signal -List $testFrameworks -Category 'test_framework' -Name 'pytest' -Path $rel -EvidenceState 'STATIC_ONLY'
            }
            if ($raw -match '\[tool\.coverage' -or $raw -match '(?m)^coverage\b') {
                Add-Signal -List $coverageConfigs -Category 'coverage' -Name 'coverage.py' -Path $rel -EvidenceState 'STATIC_ONLY'
            }
            if ($raw -match '\[tool\.ruff' -or $raw -match '(?m)^ruff\b') {
                Add-Signal -List $securityTools -Category 'security_tool' -Name 'ruff' -Path $rel -EvidenceState 'STATIC_ONLY'
            }
            if ($raw -match '\[tool\.bandit' -or $raw -match '(?m)^bandit\b') {
                Add-Signal -List $sastDastSca -Category 'sast' -Name 'bandit' -Path $rel -EvidenceState 'STATIC_ONLY'
            }
            if ($raw -match '(?m)^(pip-audit|safety)\b') {
                Add-Signal -List $dependencyAudit -Category 'dependency_audit' -Name 'pip-audit' -Path $rel -EvidenceState 'STATIC_ONLY'
            }
            if ($raw -match '(?m)^schemathesis\b') {
                Add-Signal -List $testFrameworks -Category 'test_framework' -Name 'schemathesis' -Path $rel -EvidenceState 'STATIC_ONLY'
            }
        }
        continue
    }

    if ($lowerName -eq 'pom.xml') {
        Add-UniqueString -List $ecosystems -Value 'java-maven'
        $raw = Read-SafeTextBounded -FullPath $full -FileLength $fileInfo.Length
        if ($null -ne $raw) {
            $bytesInspected += $fileInfo.Length
            if ($raw -match 'junit-jupiter|junit') { Add-Signal -List $testFrameworks -Category 'test_framework' -Name 'junit' -Path $rel -EvidenceState 'STATIC_ONLY' }
            if ($raw -match 'jacoco') { Add-Signal -List $coverageConfigs -Category 'coverage' -Name 'jacoco' -Path $rel -EvidenceState 'STATIC_ONLY' }
            if ($raw -match 'owasp|dependency-check') { Add-Signal -List $dependencyAudit -Category 'dependency_audit' -Name 'owasp-dependency-check' -Path $rel -EvidenceState 'STATIC_ONLY' }
            if ($raw -match 'cyclonedx') { Add-Signal -List $sbomProvenance -Category 'sbom' -Name 'cyclonedx' -Path $rel -EvidenceState 'STATIC_ONLY' }
        }
        continue
    }

    if ($lowerName -in @('build.gradle', 'build.gradle.kts', 'settings.gradle', 'settings.gradle.kts')) {
        Add-UniqueString -List $ecosystems -Value 'gradle'
        $raw = Read-SafeTextBounded -FullPath $full -FileLength $fileInfo.Length
        if ($null -ne $raw) {
            $bytesInspected += $fileInfo.Length
            if ($raw -match 'junit|useJUnitPlatform') { Add-Signal -List $testFrameworks -Category 'test_framework' -Name 'junit' -Path $rel -EvidenceState 'STATIC_ONLY' }
            if ($raw -match 'jacoco') { Add-Signal -List $coverageConfigs -Category 'coverage' -Name 'jacoco' -Path $rel -EvidenceState 'STATIC_ONLY' }
        }
        continue
    }

    if ($lowerName -eq 'go.mod') {
        Add-UniqueString -List $ecosystems -Value 'go'
        Add-Signal -List $testFrameworks -Category 'test_framework' -Name 'go-test' -Path $rel -EvidenceState 'STATIC_ONLY'
        continue
    }

    if ($ext -in @('.csproj', '.sln', '.fsproj')) {
        Add-UniqueString -List $ecosystems -Value 'dotnet'
        $raw = Read-SafeTextBounded -FullPath $full -FileLength $fileInfo.Length
        if ($null -ne $raw) {
            $bytesInspected += $fileInfo.Length
            if ($raw -match 'xunit') { Add-Signal -List $testFrameworks -Category 'test_framework' -Name 'xunit' -Path $rel -EvidenceState 'STATIC_ONLY' }
            if ($raw -match 'nunit') { Add-Signal -List $testFrameworks -Category 'test_framework' -Name 'nunit' -Path $rel -EvidenceState 'STATIC_ONLY' }
            if ($raw -match 'MSTest') { Add-Signal -List $testFrameworks -Category 'test_framework' -Name 'mstest' -Path $rel -EvidenceState 'STATIC_ONLY' }
            if ($raw -match 'coverlet') { Add-Signal -List $coverageConfigs -Category 'coverage' -Name 'coverlet' -Path $rel -EvidenceState 'STATIC_ONLY' }
        }
        continue
    }

    if ($lowerName -eq 'cargo.toml') {
        Add-UniqueString -List $ecosystems -Value 'rust'
        Add-Signal -List $testFrameworks -Category 'test_framework' -Name 'cargo-test' -Path $rel -EvidenceState 'STATIC_ONLY'
        continue
    }

    # Test framework dedicated configs
    if ($lowerName -match '^vitest\.config\.(js|ts|mjs|mts|cjs|cts)$') {
        Add-Signal -List $testFrameworks -Category 'test_framework' -Name 'vitest' -Path $rel -EvidenceState 'STATIC_ONLY'
        continue
    }
    if ($lowerName -match '^jest\.config\.(js|ts|mjs|cjs|json)$') {
        Add-Signal -List $testFrameworks -Category 'test_framework' -Name 'jest' -Path $rel -EvidenceState 'STATIC_ONLY'
        continue
    }
    if ($lowerName -match '^playwright\.config\.(js|ts|mjs)$') {
        Add-Signal -List $testFrameworks -Category 'test_framework' -Name 'playwright' -Path $rel -EvidenceState 'STATIC_ONLY'
        continue
    }
    if ($lowerName -match '^cypress\.config\.(js|ts|mjs|cjs)$') {
        Add-Signal -List $testFrameworks -Category 'test_framework' -Name 'cypress' -Path $rel -EvidenceState 'STATIC_ONLY'
        continue
    }
    if ($lowerName -match '^stryker\.conf(ig)?\.(js|mjs|cjs|json)$') {
        Add-Signal -List $testFrameworks -Category 'test_framework' -Name 'stryker' -Path $rel -EvidenceState 'STATIC_ONLY'
        continue
    }

    # Coverage dedicated configs
    if ($lowerName -in @('.coveragerc', 'codecov.yml', '.codecov.yml', '.nycrc', '.nycrc.json', 'c8.config.json')) {
        Add-Signal -List $coverageConfigs -Category 'coverage' -Name $lowerName.TrimStart('.') -Path $rel -EvidenceState 'STATIC_ONLY'
        continue
    }

    # CI/CD providers
    if ($lowerRel -match '^\.github/workflows/.*\.ya?ml$') {
        Add-Signal -List $ciProviders -Category 'ci_provider' -Name 'github-actions' -Path $rel -EvidenceState 'STATIC_ONLY'
        $raw = Read-SafeTextBounded -FullPath $full -FileLength $fileInfo.Length
        if ($null -ne $raw) {
            $bytesInspected += $fileInfo.Length
            if ($raw -match 'codeql') { Add-Signal -List $sastDastSca -Category 'sast' -Name 'codeql' -Path $rel -EvidenceState 'STATIC_ONLY' }
            if ($raw -match 'trivy') { Add-Signal -List $sastDastSca -Category 'sca_container' -Name 'trivy' -Path $rel -EvidenceState 'STATIC_ONLY' }
            if ($raw -match 'cosign') { Add-Signal -List $sbomProvenance -Category 'signing' -Name 'cosign' -Path $rel -EvidenceState 'STATIC_ONLY' }
            if ($raw -match 'slsa') { Add-Signal -List $sbomProvenance -Category 'provenance' -Name 'slsa' -Path $rel -EvidenceState 'STATIC_ONLY' }
            if ($raw -match 'syft|cyclonedx|spdx') { Add-Signal -List $sbomProvenance -Category 'sbom' -Name 'sbom-workflow' -Path $rel -EvidenceState 'STATIC_ONLY' }
        }
        continue
    }
    if ($lowerName -eq '.gitlab-ci.yml') {
        Add-Signal -List $ciProviders -Category 'ci_provider' -Name 'gitlab-ci' -Path $rel -EvidenceState 'STATIC_ONLY'
        continue
    }
    if ($lowerName -eq 'jenkinsfile') {
        Add-Signal -List $ciProviders -Category 'ci_provider' -Name 'jenkins' -Path $rel -EvidenceState 'STATIC_ONLY'
        continue
    }
    if ($lowerName -eq 'azure-pipelines.yml' -or $lowerRel -match '^\.azure-pipelines/.*\.ya?ml$') {
        Add-Signal -List $ciProviders -Category 'ci_provider' -Name 'azure-pipelines' -Path $rel -EvidenceState 'STATIC_ONLY'
        continue
    }
    if ($lowerRel -match '^\.buildkite/pipeline\.ya?ml$') {
        Add-Signal -List $ciProviders -Category 'ci_provider' -Name 'buildkite' -Path $rel -EvidenceState 'STATIC_ONLY'
        continue
    }

    # Security, SAST/DAST/SCA, SBOM, Dependency Audit, and Quality Gate configs
    if ($lowerName -in @('.semgrep.yml', '.semgrep.yaml')) {
        Add-Signal -List $sastDastSca -Category 'sast' -Name 'semgrep' -Path $rel -EvidenceState 'STATIC_ONLY'
        continue
    }
    if ($lowerName -in @('.bandit', '.bandit.yml', 'bandit.yaml')) {
        Add-Signal -List $sastDastSca -Category 'sast' -Name 'bandit' -Path $rel -EvidenceState 'STATIC_ONLY'
        continue
    }
    if ($lowerName -in @('ruff.toml', '.ruff.toml')) {
        Add-Signal -List $securityTools -Category 'security_tool' -Name 'ruff' -Path $rel -EvidenceState 'STATIC_ONLY'
        continue
    }
    if ($lowerName -eq '.gitleaks.toml') {
        Add-Signal -List $securityTools -Category 'secret_scanner' -Name 'gitleaks' -Path $rel -EvidenceState 'STATIC_ONLY'
        continue
    }
    if ($lowerName -in @('trivy.yaml', '.trivy.yaml', '.trivyignore')) {
        Add-Signal -List $sastDastSca -Category 'sca_container' -Name 'trivy' -Path $rel -EvidenceState 'STATIC_ONLY'
        continue
    }
    if ($lowerName -in @('.checkov.yml', '.checkov.yaml')) {
        Add-Signal -List $sastDastSca -Category 'iac_scan' -Name 'checkov' -Path $rel -EvidenceState 'STATIC_ONLY'
        continue
    }
    if ($lowerName -eq 'osv-scanner.toml') {
        Add-Signal -List $sastDastSca -Category 'sca' -Name 'osv-scanner' -Path $rel -EvidenceState 'STATIC_ONLY'
        continue
    }
    if ($lowerName -in @('.grype.yaml', '.grype.yml')) {
        Add-Signal -List $sastDastSca -Category 'sca' -Name 'grype' -Path $rel -EvidenceState 'STATIC_ONLY'
        continue
    }
    if ($lowerName -in @('.syft.yaml', '.syft.yml')) {
        Add-Signal -List $sbomProvenance -Category 'sbom' -Name 'syft' -Path $rel -EvidenceState 'STATIC_ONLY'
        continue
    }
    if ($lowerName -match '(cyclonedx|sbom).*\.json$' -or $lowerName -match '\.spdx(\.json)?$') {
        Add-Signal -List $sbomProvenance -Category 'sbom' -Name 'sbom-artifact' -Path $rel -EvidenceState 'STATIC_ONLY'
        continue
    }
    if ($lowerName -in @('dependabot.yml', 'dependabot.yaml', 'renovate.json', '.renovaterc', '.renovaterc.json', '.snyk', 'deny.toml', 'audit.toml', '.npmrc')) {
        Add-Signal -List $dependencyAudit -Category 'dependency_audit' -Name $lowerName.TrimStart('.') -Path $rel -EvidenceState 'STATIC_ONLY'
        continue
    }
    if ($lowerName -in @('sonar-project.properties', '.pre-commit-config.yaml', 'qodana.yaml', '.codeclimate.yml')) {
        Add-Signal -List $qualityGates -Category 'quality_gate' -Name $lowerName -Path $rel -EvidenceState 'STATIC_ONLY'
        continue
    }
}

$stopwatch.Stop()

function Sort-Bounded {
    param([object[]]$Items, [int]$Limit)
    if ($null -eq $Items -or $Items.Count -eq 0) { return ,([object[]]@()) }
    $sorted = @($Items | Sort-Object { $_.name }, { $_.path })
    if ($sorted.Count -gt $Limit) {
        return ,([object[]]@($sorted[0..($Limit - 1)]))
    }
    return ,([object[]]$sorted)
}

function Sort-BoundedStrings {
    param([string[]]$Items, [int]$Limit)
    if ($null -eq $Items -or $Items.Count -eq 0) { return ,([string[]]@()) }
    $sorted = @($Items | Sort-Object -Unique)
    if ($sorted.Count -gt $Limit) {
        return ,([string[]]@($sorted[0..($Limit - 1)]))
    }
    return ,([string[]]$sorted)
}

$hasStaticSignals = (
    $testFrameworks.Count -gt 0 -or
    $coverageConfigs.Count -gt 0 -or
    $ciProviders.Count -gt 0 -or
    $securityTools.Count -gt 0 -or
    $sastDastSca.Count -gt 0 -or
    $sbomProvenance.Count -gt 0 -or
    $dependencyAudit.Count -gt 0 -or
    $qualityGates.Count -gt 0
)
$overallState = if ($hasStaticSignals) { 'STATIC_ONLY' } else { 'UNVERIFIED' }

$result = [ordered]@{
    project_identity        = [ordered]@{
        name                = $projectName
        repository_root     = $resolvedRoot
    }
    discovery_source        = $discoverySource
    detected_ecosystems     = Sort-BoundedStrings -Items $ecosystems.ToArray() -Limit $TopK
    test_frameworks         = Sort-Bounded -Items $testFrameworks.ToArray() -Limit $TopK
    test_directories        = Sort-BoundedStrings -Items $testDirs.ToArray() -Limit $TopK
    test_files              = Sort-BoundedStrings -Items $testFiles.ToArray() -Limit $TopK
    coverage_configs        = Sort-Bounded -Items $coverageConfigs.ToArray() -Limit $TopK
    ci_providers            = Sort-Bounded -Items $ciProviders.ToArray() -Limit $TopK
    lockfiles               = Sort-Bounded -Items $lockfiles.ToArray() -Limit $TopK
    security_tools          = Sort-Bounded -Items $securityTools.ToArray() -Limit $TopK
    sast_dast_sca_configs   = Sort-Bounded -Items $sastDastSca.ToArray() -Limit $TopK
    sbom_provenance         = Sort-Bounded -Items $sbomProvenance.ToArray() -Limit $TopK
    dependency_audit        = Sort-Bounded -Items $dependencyAudit.ToArray() -Limit $TopK
    quality_gates           = Sort-Bounded -Items $qualityGates.ToArray() -Limit $TopK
    evidence_classification = [ordered]@{
        overall_state       = $overallState
        executed_scanners   = $false
        lockfile_bodies_read = $false
        notes               = 'Static discovery only; configured tools have not been executed and lockfile bodies were not read.'
    }
    scan_stats              = [ordered]@{
        files_inspected     = $filesInspected
        files_skipped       = $filesSkipped
        bytes_inspected     = $bytesInspected
        duration_ms         = [int]$stopwatch.ElapsedMilliseconds
        bounded             = $true
        truncated           = $truncated
        max_files           = $MaxFiles
        max_file_bytes      = $MaxFileBytes
        top_k               = $TopK
    }
    inaccessible_paths      = Sort-BoundedStrings -Items $inaccessiblePaths.ToArray() -Limit $TopK
    warnings                = @($warnings.ToArray() | Select-Object -Unique)
    limitations             = @($limitations.ToArray() | Select-Object -Unique)
}

if ($AsJson) {
    $result | ConvertTo-Json -Depth 7
} else {
    Write-Host "Quality Profile: $projectName ($discoverySource)" -ForegroundColor Cyan
    Write-Host "  Ecosystems: $($result.detected_ecosystems -join ', ')"
    Write-Host "  Test Frameworks: $(($result.test_frameworks | ForEach-Object { $_.name }) -join ', ')"
    Write-Host "  CI Providers: $(($result.ci_providers | ForEach-Object { $_.name }) -join ', ')"
    Write-Host "  Lockfiles: $(($result.lockfiles | ForEach-Object { $_.path }) -join ', ')"
    Write-Host "  Evidence: $($result.evidence_classification.overall_state)"
}

exit 0
