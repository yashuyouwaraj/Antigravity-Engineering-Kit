<#
.SYNOPSIS
    Read-only Motion & Immersive Engineering Profile scanner for Phase 9.
.DESCRIPTION
    Discovers declared, imported, and implemented animation, scroll, 3D, cinematic,
    vector-animation, and shader assets in a repository.
    Reuses .engineering/memory-index.json when present; otherwise performs a bounded
    filesystem scan. Strictly read-only, excludes secrets and generated directories,
    avoids directory symlinks/junctions, and is Windows PowerShell 5.1 compatible.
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

if (-not (Test-Path -LiteralPath $TargetPath -PathType Container)) {
    $limitations.Add("TargetPath does not exist or is not a directory: $TargetPath") | Out-Null
    $stopwatch.Stop()
    $emptyResult = [ordered]@{
        repository_root           = $TargetPath
        discovery_source          = 'none'
        frameworks                = @()
        animation_libraries       = @()
        scroll_libraries          = @()
        three_d_libraries         = @()
        shader_files              = @()
        theatre_packages          = @()
        vector_animation_packages = @()
        dependency_usage          = @()
        relevant_component_paths  = @()
        relevant_config_paths     = @()
        potential_conflicts       = @()
        licensing_warnings        = @()
        scan_stats                = [ordered]@{
            files_inspected     = 0
            bytes_inspected     = 0
            duration_ms         = [int]$stopwatch.ElapsedMilliseconds
            estimated_tokens    = 0
            token_estimate_note = 'Estimated as ceiling(bytes_inspected / 4); not provider-reported usage.'
        }
        confidence                = 'low'
        limitations               = $limitations.ToArray()
    }
    if ($AsJson) {
        $emptyResult | ConvertTo-Json -Depth 6
    } else {
        Write-Host "Motion Profile: TargetPath not found ($TargetPath)" -ForegroundColor Yellow
    }
    exit 0
}

$resolvedRoot = (Resolve-Path -LiteralPath $TargetPath).Path

$excludedDirNames = @{
    '.git'         = $true
    'node_modules' = $true
    'dist'         = $true
    'build'        = $true
    '.next'        = $true
    '.nuxt'        = $true
    '.output'      = $true
    'out'          = $true
    'coverage'     = $true
    '.cache'       = $true
    '.gravitas'    = $true
    '.engineering' = $true
    'bin'          = $true
    'obj'          = $true
    'target'       = $true
    '__pycache__'  = $true
    '.venv'        = $true
    'venv'         = $true
}

function Test-IsSecretFile {
    param([string]$FileName, [string]$RelPath)
    $n = $FileName.ToLowerInvariant()
    $r = $RelPath.ToLowerInvariant()
    if ($n -eq '.env' -or $n.StartsWith('.env.')) { return $true }
    if ($n -match '^(secrets?|credentials?)\.' -or $r -match '(^|[\\/])(secrets?|credentials?)[\\/]') { return $true }
    if ($n -match '\.(pem|key|pfx|p12)$' -or $n -match '^id_rsa') { return $true }
    return $false
}

function Test-IsExcludedRelPath {
    param([string]$RelPath)
    $parts = $RelPath -split '[\\/]'
    foreach ($part in $parts) {
        if ([string]::IsNullOrWhiteSpace($part)) { continue }
        if ($excludedDirNames.ContainsKey($part.ToLowerInvariant())) {
            return $true
        }
    }
    return $false
}

function Add-UniqueItem {
    param(
        [System.Collections.Generic.List[string]]$List,
        [string]$Value
    )
    if (-not [string]::IsNullOrWhiteSpace($Value)) {
        if (-not $List.Contains($Value)) {
            $List.Add($Value) | Out-Null
        }
    }
}

function Get-PackageCategory {
    param([string]$Pkg)
    $p = $Pkg.ToLowerInvariant()
    if ($p -eq 'gsap' -or $p -eq '@gsap/react' -or $p -eq 'motion' -or $p -eq 'framer-motion' -or
        $p -eq 'react-spring' -or $p.StartsWith('@react-spring/') -or $p -eq 'animejs' -or
        $p -eq '@formkit/auto-animate') {
        return 'animation'
    }
    if ($p -eq 'lenis' -or $p -eq '@studio-freight/lenis' -or $p -eq '@studio-freight/react-lenis') {
        return 'scroll'
    }
    if ($p -eq 'three' -or $p -eq '@react-three/fiber' -or $p -eq '@react-three/drei' -or
        $p -eq '@react-three/postprocessing' -or $p -eq 'postprocessing') {
        return '3d'
    }
    if ($p -eq '@theatre/core' -or $p -eq '@theatre/studio') {
        return 'theatre'
    }
    if ($p.StartsWith('@rive-app/') -or $p -eq 'rive-react' -or $p -eq 'rive-canvas' -or
        $p -eq 'lottie-web' -or $p -eq 'lottie-react' -or $p.StartsWith('@lottiefiles/dotlottie') -or
        $p -eq '@dotlottie/react-player') {
        return 'vector'
    }
    return ''
}

$candidateRelPaths = New-Object System.Collections.Generic.List[string]
$discoverySource = 'filesystem-scan'

$memoryIndexPath = Join-Path $resolvedRoot '.engineering\memory-index.json'
if (Test-Path -LiteralPath $memoryIndexPath -PathType Leaf) {
    try {
        $memRaw = Get-Content -LiteralPath $memoryIndexPath -Raw -Encoding UTF8
        $memObj = $memRaw | ConvertFrom-Json
        if ($null -ne $memObj -and $memObj.PSObject.Properties['files']) {
            $discoverySource = 'memory-index'
            foreach ($entry in $memObj.files) {
                $rel = ''
                if ($entry -is [string]) {
                    $rel = $entry
                } elseif ($null -ne $entry.PSObject.Properties['path']) {
                    $rel = [string]$entry.path
                } elseif ($null -ne $entry.PSObject.Properties['relative_path']) {
                    $rel = [string]$entry.relative_path
                }
                if ([string]::IsNullOrWhiteSpace($rel)) { continue }
                if (Test-IsExcludedRelPath -RelPath $rel) { continue }
                $leaf = Split-Path -Leaf $rel
                if (Test-IsSecretFile -FileName $leaf -RelPath $rel) { continue }
                Add-UniqueItem -List $candidateRelPaths -Value $rel
            }
        }
    } catch {
        $limitations.Add("Failed to parse .engineering/memory-index.json; fell back to filesystem scan.") | Out-Null
        $candidateRelPaths.Clear()
        $discoverySource = 'filesystem-scan'
    }
}

$relevantExts = @{
    '.json' = $true; '.js' = $true; '.jsx' = $true; '.ts' = $true; '.tsx' = $true
    '.vue' = $true; '.svelte' = $true; '.astro' = $true; '.css' = $true; '.scss' = $true
    '.html' = $true; '.glsl' = $true; '.vert' = $true; '.frag' = $true; '.wgsl' = $true; '.tsl' = $true
}

if ($candidateRelPaths.Count -eq 0) {
    $discoverySource = 'filesystem-scan'
    $dirQueue = New-Object System.Collections.Generic.Queue[string]
    $dirQueue.Enqueue($resolvedRoot)

    while ($dirQueue.Count -gt 0 -and $candidateRelPaths.Count -lt $MaxFiles) {
        $currentDir = $dirQueue.Dequeue()
        try {
            $items = Get-ChildItem -LiteralPath $currentDir -Force -ErrorAction Stop
        } catch {
            $limitations.Add("Inaccessible directory skipped: $currentDir") | Out-Null
            continue
        }

        foreach ($item in $items) {
            if ($item.PSIsContainer) {
                if ($item.Attributes -band [System.IO.FileAttributes]::ReparsePoint) {
                    $limitations.Add("Skipped directory symlink/junction: $($item.FullName)") | Out-Null
                    continue
                }
                if ($excludedDirNames.ContainsKey($item.Name.ToLowerInvariant())) { continue }
                $dirQueue.Enqueue($item.FullName)
            } else {
                $rel = $item.FullName.Substring($resolvedRoot.Length).TrimStart('\', '/')
                if (Test-IsSecretFile -FileName $item.Name -RelPath $rel) { continue }
                $ext = $item.Extension.ToLowerInvariant()
                if ($relevantExts.ContainsKey($ext)) {
                    Add-UniqueItem -List $candidateRelPaths -Value ($rel -replace '\\', '/')
                    if ($candidateRelPaths.Count -ge $MaxFiles) {
                        $limitations.Add("Scan capped at MaxFiles=$MaxFiles.") | Out-Null
                        break
                    }
                }
            }
        }
    }
}

$frameworks = New-Object System.Collections.Generic.List[string]
$shaderFiles = New-Object System.Collections.Generic.List[string]
$relevantComponents = New-Object System.Collections.Generic.List[string]
$relevantConfigs = New-Object System.Collections.Generic.List[string]
$potentialConflicts = New-Object System.Collections.Generic.List[string]
$licensingWarnings = New-Object System.Collections.Generic.List[string]

$pkgUsage = @{}
$prodDeps = @{}
$devDeps = @{}

function Ensure-PkgRecord {
    param([string]$Pkg, [string]$Category)
    if (-not $pkgUsage.ContainsKey($Pkg)) {
        $pkgUsage[$Pkg] = [ordered]@{
            package                  = $Pkg
            category                 = $Category
            declared_in_package_json = $false
            source_imported          = $false
            implementation_observed  = $false
            status                   = 'unverified_usage'
        }
    }
}

$filesInspected = 0
$bytesInspected = 0

$hasReducedMotionSignal = $false
$hasGpuDisposalSignal = $false
$hasContextLossSignal = $false
$hasWebGpuUsage = $false
$hasWebGl2Fallback = $false
$hasStaticFallbackSignal = $false
$hasGsapCleanupSignal = $false
$hasGsapUsageInSource = $false
$hasScrollSmoother = $false
$hasCriticalOpacityZero = $false
$gsapAndMotionSameFile = $false

foreach ($relPath in $candidateRelPaths) {
    $winRel = $relPath -replace '/', '\'
    $fullPath = Join-Path $resolvedRoot $winRel
    if (-not (Test-Path -LiteralPath $fullPath -PathType Leaf)) { continue }

    $ext = [System.IO.Path]::GetExtension($fullPath).ToLowerInvariant()
    if (-not $relevantExts.ContainsKey($ext)) { continue }

    $leaf = [System.IO.Path]::GetFileName($fullPath).ToLowerInvariant()
    if (Test-IsSecretFile -FileName $leaf -RelPath $relPath) { continue }

    if ($ext -in @('.glsl', '.vert', '.frag', '.wgsl', '.tsl')) {
        Add-UniqueItem -List $shaderFiles -Value $relPath
    }

    try {
        $fi = Get-Item -LiteralPath $fullPath -ErrorAction Stop
        if ($fi.Length -gt $MaxFileBytes) {
            $limitations.Add("Skipped oversized file ($($fi.Length) bytes > $MaxFileBytes): $relPath") | Out-Null
            continue
        }
        $raw = Get-Content -LiteralPath $fullPath -Raw -Encoding UTF8 -ErrorAction Stop
    } catch {
        $limitations.Add("Inaccessible file skipped: $relPath") | Out-Null
        continue
    }

    $filesInspected++
    $bytesInspected += [int]$fi.Length
    if ($null -eq $raw) { $raw = '' }

    if ($leaf -eq 'package.json') {
        Add-UniqueItem -List $relevantConfigs -Value $relPath
        try {
            $pkgObj = $raw | ConvertFrom-Json
            foreach ($depGroup in @('dependencies', 'devDependencies', 'peerDependencies')) {
                if ($null -ne $pkgObj.PSObject.Properties[$depGroup] -and $null -ne $pkgObj.$depGroup) {
                    foreach ($prop in $pkgObj.$depGroup.PSObject.Properties) {
                        $depName = [string]$prop.Name
                        $lowerDep = $depName.ToLowerInvariant()
                        if ($lowerDep -eq 'react' -or $lowerDep -eq 'react-dom') { Add-UniqueItem -List $frameworks -Value 'React' }
                        elseif ($lowerDep -eq 'next') { Add-UniqueItem -List $frameworks -Value 'Next.js' }
                        elseif ($lowerDep -eq 'vue') { Add-UniqueItem -List $frameworks -Value 'Vue' }
                        elseif ($lowerDep -eq '@angular/core') { Add-UniqueItem -List $frameworks -Value 'Angular' }
                        elseif ($lowerDep -eq 'svelte') { Add-UniqueItem -List $frameworks -Value 'Svelte' }
                        elseif ($lowerDep -eq 'astro') { Add-UniqueItem -List $frameworks -Value 'Astro' }

                        $cat = Get-PackageCategory -Pkg $depName
                        if (-not [string]::IsNullOrWhiteSpace($cat)) {
                            Ensure-PkgRecord -Pkg $depName -Category $cat
                            $pkgUsage[$depName].declared_in_package_json = $true
                            if ($depGroup -eq 'dependencies') { $prodDeps[$depName] = $true }
                            else { $devDeps[$depName] = $true }
                        }
                    }
                }
            }
        } catch {
            $limitations.Add("Failed to parse package.json: $relPath") | Out-Null
        }
        continue
    }

    # Source / CSS / Shader signal scanning
    $fileHasGsap = $false
    $fileHasMotion = $false
    $fileMotionRelevant = $false

    $importMatches = [regex]::Matches($raw, '(?:from|import|require\()\s*[''"]([^''"]+)[''"]')
    foreach ($m in $importMatches) {
        $modName = $m.Groups[1].Value
        # Normalize subpath imports like motion/react -> motion, lenis/react -> lenis
        $normPkg = $modName
        if ($modName -eq 'motion/react' -or $modName.StartsWith('motion/')) { $normPkg = 'motion' }
        elseif ($modName -eq 'lenis/react' -or $modName.StartsWith('lenis/')) { $normPkg = 'lenis' }
        elseif ($modName -match '^gsap/') { $normPkg = 'gsap' }

        $cat = Get-PackageCategory -Pkg $normPkg
        if (-not [string]::IsNullOrWhiteSpace($cat)) {
            Ensure-PkgRecord -Pkg $normPkg -Category $cat
            $pkgUsage[$normPkg].source_imported = $true
            $fileMotionRelevant = $true
            if ($normPkg -eq 'gsap') { $fileHasGsap = $true; $hasGsapUsageInSource = $true }
            if ($normPkg -eq 'motion' -or $normPkg -eq 'framer-motion') { $fileHasMotion = $true }
        }
    }

    if ($raw -match '\bgsap\.(to|from|fromTo|timeline|registerPlugin|matchMedia|context)\b' -or $raw -match '\buseGSAP\b' -or $raw -match '\bScrollTrigger\b') {
        Ensure-PkgRecord -Pkg 'gsap' -Category 'animation'
        $pkgUsage['gsap'].implementation_observed = $true
        $fileHasGsap = $true
        $hasGsapUsageInSource = $true
        $fileMotionRelevant = $true
    }
    if ($raw -match '\bScrollSmoother\b') {
        $hasScrollSmoother = $true
    }
    if ($raw -match 'gsap\.context\s*\(' -or $raw -match '\buseGSAP\s*\(' -or $raw -match '\.revert\s*\(') {
        $hasGsapCleanupSignal = $true
    }
    if ($raw -match '<MotionConfig\b' -or $raw -match '<AnimatePresence\b' -or $raw -match '\bmotion\.[a-zA-Z]+\b') {
        $targetMotion = if ($pkgUsage.ContainsKey('framer-motion')) { 'framer-motion' } else { 'motion' }
        Ensure-PkgRecord -Pkg $targetMotion -Category 'animation'
        $pkgUsage[$targetMotion].implementation_observed = $true
        $fileHasMotion = $true
        $fileMotionRelevant = $true
    }
    if ($raw -match '\bnew\s+Lenis\s*\(' -or $raw -match '<ReactLenis\b') {
        $targetLenis = if ($pkgUsage.ContainsKey('@studio-freight/lenis')) { '@studio-freight/lenis' } else { 'lenis' }
        Ensure-PkgRecord -Pkg $targetLenis -Category 'scroll'
        $pkgUsage[$targetLenis].implementation_observed = $true
        $fileMotionRelevant = $true
    }
    if ($raw -match '\bTHREE\.' -or $raw -match 'new\s+WebGLRenderer\b') {
        Ensure-PkgRecord -Pkg 'three' -Category '3d'
        $pkgUsage['three'].implementation_observed = $true
        $fileMotionRelevant = $true
    }
    if ($raw -match '<Canvas\b' -or $raw -match '\buseFrame\s*\(') {
        Ensure-PkgRecord -Pkg '@react-three/fiber' -Category '3d'
        $pkgUsage['@react-three/fiber'].implementation_observed = $true
        $fileMotionRelevant = $true
    }
    if ($raw -match '\buseGLTF\b' -or $raw -match '<OrbitControls\b' -or $raw -match '<Environment\b') {
        Ensure-PkgRecord -Pkg '@react-three/drei' -Category '3d'
        $pkgUsage['@react-three/drei'].implementation_observed = $true
        $fileMotionRelevant = $true
    }
    if ($raw -match '\buseRive\b' -or $raw -match '<Rive\b') {
        $targetRive = if ($pkgUsage.ContainsKey('@rive-app/react-canvas')) { '@rive-app/react-canvas' } else { 'rive-react' }
        Ensure-PkgRecord -Pkg $targetRive -Category 'vector'
        $pkgUsage[$targetRive].implementation_observed = $true
        $fileMotionRelevant = $true
    }
    if ($raw -match '<Lottie\b' -or $raw -match 'lottie\.loadAnimation') {
        $targetLottie = if ($pkgUsage.ContainsKey('lottie-react')) { 'lottie-react' } else { 'lottie-web' }
        Ensure-PkgRecord -Pkg $targetLottie -Category 'vector'
        $pkgUsage[$targetLottie].implementation_observed = $true
        $fileMotionRelevant = $true
    }

    if ($fileHasGsap -and $fileHasMotion) {
        $gsapAndMotionSameFile = $true
    }

    if ($raw -match 'prefers-reduced-motion' -or $raw -match 'reducedMotion\s*=\s*[''"]user[''"]' -or $raw -match 'useReducedMotion') {
        $hasReducedMotionSignal = $true
    }
    if ($raw -match '\.dispose\s*\(') {
        $hasGpuDisposalSignal = $true
    }
    if ($raw -match 'webglcontextlost') {
        $hasContextLossSignal = $true
    }
    if ($raw -match 'navigator\.gpu' -or $ext -eq '.wgsl') {
        $hasWebGpuUsage = $true
    }
    if ($raw -match 'webgl2' -or $raw -match 'WebGLRenderer') {
        $hasWebGl2Fallback = $true
    }
    if ($raw -match 'fallback' -or $raw -match '<img\b' -or $raw -match 'aria-label') {
        $hasStaticFallbackSignal = $true
    }
    if ($raw -match 'opacity\s*:\s*0' -and $raw -match '(hero|main|content|heading|h1|cta)') {
        $hasCriticalOpacityZero = $true
    }

    if ($fileMotionRelevant) {
        Add-UniqueItem -List $relevantComponents -Value $relPath
    }
}

$animationLibs = New-Object System.Collections.Generic.List[string]
$scrollLibs = New-Object System.Collections.Generic.List[string]
$threeDLibs = New-Object System.Collections.Generic.List[string]
$theatrePkgs = New-Object System.Collections.Generic.List[string]
$vectorPkgs = New-Object System.Collections.Generic.List[string]
$depUsageList = New-Object System.Collections.Generic.List[object]

foreach ($k in ($pkgUsage.Keys | Sort-Object)) {
    $rec = $pkgUsage[$k]
    if ($rec.implementation_observed) {
        $rec.status = 'observed_implementation'
    } elseif ($rec.source_imported -and $rec.declared_in_package_json) {
        $rec.status = 'imported'
    } elseif ($rec.declared_in_package_json) {
        $rec.status = 'declared_only'
    } else {
        $rec.status = 'unverified_usage'
    }
    $depUsageList.Add($rec) | Out-Null

    switch ($rec.category) {
        'animation' { Add-UniqueItem -List $animationLibs -Value $k }
        'scroll'    { Add-UniqueItem -List $scrollLibs -Value $k }
        '3d'        { Add-UniqueItem -List $threeDLibs -Value $k }
        'theatre'   { Add-UniqueItem -List $theatrePkgs -Value $k }
        'vector'    { Add-UniqueItem -List $vectorPkgs -Value $k }
    }
}

# Risk & conflict detection
$coreAnimEngines = @($animationLibs | Where-Object { $_ -ne '@gsap/react' })
if ($coreAnimEngines.Count -gt 1) {
    Add-UniqueItem -List $potentialConflicts -Value ("Multiple competing animation engines detected: " + ($coreAnimEngines -join ', '))
}
if ($gsapAndMotionSameFile) {
    Add-UniqueItem -List $potentialConflicts -Value "GSAP and Motion/Framer-Motion imported or used in the same component file; enforce single-owner property rule."
}
if (($scrollLibs -contains 'lenis' -or $scrollLibs -contains '@studio-freight/lenis' -or $scrollLibs -contains '@studio-freight/react-lenis') -and $hasScrollSmoother) {
    Add-UniqueItem -List $potentialConflicts -Value "Lenis combined with GSAP ScrollSmoother; forbidden dual scroll-controller configuration."
}
if ($scrollLibs -contains '@studio-freight/lenis' -or $scrollLibs -contains '@studio-freight/react-lenis') {
    Add-UniqueItem -List $potentialConflicts -Value "Deprecated Lenis package detected (@studio-freight/*); migrate to 'lenis'."
}
if ($hasGsapUsageInSource -and -not $hasGsapCleanupSignal) {
    Add-UniqueItem -List $potentialConflicts -Value "GSAP usage detected without gsap.context()/useGSAP() cleanup signal."
}
if (($animationLibs.Count -gt 0 -or $scrollLibs.Count -gt 0) -and -not $hasReducedMotionSignal) {
    Add-UniqueItem -List $potentialConflicts -Value "Motion/scroll libraries detected without prefers-reduced-motion or reducedMotion='user' signal."
}
if ($hasCriticalOpacityZero -and -not $hasReducedMotionSignal) {
    Add-UniqueItem -List $potentialConflicts -Value "Critical hero/content opacity: 0 detected without reduced-motion/static visibility safeguard."
}
if ($threeDLibs.Count -gt 0 -and -not $hasGpuDisposalSignal) {
    Add-UniqueItem -List $potentialConflicts -Value "3D library usage detected without explicit GPU .dispose() signal."
}
if ($threeDLibs.Count -gt 0 -and -not $hasContextLossSignal) {
    Add-UniqueItem -List $potentialConflicts -Value "3D library usage detected without webglcontextlost handler signal."
}
if ($hasWebGpuUsage -and -not $hasWebGl2Fallback -and -not $hasStaticFallbackSignal) {
    Add-UniqueItem -List $potentialConflicts -Value "WebGPU/WGSL usage detected without explicit WebGL2 or static fallback signal."
}

# Licensing warnings
if ($pkgUsage.ContainsKey('gsap') -or $pkgUsage.ContainsKey('@gsap/react')) {
    Add-UniqueItem -List $licensingWarnings -Value "GSAP uses the Standard 'No Charge' License (not MIT) with a no-compete restriction against visual/no-code animation builders; verify target project eligibility."
}
if ($pkgUsage.ContainsKey('@theatre/studio')) {
    if ($prodDeps.ContainsKey('@theatre/studio') -or $pkgUsage['@theatre/studio'].source_imported) {
        Add-UniqueItem -List $licensingWarnings -Value "@theatre/studio is AGPL-3.0 and appears in production dependencies or source imports; isolate to dev-only usage and review AGPL obligations."
    } else {
        Add-UniqueItem -List $licensingWarnings -Value "@theatre/studio is AGPL-3.0; keep isolated from production bundles and review legal obligations."
    }
}

$stopwatch.Stop()

$compOut = @($relevantComponents | Select-Object -First $TopK)
$confOut = @($relevantConfigs | Select-Object -First $TopK)
$shaderOut = @($shaderFiles | Select-Object -First $TopK)

$confidence = if ($filesInspected -gt 0 -and $relevantConfigs.Count -gt 0) { 'high' } elseif ($filesInspected -gt 0) { 'medium' } else { 'low' }

$result = [ordered]@{
    repository_root           = $resolvedRoot
    discovery_source          = $discoverySource
    frameworks                = $frameworks.ToArray()
    animation_libraries       = $animationLibs.ToArray()
    scroll_libraries          = $scrollLibs.ToArray()
    three_d_libraries         = $threeDLibs.ToArray()
    shader_files              = @($shaderOut)
    theatre_packages          = $theatrePkgs.ToArray()
    vector_animation_packages = $vectorPkgs.ToArray()
    dependency_usage          = $depUsageList.ToArray()
    relevant_component_paths  = @($compOut)
    relevant_config_paths     = @($confOut)
    potential_conflicts       = $potentialConflicts.ToArray()
    licensing_warnings        = $licensingWarnings.ToArray()
    scan_stats                = [ordered]@{
        files_inspected     = $filesInspected
        bytes_inspected     = $bytesInspected
        duration_ms         = [int]$stopwatch.ElapsedMilliseconds
        estimated_tokens    = [int][math]::Ceiling($bytesInspected / 4.0)
        token_estimate_note = 'Estimated as ceiling(bytes_inspected / 4); not provider-reported usage.'
    }
    confidence                = $confidence
    limitations               = $limitations.ToArray()
}

if ($AsJson) {
    $result | ConvertTo-Json -Depth 6
} else {
    Write-Host "=== Motion Profile Scanner ===" -ForegroundColor Cyan
    Write-Host "Root: $resolvedRoot ($discoverySource)"
    Write-Host "Frameworks: $(if ($frameworks.Count -gt 0) { $frameworks -join ', ' } else { 'none' })"
    Write-Host "Animation: $(if ($animationLibs.Count -gt 0) { $animationLibs -join ', ' } else { 'none' })"
    Write-Host "Scroll: $(if ($scrollLibs.Count -gt 0) { $scrollLibs -join ', ' } else { 'none' })"
    Write-Host "3D: $(if ($threeDLibs.Count -gt 0) { $threeDLibs -join ', ' } else { 'none' })"
    Write-Host "Shaders: $(if ($shaderOut.Count -gt 0) { $shaderOut -join ', ' } else { 'none' })"
    Write-Host "Theatre.js: $(if ($theatrePkgs.Count -gt 0) { $theatrePkgs -join ', ' } else { 'none' })"
    Write-Host "Vector (Rive/Lottie): $(if ($vectorPkgs.Count -gt 0) { $vectorPkgs -join ', ' } else { 'none' })"
    Write-Host "Conflicts: $($potentialConflicts.Count) | License warnings: $($licensingWarnings.Count)"
    Write-Host "Scanned: $filesInspected file(s), $bytesInspected bytes in $($result.scan_stats.duration_ms) ms (~$($result.scan_stats.estimated_tokens) est. tokens)"
}
exit 0
