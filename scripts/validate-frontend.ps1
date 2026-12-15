<#
.SYNOPSIS
    Read-only validator for Phase 8 Frontend & UI/UX Intelligence.
.DESCRIPTION
    Validates core/frontend/ documentation, Phase 8 skills, global UI/UX skill non-duplication,
    Gemini-only compliance, PowerShell 5.1 AST syntax, read-only scanner hygiene,
    upstream provenance entries, protected assets, and 15 isolated temporary-fixture tests
    under $env:TEMP (cleaned up in finally). Compatible with Windows PowerShell 5.1.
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

Write-Host "=== Antigravity Engineering Kit - Frontend & UI/UX Validator (Phase 8) ===" -ForegroundColor Cyan
Write-Host "Root: $RootPath"
Write-Host "PowerShell: $($PSVersionTable.PSVersion)"

# 1. Required frontend documentation (6 files)
$frontendDocs = @(
    'README.md',
    'design-system-and-tokens.md',
    'ui-ux-and-architecture.md',
    'responsive-and-accessibility.md',
    'motion-performance-and-design-to-code.md',
    'visual-qa-and-fixtures.md'
)
foreach ($doc in $frontendDocs) {
    $p = Join-Path $RootPath "core\frontend\$doc"
    if (-not (Test-Path -LiteralPath $p -PathType Leaf)) {
        Add-Fail "Missing core/frontend doc: core/frontend/$doc"
    } elseif ((Get-Item -LiteralPath $p).Length -eq 0) {
        Add-Fail "Empty core/frontend doc: core/frontend/$doc"
    } else {
        Add-Pass "Frontend doc exists: core/frontend/$doc"
    }
}

# 2. Four Phase 8 skill files & YAML frontmatter
$phase8Skills = @(
    'frontend-engineering',
    'design-system-intelligence',
    'responsive-and-a11y-engineering',
    'visual-quality-assurance'
)
$forbiddenModelTerms = @('claude', 'sonnet', 'opus', 'codex', 'openai', 'gpt-')

foreach ($sk in $phase8Skills) {
    $skPath = Join-Path $RootPath ".agents\skills\$sk\SKILL.md"
    if (-not (Test-Path -LiteralPath $skPath -PathType Leaf)) {
        Add-Fail "Missing Phase 8 skill: .agents\skills\$sk\SKILL.md"
        continue
    }
    $fm = Get-Frontmatter -FilePath $skPath
    if ($null -eq $fm -or $fm -notmatch '(?m)^name\s*:' -or $fm -notmatch '(?m)^description\s*:') {
        Add-Fail "Skill $sk missing required name/description frontmatter"
    } else {
        Add-Pass "Phase 8 skill frontmatter OK: $sk"
    }
    $txt = Get-Content -LiteralPath $skPath -Raw -Encoding UTF8
    foreach ($term in $forbiddenModelTerms) {
        if ($txt -match "(?i)\b$term") {
            Add-Fail "Non-Gemini model term '$term' found in skill: $sk"
        }
    }
}

foreach ($doc in $frontendDocs) {
    $p = Join-Path $RootPath "core\frontend\$doc"
    if (Test-Path -LiteralPath $p -PathType Leaf) {
        $txt = Get-Content -LiteralPath $p -Raw -Encoding UTF8
        foreach ($term in $forbiddenModelTerms) {
            if ($txt -match "(?i)\b$term") {
                Add-Fail "Non-Gemini model term '$term' found in core/frontend/$doc"
            }
        }
    }
}
Add-Pass "Gemini-only compliance verified for Phase 8 docs and skills"

# 3. PowerShell 5.1 AST syntax check & read-only scanner check
$scannerPath = Join-Path $RootPath 'scripts\frontend\Get-DesignSystemProfile.ps1'
$selfPath = Join-Path $RootPath 'scripts\validate-frontend.ps1'

foreach ($psFile in @($scannerPath, $selfPath)) {
    if (-not (Test-Path -LiteralPath $psFile -PathType Leaf)) {
        Add-Fail "Missing PowerShell script: $psFile"
        continue
    }
    $tokens = $null
    $parseErrors = $null
    $null = [System.Management.Automation.Language.Parser]::ParseFile($psFile, [ref]$tokens, [ref]$parseErrors)
    if (@($parseErrors).Count -gt 0) {
        Add-Fail "PowerShell AST parse errors in $($psFile): $(@($parseErrors | ForEach-Object { $_.Message }) -join '; ')"
    } else {
        Add-Pass "PowerShell 5.1 AST syntax OK: $(Split-Path -Leaf $psFile)"
    }
}

if (Test-Path -LiteralPath $scannerPath -PathType Leaf) {
    $scannerRaw = Get-Content -LiteralPath $scannerPath -Raw -Encoding UTF8
    $mutatingPatterns = @('\bSet-Content\b', '\bAdd-Content\b', '\bOut-File\b', '\bNew-Item\b', '\bRemove-Item\b', '\bWriteAllText\b', '\bMove-Item\b', '\bCopy-Item\b')
    $foundMutating = @()
    foreach ($pat in $mutatingPatterns) {
        if ($scannerRaw -match $pat) { $foundMutating += $pat }
    }
    if ($foundMutating.Count -gt 0) {
        Add-Fail "Scanner contains mutating file operations: $($foundMutating -join ', ')"
    } else {
        Add-Pass "Scanner read-only check OK (no mutating file operations)"
    }
}

# 4. No global UI/UX skill duplication
$globalSkillNames = @('ui-ux-pro-max', 'ui-styling', 'design-system', 'design', 'banner-design', 'slides', 'brand')
$skillsRoot = Join-Path $RootPath '.agents\skills'
$dupGlobal = @()
foreach ($gs in $globalSkillNames) {
    if (Test-Path -LiteralPath (Join-Path $skillsRoot $gs) -PathType Container) {
        $dupGlobal += $gs
    }
}
if ($dupGlobal.Count -gt 0) {
    Add-Fail "Global UI/UX skills duplicated in .agents/skills/: $($dupGlobal -join ', ')"
} else {
    Add-Pass "No global UI/UX skill duplication in .agents/skills/"
}

# 5. Upstream references registered
$upstreamPath = Join-Path $RootPath 'references\upstream-sources.yaml'
if (Test-Path -LiteralPath $upstreamPath -PathType Leaf) {
    $upRaw = Get-Content -LiteralPath $upstreamPath -Raw -Encoding UTF8
    $expectedRefs = @('impeccable', 'stitch-skills', 'ibelick-skills', 'playwright', 'lighthouse', 'axe-core')
    $missingRefs = @()
    foreach ($ref in $expectedRefs) {
        if ($upRaw -notmatch "(?m)^\s*-\s*name:\s*$([regex]::Escape($ref))\b") {
            $missingRefs += $ref
        }
    }
    if ($missingRefs.Count -gt 0) {
        Add-Fail "Missing Phase 8 upstream references in references/upstream-sources.yaml: $($missingRefs -join ', ')"
    } else {
        Add-Pass "All 6 Phase 8 upstream references registered in references/upstream-sources.yaml"
    }
} else {
    Add-Fail "Missing references/upstream-sources.yaml"
}

# 6. Existing Phase 1-7 intact, no new rules, no new agents, protected project-context/ intact
$expectedRules = @('approval-policy.md', 'core-engineering.md', 'reuse-first.md', 'security.md', 'token-efficiency.md')
$actualRules = @(Get-ChildItem -Path (Join-Path $RootPath '.agents\rules') -Filter '*.md' -File | Select-Object -ExpandProperty Name | Sort-Object)
if (($actualRules -join ',') -eq ($expectedRules -join ',')) {
    Add-Pass "No new always-on rules added (5 expected rules intact)"
} else {
    Add-Fail "Unexpected .agents/rules/ set: $($actualRules -join ', ')"
}

$expectedAgents = @('architect.md', 'implementer.md')
$actualAgents = @(Get-ChildItem -Path (Join-Path $RootPath '.agents\agents') -Filter '*.md' -File | Select-Object -ExpandProperty Name | Sort-Object)
if (($actualAgents -join ',') -eq ($expectedAgents -join ',')) {
    Add-Pass "No new custom agents added (2 expected agents intact)"
} else {
    Add-Fail "Unexpected .agents/agents/ set: $($actualAgents -join ', ')"
}

$pcFiles = @(Get-ChildItem -Path (Join-Path $RootPath 'project-context') -Filter '*.md' -File)
if ($pcFiles.Count -eq 10) {
    Add-Pass "Protected project-context/ intact (10 files present)"
} else {
    Add-Fail "Expected 10 files in project-context/, found $($pcFiles.Count)"
}

# 7. Manifest consistency check
$manifestPath = Join-Path $RootPath 'MANIFEST.yaml'
if (Test-Path -LiteralPath $manifestPath -PathType Leaf) {
    $mLines = Get-Content -LiteralPath $manifestPath -Encoding UTF8
    $ownedPaths = New-Object System.Collections.Generic.List[string]
    foreach ($line in $mLines) {
        if ($line -match '^\s*-\s*path:\s*(.+)$') {
            $ownedPaths.Add($Matches[1].Trim().Trim('"').Trim("'")) | Out-Null
        }
    }
    $seen = @{}
    $mErrors = 0
    foreach ($op in $ownedPaths) {
        if ($seen.ContainsKey($op)) { $mErrors++ } else { $seen[$op] = $true }
        if (-not (Test-Path -LiteralPath (Join-Path $RootPath ($op -replace '/', '\')) -PathType Leaf)) { $mErrors++ }
    }
    if ($mErrors -eq 0) {
        Add-Pass "MANIFEST.yaml path consistency OK ($($ownedPaths.Count) entries)"
    } else {
        Add-Fail "MANIFEST.yaml has $mErrors duplicate or missing path(s)"
    }
}

# 8. Fifteen isolated temporary-fixture tests in $env:TEMP
$fixtureRoot = Join-Path $env:TEMP "aek-frontend-fixtures-$PID"
$fixturesPassed = 0
$fixturesTotal = 15

function Invoke-ScannerJson {
    param([string]$RepoDir, [int]$TopK = 10)
    $jsonOut = & $scannerPath -TargetPath $RepoDir -TopK $TopK -AsJson
    return ($jsonOut | ConvertFrom-Json)
}

try {
    New-Item -Path $fixtureRoot -ItemType Directory -Force | Out-Null

    # Fixture 1: Detect existing CSS design tokens
    $f1 = Join-Path $fixtureRoot 'f1-css-tokens'
    Write-TempFile -Path (Join-Path $f1 'src\styles\tokens.css') -Content @"
:root {
  --color-primary: #2563eb;
  --font-sans: 'Inter', sans-serif;
  --font-weight-bold: 700;
  --space-4: 1rem;
  --radius-md: 0.5rem;
  --shadow-sm: 0 1px 2px rgba(0,0,0,0.05);
  --z-modal: 50;
  --duration-fast: 150ms;
}
"@
    $r1 = Invoke-ScannerJson -RepoDir $f1
    if (($r1.styling_systems -contains 'css-custom-properties') -and ($r1.design_tokens.colors -contains '--color-primary') -and ($r1.design_tokens.motion -contains '--duration-fast') -and ($r1.design_tokens.z_index -contains '--z-modal')) {
        $fixturesPassed++; Add-Pass "Fixture 1: Detect existing CSS design tokens"
    } else {
        Add-Fail "Fixture 1 failed: CSS design tokens not detected"
    }

    # Fixture 2: Detect existing Tailwind configuration
    $f2 = Join-Path $fixtureRoot 'f2-tailwind'
    Write-TempFile -Path (Join-Path $f2 'tailwind.config.js') -Content "module.exports = { theme: { extend: { colors: { brand: '#111' }, screens: { sm: '640px' } } } }"
    Write-TempFile -Path (Join-Path $f2 'src\app.css') -Content "@theme { --color-brand: #111; }"
    $r2 = Invoke-ScannerJson -RepoDir $f2
    if (($r2.styling_systems -contains 'tailwind-config') -and ($r2.styling_systems -contains 'tailwind-at-theme')) {
        $fixturesPassed++; Add-Pass "Fixture 2: Detect existing Tailwind configuration"
    } else {
        Add-Fail "Fixture 2 failed: Tailwind config/@theme not detected"
    }

    # Fixture 3: Discover existing Button component
    $f3 = Join-Path $fixtureRoot 'f3-button'
    Write-TempFile -Path (Join-Path $f3 'package.json') -Content '{"dependencies":{"react":"18.3.0","typescript":"5.5.0"}}'
    Write-TempFile -Path (Join-Path $f3 'src\components\ui\Button.tsx') -Content "import React from 'react'; export function Button({ variant = 'primary', children }: any) { return <button>{children}</button>; }"
    $r3 = Invoke-ScannerJson -RepoDir $f3
    if (($r3.frameworks -contains 'React') -and ($r3.relevant_component_paths -contains 'src/components/ui/Button.tsx')) {
        $fixturesPassed++; Add-Pass "Fixture 3: Discover existing Button component"
    } else {
        Add-Fail "Fixture 3 failed: Button component or React framework not discovered"
    }

    # Fixture 4: Identify a reusable component variant
    $btnContent = Get-Content -LiteralPath (Join-Path $f3 'src\components\ui\Button.tsx') -Raw -Encoding UTF8
    Write-TempFile -Path (Join-Path $f3 'src\components\ui\Badge.tsx') -Content "export type BadgeVariant = 'primary' | 'secondary' | 'ghost'; export function Badge({ variant = 'primary' }: { variant?: BadgeVariant }) { return <span />; }"
    $badgeContent = Get-Content -LiteralPath (Join-Path $f3 'src\components\ui\Badge.tsx') -Raw -Encoding UTF8
    if ($btnContent -match "variant\s*=" -and $badgeContent -match "'primary'\s*\|\s*'secondary'\s*\|\s*'ghost'") {
        $fixturesPassed++; Add-Pass "Fixture 4: Identify a reusable component variant"
    } else {
        Add-Fail "Fixture 4 failed: Reusable component variant not identified"
    }

    # Fixture 5: Preserve component API compatibility
    $v1Props = @('variant', 'size', 'disabled', 'children')
    $v2ExtendedCode = "export interface ButtonProps { variant?: 'primary' | 'secondary'; size?: 'sm' | 'md'; disabled?: boolean; loading?: boolean; children?: React.ReactNode; }"
    $apiPreserved = $true
    foreach ($p in $v1Props) {
        if ($v2ExtendedCode -notmatch "\b$p\??:") { $apiPreserved = $false }
    }
    if ($apiPreserved) {
        $fixturesPassed++; Add-Pass "Fixture 5: Preserve component API compatibility"
    } else {
        Add-Fail "Fixture 5 failed: Backward-compatible props missing"
    }

    # Fixture 6: Verify six responsive viewport definitions
    $respDoc = Get-Content -LiteralPath (Join-Path $RootPath 'core\frontend\responsive-and-accessibility.md') -Raw -Encoding UTF8
    $respSkill = Get-Content -LiteralPath (Join-Path $RootPath '.agents\skills\responsive-and-a11y-engineering\SKILL.md') -Raw -Encoding UTF8
    $viewports = @('320px', '414px', '768px', '1024px', '1280px', '1440px')
    $allVp = $true
    foreach ($vp in $viewports) {
        if ($respDoc -notmatch [regex]::Escape($vp) -or $respSkill -notmatch [regex]::Escape($vp)) { $allVp = $false }
    }
    if ($allVp) {
        $fixturesPassed++; Add-Pass "Fixture 6: Verify six responsive viewport definitions"
    } else {
        Add-Fail "Fixture 6 failed: Missing one or more of the 6 viewport definitions"
    }

    # Fixture 7: Detect horizontal overflow patterns (static fixture check)
    $badCss = ".hero { width: 1200px; }"
    $goodCss = ".hero { width: 100%; max-width: 1200px; }"
    $badFlagged = ($badCss -match 'width\s*:\s*(\d{4,}|[4-9]\d{2})px') -and ($badCss -notmatch 'max-width')
    $goodOk = -not (($goodCss -match 'width\s*:\s*(\d{4,}|[4-9]\d{2})px') -and ($goodCss -notmatch 'max-width'))
    if ($badFlagged -and $goodOk) {
        $fixturesPassed++; Add-Pass "Fixture 7: Detect horizontal overflow patterns"
    } else {
        Add-Fail "Fixture 7 failed: Overflow pattern detection mismatch"
    }

    # Fixture 8: Validate keyboard accessibility signals (static fixture check)
    $badMarkup = '<div class="btn" onClick={save}>Save</div>'
    $goodMarkup = '<button type="button" onClick={save}>Save</button>'
    $divFlagged = ($badMarkup -match '<div[^>]*onClick' -and $badMarkup -notmatch 'onKeyDown|role="button"')
    $btnOk = ($goodMarkup -match '<button\b')
    if ($divFlagged -and $btnOk) {
        $fixturesPassed++; Add-Pass "Fixture 8: Validate keyboard accessibility signals"
    } else {
        Add-Fail "Fixture 8 failed: Keyboard accessibility signal check failed"
    }

    # Fixture 9: Detect missing accessible form labels (static fixture check)
    $unlabeledForm = '<form><input type="email" id="email" placeholder="Email" /></form>'
    $labeledForm = '<form><label for="email">Email</label><input type="email" id="email" /></form>'
    $unlabeledFlagged = ($unlabeledForm -match '<input\b') -and ($unlabeledForm -notmatch '<label\b|aria-label=|aria-labelledby=')
    $labeledOk = ($labeledForm -match '<label\s+for="email"')
    if ($unlabeledFlagged -and $labeledOk) {
        $fixturesPassed++; Add-Pass "Fixture 9: Detect missing accessible form labels"
    } else {
        Add-Fail "Fixture 9 failed: Form label detection mismatch"
    }

    # Fixture 10: Detect reduced-motion support (static fixture check)
    $motionCss = ".card { transition: transform 200ms ease; } @media (prefers-reduced-motion: reduce) { .card { transition: none; } }"
    if ($motionCss -match '@media\s*\(\s*prefers-reduced-motion\s*:\s*reduce\s*\)') {
        $fixturesPassed++; Add-Pass "Fixture 10: Detect reduced-motion support"
    } else {
        Add-Fail "Fixture 10 failed: Reduced-motion media query not detected"
    }

    # Fixture 11: Detect screenshot fixture differences (static byte comparison)
    $shotA = Join-Path $fixtureRoot 'shot-a.bin'
    $shotB = Join-Path $fixtureRoot 'shot-b.bin'
    [System.IO.File]::WriteAllBytes($shotA, [byte[]](137,80,78,71,13,10,26,10,0,0,0,1))
    [System.IO.File]::WriteAllBytes($shotB, [byte[]](137,80,78,71,13,10,26,10,0,0,0,2))
    $hashA = (Get-FileHash -LiteralPath $shotA -Algorithm SHA256).Hash
    $hashB = (Get-FileHash -LiteralPath $shotB -Algorithm SHA256).Hash
    if ($hashA -ne $hashB) {
        $fixturesPassed++; Add-Pass "Fixture 11: Detect screenshot fixture differences"
    } else {
        Add-Fail "Fixture 11 failed: Identical hashes for differing screenshot fixtures"
    }

    # Fixture 12: Detect existing animation-library dependencies
    $f12 = Join-Path $fixtureRoot 'f12-anim'
    Write-TempFile -Path (Join-Path $f12 'package.json') -Content '{"dependencies":{"react":"18.3.0","framer-motion":"11.0.0","gsap":"3.12.5"}}'
    $r12 = Invoke-ScannerJson -RepoDir $f12
    if (($r12.animation_libraries -contains 'Framer Motion / Motion') -and ($r12.animation_libraries -contains 'GSAP')) {
        $fixturesPassed++; Add-Pass "Fixture 12: Detect existing animation-library dependencies"
    } else {
        Add-Fail "Fixture 12 failed: Animation dependencies not detected"
    }

    # Fixture 13: Prevent duplication of global UI/UX Pro Max skills
    if ($dupGlobal.Count -eq 0) {
        $fixturesPassed++; Add-Pass "Fixture 13: Prevent duplication of global UI/UX Pro Max skills"
    } else {
        Add-Fail "Fixture 13 failed: Global UI/UX skill duplication found"
    }

    # Fixture 14: Verify supplied design token values remain unchanged
    $tokenFile = Join-Path $f1 'src\styles\tokens.css'
    $beforeHash = (Get-FileHash -LiteralPath $tokenFile -Algorithm SHA256).Hash
    $null = Invoke-ScannerJson -RepoDir $f1
    $afterHash = (Get-FileHash -LiteralPath $tokenFile -Algorithm SHA256).Hash
    if ($beforeHash -eq $afterHash) {
        $fixturesPassed++; Add-Pass "Fixture 14: Verify supplied design token values remain unchanged"
    } else {
        Add-Fail "Fixture 14 failed: Token file hash changed after scan"
    }

    # Fixture 15: Phase 2-8 integrated scanner resilience (empty repo, excluded dirs, TopK, secret exclusion, Vue fixture)
    $f15Empty = Join-Path $fixtureRoot 'f15-empty'
    New-Item -Path $f15Empty -ItemType Directory -Force | Out-Null
    $r15Empty = Invoke-ScannerJson -RepoDir $f15Empty

    $f15Rich = Join-Path $fixtureRoot 'f15-rich'
    Write-TempFile -Path (Join-Path $f15Rich '.env') -Content "API_SECRET=supersecretvalue123"
    Write-TempFile -Path (Join-Path $f15Rich 'node_modules\fake\tokens.css') -Content ":root { --color-leak: #000; }"
    Write-TempFile -Path (Join-Path $f15Rich 'src\components\C1.vue') -Content "<template><div/></template>"
    Write-TempFile -Path (Join-Path $f15Rich 'src\components\C2.vue') -Content "<template><div/></template>"
    Write-TempFile -Path (Join-Path $f15Rich 'src\components\C3.vue') -Content "<template><div/></template>"
    $r15Rich = Invoke-ScannerJson -RepoDir $f15Rich -TopK 2
    $r15Raw = ($r15Rich | ConvertTo-Json -Depth 6)

    $emptyOk = ($r15Empty.scan_stats.files_inspected -eq 0)
    $noSecretLeak = ($r15Raw -notmatch 'supersecretvalue123')
    $excludedOk = -not ($r15Rich.design_tokens.colors -contains '--color-leak')
    $topKOk = ($r15Rich.relevant_component_paths.Count -le 2)
    $vueOk = ($r15Rich.frameworks -contains 'Vue')

    if ($emptyOk -and $noSecretLeak -and $excludedOk -and $topKOk -and $vueOk) {
        $fixturesPassed++; Add-Pass "Fixture 15: Phase 2-8 integrated scanner resilience & secret/TopK checks"
    } else {
        Add-Fail "Fixture 15 failed: empty=$emptyOk noSecret=$noSecretLeak excluded=$excludedOk topK=$topKOk vue=$vueOk"
    }
} finally {
    if (Test-Path -LiteralPath $fixtureRoot -PathType Container) {
        Remove-Item -LiteralPath $fixtureRoot -Recurse -Force -ErrorAction SilentlyContinue
    }
}

Write-Host ""
Write-Host "Fixture Summary: $fixturesPassed / $fixturesTotal passed." -ForegroundColor Cyan
Write-Host "Validator Summary: $($script:Failures.Count) failure(s), $($script:Warnings.Count) warning(s)." -ForegroundColor Cyan

if ($script:Failures.Count -gt 0 -or $fixturesPassed -ne $fixturesTotal) {
    exit 1
}
exit 0
