<#
.SYNOPSIS
    Read-only validator for Phase 7 Reuse-First Engineering.
.DESCRIPTION
    Validates core/reuse/ documentation, Phase 7 skills, Gemini-only compliance,
    PowerShell 5.1 AST syntax, upstream provenance entries, protected project-context/,
    and 12 deterministic temporary-fixture tests (executed in $env:TEMP and cleaned up).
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

$utf8NoBom = New-Object System.Text.UTF8Encoding($false)
function Write-TempFile {
    param([string]$Path, [string]$Content)
    $parent = Split-Path -Parent $Path
    if (-not (Test-Path -LiteralPath $parent -PathType Container)) {
        New-Item -Path $parent -ItemType Directory -Force | Out-Null
    }
    [System.IO.File]::WriteAllText($Path, $Content, $utf8NoBom)
}

function Get-Frontmatter {
    param([string]$FilePath)
    $raw = Get-Content -LiteralPath $FilePath -Raw -Encoding UTF8
    if ($raw -match '(?s)^---\r?\n(.*?)\r?\n---') {
        return $Matches[1]
    }
    return $null
}

function Invoke-GitFixture {
    param([string]$RepoPath, [string[]]$GitArgs)
    $prev = $ErrorActionPreference
    $ErrorActionPreference = 'Continue'
    try {
        $allArgs = @('-C', $RepoPath) + $GitArgs
        $null = & git @allArgs 2>&1
        return $LASTEXITCODE
    } finally {
        $ErrorActionPreference = $prev
    }
}

Write-Host "=== Antigravity Engineering Kit - Reuse-First Validator (Phase 7) ===" -ForegroundColor Cyan
Write-Host "Root: $RootPath"
Write-Host "PowerShell: $($PSVersionTable.PSVersion)"

# 1. Validate core/reuse/ docs (5 files)
$reuseDocs = @(
    'README.md',
    'reuse-discovery-and-ecosystems.md',
    'reuse-decision-engine.md',
    'domain-and-dependency-reuse.md',
    'validation-and-fixtures.md'
)
foreach ($doc in $reuseDocs) {
    $p = Join-Path $RootPath "core\reuse\$doc"
    if (-not (Test-Path -LiteralPath $p -PathType Leaf)) {
        Add-Fail "Missing core/reuse doc: core/reuse/$doc"
    } elseif ((Get-Item -LiteralPath $p).Length -eq 0) {
        Add-Fail "Empty core/reuse doc: core/reuse/$doc"
    } else {
        Add-Pass "Reuse doc exists: core/reuse/$doc"
    }
}

# 2. Validate Phase 7 skills & Gemini-only compliance
$phase7Skills = @('reuse-discovery', 'reuse-evaluation')
$forbiddenModelTerms = @('claude', 'sonnet', 'opus', 'codex', 'openai', 'gpt-')

foreach ($sk in $phase7Skills) {
    $skPath = Join-Path $RootPath ".agents\skills\$sk\SKILL.md"
    if (-not (Test-Path -LiteralPath $skPath -PathType Leaf)) {
        Add-Fail "Missing Phase 7 skill: .agents\skills\$sk\SKILL.md"
        continue
    }
    $fm = Get-Frontmatter -FilePath $skPath
    if ($null -eq $fm -or $fm -notmatch '(?m)^name\s*:' -or $fm -notmatch '(?m)^description\s*:') {
        Add-Fail "Skill $sk missing required name/description frontmatter"
    } else {
        Add-Pass "Phase 7 skill frontmatter OK: $sk"
    }

    $txt = Get-Content -LiteralPath $skPath -Raw -Encoding UTF8
    foreach ($term in $forbiddenModelTerms) {
        if ($txt -match "(?i)\b$term") {
            Add-Fail "Non-Gemini model term '$term' found in skill: $sk"
        }
    }
}
foreach ($doc in $reuseDocs) {
    $p = Join-Path $RootPath "core\reuse\$doc"
    if (Test-Path -LiteralPath $p -PathType Leaf) {
        $txt = Get-Content -LiteralPath $p -Raw -Encoding UTF8
        foreach ($term in $forbiddenModelTerms) {
            if ($txt -match "(?i)\b$term") {
                Add-Fail "Non-Gemini model term '$term' found in core/reuse/$doc"
            }
        }
    }
}
Add-Pass "Gemini-only compliance verified for Phase 7 docs and skills"

# 3. PowerShell 5.1 AST syntax checks for Phase 7 scripts
$scannerPath = Join-Path $RootPath 'scripts\reuse\Find-ReusableAssets.ps1'
$selfPath = Join-Path $RootPath 'scripts\validate-reuse.ps1'
$indexerPath = Join-Path $RootPath 'scripts\memory-tools\Update-EngineeringIndex.ps1'

foreach ($sp in @($scannerPath, $selfPath)) {
    if (-not (Test-Path -LiteralPath $sp -PathType Leaf)) {
        Add-Fail "Missing Phase 7 script: $sp"
        continue
    }
    $tokens = $null
    $parseErrors = $null
    $null = [System.Management.Automation.Language.Parser]::ParseFile($sp, [ref]$tokens, [ref]$parseErrors)
    if ($null -ne $parseErrors -and $parseErrors.Count -gt 0) {
        Add-Fail "PowerShell AST parse errors ($($parseErrors.Count)) in $sp"
    } else {
        Add-Pass "PowerShell 5.1 AST parse OK (0 errors): $([System.IO.Path]::GetFileName($sp))"
    }
}

# 4. Validate upstream-sources.yaml Phase 7 entries
$srcPath = Join-Path $RootPath 'references\upstream-sources.yaml'
if (Test-Path -LiteralPath $srcPath -PathType Leaf) {
    $srcTxt = Get-Content -LiteralPath $srcPath -Raw -Encoding UTF8
    if ($srcTxt -match '(?s)name:\s*reuse-before-build.*?import_status:\s*adapted-in-phase-7') {
        Add-Pass "references/upstream-sources.yaml marks reuse-before-build as adapted-in-phase-7"
    } else {
        Add-Fail "references/upstream-sources.yaml missing reuse-before-build adapted-in-phase-7 status"
    }
    if ($srcTxt -match 'name:\s*jscpd' -and $srcTxt -match 'name:\s*tree-sitter') {
        Add-Pass "references/upstream-sources.yaml records jscpd and tree-sitter dispositions"
    } else {
        Add-Fail "references/upstream-sources.yaml missing jscpd or tree-sitter entries"
    }
}

# 5. Protected rule & project-context checks
$reuseRulePath = Join-Path $RootPath '.agents\rules\reuse-first.md'
if (Test-Path -LiteralPath $reuseRulePath -PathType Leaf) {
    Add-Pass "Preserved always-on rule exists: .agents/rules/reuse-first.md"
} else {
    Add-Fail "Missing preserved rule: .agents/rules/reuse-first.md"
}

$pcDir = Join-Path $RootPath 'project-context'
if (Test-Path -LiteralPath $pcDir -PathType Container) {
    $pcFiles = @(Get-ChildItem -LiteralPath $pcDir -File)
    if ($pcFiles.Count -eq 10) {
        Add-Pass "Protected project-context/ has 10 files"
    } else {
        Add-Warn "project-context/ file count is $($pcFiles.Count) (expected 10)"
    }
}

# 6. Execute 12 deterministic temporary-fixture tests in $env:TEMP
$tempRoot = Join-Path $env:TEMP ("agk-phase7-fixtures-" + [System.Guid]::NewGuid().ToString('N'))
try {
    New-Item -Path $tempRoot -ItemType Directory -Force | Out-Null

    if (-not (Test-Path -LiteralPath $scannerPath -PathType Leaf)) {
        Add-Fail "Cannot run fixture tests: missing $scannerPath"
    } else {
        # --- Test 1: Exact-match utility -> REUSE + determinism + read-only project memory ---
        $fx1 = Join-Path $tempRoot 'fx01-reuse'
        Write-TempFile -Path (Join-Path $fx1 'src\utils\formatCurrency.ts') -Content "export function formatCurrency(amount: number): string { return '$' + amount.toFixed(2); }`n"
        Write-TempFile -Path (Join-Path $fx1 'src\utils\formatCurrency.test.ts') -Content "test('formatCurrency', () => {});`n"
        $regFile = Join-Path $fx1 '.engineering\reusable-assets.md'
        Write-TempFile -Path $regFile -Content "# Reusable Assets`n- formatCurrency`n"
        $regHashBefore = (Get-FileHash -LiteralPath $regFile -Algorithm SHA256).Hash

        $scan1 = (& $scannerPath -TargetPath $fx1 -Query 'formatCurrency' -AsJson | Out-String) | ConvertFrom-Json
        $regHashAfter = (Get-FileHash -LiteralPath $regFile -Algorithm SHA256).Hash
        $dec1a = (& $scannerPath -EvaluateDecision -CandidateName 'formatCurrency' -FunctionalMatch 35 -InterfaceCompatibility 20 -TestConfidence 20 -Maintainability 15 -IntegrationEffort 10 -AsJson | Out-String) | ConvertFrom-Json
        $dec1b = (& $scannerPath -EvaluateDecision -CandidateName 'formatCurrency' -FunctionalMatch 35 -InterfaceCompatibility 20 -TestConfidence 20 -Maintainability 15 -IntegrationEffort 10 -AsJson | Out-String) | ConvertFrom-Json

        $found1 = @($scan1.candidates | Where-Object { $_.path -eq 'src/utils/formatCurrency.ts' }).Count -gt 0
        if ($found1 -and $dec1a.score -eq 100 -and $dec1a.classification -eq 'REUSE' -and $dec1a.score -eq $dec1b.score -and $dec1a.classification -eq $dec1b.classification -and $regHashBefore -eq $regHashAfter -and $scan1.asset_registry_path -eq '.engineering/reusable-assets.md') {
            Add-Pass "Fixture 01: Exact-match utility -> REUSE (score=100, deterministic, read-only memory preserved)"
        } else {
            Add-Fail "Fixture 01 failed: found=$found1 score=$($dec1a.score) class=$($dec1a.classification) regUnchanged=$($regHashBefore -eq $regHashAfter)"
        }

        # --- Test 2: Existing component missing a variant -> EXTEND ---
        $fx2 = Join-Path $tempRoot 'fx02-extend'
        Write-TempFile -Path (Join-Path $fx2 'src\components\Button.tsx') -Content "export function Button({ label }: { label: string }) { return null; }`n"
        $scan2 = (& $scannerPath -TargetPath $fx2 -Query 'Button' -Category 'frontend' -AsJson | Out-String) | ConvertFrom-Json
        $dec2 = (& $scannerPath -EvaluateDecision -CandidateName 'Button' -FunctionalMatch 28 -InterfaceCompatibility 18 -TestConfidence 16 -Maintainability 12 -IntegrationEffort 8 -RequiresExtension -AsJson | Out-String) | ConvertFrom-Json
        $found2 = @($scan2.candidates | Where-Object { $_.path -eq 'src/components/Button.tsx' }).Count -gt 0
        if ($found2 -and $dec2.score -eq 82 -and $dec2.classification -eq 'EXTEND') {
            Add-Pass "Fixture 02: Existing component missing variant -> EXTEND (score=82)"
        } else {
            Add-Fail "Fixture 02 failed: found=$found2 score=$($dec2.score) class=$($dec2.classification)"
        }

        # --- Test 3: Existing service with interface mismatch -> ADAPT ---
        $fx3 = Join-Path $tempRoot 'fx03-adapt'
        Write-TempFile -Path (Join-Path $fx3 'src\services\PaymentGateway.ts') -Content "export class PaymentGateway { charge() {} }`n"
        $scan3 = (& $scannerPath -TargetPath $fx3 -Query 'PaymentGateway' -Category 'backend' -AsJson | Out-String) | ConvertFrom-Json
        $dec3 = (& $scannerPath -EvaluateDecision -CandidateName 'PaymentGateway' -FunctionalMatch 24 -InterfaceCompatibility 8 -TestConfidence 14 -Maintainability 10 -IntegrationEffort 6 -InterfaceMismatch -AdapterFeasible -AsJson | Out-String) | ConvertFrom-Json
        $found3 = @($scan3.candidates | Where-Object { $_.path -eq 'src/services/PaymentGateway.ts' }).Count -gt 0
        if ($found3 -and $dec3.score -eq 62 -and $dec3.classification -eq 'ADAPT') {
            Add-Pass "Fixture 03: Service with interface mismatch -> ADAPT (score=62)"
        } else {
            Add-Fail "Fixture 03 failed: found=$found3 score=$($dec3.score) class=$($dec3.classification)"
        }

        # --- Test 4: No suitable candidate -> BUILD ---
        $fx4 = Join-Path $tempRoot 'fx04-build'
        Write-TempFile -Path (Join-Path $fx4 'src\utils\mathHelper.ts') -Content "export function add(a: number, b: number) { return a + b; }`n"
        $scan4 = (& $scannerPath -TargetPath $fx4 -Query 'InvoicePdfGenerator' -AsJson | Out-String) | ConvertFrom-Json
        $dec4 = (& $scannerPath -EvaluateDecision -CandidateName 'InvoicePdfGenerator' -FunctionalMatch 5 -InterfaceCompatibility 5 -TestConfidence 0 -Maintainability 5 -IntegrationEffort 2 -AsJson | Out-String) | ConvertFrom-Json
        if ($scan4.telemetry.candidate_count -eq 0 -and $dec4.score -eq 17 -and $dec4.classification -eq 'BUILD') {
            Add-Pass "Fixture 04: No suitable candidate -> BUILD (0 candidates, score=17)"
        } else {
            Add-Fail "Fixture 04 failed: count=$($scan4.telemetry.candidate_count) score=$($dec4.score) class=$($dec4.classification)"
        }

        # --- Test 5: Security / License / Compatibility hard gates -> REJECT ---
        $dec5sec = (& $scannerPath -EvaluateDecision -CandidateName 'unsafeEvalUtil' -FunctionalMatch 35 -InterfaceCompatibility 20 -TestConfidence 20 -Maintainability 15 -IntegrationEffort 10 -SecurityFailed -AsJson | Out-String) | ConvertFrom-Json
        $dec5lic = (& $scannerPath -EvaluateDecision -CandidateName 'agplLib' -FunctionalMatch 35 -InterfaceCompatibility 20 -TestConfidence 20 -Maintainability 15 -IntegrationEffort 10 -LicenseFailed -AsJson | Out-String) | ConvertFrom-Json
        $dec5cmp = (& $scannerPath -EvaluateDecision -CandidateName 'posixOnlyTool' -FunctionalMatch 35 -InterfaceCompatibility 20 -TestConfidence 20 -Maintainability 15 -IntegrationEffort 10 -CompatibilityFailed -AsJson | Out-String) | ConvertFrom-Json
        if ($dec5sec.classification -eq 'REJECT' -and $dec5sec.gate_override -eq 'security' -and
            $dec5lic.classification -eq 'REJECT' -and $dec5lic.gate_override -eq 'license' -and
            $dec5cmp.classification -eq 'REJECT' -and $dec5cmp.gate_override -eq 'compatibility') {
            Add-Pass "Fixture 05: Security, license, and compatibility hard gates override 100/100 -> REJECT"
        } else {
            Add-Fail "Fixture 05 failed: sec=$($dec5sec.classification) lic=$($dec5lic.classification) cmp=$($dec5cmp.classification)"
        }

        # --- Test 6: Different bounded context -> never REUSE/EXTEND (BUILD or ADAPT isolation) ---
        $dec6build = (& $scannerPath -EvaluateDecision -CandidateName 'billingCalculateTax' -FunctionalMatch 35 -InterfaceCompatibility 20 -TestConfidence 18 -Maintainability 12 -IntegrationEffort 10 -BoundedContextMismatch -AsJson | Out-String) | ConvertFrom-Json
        $dec6adapt = (& $scannerPath -EvaluateDecision -CandidateName 'billingCalculateTax' -FunctionalMatch 35 -InterfaceCompatibility 20 -TestConfidence 18 -Maintainability 12 -IntegrationEffort 10 -BoundedContextMismatch -AdapterFeasible -AsJson | Out-String) | ConvertFrom-Json
        if ($dec6build.classification -eq 'BUILD' -and $dec6adapt.classification -eq 'ADAPT') {
            Add-Pass "Fixture 06: Bounded-context guard blocks merge (decouple->BUILD, isolate->ADAPT)"
        } else {
            Add-Fail "Fixture 06 failed: build=$($dec6build.classification) adapt=$($dec6adapt.classification)"
        }

        # --- Test 7: Duplicate validation logic detected ---
        $fx7 = Join-Path $tempRoot 'fx07-duplicates'
        Write-TempFile -Path (Join-Path $fx7 'src\auth\emailValidator.ts') -Content "export function validateEmail(v: string) { return v.includes('@'); }`n"
        Write-TempFile -Path (Join-Path $fx7 'src\profile\emailValidator.ts') -Content "export function validateEmail(v: string) { return v.includes('@'); }`n"
        $scan7 = (& $scannerPath -TargetPath $fx7 -Query 'validateEmail' -DetectDuplicates -AsJson | Out-String) | ConvertFrom-Json
        $dupHit = @($scan7.duplicates | Where-Object { $_.symbol -eq 'validateEmail' -and $_.count -eq 2 }).Count -eq 1
        if ($dupHit) {
            Add-Pass "Fixture 07: Duplicate validation logic detected (validateEmail in 2 files)"
        } else {
            Add-Fail "Fixture 07 failed: duplicate symbol validateEmail not detected"
        }

        # --- Test 8: Existing dependency in package.json / pyproject.toml ---
        $fx8 = Join-Path $tempRoot 'fx08-deps'
        Write-TempFile -Path (Join-Path $fx8 'package.json') -Content '{"name":"demo","dependencies":{"zod":"^3.23.0"}}'
        Write-TempFile -Path (Join-Path $fx8 'pyproject.toml') -Content "[project]`ndependencies = [`"pydantic>=2.0`"]`n"
        $scan8a = (& $scannerPath -TargetPath $fx8 -Query 'zod' -Category 'dependency' -AsJson | Out-String) | ConvertFrom-Json
        $scan8b = (& $scannerPath -TargetPath $fx8 -Query 'pydantic' -Category 'dependency' -AsJson | Out-String) | ConvertFrom-Json
        $hitZod = @($scan8a.candidates | Where-Object { $_.dependency_name -eq 'zod' -and $_.path -eq 'package.json' }).Count -eq 1
        $hitPyd = @($scan8b.candidates | Where-Object { $_.dependency_name -eq 'pydantic' -and $_.path -eq 'pyproject.toml' }).Count -eq 1
        if ($hitZod -and $hitPyd) {
            Add-Pass "Fixture 08: Existing dependencies discovered in package.json (zod) and pyproject.toml (pydantic)"
        } else {
            Add-Fail "Fixture 08 failed: hitZod=$hitZod hitPyd=$hitPyd"
        }

        # --- Test 9: Paired test file discovered and preserved ---
        $fx9 = Join-Path $tempRoot 'fx09-paired-tests'
        Write-TempFile -Path (Join-Path $fx9 'src\utils\dateParser.ts') -Content "export function parseIsoDate(s: string) { return new Date(s); }`n"
        Write-TempFile -Path (Join-Path $fx9 'src\utils\dateParser.test.ts') -Content "test('parseIsoDate', () => {});`n"
        $scan9 = (& $scannerPath -TargetPath $fx9 -Query 'dateParser' -AsJson | Out-String) | ConvertFrom-Json
        $dpCand = @($scan9.candidates | Where-Object { $_.path -eq 'src/utils/dateParser.ts' })
        $hasPaired = ($dpCand.Count -eq 1) -and (@($dpCand[0].paired_tests) -contains 'src/utils/dateParser.test.ts')
        if ($hasPaired) {
            Add-Pass "Fixture 09: Paired test file discovered (src/utils/dateParser.test.ts)"
        } else {
            Add-Fail "Fixture 09 failed: paired test not attached to dateParser.ts"
        }

        # --- Test 10: Large-repo fixture respects bounded -TopK ---
        $fx10 = Join-Path $tempRoot 'fx10-topk'
        for ($n = 1; $n -le 40; $n++) {
            $pad = $n.ToString('D2')
            Write-TempFile -Path (Join-Path $fx10 "src\helpers\stringHelper$pad.ts") -Content "export function stringHelper$pad(s: string) { return s.trim(); }`n"
        }
        $scan10 = (& $scannerPath -TargetPath $fx10 -Query 'stringHelper' -TopK 5 -AsJson | Out-String) | ConvertFrom-Json
        if ($scan10.telemetry.candidate_count -eq 5 -and @($scan10.candidates).Count -eq 5) {
            Add-Pass "Fixture 10: Large-repo fixture bounded to TopK=5 (40 files inspected)"
        } else {
            Add-Fail "Fixture 10 failed: candidate_count=$($scan10.telemetry.candidate_count) expected 5"
        }

        # --- Test 11: Incremental file update via Update-EngineeringIndex.ps1 ---
        $fx11 = Join-Path $tempRoot 'fx11-incremental'
        Write-TempFile -Path (Join-Path $fx11 'src\utils\trimText.ts') -Content "export function trimText(s: string) { return s.trim(); }`n"
        $reg11 = Join-Path $fx11 '.engineering\reusable-assets.md'
        Write-TempFile -Path $reg11 -Content "# Reusable Assets`n"
        $null = & $indexerPath -TargetPath $fx11
        Write-TempFile -Path (Join-Path $fx11 'src\utils\slugify.ts') -Content "export function slugify(s: string) { return s.toLowerCase(); }`n"
        $null = & $indexerPath -TargetPath $fx11
        $reg11Before = (Get-FileHash -LiteralPath $reg11 -Algorithm SHA256).Hash
        $scan11 = (& $scannerPath -TargetPath $fx11 -Query 'slugify' -AsJson | Out-String) | ConvertFrom-Json
        $reg11After = (Get-FileHash -LiteralPath $reg11 -Algorithm SHA256).Hash
        $found11 = @($scan11.candidates | Where-Object { $_.path -eq 'src/utils/slugify.ts' }).Count -eq 1
        if ($found11 -and $scan11.index_source -eq 'engineering-memory-index' -and $reg11Before -eq $reg11After) {
            Add-Pass "Fixture 11: Incremental Update-EngineeringIndex.ps1 update discovered via memory-index.json"
        } else {
            Add-Fail "Fixture 11 failed: found=$found11 indexSource=$($scan11.index_source)"
        }

        # --- Test 12: Git rename & delete pruning ---
        $fx12 = Join-Path $tempRoot 'fx12-git-rename-delete'
        New-Item -Path $fx12 -ItemType Directory -Force | Out-Null
        $rcInit = Invoke-GitFixture -RepoPath $fx12 -GitArgs @('init')
        $null = Invoke-GitFixture -RepoPath $fx12 -GitArgs @('config', 'user.email', 'validator@example.local')
        $null = Invoke-GitFixture -RepoPath $fx12 -GitArgs @('config', 'user.name', 'Phase7 Validator')
        Write-TempFile -Path (Join-Path $fx12 'src\utils\legacyToken.ts') -Content "export function parseLegacyToken(s: string) { return s; }`n"
        Write-TempFile -Path (Join-Path $fx12 'src\utils\obsoleteToken.ts') -Content "export function parseObsoleteToken(s: string) { return s; }`n"
        $null = Invoke-GitFixture -RepoPath $fx12 -GitArgs @('add', '.')
        $null = Invoke-GitFixture -RepoPath $fx12 -GitArgs @('commit', '-m', 'Initial fixture')
        $null = & $indexerPath -TargetPath $fx12

        $null = Invoke-GitFixture -RepoPath $fx12 -GitArgs @('mv', 'src/utils/legacyToken.ts', 'src/utils/modernToken.ts')
        $null = Invoke-GitFixture -RepoPath $fx12 -GitArgs @('rm', 'src/utils/obsoleteToken.ts')
        $null = & $indexerPath -TargetPath $fx12

        $scan12 = (& $scannerPath -TargetPath $fx12 -Query 'Token' -AsJson | Out-String) | ConvertFrom-Json
        $paths12 = @($scan12.candidates | ForEach-Object { $_.path })
        $hasModern = $paths12 -contains 'src/utils/modernToken.ts'
        $hasLegacy = $paths12 -contains 'src/utils/legacyToken.ts'
        $hasObsolete = $paths12 -contains 'src/utils/obsoleteToken.ts'
        if ($rcInit -eq 0 -and $scan12.index_source -eq 'engineering-memory-index' -and $hasModern -and -not $hasLegacy -and -not $hasObsolete) {
            Add-Pass "Fixture 12: Git rename/delete pruned stale paths and surfaced src/utils/modernToken.ts"
        } else {
            Add-Fail "Fixture 12 failed: init=$rcInit idx=$($scan12.index_source) modern=$hasModern legacy=$hasLegacy obsolete=$hasObsolete"
        }
    }
} finally {
    if (Test-Path -LiteralPath $tempRoot) {
        Remove-Item -LiteralPath $tempRoot -Recurse -Force -ErrorAction SilentlyContinue
    }
}

Write-Host ""
Write-Host "Summary: $($script:Failures.Count) failure(s), $($script:Warnings.Count) warning(s)." -ForegroundColor Cyan

if ($script:Failures.Count -gt 0) {
    exit 1
}
exit 0
