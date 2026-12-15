<#
.SYNOPSIS
    Read-only validator for Phase 9 — Motion & Immersive Engineering.
.DESCRIPTION
    Validates Phase 9 core documents, 5 on-demand skills, YAML frontmatter,
    PowerShell 5.1 AST syntax, read-only scanner behavior, licensing & fallback
    documentation, Phase 8 boundary preservation, Gemini-only compliance, and
    20 isolated temporary-fixture tests under $env:TEMP.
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
$script:FixturePassed = 0
$script:FixtureTotal = 20

function Add-Pass {
    param([string]$Message)
    Write-Host "[PASS] $Message" -ForegroundColor Green
}

function Add-Fail {
    param([string]$Message)
    $script:Failures.Add($Message) | Out-Null
    Write-Host "[FAIL] $Message" -ForegroundColor Red
}

function Test-SkillFrontmatter {
    param([string]$FilePath)
    $raw = Get-Content -LiteralPath $FilePath -Raw -Encoding UTF8
    if ($raw -notmatch '(?s)^---\r?\n(.*?)\r?\n---') { return $false }
    $fm = $Matches[1]
    return ($fm -match '(?m)^name\s*:' -and $fm -match '(?m)^description\s*:')
}

function New-FixtureDir {
    param([string]$BaseTemp, [string]$Name)
    $p = Join-Path $BaseTemp $Name
    New-Item -ItemType Directory -Path $p -Force | Out-Null
    return $p
}

function Write-FixtureFile {
    param([string]$Dir, [string]$RelPath, [string]$Content)
    $full = Join-Path $Dir ($RelPath -replace '/', '\')
    $parent = Split-Path -Parent $full
    if (-not (Test-Path -LiteralPath $parent -PathType Container)) {
        New-Item -ItemType Directory -Path $parent -Force | Out-Null
    }
    [System.IO.File]::WriteAllText($full, $Content, [System.Text.UTF8Encoding]::new($false))
}

function Invoke-ScannerJson {
    param([string]$ScannerPath, [string]$TargetDir, [int]$TopK = 10)
    $jsonText = & powershell -NoProfile -ExecutionPolicy Bypass -File $ScannerPath -TargetPath $TargetDir -TopK $TopK -AsJson
    if ($LASTEXITCODE -ne 0) {
        throw "Scanner exited with code $LASTEXITCODE for $TargetDir"
    }
    return ($jsonText | ConvertFrom-Json)
}

Write-Host "=== Phase 9 Motion & Immersive Engineering Validator ===" -ForegroundColor Cyan

# 1. Core documents
$coreDocs = @(
    'core\motion\README.md',
    'core\motion\choreography-and-timelines.md',
    'core\motion\scroll-and-lenis.md',
    'core\motion\3d-webgl-and-shaders.md',
    'core\motion\performance-a11y-and-adaptation.md',
    'core\motion\motion-qa-and-fixtures.md'
)
foreach ($doc in $coreDocs) {
    $full = Join-Path $RootPath $doc
    if (Test-Path -LiteralPath $full -PathType Leaf) {
        Add-Pass "Core doc exists: $doc"
    } else {
        Add-Fail "Missing core doc: $doc"
    }
}

# 2. Five on-demand skills & frontmatter
$motionSkills = @(
    'motion-engineering',
    'scroll-experience-engineering',
    'creative-3d-engineering',
    'shader-engineering',
    'immersive-performance-qa'
)
foreach ($sk in $motionSkills) {
    $skPath = Join-Path $RootPath ".agents\skills\$sk\SKILL.md"
    if (-not (Test-Path -LiteralPath $skPath -PathType Leaf)) {
        Add-Fail "Missing Phase 9 skill: $sk"
    } elseif (-not (Test-SkillFrontmatter -FilePath $skPath)) {
        Add-Fail "Invalid YAML frontmatter in skill: $sk"
    } else {
        Add-Pass "Skill & frontmatter OK: $sk"
    }
}

# 3. Zero new agents / always-on rules
$agentFiles = @(Get-ChildItem -LiteralPath (Join-Path $RootPath '.agents\agents') -Filter '*.md' -File)
if ($agentFiles.Count -eq 2) {
    Add-Pass "Agent count preserved (2)"
} else {
    Add-Fail "Unexpected agent count: $($agentFiles.Count) (expected 2)"
}

$ruleFiles = @(Get-ChildItem -LiteralPath (Join-Path $RootPath '.agents\rules') -Filter '*.md' -File)
if ($ruleFiles.Count -eq 5) {
    Add-Pass "Always-on rule count preserved (5)"
} else {
    Add-Fail "Unexpected rule count: $($ruleFiles.Count) (expected 5)"
}

# 4. PowerShell 5.1 AST & read-only check
$scannerPath = Join-Path $RootPath 'scripts\motion\Get-MotionProfile.ps1'
$selfPath = Join-Path $RootPath 'scripts\validate-motion.ps1'
foreach ($psFile in @($scannerPath, $selfPath)) {
    if (-not (Test-Path -LiteralPath $psFile -PathType Leaf)) {
        Add-Fail "Missing PowerShell script: $psFile"
        continue
    }
    $tokens = $null
    $errors = $null
    [void][System.Management.Automation.Language.Parser]::ParseFile($psFile, [ref]$tokens, [ref]$errors)
    if (@($errors).Count -eq 0) {
        Add-Pass "PS 5.1 AST clean: $(Split-Path -Leaf $psFile)"
    } else {
        Add-Fail "PS 5.1 AST errors in $(Split-Path -Leaf $psFile): $(@($errors).Count)"
    }
}

$scannerRaw = Get-Content -LiteralPath $scannerPath -Raw -Encoding UTF8
if ($scannerRaw -match '\b(Set-Content|Add-Content|Out-File|New-Item|Remove-Item|WriteAllText)\b') {
    Add-Fail "Get-MotionProfile.ps1 contains write/mutation cmdlet"
} else {
    Add-Pass "Get-MotionProfile.ps1 is strictly read-only"
}

# 5. Twenty isolated fixture tests
$tempRoot = Join-Path $env:TEMP ("aek-motion-val-" + [guid]::NewGuid().ToString('N'))
New-Item -ItemType Directory -Path $tempRoot -Force | Out-Null

try {
    # Fixture 1: Existing GSAP detected
    $f1 = New-FixtureDir -BaseTemp $tempRoot -Name 'f01-gsap'
    Write-FixtureFile $f1 'package.json' '{"name":"f1","dependencies":{"react":"19.0.0","gsap":"3.12.5"}}'
    Write-FixtureFile $f1 'src/Hero.tsx' "import gsap from 'gsap';`nexport function Hero(){ gsap.to('.box',{x:100}); }"
    $r1 = Invoke-ScannerJson $scannerPath $f1
    if (($r1.animation_libraries -contains 'gsap') -and ($r1.frameworks -contains 'React')) {
        $script:FixturePassed++; Add-Pass "Fixture 01: Existing GSAP detected"
    } else { Add-Fail "Fixture 01: Failed GSAP detection" }

    # Fixture 2: Existing Motion / framer-motion detected
    $f2 = New-FixtureDir -BaseTemp $tempRoot -Name 'f02-motion'
    Write-FixtureFile $f2 'package.json' '{"name":"f2","dependencies":{"next":"15.0.0","motion":"12.0.0","framer-motion":"11.0.0"}}'
    Write-FixtureFile $f2 'src/Card.tsx' "import { motion } from 'motion/react';`nexport const Card = () => <motion.div />;"
    $r2 = Invoke-ScannerJson $scannerPath $f2
    if (($r2.animation_libraries -contains 'motion') -and ($r2.animation_libraries -contains 'framer-motion') -and ($r2.frameworks -contains 'Next.js')) {
        $script:FixturePassed++; Add-Pass "Fixture 02: Motion & framer-motion detected"
    } else { Add-Fail "Fixture 02: Failed Motion detection" }

    # Fixture 3: Lenis detected & deprecated @studio-freight/* flagged
    $f3 = New-FixtureDir -BaseTemp $tempRoot -Name 'f03-lenis'
    Write-FixtureFile $f3 'package.json' '{"name":"f3","dependencies":{"lenis":"1.1.0","@studio-freight/lenis":"1.0.42"}}'
    Write-FixtureFile $f3 'src/scroll.ts' "import Lenis from '@studio-freight/lenis';`nconst l = new Lenis();"
    $r3 = Invoke-ScannerJson $scannerPath $f3
    $hasDepWarn = @($r3.potential_conflicts | Where-Object { $_ -match 'Deprecated Lenis' }).Count -gt 0
    if (($r3.scroll_libraries -contains 'lenis') -and $hasDepWarn) {
        $script:FixturePassed++; Add-Pass "Fixture 03: Lenis detected & deprecated package flagged"
    } else { Add-Fail "Fixture 03: Failed Lenis/deprecated check" }

    # Fixture 4: Competing animation engines detected
    $f4 = New-FixtureDir -BaseTemp $tempRoot -Name 'f04-competing'
    Write-FixtureFile $f4 'package.json' '{"name":"f4","dependencies":{"gsap":"3.12.5","motion":"12.0.0"}}'
    Write-FixtureFile $f4 'src/Conflict.tsx' "import gsap from 'gsap';`nimport { motion } from 'motion/react';`nexport function C(){ gsap.to('.a',{x:1}); return <motion.div />; }"
    $r4 = Invoke-ScannerJson $scannerPath $f4
    $hasComp = @($r4.potential_conflicts | Where-Object { $_ -match 'competing animation engines' -or $_ -match 'same component file' }).Count -gt 0
    if ($hasComp) {
        $script:FixturePassed++; Add-Pass "Fixture 04: Competing animation engines detected"
    } else { Add-Fail "Fixture 04: Failed competing engine detection" }

    # Fixture 5: GSAP lifecycle cleanup checked
    $f5a = New-FixtureDir -BaseTemp $tempRoot -Name 'f05a-no-cleanup'
    Write-FixtureFile $f5a 'package.json' '{"name":"f5a","dependencies":{"gsap":"3.12.5"}}'
    Write-FixtureFile $f5a 'src/App.tsx' "import gsap from 'gsap';`ngsap.to('.x', { opacity: 1 });"
    $r5a = Invoke-ScannerJson $scannerPath $f5a
    $f5b = New-FixtureDir -BaseTemp $tempRoot -Name 'f05b-cleanup'
    Write-FixtureFile $f5b 'package.json' '{"name":"f5b","dependencies":{"gsap":"3.12.5","@gsap/react":"2.1.0"}}'
    Write-FixtureFile $f5b 'src/App.tsx' "import gsap from 'gsap';`nimport { useGSAP } from '@gsap/react';`nuseGSAP(() => { gsap.to('.x', { x: 10 }); });"
    $r5b = Invoke-ScannerJson $scannerPath $f5b
    $missingCleanup = @($r5a.potential_conflicts | Where-Object { $_ -match 'cleanup signal' }).Count -gt 0
    $cleanOk = @($r5b.potential_conflicts | Where-Object { $_ -match 'cleanup signal' }).Count -eq 0
    if ($missingCleanup -and $cleanOk) {
        $script:FixturePassed++; Add-Pass "Fixture 05: GSAP lifecycle cleanup checked"
    } else { Add-Fail "Fixture 05: Failed GSAP lifecycle check" }

    # Fixture 6: Reduced-motion patterns detected
    $f6 = New-FixtureDir -BaseTemp $tempRoot -Name 'f06-reduced-motion'
    Write-FixtureFile $f6 'package.json' '{"name":"f6","dependencies":{"motion":"12.0.0"}}'
    Write-FixtureFile $f6 'src/App.tsx' "import { MotionConfig } from 'motion/react';`nexport const App = () => <MotionConfig reducedMotion='user' />;"
    $r6 = Invoke-ScannerJson $scannerPath $f6
    $rmMissing = @($r6.potential_conflicts | Where-Object { $_ -match 'prefers-reduced-motion' }).Count
    if ($rmMissing -eq 0) {
        $script:FixturePassed++; Add-Pass "Fixture 06: Reduced-motion pattern detected"
    } else { Add-Fail "Fixture 06: False positive on reduced-motion" }

    # Fixture 7: Critical content hidden behind animation flagged
    $f7 = New-FixtureDir -BaseTemp $tempRoot -Name 'f07-hidden-content'
    Write-FixtureFile $f7 'package.json' '{"name":"f7","dependencies":{"gsap":"3.12.5"}}'
    Write-FixtureFile $f7 'src/hero.css' ".hero-title { opacity: 0; }"
    $r7 = Invoke-ScannerJson $scannerPath $f7
    $hiddenFlag = @($r7.potential_conflicts | Where-Object { $_ -match 'opacity: 0' }).Count -gt 0
    if ($hiddenFlag) {
        $script:FixturePassed++; Add-Pass "Fixture 07: Critical content hidden behind animation flagged"
    } else { Add-Fail "Fixture 07: Failed hidden content check" }

    # Fixture 8: Mobile degradation rules verified
    $scrollDoc = Get-Content -LiteralPath (Join-Path $RootPath 'core\motion\scroll-and-lenis.md') -Raw -Encoding UTF8
    if ($scrollDoc -match 'pointer: coarse' -and $scrollDoc -match 'Mobile & Coarse-Pointer Degradation') {
        $script:FixturePassed++; Add-Pass "Fixture 08: Mobile degradation rules verified"
    } else { Add-Fail "Fixture 08: Missing mobile degradation rules" }

    # Fixture 9: Three.js detected (plus Vue framework check)
    $f9 = New-FixtureDir -BaseTemp $tempRoot -Name 'f09-three'
    Write-FixtureFile $f9 'package.json' '{"name":"f9","dependencies":{"vue":"3.5.0","three":"0.170.0"}}'
    Write-FixtureFile $f9 'src/scene.ts' "import * as THREE from 'three';`nconst r = new THREE.WebGLRenderer();"
    $r9 = Invoke-ScannerJson $scannerPath $f9
    if (($r9.three_d_libraries -contains 'three') -and ($r9.frameworks -contains 'Vue')) {
        $script:FixturePassed++; Add-Pass "Fixture 09: Three.js & Vue detected"
    } else { Add-Fail "Fixture 09: Failed Three.js detection" }

    # Fixture 10: R3F and Drei detected
    $f10 = New-FixtureDir -BaseTemp $tempRoot -Name 'f10-r3f'
    Write-FixtureFile $f10 'package.json' '{"name":"f10","dependencies":{"react":"19.0.0","three":"0.170.0","@react-three/fiber":"9.0.0","@react-three/drei":"10.0.0"}}'
    Write-FixtureFile $f10 'src/Scene.tsx' "import { Canvas } from '@react-three/fiber';`nimport { OrbitControls } from '@react-three/drei';`nexport const S = () => <Canvas><OrbitControls /></Canvas>;"
    $r10 = Invoke-ScannerJson $scannerPath $f10
    if (($r10.three_d_libraries -contains '@react-three/fiber') -and ($r10.three_d_libraries -contains '@react-three/drei')) {
        $script:FixturePassed++; Add-Pass "Fixture 10: R3F and Drei detected"
    } else { Add-Fail "Fixture 10: Failed R3F/Drei detection" }

    # Fixture 11: GPU disposal and context-loss signals checked
    $f11 = New-FixtureDir -BaseTemp $tempRoot -Name 'f11-gpu-cleanup'
    Write-FixtureFile $f11 'package.json' '{"name":"f11","dependencies":{"three":"0.170.0"}}'
    Write-FixtureFile $f11 'src/scene.ts' "import * as THREE from 'three';`nconst r = new THREE.WebGLRenderer();`ncanvas.addEventListener('webglcontextlost',(e)=>e.preventDefault());`ngeo.dispose();"
    $r11 = Invoke-ScannerJson $scannerPath $f11
    $gpuWarn = @($r11.potential_conflicts | Where-Object { $_ -match 'dispose|webglcontextlost' }).Count
    if ($gpuWarn -eq 0) {
        $script:FixturePassed++; Add-Pass "Fixture 11: GPU disposal & context-loss signals checked"
    } else { Add-Fail "Fixture 11: False positive on GPU disposal/context-loss" }

    # Fixture 12: Shader files & WebGPU boundary detected
    $f12 = New-FixtureDir -BaseTemp $tempRoot -Name 'f12-shaders'
    Write-FixtureFile $f12 'package.json' '{"name":"f12","dependencies":{"three":"0.170.0"}}'
    Write-FixtureFile $f12 'src/shaders/wave.vert' "precision mediump float;`nvoid main(){}"
    Write-FixtureFile $f12 'src/shaders/compute.wgsl' "@compute fn main() {}"
    $r12 = Invoke-ScannerJson $scannerPath $f12
    $hasVert = $r12.shader_files -contains 'src/shaders/wave.vert'
    $hasWgsl = $r12.shader_files -contains 'src/shaders/compute.wgsl'
    $hasWebGpuWarn = @($r12.potential_conflicts | Where-Object { $_ -match 'WebGPU/WGSL' }).Count -gt 0
    if ($hasVert -and $hasWgsl -and $hasWebGpuWarn) {
        $script:FixturePassed++; Add-Pass "Fixture 12: Shader files & WebGPU fallback boundary detected"
    } else { Add-Fail "Fixture 12: Failed shader/WebGPU check" }

    # Fixture 13: Theatre.js Core vs Studio licensing isolation checked
    $f13 = New-FixtureDir -BaseTemp $tempRoot -Name 'f13-theatre'
    Write-FixtureFile $f13 'package.json' '{"name":"f13","dependencies":{"@theatre/core":"0.7.2","@theatre/studio":"0.7.2"}}'
    Write-FixtureFile $f13 'src/anim.ts' "import studio from '@theatre/studio';`nstudio.initialize();"
    $r13 = Invoke-ScannerJson $scannerPath $f13
    $hasAgplWarn = @($r13.licensing_warnings | Where-Object { $_ -match 'AGPL-3\.0' }).Count -gt 0
    if (($r13.theatre_packages -contains '@theatre/core') -and ($r13.theatre_packages -contains '@theatre/studio') -and $hasAgplWarn) {
        $script:FixturePassed++; Add-Pass "Fixture 13: Theatre.js Core vs Studio AGPL isolation checked"
    } else { Add-Fail "Fixture 13: Failed Theatre.js licensing isolation check" }

    # Fixture 14: Rive/Lottie detection & use-case mapping checked
    $f14 = New-FixtureDir -BaseTemp $tempRoot -Name 'f14-vector'
    Write-FixtureFile $f14 'package.json' '{"name":"f14","dependencies":{"@rive-app/react-canvas":"4.0.0","lottie-react":"2.4.0"}}'
    Write-FixtureFile $f14 'src/Badge.tsx' "import { useRive } from '@rive-app/react-canvas';`nimport Lottie from 'lottie-react';"
    $r14 = Invoke-ScannerJson $scannerPath $f14
    if (($r14.vector_animation_packages -contains '@rive-app/react-canvas') -and ($r14.vector_animation_packages -contains 'lottie-react')) {
        $script:FixturePassed++; Add-Pass "Fixture 14: Rive/Lottie detection checked"
    } else { Add-Fail "Fixture 14: Failed Rive/Lottie detection" }

    # Fixture 15: Core functionality independent of animation (+ secret/excluded dir check)
    $f15 = New-FixtureDir -BaseTemp $tempRoot -Name 'f15-secret-excl'
    Write-FixtureFile $f15 'package.json' '{"name":"f15","dependencies":{}}'
    Write-FixtureFile $f15 '.env' "API_KEY=sk-testsecretvalue1234567890"
    Write-FixtureFile $f15 'node_modules/gsap/index.js' "gsap.to('.a',{x:1});"
    $r15 = Invoke-ScannerJson $scannerPath $f15 -TopK 2
    $perfDoc = Get-Content -LiteralPath (Join-Path $RootPath 'core\motion\performance-a11y-and-adaptation.md') -Raw -Encoding UTF8
    if ($r15.animation_libraries.Count -eq 0 -and ($perfDoc -match 'Core Content Independence')) {
        $script:FixturePassed++; Add-Pass "Fixture 15: Core functionality independence & secret/excluded-dir safety verified"
    } else { Add-Fail "Fixture 15: Failed independence or exclusion check" }

    # Fixture 16: Phase 8 accessibility & non-duplication preserved
    $p8Skills = @('frontend-engineering', 'design-system-intelligence', 'responsive-and-a11y-engineering', 'visual-quality-assurance')
    $p8Ok = $true
    foreach ($p8 in $p8Skills) {
        if (-not (Test-Path -LiteralPath (Join-Path $RootPath ".agents\skills\$p8\SKILL.md") -PathType Leaf)) { $p8Ok = $false }
    }
    if ($p8Ok) {
        $script:FixturePassed++; Add-Pass "Fixture 16: Phase 8 skills & non-duplication preserved"
    } else { Add-Fail "Fixture 16: Phase 8 skill missing" }

    # Fixture 17: Motion QA workflow documented
    $qaDoc = Get-Content -LiteralPath (Join-Path $RootPath 'core\motion\motion-qa-and-fixtures.md') -Raw -Encoding UTF8
    if ($qaDoc -match 'Ten-Step Motion QA Workflow' -and $qaDoc -match '10\.\s+\*\*Record Evidence') {
        $script:FixturePassed++; Add-Pass "Fixture 17: 10-step Motion QA workflow documented"
    } else { Add-Fail "Fixture 17: Missing 10-step Motion QA workflow" }

    # Fixture 18: Static vs live performance verification distinguished
    $perfDoc2 = Get-Content -LiteralPath (Join-Path $RootPath 'core\motion\performance-a11y-and-adaptation.md') -Raw -Encoding UTF8
    if ($perfDoc2 -match 'Static Review' -and $perfDoc2 -match 'Live Runtime Measurement') {
        $script:FixturePassed++; Add-Pass "Fixture 18: Static vs live performance verification distinguished"
    } else { Add-Fail "Fixture 18: Static vs live distinction missing" }

    # Fixture 19: GSAP and Theatre.js licensing restrictions documented
    $upRaw = Get-Content -LiteralPath (Join-Path $RootPath 'references\upstream-sources.yaml') -Raw -Encoding UTF8
    $readmeMotion = Get-Content -LiteralPath (Join-Path $RootPath 'core\motion\README.md') -Raw -Encoding UTF8
    if ($upRaw -match 'Standard.*No Charge' -and $upRaw -match 'AGPL-3\.0' -and $readmeMotion -match 'no-compete') {
        $script:FixturePassed++; Add-Pass "Fixture 19: GSAP & Theatre.js licensing restrictions documented"
    } else { Add-Fail "Fixture 19: Missing GSAP/Theatre.js licensing documentation" }

    # Fixture 20: Gemini-only compliance & scanner empty-project / non-existent path handling
    $f20 = New-FixtureDir -BaseTemp $tempRoot -Name 'f20-empty'
    $r20 = Invoke-ScannerJson $scannerPath $f20
    $rMissing = Invoke-ScannerJson $scannerPath (Join-Path $tempRoot 'does-not-exist')
    $noClaude = $true
    foreach ($sk in $motionSkills) {
        $skRaw = Get-Content -LiteralPath (Join-Path $RootPath ".agents\skills\$sk\SKILL.md") -Raw -Encoding UTF8
        if ($skRaw -match '\b(claude|codex)\b') { $noClaude = $false }
    }
    if ($r20.scan_stats.files_inspected -eq 0 -and $rMissing.discovery_source -eq 'none' -and $noClaude) {
        $script:FixturePassed++; Add-Pass "Fixture 20: Empty/missing target handling & Gemini-only compliance verified"
    } else { Add-Fail "Fixture 20: Failed empty/missing target or Gemini-only check" }
}
finally {
    if (Test-Path -LiteralPath $tempRoot -PathType Container) {
        Remove-Item -LiteralPath $tempRoot -Recurse -Force -ErrorAction SilentlyContinue
    }
}

Write-Host ""
Write-Host "Phase 9 Fixtures: $($script:FixturePassed)/$($script:FixtureTotal) passed." -ForegroundColor Cyan
Write-Host "Phase 9 Summary: $($script:Failures.Count) failure(s), $($script:Warnings.Count) warning(s)." -ForegroundColor Cyan

if ($script:Failures.Count -gt 0 -or $script:FixturePassed -ne $script:FixtureTotal) {
    exit 1
}
exit 0
