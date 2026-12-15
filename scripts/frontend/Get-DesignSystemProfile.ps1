<#
.SYNOPSIS
    Read-only Design-System Profile scanner for Phase 8 Frontend & UI/UX Intelligence.
.DESCRIPTION
    Discovers existing design tokens, styling systems, UI libraries, frontend frameworks,
    animation libraries, and relevant component/config paths.
    Reuses .engineering/memory-index.json when present; otherwise performs a bounded
    filesystem scan. Strictly read-only, excludes secrets and generated directories,
    avoids following directory symlinks/junctions, and is PowerShell 5.1 compatible.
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
        repository_root          = $TargetPath
        discovery_source         = 'none'
        frameworks               = @()
        styling_systems          = @()
        design_tokens            = [ordered]@{
            colors        = @()
            typography    = @()
            font_weights  = @()
            spacing       = @()
            border_radii  = @()
            shadows       = @()
            breakpoints   = @()
            z_index       = @()
            motion        = @()
        }
        ui_libraries             = @()
        animation_libraries      = @()
        relevant_component_paths = @()
        relevant_config_paths    = @()
        scan_stats               = [ordered]@{
            files_inspected     = 0
            bytes_inspected     = 0
            duration_ms         = [int]$stopwatch.ElapsedMilliseconds
            estimated_tokens    = 0
            token_estimate_note = 'Estimated as ceiling(bytes_inspected / 4); not provider-reported usage.'
        }
        confidence               = 'low'
        limitations              = @($limitations)
    }
    if ($AsJson) {
        $emptyResult | ConvertTo-Json -Depth 6
    } else {
        Write-Host "Design-System Profile: TargetPath not found ($TargetPath)" -ForegroundColor Yellow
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
    param([System.Collections.Generic.List[string]]$List, [string]$Item, [int]$Limit = 25)
    if ([string]::IsNullOrWhiteSpace($Item)) { return }
    if ($List.Count -ge $Limit) { return }
    if (-not $List.Contains($Item)) {
        $List.Add($Item) | Out-Null
    }
}

$relevantExtensions = @{
    '.css'  = $true; '.scss' = $true; '.sass' = $true; '.less' = $true
    '.js'   = $true; '.jsx'  = $true; '.ts'   = $true; '.tsx'  = $true
    '.mjs'  = $true; '.cjs'  = $true; '.vue'  = $true; '.svelte' = $true
    '.html' = $true; '.json' = $true
}

$candidateRelPaths = New-Object System.Collections.Generic.List[string]
$discoverySource = 'bounded-filesystem'

# Reuse .engineering/memory-index.json if available
$memoryIndexPath = Join-Path $resolvedRoot '.engineering\memory-index.json'
if (Test-Path -LiteralPath $memoryIndexPath -PathType Leaf) {
    try {
        $idxRaw = Get-Content -LiteralPath $memoryIndexPath -Raw -Encoding UTF8
        $idxObj = $idxRaw | ConvertFrom-Json
        if ($null -ne $idxObj -and $null -ne $idxObj.files) {
            $discoverySource = 'memory-index'
            foreach ($entry in $idxObj.files) {
                $rel = ''
                if ($entry -is [string]) {
                    $rel = $entry
                } elseif ($null -ne $entry.path) {
                    $rel = [string]$entry.path
                }
                if ([string]::IsNullOrWhiteSpace($rel)) { continue }
                if (Test-IsExcludedRelPath -RelPath $rel) { continue }
                $fileName = Split-Path -Leaf $rel
                if (Test-IsSecretFile -FileName $fileName -RelPath $rel) { continue }
                $ext = [System.IO.Path]::GetExtension($fileName).ToLowerInvariant()
                if ($relevantExtensions.ContainsKey($ext)) {
                    $candidateRelPaths.Add($rel) | Out-Null
                    if ($candidateRelPaths.Count -ge $MaxFiles) {
                        $limitations.Add("Memory index scan capped at MaxFiles=$MaxFiles.") | Out-Null
                        break
                    }
                }
            }
        }
    } catch {
        $discoverySource = 'bounded-filesystem'
        $limitations.Add("Could not parse .engineering/memory-index.json; fell back to bounded filesystem scan.") | Out-Null
    }
}

# Bounded filesystem traversal (skipping symlinks/junctions and excluded dirs)
if ($discoverySource -eq 'bounded-filesystem') {
    $queue = New-Object System.Collections.Generic.Queue[string]
    $queue.Enqueue($resolvedRoot)

    while ($queue.Count -gt 0 -and $candidateRelPaths.Count -lt $MaxFiles) {
        $currentDir = $queue.Dequeue()
        try {
            $dirInfo = New-Object System.IO.DirectoryInfo($currentDir)
            if (($dirInfo.Attributes -band [System.IO.FileAttributes]::ReparsePoint) -ne 0) {
                $limitations.Add("Skipped reparse point directory: $currentDir") | Out-Null
                continue
            }

            $subDirs = @($dirInfo.GetDirectories())
            foreach ($sd in $subDirs) {
                if ($excludedDirNames.ContainsKey($sd.Name.ToLowerInvariant())) { continue }
                if (($sd.Attributes -band [System.IO.FileAttributes]::ReparsePoint) -ne 0) {
                    $limitations.Add("Skipped reparse point directory: $($sd.Name)") | Out-Null
                    continue
                }
                $queue.Enqueue($sd.FullName)
            }

            $files = @($dirInfo.GetFiles())
            foreach ($f in $files) {
                if ($candidateRelPaths.Count -ge $MaxFiles) {
                    $limitations.Add("Filesystem scan capped at MaxFiles=$MaxFiles.") | Out-Null
                    break
                }
                $rel = $f.FullName.Substring($resolvedRoot.Length).TrimStart('\', '/')
                if (Test-IsSecretFile -FileName $f.Name -RelPath $rel) { continue }
                $ext = $f.Extension.ToLowerInvariant()
                if ($relevantExtensions.ContainsKey($ext)) {
                    $candidateRelPaths.Add($rel) | Out-Null
                }
            }
        } catch {
            $limitations.Add("Inaccessible directory skipped: $currentDir") | Out-Null
        }
    }
}

$frameworks = New-Object System.Collections.Generic.List[string]
$stylingSystems = New-Object System.Collections.Generic.List[string]
$uiLibraries = New-Object System.Collections.Generic.List[string]
$animationLibraries = New-Object System.Collections.Generic.List[string]
$componentPaths = New-Object System.Collections.Generic.List[string]
$configPaths = New-Object System.Collections.Generic.List[string]

$tokens = [ordered]@{
    colors       = New-Object System.Collections.Generic.List[string]
    typography   = New-Object System.Collections.Generic.List[string]
    font_weights = New-Object System.Collections.Generic.List[string]
    spacing      = New-Object System.Collections.Generic.List[string]
    border_radii = New-Object System.Collections.Generic.List[string]
    shadows      = New-Object System.Collections.Generic.List[string]
    breakpoints  = New-Object System.Collections.Generic.List[string]
    z_index      = New-Object System.Collections.Generic.List[string]
    motion       = New-Object System.Collections.Generic.List[string]
}

[int]$filesInspected = 0
[long]$bytesInspected = 0

function Classify-TokenName {
    param([string]$Name)
    $n = $Name.ToLowerInvariant()
    if ($n -match '(color|bg|background|text|fg|foreground|border|surface|accent|primary|secondary|muted|destructive|ring)') { return 'colors' }
    if ($n -match '(weight|fw-)') { return 'font_weights' }
    if ($n -match '(font|typography|text-size|leading|tracking|line-height)') { return 'typography' }
    if ($n -match '(space|spacing|gap|padding|margin)') { return 'spacing' }
    if ($n -match '(radius|rounded)') { return 'border_radii' }
    if ($n -match '(shadow|elevation)') { return 'shadows' }
    if ($n -match '(breakpoint|screen)') { return 'breakpoints' }
    if ($n -match '(^--z-|^--z$|^z-index|zindex|\$z-)') { return 'z_index' }
    if ($n -match '(duration|ease|transition|motion|anim)') { return 'motion' }
    return ''
}

foreach ($rel in $candidateRelPaths) {
    $winRel = $rel -replace '/', '\'
    $fullPath = Join-Path $resolvedRoot $winRel
    if (-not (Test-Path -LiteralPath $fullPath -PathType Leaf)) { continue }

    try {
        $fi = Get-Item -LiteralPath $fullPath
        if ($fi.Length -gt $MaxFileBytes) {
            $limitations.Add("Skipped large file (>$MaxFileBytes bytes): $rel") | Out-Null
            continue
        }
        $raw = Get-Content -LiteralPath $fullPath -Raw -Encoding UTF8
        if ($null -eq $raw) { $raw = '' }
        $filesInspected++
        $bytesInspected += $fi.Length
    } catch {
        $limitations.Add("Unreadable file skipped: $rel") | Out-Null
        continue
    }

    $normRel = $rel -replace '\\', '/'
    $fileName = Split-Path -Leaf $normRel
    $lowerName = $fileName.ToLowerInvariant()
    $ext = [System.IO.Path]::GetExtension($lowerName)

    # Config path detection
    if ($lowerName -match '^(package\.json|tsconfig.*\.json|components\.json|angular\.json|tailwind\.config\.(js|ts|mjs|cjs)|next\.config\.(js|ts|mjs|cjs)|vite\.config\.(js|ts|mjs|cjs))$') {
        Add-UniqueItem -List $configPaths -Item $normRel -Limit $TopK
    }

    # Component path detection
    if ($ext -in @('.tsx', '.jsx', '.vue', '.svelte') -or ($normRel -match '(^|/)components?/' -and $ext -in @('.ts', '.js'))) {
        if ($lowerName -notmatch '\.(test|spec|stories)\.') {
            Add-UniqueItem -List $componentPaths -Item $normRel -Limit $TopK
        }
    }

    # Package.json dependency signals
    if ($lowerName -eq 'package.json') {
        try {
            $pkg = $raw | ConvertFrom-Json
            $depNames = New-Object System.Collections.Generic.List[string]
            foreach ($section in @('dependencies', 'devDependencies', 'peerDependencies')) {
                $prop = $pkg.PSObject.Properties[$section]
                if ($null -ne $prop -and $null -ne $prop.Value) {
                    foreach ($dp in $prop.Value.PSObject.Properties) {
                        $depNames.Add($dp.Name.ToLowerInvariant()) | Out-Null
                    }
                }
            }

            if ($depNames.Contains('react') -or $depNames.Contains('react-dom')) { Add-UniqueItem -List $frameworks -Item 'React' }
            if ($depNames.Contains('next')) { Add-UniqueItem -List $frameworks -Item 'Next.js' }
            if ($depNames.Contains('vue')) { Add-UniqueItem -List $frameworks -Item 'Vue' }
            if ($depNames.Contains('@angular/core')) { Add-UniqueItem -List $frameworks -Item 'Angular' }
            if ($depNames.Contains('vite')) { Add-UniqueItem -List $frameworks -Item 'Vite' }
            if ($depNames.Contains('typescript')) { Add-UniqueItem -List $frameworks -Item 'TypeScript' }

            if ($depNames.Contains('class-variance-authority')) { Add-UniqueItem -List $uiLibraries -Item 'shadcn/ui' }
            if (@($depNames | Where-Object { $_ -like '@radix-ui/*' }).Count -gt 0) { Add-UniqueItem -List $uiLibraries -Item 'Radix UI' }
            if ($depNames.Contains('@mui/material')) { Add-UniqueItem -List $uiLibraries -Item 'Material UI' }
            if ($depNames.Contains('@chakra-ui/react')) { Add-UniqueItem -List $uiLibraries -Item 'Chakra UI' }
            if ($depNames.Contains('antd')) { Add-UniqueItem -List $uiLibraries -Item 'Ant Design' }
            if ($depNames.Contains('@mantine/core')) { Add-UniqueItem -List $uiLibraries -Item 'Mantine' }
            if ($depNames.Contains('@headlessui/react')) { Add-UniqueItem -List $uiLibraries -Item 'Headless UI' }

            if ($depNames.Contains('framer-motion') -or $depNames.Contains('motion')) { Add-UniqueItem -List $animationLibraries -Item 'Framer Motion / Motion' }
            if ($depNames.Contains('gsap')) { Add-UniqueItem -List $animationLibraries -Item 'GSAP' }
            if ($depNames.Contains('react-spring') -or @($depNames | Where-Object { $_ -like '@react-spring/*' }).Count -gt 0) { Add-UniqueItem -List $animationLibraries -Item 'React Spring' }
            if ($depNames.Contains('lenis') -or $depNames.Contains('@studio-freight/lenis')) { Add-UniqueItem -List $animationLibraries -Item 'Lenis' }
            if ($depNames.Contains('three') -or $depNames.Contains('@react-three/fiber')) { Add-UniqueItem -List $animationLibraries -Item 'Three.js / React Three Fiber' }
        } catch {
            $limitations.Add("Could not parse package.json: $normRel") | Out-Null
        }
    }

    if ($lowerName -eq 'components.json') {
        Add-UniqueItem -List $uiLibraries -Item 'shadcn/ui'
    }
    if ($lowerName -eq 'angular.json') {
        Add-UniqueItem -List $frameworks -Item 'Angular'
    }
    if ($lowerName -eq 'tsconfig.json') {
        Add-UniqueItem -List $frameworks -Item 'TypeScript'
    }
    if ($lowerName -match '^tailwind\.config\.') {
        Add-UniqueItem -List $stylingSystems -Item 'tailwind-config'
        if ($raw -match 'colors\s*:') { Add-UniqueItem -List $tokens.colors -Item "tailwind:colors ($normRel)" }
        if ($raw -match 'fontFamily\s*:') { Add-UniqueItem -List $tokens.typography -Item "tailwind:fontFamily ($normRel)" }
        if ($raw -match 'fontWeight\s*:') { Add-UniqueItem -List $tokens.font_weights -Item "tailwind:fontWeight ($normRel)" }
        if ($raw -match 'spacing\s*:') { Add-UniqueItem -List $tokens.spacing -Item "tailwind:spacing ($normRel)" }
        if ($raw -match 'borderRadius\s*:') { Add-UniqueItem -List $tokens.border_radii -Item "tailwind:borderRadius ($normRel)" }
        if ($raw -match 'boxShadow\s*:') { Add-UniqueItem -List $tokens.shadows -Item "tailwind:boxShadow ($normRel)" }
        if ($raw -match 'screens\s*:') { Add-UniqueItem -List $tokens.breakpoints -Item "tailwind:screens ($normRel)" }
        if ($raw -match 'zIndex\s*:') { Add-UniqueItem -List $tokens.z_index -Item "tailwind:zIndex ($normRel)" }
    }

    # Language/Framework extension signals
    if ($ext -in @('.ts', '.tsx')) { Add-UniqueItem -List $frameworks -Item 'TypeScript' }
    if ($ext -in @('.js', '.jsx', '.mjs')) { Add-UniqueItem -List $frameworks -Item 'JavaScript' }
    if ($ext -eq '.vue') { Add-UniqueItem -List $frameworks -Item 'Vue' }
    if ($ext -in @('.tsx', '.jsx') -and $raw -match 'from\s+[''"]react[''"]') { Add-UniqueItem -List $frameworks -Item 'React' }

    # CSS / Sass / Tailwind @theme / CSS Modules
    if ($lowerName -match '\.module\.(css|scss|sass)$') {
        Add-UniqueItem -List $stylingSystems -Item 'css-modules'
    }
    if ($ext -in @('.css', '.scss', '.sass')) {
        if ($raw -match '@theme\s*\{') {
            Add-UniqueItem -List $stylingSystems -Item 'tailwind-at-theme'
        }
        $cssMatches = [regex]::Matches($raw, '(--[a-zA-Z0-9_-]+)\s*:')
        if ($cssMatches.Count -gt 0) {
            Add-UniqueItem -List $stylingSystems -Item 'css-custom-properties'
            Add-UniqueItem -List $configPaths -Item $normRel -Limit $TopK
            foreach ($m in $cssMatches) {
                $tName = $m.Groups[1].Value
                $cat = Classify-TokenName -Name $tName
                if (-not [string]::IsNullOrEmpty($cat)) {
                    Add-UniqueItem -List $tokens[$cat] -Item $tName
                }
            }
        }
        if ($ext -in @('.scss', '.sass')) {
            $sassMatches = [regex]::Matches($raw, '(\$[a-zA-Z0-9_-]+)\s*:')
            if ($sassMatches.Count -gt 0) {
                Add-UniqueItem -List $stylingSystems -Item 'sass-variables'
                foreach ($m in $sassMatches) {
                    $sName = $m.Groups[1].Value
                    $cat = Classify-TokenName -Name $sName
                    if (-not [string]::IsNullOrEmpty($cat)) {
                        Add-UniqueItem -List $tokens[$cat] -Item $sName
                    }
                }
            }
        }
        if ($raw -match '@media\s*\([^)]*(min|max)-width\s*:') {
            Add-UniqueItem -List $tokens.breakpoints -Item "media-query ($normRel)"
        }
    }

    # Theme provider & custom UI library signals in JS/TS/Vue
    if ($ext -in @('.js', '.jsx', '.ts', '.tsx', '.vue')) {
        if ($raw -match '\b(ThemeProvider|NextThemesProvider|MuiThemeProvider|ChakraProvider|MantineProvider|ConfigProvider|createTheme)\b') {
            Add-UniqueItem -List $stylingSystems -Item 'theme-provider'
        }
        if ($normRel -match '(^|/)components/ui/') {
            Add-UniqueItem -List $uiLibraries -Item 'custom-component-library'
        }
    }
}

$stopwatch.Stop()
$estTokens = [int][math]::Ceiling($bytesInspected / 4.0)

$confidence = 'low'
if ($filesInspected -gt 0 -and ($frameworks.Count -gt 0 -or $stylingSystems.Count -gt 0)) {
    $confidence = 'high'
} elseif ($filesInspected -gt 0) {
    $confidence = 'medium'
}

if ($filesInspected -eq 0) {
    $limitations.Add('No frontend source, style, or config files inspected.') | Out-Null
}

$profile = [ordered]@{
    repository_root          = $resolvedRoot
    discovery_source         = $discoverySource
    frameworks               = @($frameworks)
    styling_systems          = @($stylingSystems)
    design_tokens            = [ordered]@{
        colors       = @($tokens.colors)
        typography   = @($tokens.typography)
        font_weights = @($tokens.font_weights)
        spacing      = @($tokens.spacing)
        border_radii = @($tokens.border_radii)
        shadows      = @($tokens.shadows)
        breakpoints  = @($tokens.breakpoints)
        z_index      = @($tokens.z_index)
        motion       = @($tokens.motion)
    }
    ui_libraries             = @($uiLibraries)
    animation_libraries      = @($animationLibraries)
    relevant_component_paths = @($componentPaths)
    relevant_config_paths    = @($configPaths)
    scan_stats               = [ordered]@{
        files_inspected     = $filesInspected
        bytes_inspected     = $bytesInspected
        duration_ms         = [int]$stopwatch.ElapsedMilliseconds
        estimated_tokens    = $estTokens
        token_estimate_note = 'Estimated as ceiling(bytes_inspected / 4); not provider-reported usage.'
    }
    confidence               = $confidence
    limitations              = @($limitations)
}

if ($AsJson) {
    $profile | ConvertTo-Json -Depth 6
} else {
    Write-Host "=== Design-System Profile ===" -ForegroundColor Cyan
    Write-Host "Root:             $($profile.repository_root)"
    Write-Host "Discovery Source: $($profile.discovery_source)"
    Write-Host "Frameworks:       $((@($profile.frameworks) -join ', '))"
    Write-Host "Styling Systems:  $((@($profile.styling_systems) -join ', '))"
    Write-Host "UI Libraries:     $((@($profile.ui_libraries) -join ', '))"
    Write-Host "Animation Libs:   $((@($profile.animation_libraries) -join ', '))"
    Write-Host "Components ($($profile.relevant_component_paths.Count)): $((@($profile.relevant_component_paths) -join ', '))"
    Write-Host "Configs ($($profile.relevant_config_paths.Count)): $((@($profile.relevant_config_paths) -join ', '))"
    Write-Host "Stats:            $filesInspected files, $bytesInspected bytes (~$estTokens est. tokens, $($profile.scan_stats.duration_ms) ms) | Confidence: $confidence"
    if ($limitations.Count -gt 0) {
        Write-Host "Limitations:      $((@($limitations) -join '; '))" -ForegroundColor Yellow
    }
}
