<#
.SYNOPSIS
    Isolated fixture validator for Phase 11 (Testing, Security & Quality Assurance).
.DESCRIPTION
    Runs 30 isolated temporary fixtures under $env:TEMP against Get-QualityProfile.ps1,
    verifies read-only and zero-external-execution invariants, validates Phase 11 skill
    frontmatter and relative links, and performs Windows PowerShell 5.1 AST validation.
    Never writes fixtures into the workspace and cleans up all temp directories in finally.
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

$scannerPath = Join-Path $RootPath 'scripts\quality\Get-QualityProfile.ps1'
$script:Failures = New-Object System.Collections.Generic.List[string]
$script:Warnings = New-Object System.Collections.Generic.List[string]
$script:PassedFixtures = 0
$script:TotalFixtures = 0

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

function Write-Utf8NoBom {
    param([string]$Path, [string]$Content)
    $dir = Split-Path -Parent $Path
    if (-not (Test-Path -LiteralPath $dir -PathType Container)) {
        New-Item -ItemType Directory -Force -Path $dir | Out-Null
    }
    [System.IO.File]::WriteAllText($Path, $Content, (New-Object System.Text.UTF8Encoding($false)))
}

function Invoke-QualityFixture {
    param(
        [string]$Name,
        [scriptblock]$Setup,
        [scriptblock]$Assert,
        [int]$TopK = 10,
        [int]$MaxFiles = 250,
        [int]$MaxFileBytes = 262144
    )
    $script:TotalFixtures++
    $tempDir = Join-Path $env:TEMP ("ag-quality-fx-" + [System.Guid]::NewGuid().ToString('N'))
    New-Item -ItemType Directory -Force -Path $tempDir | Out-Null
    try {
        & $Setup $tempDir
        $rawJson = & $scannerPath -TargetPath $tempDir -TopK $TopK -MaxFiles $MaxFiles -MaxFileBytes $MaxFileBytes -AsJson
        $jsonText = ($rawJson | Out-String).Trim()
        $obj = $jsonText | ConvertFrom-Json
        $ok = & $Assert $obj $jsonText $tempDir
        if ($ok -eq $true) {
            $script:PassedFixtures++
            Add-Pass "Fixture $($script:TotalFixtures): $Name"
        } else {
            Add-Fail "Fixture $($script:TotalFixtures): $Name (assertion returned false)"
        }
    } catch {
        Add-Fail "Fixture $($script:TotalFixtures): $Name ($($_.Exception.Message))"
    } finally {
        if (Test-Path -LiteralPath $tempDir) {
            Remove-Item -LiteralPath $tempDir -Recurse -Force -ErrorAction SilentlyContinue
        }
        if (Test-Path -LiteralPath $tempDir) {
            Add-Warn "Temp directory cleanup incomplete: $tempDir"
        }
    }
}

Write-Host "=== Phase 11 Quality Validator ===" -ForegroundColor Cyan

if (-not (Test-Path -LiteralPath $scannerPath -PathType Leaf)) {
    Add-Fail "Missing scanner: $scannerPath"
    exit 1
}

# A. Windows PowerShell 5.1 AST validation
$astTargets = @(
    $scannerPath,
    (Join-Path $RootPath 'scripts\validate-quality.ps1'),
    (Join-Path $RootPath 'scripts\validate.ps1')
)
foreach ($t in $astTargets) {
    $tokens = $null
    $parseErrors = $null
    [System.Management.Automation.Language.Parser]::ParseFile($t, [ref]$tokens, [ref]$parseErrors) | Out-Null
    if ($null -ne $parseErrors -and $parseErrors.Count -gt 0) {
        Add-Fail "PS 5.1 AST parse error(s) in ${t}: $($parseErrors.Count)"
    } else {
        Add-Pass "PS 5.1 AST valid: $(Split-Path -Leaf $t)"
    }
}

# B. Phase 11 skill frontmatter & relative link validation
$phase11Skills = @('test-engineering', 'security-engineering', 'supply-chain-security', 'release-quality-gates')
foreach ($sk in $phase11Skills) {
    $skPath = Join-Path $RootPath ".agents\skills\$sk\SKILL.md"
    if (-not (Test-Path -LiteralPath $skPath -PathType Leaf)) {
        Add-Fail "Missing Phase 11 skill: $skPath"
        continue
    }
    $rawSk = [System.IO.File]::ReadAllText($skPath, [System.Text.Encoding]::UTF8)
    if ($rawSk -notmatch '(?s)^---\r?\n(.*?)\r?\n---') {
        Add-Fail "Invalid YAML frontmatter in skill: $sk"
        continue
    }
    $fm = $Matches[1]
    if ($fm -notmatch '(?m)^name\s*:' -or $fm -notmatch '(?m)^description\s*:') {
        Add-Fail "Invalid YAML frontmatter in skill: $sk"
        continue
    }
    $linkMatches = [regex]::Matches($rawSk, '\[[^\]]+\]\((\.\./[^)]+)\)')
    $brokenLinks = 0
    $skDir = Split-Path -Parent $skPath
    foreach ($lm in $linkMatches) {
        $relTarget = $lm.Groups[1].Value -replace '/', '\'
        $resolved = Join-Path $skDir $relTarget
        if (-not (Test-Path -LiteralPath $resolved -PathType Leaf)) {
            Add-Fail "Broken relative link in $sk/SKILL.md -> $($lm.Groups[1].Value)"
            $brokenLinks++
        }
    }
    if ($brokenLinks -eq 0 -and $linkMatches.Count -gt 0) {
        Add-Pass "Skill frontmatter & $($linkMatches.Count) relative link(s) valid: $sk"
    } elseif ($linkMatches.Count -eq 0) {
        Add-Fail "Skill $sk/SKILL.md has no relative core documentation links"
    }
}

# C. 30 Isolated Fixtures under $env:TEMP

# 1. Empty repository
Invoke-QualityFixture -Name 'Empty repository' -Setup { param($d) } -Assert {
    param($o, $j, $d)
    return ($o.discovery_source -eq 'filesystem_scan' -and $o.scan_stats.files_inspected -eq 0 -and @($o.detected_ecosystems).Count -eq 0)
}

# 2. Node.js package manifest
Invoke-QualityFixture -Name 'Node.js package manifest' -Setup {
    param($d)
    Write-Utf8NoBom (Join-Path $d 'package.json') '{"name":"app","devDependencies":{"mocha":"^10.0.0"}}'
} -Assert {
    param($o, $j, $d)
    return (@($o.detected_ecosystems) -contains 'nodejs' -and (@($o.test_frameworks | Where-Object { $_.name -eq 'mocha' }).Count -eq 1))
}

# 3. Python project
Invoke-QualityFixture -Name 'Python project' -Setup {
    param($d)
    Write-Utf8NoBom (Join-Path $d 'pyproject.toml') "[tool.pytest.ini_options]`n[tool.ruff]`n[tool.bandit]`n[tool.coverage.run]"
} -Assert {
    param($o, $j, $d)
    return (@($o.detected_ecosystems) -contains 'python' -and
            (@($o.test_frameworks | Where-Object { $_.name -eq 'pytest' }).Count -eq 1) -and
            (@($o.security_tools | Where-Object { $_.name -eq 'ruff' }).Count -eq 1) -and
            (@($o.sast_dast_sca_configs | Where-Object { $_.name -eq 'bandit' }).Count -eq 1) -and
            (@($o.coverage_configs | Where-Object { $_.name -eq 'coverage.py' }).Count -eq 1))
}

# 4. Java Maven project
Invoke-QualityFixture -Name 'Java Maven project' -Setup {
    param($d)
    Write-Utf8NoBom (Join-Path $d 'pom.xml') '<project><dependencies><dependency><artifactId>junit-jupiter</artifactId></dependency></dependencies><build><plugins><plugin><artifactId>jacoco-maven-plugin</artifactId></plugin></plugins></build></project>'
} -Assert {
    param($o, $j, $d)
    return (@($o.detected_ecosystems) -contains 'java-maven' -and (@($o.test_frameworks | Where-Object { $_.name -eq 'junit' }).Count -eq 1) -and (@($o.coverage_configs | Where-Object { $_.name -eq 'jacoco' }).Count -eq 1))
}

# 5. Gradle project
Invoke-QualityFixture -Name 'Gradle project' -Setup {
    param($d)
    Write-Utf8NoBom (Join-Path $d 'build.gradle') "plugins { id 'jacoco' }`ntest { useJUnitPlatform() }"
} -Assert {
    param($o, $j, $d)
    return (@($o.detected_ecosystems) -contains 'gradle' -and (@($o.test_frameworks | Where-Object { $_.name -eq 'junit' }).Count -eq 1))
}

# 6. Go project
Invoke-QualityFixture -Name 'Go project' -Setup {
    param($d)
    Write-Utf8NoBom (Join-Path $d 'go.mod') "module example.com/app`ngo 1.22"
    Write-Utf8NoBom (Join-Path $d 'pkg\handler_test.go') "package pkg"
} -Assert {
    param($o, $j, $d)
    return (@($o.detected_ecosystems) -contains 'go' -and (@($o.test_frameworks | Where-Object { $_.name -eq 'go-test' }).Count -eq 1) -and (@($o.test_files) -contains 'pkg/handler_test.go'))
}

# 7. .NET project
Invoke-QualityFixture -Name '.NET project' -Setup {
    param($d)
    Write-Utf8NoBom (Join-Path $d 'App.Tests.csproj') '<Project><ItemGroup><PackageReference Include="xunit" /><PackageReference Include="coverlet.collector" /></ItemGroup></Project>'
} -Assert {
    param($o, $j, $d)
    return (@($o.detected_ecosystems) -contains 'dotnet' -and (@($o.test_frameworks | Where-Object { $_.name -eq 'xunit' }).Count -eq 1) -and (@($o.coverage_configs | Where-Object { $_.name -eq 'coverlet' }).Count -eq 1))
}

# 8. Rust project
Invoke-QualityFixture -Name 'Rust project' -Setup {
    param($d)
    Write-Utf8NoBom (Join-Path $d 'Cargo.toml') "[package]`nname = `"app`""
} -Assert {
    param($o, $j, $d)
    return (@($o.detected_ecosystems) -contains 'rust' -and (@($o.test_frameworks | Where-Object { $_.name -eq 'cargo-test' }).Count -eq 1))
}

# 9. Vitest configuration
Invoke-QualityFixture -Name 'Vitest configuration' -Setup {
    param($d)
    Write-Utf8NoBom (Join-Path $d 'vitest.config.ts') 'export default {}'
} -Assert {
    param($o, $j, $d)
    return ((@($o.test_frameworks | Where-Object { $_.name -eq 'vitest' -and $_.evidence_state -eq 'STATIC_ONLY' }).Count -eq 1))
}

# 10. Jest configuration
Invoke-QualityFixture -Name 'Jest configuration' -Setup {
    param($d)
    Write-Utf8NoBom (Join-Path $d 'jest.config.js') 'module.exports = {}'
} -Assert {
    param($o, $j, $d)
    return ((@($o.test_frameworks | Where-Object { $_.name -eq 'jest' }).Count -eq 1))
}

# 11. pytest configuration
Invoke-QualityFixture -Name 'pytest configuration' -Setup {
    param($d)
    Write-Utf8NoBom (Join-Path $d 'pytest.ini') "[pytest]`ntestpaths = tests"
    Write-Utf8NoBom (Join-Path $d 'tests\test_core.py') "def test_ok(): pass"
} -Assert {
    param($o, $j, $d)
    return ((@($o.test_frameworks | Where-Object { $_.name -eq 'pytest' }).Count -eq 1) -and (@($o.test_directories) -contains 'tests') -and (@($o.test_files) -contains 'tests/test_core.py'))
}

# 12. JUnit configuration
Invoke-QualityFixture -Name 'JUnit configuration' -Setup {
    param($d)
    Write-Utf8NoBom (Join-Path $d 'pom.xml') '<project><dependencies><dependency><artifactId>junit</artifactId></dependency></dependencies></project>'
    Write-Utf8NoBom (Join-Path $d 'src\test\java\AppTest.java') 'class AppTest {}'
} -Assert {
    param($o, $j, $d)
    return ((@($o.test_frameworks | Where-Object { $_.name -eq 'junit' }).Count -eq 1) -and (@($o.test_files) -contains 'src/test/java/AppTest.java'))
}

# 13. GitHub Actions configuration
Invoke-QualityFixture -Name 'GitHub Actions configuration' -Setup {
    param($d)
    Write-Utf8NoBom (Join-Path $d '.github\workflows\ci.yml') "name: CI`njobs:`n  sec:`n    steps:`n      - uses: github/codeql-action/analyze@v3`n      - run: cosign verify"
} -Assert {
    param($o, $j, $d)
    return ((@($o.ci_providers | Where-Object { $_.name -eq 'github-actions' }).Count -eq 1) -and
            (@($o.sast_dast_sca_configs | Where-Object { $_.name -eq 'codeql' }).Count -eq 1) -and
            (@($o.sbom_provenance | Where-Object { $_.name -eq 'cosign' }).Count -eq 1))
}

# 14. GitLab CI configuration
Invoke-QualityFixture -Name 'GitLab CI configuration' -Setup {
    param($d)
    Write-Utf8NoBom (Join-Path $d '.gitlab-ci.yml') 'stages: [test]'
} -Assert {
    param($o, $j, $d)
    return ((@($o.ci_providers | Where-Object { $_.name -eq 'gitlab-ci' }).Count -eq 1))
}

# 15. Jenkins configuration
Invoke-QualityFixture -Name 'Jenkins configuration' -Setup {
    param($d)
    Write-Utf8NoBom (Join-Path $d 'Jenkinsfile') 'pipeline { agent any }'
} -Assert {
    param($o, $j, $d)
    return ((@($o.ci_providers | Where-Object { $_.name -eq 'jenkins' }).Count -eq 1))
}

# 16. Azure Pipelines configuration
Invoke-QualityFixture -Name 'Azure Pipelines configuration' -Setup {
    param($d)
    Write-Utf8NoBom (Join-Path $d 'azure-pipelines.yml') 'trigger: [main]'
} -Assert {
    param($o, $j, $d)
    return ((@($o.ci_providers | Where-Object { $_.name -eq 'azure-pipelines' }).Count -eq 1))
}

# 17. Buildkite configuration
Invoke-QualityFixture -Name 'Buildkite configuration' -Setup {
    param($d)
    Write-Utf8NoBom (Join-Path $d '.buildkite\pipeline.yml') 'steps: []'
} -Assert {
    param($o, $j, $d)
    return ((@($o.ci_providers | Where-Object { $_.name -eq 'buildkite' }).Count -eq 1))
}

# 18. Lockfile presence without body reads
Invoke-QualityFixture -Name 'Lockfile presence without body reads' -Setup {
    param($d)
    Write-Utf8NoBom (Join-Path $d 'package-lock.json') 'NOT_VALID_JSON_BODY_SHOULD_NOT_BE_READ'
    Write-Utf8NoBom (Join-Path $d 'Cargo.lock') 'LOCKFILE_BODY_UNREAD'
} -Assert {
    param($o, $j, $d)
    return ($o.evidence_classification.lockfile_bodies_read -eq $false -and
            $o.scan_stats.bytes_inspected -eq 0 -and
            (@($o.lockfiles | Where-Object { $_.path -eq 'package-lock.json' -and $_.evidence_state -eq 'UNVERIFIED' }).Count -eq 1) -and
            (@($o.lockfiles | Where-Object { $_.path -eq 'Cargo.lock' }).Count -eq 1))
}

# 19. Secret-file exclusion
Invoke-QualityFixture -Name 'Secret-file exclusion' -Setup {
    param($d)
    Write-Utf8NoBom (Join-Path $d '.env') 'DB_PASS=supersecret'
    Write-Utf8NoBom (Join-Path $d 'id_rsa') 'PRIVATE KEY'
} -Assert {
    param($o, $j, $d)
    return ($o.scan_stats.files_skipped -ge 2 -and (@($o.warnings | Where-Object { $_ -match 'Excluded sensitive/secret file' }).Count -ge 2))
}

# 20. Secret-value redaction
Invoke-QualityFixture -Name 'Secret-value redaction' -Setup {
    param($d)
    Write-Utf8NoBom (Join-Path $d '.env.local') 'API_KEY=AIzaSyDummySecretValue12345678901234567'
    Write-Utf8NoBom (Join-Path $d 'secrets.json') '{"token":"ghp_DummyToken12345678901234567890"}'
} -Assert {
    param($o, $j, $d)
    return ($j -notmatch 'AIzaSyDummySecretValue' -and $j -notmatch 'ghp_DummyToken')
}

# 21. Malformed JSON handling
Invoke-QualityFixture -Name 'Malformed JSON handling' -Setup {
    param($d)
    Write-Utf8NoBom (Join-Path $d '.engineering\memory-index.json') '{bad json'
    Write-Utf8NoBom (Join-Path $d 'package.json') '{also bad json'
} -Assert {
    param($o, $j, $d)
    return ($o.discovery_source -eq 'filesystem_scan' -and @($o.warnings).Count -ge 2)
}

# 22. Missing memory index
Invoke-QualityFixture -Name 'Missing memory index' -Setup {
    param($d)
    Write-Utf8NoBom (Join-Path $d 'go.mod') 'module example.com/x'
} -Assert {
    param($o, $j, $d)
    return ($o.discovery_source -eq 'filesystem_scan' -and @($o.detected_ecosystems) -contains 'go')
}

# 23. Real memory-index map schema (PSObject.Properties)
Invoke-QualityFixture -Name 'Real memory-index map schema' -Setup {
    param($d)
    Write-Utf8NoBom (Join-Path $d 'package.json') '{"name":"idx-app","devDependencies":{"vitest":"^2.0.0"}}'
    Write-Utf8NoBom (Join-Path $d 'tests\unit.test.ts') 'test("ok", () => {})'
    Write-Utf8NoBom (Join-Path $d '.engineering\memory-index.json') '{"version":1,"files":{"package.json":{"hash":"abc"},"tests/unit.test.ts":{"hash":"def"}}}'
} -Assert {
    param($o, $j, $d)
    return ($o.discovery_source -eq 'memory_index' -and
            (@($o.test_frameworks | Where-Object { $_.name -eq 'vitest' }).Count -eq 1) -and
            (@($o.test_files) -contains 'tests/unit.test.ts'))
}

# 24. Bounded TopK behavior
Invoke-QualityFixture -Name 'Bounded TopK behavior' -TopK 3 -Setup {
    param($d)
    for ($i = 1; $i -le 10; $i++) {
        Write-Utf8NoBom (Join-Path $d "tests\f$i.test.ts") "test('x', () => {})"
    }
} -Assert {
    param($o, $j, $d)
    return (@($o.test_files).Count -le 3 -and $o.scan_stats.top_k -eq 3)
}

# 25. MaxFiles and MaxFileBytes enforcement
Invoke-QualityFixture -Name 'MaxFiles and MaxFileBytes enforcement' -MaxFiles 3 -MaxFileBytes 1024 -Setup {
    param($d)
    Write-Utf8NoBom (Join-Path $d 'package.json') ('{"name":"big","pad":"' + ('x' * 2048) + '"}')
    for ($i = 1; $i -le 6; $i++) {
        Write-Utf8NoBom (Join-Path $d "file$i.txt") 'hello'
    }
} -Assert {
    param($o, $j, $d)
    return ($o.scan_stats.truncated -eq $true -and $o.scan_stats.files_inspected -le 3)
}

# 26. Deterministic repeated execution
Invoke-QualityFixture -Name 'Deterministic repeated execution' -Setup {
    param($d)
    Write-Utf8NoBom (Join-Path $d 'package.json') '{"name":"det","devDependencies":{"jest":"^29.0.0","playwright":"^1.40.0"}}'
    Write-Utf8NoBom (Join-Path $d 'a.test.ts') 'test'
    Write-Utf8NoBom (Join-Path $d 'b.test.ts') 'test'
} -Assert {
    param($o, $j, $d)
    $raw2 = & $scannerPath -TargetPath $d -AsJson
    $o2 = ($raw2 | Out-String).Trim() | ConvertFrom-Json
    $o.scan_stats.duration_ms = 0
    $o2.scan_stats.duration_ms = 0
    return (($o | ConvertTo-Json -Depth 7 -Compress) -eq ($o2 | ConvertTo-Json -Depth 7 -Compress))
}

# 27. Generated-directory exclusion
Invoke-QualityFixture -Name 'Generated-directory exclusion' -Setup {
    param($d)
    Write-Utf8NoBom (Join-Path $d 'node_modules\pkg\package.json') '{"name":"dep","devDependencies":{"jest":"^29.0.0"}}'
    Write-Utf8NoBom (Join-Path $d 'dist\app.test.js') 'ignored'
    Write-Utf8NoBom (Join-Path $d 'build\jest.config.js') 'ignored'
} -Assert {
    param($o, $j, $d)
    return (@($o.detected_ecosystems).Count -eq 0 -and @($o.test_frameworks).Count -eq 0 -and @($o.test_files).Count -eq 0)
}

# 28. Zero external execution invariant
Invoke-QualityFixture -Name 'Zero external execution invariant' -Setup {
    param($d)
    Write-Utf8NoBom (Join-Path $d '.semgrep.yml') 'rules: []'
    Write-Utf8NoBom (Join-Path $d 'trivy.yaml') 'severity: HIGH'
} -Assert {
    param($o, $j, $d)
    $src = [System.IO.File]::ReadAllText($scannerPath, [System.Text.Encoding]::UTF8)
    $forbidden = @(
        'Invoke-Expression', 'Start-Process', 'Invoke-WebRequest', 'Invoke-RestMethod',
        'System.Net.WebClient', 'System.Net.Http.HttpClient', 'System.Diagnostics.Process',
        'Set-Content', 'Out-File', 'Add-Content', 'WriteAllText', 'New-Item', 'Remove-Item'
    )
    foreach ($fb in $forbidden) {
        if ($src -match [regex]::Escape($fb)) { return $false }
    }
    return ($o.evidence_classification.executed_scanners -eq $false -and $o.evidence_classification.overall_state -eq 'STATIC_ONLY')
}

# 29. Read-only target invariant
Invoke-QualityFixture -Name 'Read-only target invariant' -Setup {
    param($d)
    Write-Utf8NoBom (Join-Path $d 'package.json') '{"name":"ro","devDependencies":{"vitest":"^2.0.0"}}'
    Write-Utf8NoBom (Join-Path $d 'package-lock.json') '{"lockfileVersion":3}'
} -Assert {
    param($o, $j, $d)
    $before = @(Get-ChildItem -LiteralPath $d -Recurse -File | ForEach-Object { "$($_.FullName)::$((Get-FileHash -LiteralPath $_.FullName -Algorithm SHA256).Hash)" }) | Sort-Object
    $null = & $scannerPath -TargetPath $d -AsJson
    $after = @(Get-ChildItem -LiteralPath $d -Recurse -File | ForEach-Object { "$($_.FullName)::$((Get-FileHash -LiteralPath $_.FullName -Algorithm SHA256).Hash)" }) | Sort-Object
    return (($before -join '|') -eq ($after -join '|'))
}

# 30. Mixed-stack repository handling
Invoke-QualityFixture -Name 'Mixed-stack repository handling' -Setup {
    param($d)
    Write-Utf8NoBom (Join-Path $d 'package.json') '{"name":"mix","devDependencies":{"vitest":"^2.0.0","eslint":"^9.0.0"}}'
    Write-Utf8NoBom (Join-Path $d 'pyproject.toml') "[tool.pytest.ini_options]`n[tool.ruff]"
    Write-Utf8NoBom (Join-Path $d 'go.mod') 'module example.com/mix'
    Write-Utf8NoBom (Join-Path $d '.github\workflows\ci.yml') "jobs:`n  scan:`n    steps:`n      - run: trivy fs ."
    Write-Utf8NoBom (Join-Path $d '.gitleaks.toml') 'title = "gitleaks"'
    Write-Utf8NoBom (Join-Path $d 'osv-scanner.toml') '[[IgnoredVulns]]'
    Write-Utf8NoBom (Join-Path $d '.syft.yaml') 'output: cyclonedx-json'
    Write-Utf8NoBom (Join-Path $d 'package-lock.json') '{}'
} -Assert {
    param($o, $j, $d)
    return ((@($o.detected_ecosystems) -contains 'nodejs') -and
            (@($o.detected_ecosystems) -contains 'python') -and
            (@($o.detected_ecosystems) -contains 'go') -and
            (@($o.ci_providers | Where-Object { $_.name -eq 'github-actions' }).Count -eq 1) -and
            (@($o.security_tools | Where-Object { $_.name -eq 'gitleaks' }).Count -eq 1) -and
            (@($o.sast_dast_sca_configs | Where-Object { $_.name -eq 'osv-scanner' }).Count -eq 1) -and
            (@($o.sbom_provenance | Where-Object { $_.name -eq 'syft' }).Count -eq 1) -and
            (@($o.lockfiles | Where-Object { $_.path -eq 'package-lock.json' }).Count -eq 1))
}

Write-Host ""
Write-Host "Quality Validator Summary: $($script:PassedFixtures)/$($script:TotalFixtures) fixtures passed, $($script:Failures.Count) failure(s), $($script:Warnings.Count) warning(s)." -ForegroundColor Cyan

if ($script:Failures.Count -gt 0) {
    exit 1
}
exit 0
