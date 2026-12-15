<#
.SYNOPSIS
    Read-only Backend & Infrastructure Profile scanner for Phase 10.
.DESCRIPTION
    Discovers declared, imported, implemented, configured, and unverified backend
    runtimes, frameworks, API contracts, databases, ORMs, migrations, messaging,
    caching, cloud/IaC, CI/CD, observability, security, and testing tools.
    Reuses .engineering/memory-index.json when present (supporting PSObject.Properties
    map schema and defensive array fallback); otherwise performs a bounded filesystem scan.
    Strictly read-only, excludes secrets, binary files, and reparse-point junctions,
    never echoes secret values, and is Windows PowerShell 5.1 compatible.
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
$inaccessiblePaths = New-Object System.Collections.Generic.List[string]

function New-EmptyResult {
    param([string]$RepoRoot, [string[]]$Limits, [string[]]$Inaccessible, [int]$DurationMs)
    return [ordered]@{
        repository_root       = $RepoRoot
        discovery_source      = 'none'
        runtimes              = @()
        frameworks            = @()
        api_styles            = @()
        api_contract_files    = @()
        databases             = @()
        orms                  = @()
        migration_paths       = @()
        messaging             = @()
        caching               = @()
        cloud_providers       = @()
        containers_and_iac    = @()
        cicd_systems          = @()
        observability         = @()
        security_tools        = @()
        testing_tools         = @()
        config_presence       = @()
        evidence              = @()
        relevant_paths        = @()
        scan_stats            = [ordered]@{
            files_inspected   = 0
            files_skipped     = 0
            bytes_inspected   = 0
            duration_ms       = $DurationMs
            bounded           = $true
            max_files         = $MaxFiles
            max_file_bytes    = $MaxFileBytes
            top_k             = $TopK
        }
        inaccessible_paths    = $Inaccessible
        confidence            = 'low'
        limitations           = $Limits
    }
}

if (-not (Test-Path -LiteralPath $TargetPath -PathType Container)) {
    $limitations.Add("TargetPath does not exist or is not a directory: $TargetPath") | Out-Null
    $stopwatch.Stop()
    $emptyResult = New-EmptyResult -RepoRoot $TargetPath -Limits $limitations.ToArray() -Inaccessible @() -DurationMs ([int]$stopwatch.ElapsedMilliseconds)
    if ($AsJson) {
        $emptyResult | ConvertTo-Json -Depth 7
    } else {
        Write-Host "Backend Profile: TargetPath not found ($TargetPath)" -ForegroundColor Yellow
    }
    exit 0
}

$resolvedRoot = (Resolve-Path -LiteralPath $TargetPath).Path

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
}

$binaryExtensions = @{
    '.exe' = $true; '.dll' = $true; '.so' = $true; '.dylib' = $true; '.bin' = $true
    '.jar' = $true; '.war' = $true; '.ear' = $true; '.class' = $true; '.pyc' = $true
    '.png' = $true; '.jpg' = $true; '.jpeg' = $true; '.gif' = $true; '.ico' = $true
    '.webp' = $true; '.pdf' = $true; '.zip' = $true; '.tar' = $true; '.gz' = $true
    '.7z' = $true; '.woff' = $true; '.woff2' = $true; '.ttf' = $true; '.eot' = $true
    '.mp3' = $true; '.mp4' = $true; '.wasm' = $true; '.lockb' = $true
    '.sqlite' = $true; '.db' = $true; '.pdb' = $true; '.nupkg' = $true; '.whl' = $true
}

$lockFileNames = @{
    'package-lock.json' = $true; 'yarn.lock' = $true; 'pnpm-lock.yaml' = $true
    'poetry.lock' = $true; 'cargo.lock' = $true; 'go.sum' = $true
    'composer.lock' = $true; 'gemfile.lock' = $true
}

$scannableCodeOrConfigExts = @{
    '.java' = $true; '.kt' = $true; '.ts' = $true; '.js' = $true; '.mjs' = $true; '.cjs' = $true
    '.py' = $true; '.go' = $true; '.cs' = $true; '.rs' = $true; '.rb' = $true; '.php' = $true
    '.xml' = $true; '.gradle' = $true; '.kts' = $true; '.json' = $true; '.toml' = $true
    '.yaml' = $true; '.yml' = $true; '.tf' = $true; '.hcl' = $true; '.csproj' = $true; '.sln' = $true
    '.sql' = $true; '.proto' = $true; '.graphql' = $true; '.gql' = $true; '.prisma' = $true
    '.txt' = $false; '.md' = $false; '.ps1' = $false
}

function Test-IsSecretFile {
    param([string]$FileName, [string]$RelPath)
    $n = $FileName.ToLowerInvariant()
    $r = $RelPath.ToLowerInvariant()
    if ($n -eq '.env' -or ($n.StartsWith('.env.') -and $n -ne '.env.example' -and $n -ne '.env.sample' -and $n -ne '.env.template')) {
        return $true
    }
    if ($n -match '^(secrets?|credentials?)\.' -or $r -match '(^|[\\/])(secrets?|credentials?)[\\/]') {
        return $true
    }
    if ($n -match '\.(pem|key|pfx|p12|jks|keystore|kdbx|secret|secrets|crt)$' -or $n -match '^(id_rsa|id_ed25519|id_ecdsa|id_dsa)' -or $n -match 'service[-_]?account.*\.json$') {
        return $true
    }
    if ($n -in @('.npmrc', '.pypirc', '.netrc', '.dockercfg') -or $n -match '^terraform\.tfstate') {
        return $true
    }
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

function Test-IsSensitiveConfigFile {
    param([string]$FileName)
    $n = $FileName.ToLowerInvariant()
    if ($n -match '^(application(-[\w-]+)?\.(properties|ya?ml)|appsettings(\.[\w-]+)?\.json|\.env\.(example|sample|template)|config\.(ya?ml|json|toml)|settings\.py|.*\.tfvars)$') {
        return $true
    }
    return $false
}

function Add-UniqueItem {
    param([System.Collections.Generic.List[string]]$List, [string]$Value)
    if ([string]::IsNullOrWhiteSpace($Value)) { return }
    if (-not $List.Contains($Value)) {
        $List.Add($Value) | Out-Null
    }
}

# Evidence tracker: key -> @{ category; name; declared; imported; implemented; configured; paths }
$evidenceMap = @{}

function Register-Signal {
    param(
        [string]$Category,
        [string]$Name,
        [ValidateSet('declared_dependency', 'source_import', 'observed_implementation', 'config_presence')]
        [string]$EvidenceType,
        [string]$RelPath
    )
    $key = "$Category::$Name"
    if (-not $evidenceMap.ContainsKey($key)) {
        $evidenceMap[$key] = [ordered]@{
            category    = $Category
            name        = $Name
            declared    = $false
            imported    = $false
            implemented = $false
            configured  = $false
            paths       = New-Object System.Collections.Generic.List[string]
        }
    }
    $entry = $evidenceMap[$key]
    switch ($EvidenceType) {
        'declared_dependency'     { $entry.declared = $true }
        'source_import'           { $entry.imported = $true }
        'observed_implementation' { $entry.implemented = $true }
        'config_presence'         { $entry.configured = $true }
    }
    Add-UniqueItem -List $entry.paths -Value $RelPath
}

function Get-TopItems {
    param([System.Collections.Generic.List[string]]$List, [int]$Limit)
    if ($List.Count -le $Limit) { return @($List.ToArray()) }
    $out = New-Object System.Collections.Generic.List[string]
    for ($i = 0; $i -lt $Limit; $i++) {
        $out.Add($List[$i]) | Out-Null
    }
    return @($out.ToArray())
}

# Collect candidate files via .engineering/memory-index.json or bounded traversal
$discoverySource = 'filesystem_scan'
$candidateFiles = New-Object System.Collections.Generic.List[string]
$skippedCount = 0

$memIndexPath = Join-Path $resolvedRoot '.engineering\memory-index.json'
if (Test-Path -LiteralPath $memIndexPath -PathType Leaf) {
    try {
        $rawIdx = Get-Content -LiteralPath $memIndexPath -Raw -Encoding UTF8
        $idxObj = $rawIdx | ConvertFrom-Json
        $filesProp = $null
        if ($null -ne $idxObj) { $filesProp = $idxObj.PSObject.Properties['files'] }
        if ($null -ne $filesProp -and $null -ne $filesProp.Value) {
            $discoverySource = 'memory_index'
            $filesVal = $filesProp.Value
            if ($filesVal -is [System.Array]) {
                foreach ($item in $filesVal) {
                    if ($null -eq $item) { continue }
                    $st = ''
                    if ($item.PSObject.Properties['status']) { $st = [string]$item.status }
                    if ($st -eq 'deleted') { continue }
                    $p = ''
                    if ($item.PSObject.Properties['path']) { $p = [string]$item.path }
                    elseif ($item.PSObject.Properties['rel_path']) { $p = [string]$item.rel_path }
                    if (-not [string]::IsNullOrWhiteSpace($p)) {
                        $norm = $p.Replace('/', '\')
                        if (-not (Test-IsExcludedRelPath -RelPath $norm)) {
                            $candidateFiles.Add($norm) | Out-Null
                        } else {
                            $skippedCount++
                        }
                    }
                }
            } else {
                foreach ($prop in $filesVal.PSObject.Properties) {
                    $val = $prop.Value
                    $st = ''
                    if ($null -ne $val -and $val.PSObject.Properties['status']) {
                        $st = [string]$val.status
                    }
                    if ($st -eq 'deleted') { continue }
                    $norm = ([string]$prop.Name).Replace('/', '\')
                    if (-not (Test-IsExcludedRelPath -RelPath $norm)) {
                        $candidateFiles.Add($norm) | Out-Null
                    } else {
                        $skippedCount++
                    }
                }
            }
            if ($candidateFiles.Count -eq 0) {
                $limitations.Add(".engineering/memory-index.json contained zero active files; falling back to filesystem scan.") | Out-Null
                $discoverySource = 'filesystem_scan'
            }
        }
    } catch {
        $limitations.Add("Failed to parse .engineering/memory-index.json; falling back to filesystem scan.") | Out-Null
        $discoverySource = 'filesystem_scan'
        $candidateFiles.Clear()
    }
}

if ($discoverySource -eq 'filesystem_scan') {
    $queue = New-Object System.Collections.Generic.Queue[string]
    $queue.Enqueue($resolvedRoot)
    while ($queue.Count -gt 0 -and $candidateFiles.Count -lt ($MaxFiles * 2)) {
        $currDir = $queue.Dequeue()
        try {
            $dirInfo = New-Object System.IO.DirectoryInfo($currDir)
            if (($dirInfo.Attributes -band [System.IO.FileAttributes]::ReparsePoint) -ne 0) {
                $skippedCount++
                continue
            }
            $subDirs = $dirInfo.GetDirectories()
            foreach ($sd in $subDirs) {
                if ($excludedDirNames.ContainsKey($sd.Name.ToLowerInvariant())) {
                    $skippedCount++
                    continue
                }
                if (($sd.Attributes -band [System.IO.FileAttributes]::ReparsePoint) -ne 0) {
                    $skippedCount++
                    continue
                }
                $queue.Enqueue($sd.FullName)
            }
            $files = $dirInfo.GetFiles()
            foreach ($fi in $files) {
                $rel = $fi.FullName.Substring($resolvedRoot.Length).TrimStart('\', '/')
                $candidateFiles.Add($rel) | Out-Null
                if ($candidateFiles.Count -ge ($MaxFiles * 2)) { break }
            }
        } catch {
            $relErr = $currDir
            if ($currDir.StartsWith($resolvedRoot)) {
                $relErr = $currDir.Substring($resolvedRoot.Length).TrimStart('\', '/')
                if ([string]::IsNullOrWhiteSpace($relErr)) { $relErr = '.' }
            }
            Add-UniqueItem -List $inaccessiblePaths -Value ($relErr.Replace('\', '/'))
        }
    }
    if ($queue.Count -gt 0) {
        $limitations.Add("Directory traversal truncated at candidate bound ($($MaxFiles * 2)).") | Out-Null
    }
}

$runtimes = New-Object System.Collections.Generic.List[string]
$frameworks = New-Object System.Collections.Generic.List[string]
$apiStyles = New-Object System.Collections.Generic.List[string]
$apiContractFiles = New-Object System.Collections.Generic.List[string]
$databases = New-Object System.Collections.Generic.List[string]
$orms = New-Object System.Collections.Generic.List[string]
$migrationPaths = New-Object System.Collections.Generic.List[string]
$messaging = New-Object System.Collections.Generic.List[string]
$caching = New-Object System.Collections.Generic.List[string]
$cloudProviders = New-Object System.Collections.Generic.List[string]
$containersAndIac = New-Object System.Collections.Generic.List[string]
$cicdSystems = New-Object System.Collections.Generic.List[string]
$observability = New-Object System.Collections.Generic.List[string]
$securityTools = New-Object System.Collections.Generic.List[string]
$testingTools = New-Object System.Collections.Generic.List[string]
$configPresence = New-Object System.Collections.Generic.List[string]
$relevantPaths = New-Object System.Collections.Generic.List[string]

$filesInspected = 0
$bytesInspected = 0

foreach ($relRaw in $candidateFiles) {
    if ($filesInspected -ge $MaxFiles) {
        $limitations.Add("Scan stopped at MaxFiles limit ($MaxFiles).") | Out-Null
        break
    }

    $relFwd = $relRaw.Replace('\', '/')
    $fullPath = Join-Path $resolvedRoot $relRaw
    if (-not (Test-Path -LiteralPath $fullPath -PathType Leaf)) {
        $skippedCount++
        continue
    }

    $fileName = [System.IO.Path]::GetFileName($fullPath)
    $ext = [System.IO.Path]::GetExtension($fileName).ToLowerInvariant()

    if (Test-IsSecretFile -FileName $fileName -RelPath $relFwd) {
        $skippedCount++
        Add-UniqueItem -List $configPresence -Value '[REDACTED_SECRET_FILE] (secret_file_excluded)'
        continue
    }

    if ($binaryExtensions.ContainsKey($ext) -or $lockFileNames.ContainsKey($fileName.ToLowerInvariant())) {
        $skippedCount++
        continue
    }

    $fi = $null
    try {
        $fi = Get-Item -LiteralPath $fullPath -ErrorAction Stop
    } catch {
        Add-UniqueItem -List $inaccessiblePaths -Value $relFwd
        $skippedCount++
        continue
    }

    if ($fi.Length -gt $MaxFileBytes) {
        $skippedCount++
        continue
    }

    $lowerRel = $relFwd.ToLowerInvariant()
    $lowerName = $fileName.ToLowerInvariant()

    # Path-based signals (configs, migrations, contracts, CI/CD, IaC)
    if ($lowerRel -match '(^|/)migrations?/' -or $lowerRel -match '(^|/)alembic/' -or $lowerRel -match '(^|/)db/migrate/') {
        Add-UniqueItem -List $migrationPaths -Value $relFwd
        Register-Signal -Category 'database' -Name 'migrations' -EvidenceType 'observed_implementation' -RelPath $relFwd
        Add-UniqueItem -List $relevantPaths -Value $relFwd
    }
    if ($lowerName -match '^dockerfile(\..+)?$') {
        Add-UniqueItem -List $containersAndIac -Value 'Docker'
        Register-Signal -Category 'infra' -Name 'Docker' -EvidenceType 'observed_implementation' -RelPath $relFwd
        Add-UniqueItem -List $relevantPaths -Value $relFwd
    }
    if ($lowerName -match '^(docker-)?compose(\.\w+)?\.ya?ml$') {
        Add-UniqueItem -List $containersAndIac -Value 'Docker Compose'
        Register-Signal -Category 'infra' -Name 'Docker Compose' -EvidenceType 'config_presence' -RelPath $relFwd
        Add-UniqueItem -List $relevantPaths -Value $relFwd
    }
    if ($lowerName -eq 'chart.yaml') {
        Add-UniqueItem -List $containersAndIac -Value 'Helm'
        Register-Signal -Category 'infra' -Name 'Helm' -EvidenceType 'config_presence' -RelPath $relFwd
        Add-UniqueItem -List $relevantPaths -Value $relFwd
    }
    if ($lowerName -eq 'kustomization.yaml' -or $lowerName -eq 'kustomization.yml') {
        Add-UniqueItem -List $containersAndIac -Value 'Kustomize'
        Register-Signal -Category 'infra' -Name 'Kustomize' -EvidenceType 'config_presence' -RelPath $relFwd
        Add-UniqueItem -List $relevantPaths -Value $relFwd
    }
    if ($ext -eq '.tf' -or $ext -eq '.tfvars') {
        Add-UniqueItem -List $containersAndIac -Value 'Terraform/OpenTofu'
        Register-Signal -Category 'infra' -Name 'Terraform/OpenTofu' -EvidenceType 'observed_implementation' -RelPath $relFwd
        Add-UniqueItem -List $relevantPaths -Value $relFwd
    }
    if ($lowerName -eq 'pulumi.yaml' -or $lowerName -eq 'pulumi.yml') {
        Add-UniqueItem -List $containersAndIac -Value 'Pulumi'
        Register-Signal -Category 'infra' -Name 'Pulumi' -EvidenceType 'config_presence' -RelPath $relFwd
        Add-UniqueItem -List $relevantPaths -Value $relFwd
    }
    if ($lowerName -eq 'ansible.cfg' -or $lowerRel -match '(^|/)playbooks?/.*\.ya?ml$') {
        Add-UniqueItem -List $containersAndIac -Value 'Ansible'
        Register-Signal -Category 'infra' -Name 'Ansible' -EvidenceType 'config_presence' -RelPath $relFwd
        Add-UniqueItem -List $relevantPaths -Value $relFwd
    }
    if ($lowerRel -match '^\.github/workflows/.*\.ya?ml$') {
        Add-UniqueItem -List $cicdSystems -Value 'GitHub Actions'
        Register-Signal -Category 'cicd' -Name 'GitHub Actions' -EvidenceType 'config_presence' -RelPath $relFwd
        Add-UniqueItem -List $relevantPaths -Value $relFwd
    } elseif ($lowerName -eq '.gitlab-ci.yml') {
        Add-UniqueItem -List $cicdSystems -Value 'GitLab CI'
        Register-Signal -Category 'cicd' -Name 'GitLab CI' -EvidenceType 'config_presence' -RelPath $relFwd
        Add-UniqueItem -List $relevantPaths -Value $relFwd
    } elseif ($lowerName -eq 'azure-pipelines.yml') {
        Add-UniqueItem -List $cicdSystems -Value 'Azure Pipelines'
        Register-Signal -Category 'cicd' -Name 'Azure Pipelines' -EvidenceType 'config_presence' -RelPath $relFwd
        Add-UniqueItem -List $relevantPaths -Value $relFwd
    } elseif ($lowerName -eq 'jenkinsfile') {
        Add-UniqueItem -List $cicdSystems -Value 'Jenkins'
        Register-Signal -Category 'cicd' -Name 'Jenkins' -EvidenceType 'config_presence' -RelPath $relFwd
        Add-UniqueItem -List $relevantPaths -Value $relFwd
    }

    if ($ext -eq '.proto') {
        Add-UniqueItem -List $apiStyles -Value 'gRPC/Protobuf'
        Add-UniqueItem -List $apiContractFiles -Value $relFwd
        Register-Signal -Category 'api' -Name 'Protobuf' -EvidenceType 'observed_implementation' -RelPath $relFwd
        Add-UniqueItem -List $relevantPaths -Value $relFwd
    }
    if ($ext -eq '.graphql' -or $ext -eq '.gql') {
        Add-UniqueItem -List $apiStyles -Value 'GraphQL'
        Add-UniqueItem -List $apiContractFiles -Value $relFwd
        Register-Signal -Category 'api' -Name 'GraphQL' -EvidenceType 'observed_implementation' -RelPath $relFwd
        Add-UniqueItem -List $relevantPaths -Value $relFwd
    }
    if ($lowerName -eq 'schema.prisma') {
        Add-UniqueItem -List $orms -Value 'Prisma'
        Register-Signal -Category 'orm' -Name 'Prisma' -EvidenceType 'observed_implementation' -RelPath $relFwd
        Add-UniqueItem -List $relevantPaths -Value $relFwd
    }
    if ($ext -eq '.sql') {
        Register-Signal -Category 'database' -Name 'SQL' -EvidenceType 'observed_implementation' -RelPath $relFwd
        Add-UniqueItem -List $relevantPaths -Value $relFwd
    }

    if (Test-IsSensitiveConfigFile -FileName $fileName) {
        Add-UniqueItem -List $configPresence -Value $relFwd
        Register-Signal -Category 'config' -Name $fileName -EvidenceType 'config_presence' -RelPath $relFwd
        Add-UniqueItem -List $relevantPaths -Value $relFwd
        # Do not read sensitive config file contents to avoid exposing secrets
        $filesInspected++
        continue
    }

    # Skip non-code/non-manifest/non-config files (e.g. .md, .ps1, .txt) from content regexes
    $isKnownManifestName = ($lowerName -in @('pom.xml', 'build.gradle', 'build.gradle.kts', 'package.json', 'pyproject.toml', 'requirements.txt', 'pipfile', 'go.mod', 'cargo.toml', 'gemfile', 'composer.json', 'sqlc.yaml', 'sqlc.yml', 'jenkinsfile', 'dockerfile')) -or ($lowerName -match '^dockerfile(\..+)?$')
    $isScannableExt = $scannableCodeOrConfigExts.ContainsKey($ext) -and $scannableCodeOrConfigExts[$ext]
    if (-not $isKnownManifestName -and -not $isScannableExt) {
        $skippedCount++
        continue
    }

    # Read safe text files
    $content = ''
    try {
        $content = [System.IO.File]::ReadAllText($fullPath)
    } catch {
        Add-UniqueItem -List $inaccessiblePaths -Value $relFwd
        $skippedCount++
        continue
    }
    if ($content.IndexOf([char]0) -ge 0) {
        $skippedCount++
        continue
    }
    $filesInspected++
    $bytesInspected += [long]$fi.Length

    $isManifest = $false
    if ($lowerName -in @('pom.xml', 'build.gradle', 'build.gradle.kts', 'package.json', 'pyproject.toml', 'requirements.txt', 'pipfile', 'go.mod', 'cargo.toml', 'gemfile', 'composer.json') -or $ext -in @('.csproj', '.sln')) {
        $isManifest = $true
        Add-UniqueItem -List $relevantPaths -Value $relFwd
    }

    # Manifest / declared dependency detection
    if ($lowerName -eq 'pom.xml' -or $lowerName -eq 'build.gradle' -or $lowerName -eq 'build.gradle.kts') {
        Add-UniqueItem -List $runtimes -Value 'Java'
        if ($lowerName -eq 'pom.xml') { Register-Signal -Category 'build' -Name 'Maven' -EvidenceType 'config_presence' -RelPath $relFwd }
        else { Register-Signal -Category 'build' -Name 'Gradle' -EvidenceType 'config_presence' -RelPath $relFwd }
        if ($content -match 'spring-boot') { Add-UniqueItem -List $frameworks -Value 'Spring Boot'; Register-Signal -Category 'framework' -Name 'Spring Boot' -EvidenceType 'declared_dependency' -RelPath $relFwd }
        if ($content -match 'spring-security|spring-boot-starter-security') { Add-UniqueItem -List $securityTools -Value 'Spring Security'; Register-Signal -Category 'security' -Name 'Spring Security' -EvidenceType 'declared_dependency' -RelPath $relFwd }
        if ($content -match 'hibernate|spring-boot-starter-data-jpa') { Add-UniqueItem -List $orms -Value 'Hibernate/JPA'; Register-Signal -Category 'orm' -Name 'Hibernate/JPA' -EvidenceType 'declared_dependency' -RelPath $relFwd }
        if ($content -match 'junit') { Add-UniqueItem -List $testingTools -Value 'JUnit'; Register-Signal -Category 'testing' -Name 'JUnit' -EvidenceType 'declared_dependency' -RelPath $relFwd }
        if ($content -match 'testcontainers') { Add-UniqueItem -List $testingTools -Value 'Testcontainers'; Register-Signal -Category 'testing' -Name 'Testcontainers' -EvidenceType 'declared_dependency' -RelPath $relFwd }
        if ($content -match 'micrometer') { Add-UniqueItem -List $observability -Value 'Micrometer'; Register-Signal -Category 'observability' -Name 'Micrometer' -EvidenceType 'declared_dependency' -RelPath $relFwd }
        if ($content -match 'flyway|liquibase') { Add-UniqueItem -List $databases -Value 'SQL Migrations'; Register-Signal -Category 'database' -Name 'Flyway/Liquibase' -EvidenceType 'declared_dependency' -RelPath $relFwd }
    } elseif ($lowerName -eq 'package.json') {
        Add-UniqueItem -List $runtimes -Value 'Node.js'
        $pkgDeps = New-Object 'System.Collections.Generic.HashSet[string]' ([System.StringComparer]::OrdinalIgnoreCase)
        $parsedPkg = $false
        try {
            $pkgObj = $content | ConvertFrom-Json
            if ($null -ne $pkgObj) {
                $parsedPkg = $true
                foreach ($sec in @('dependencies', 'devDependencies', 'peerDependencies', 'optionalDependencies')) {
                    $secProp = $pkgObj.PSObject.Properties[$sec]
                    if ($null -ne $secProp -and $null -ne $secProp.Value) {
                        foreach ($dp in $secProp.Value.PSObject.Properties) {
                            [void]$pkgDeps.Add([string]$dp.Name)
                        }
                    }
                }
            }
        } catch {
            $parsedPkg = $false
        }
        $nodePairs = @(
            @{ keys = @('express'); pat = '"express"'; name = 'Express'; cat = 'framework'; target = $frameworks },
            @{ prefix = '@nestjs/'; pat = '"@nestjs/'; name = 'NestJS'; cat = 'framework'; target = $frameworks },
            @{ keys = @('fastify'); pat = '"fastify"'; name = 'Fastify'; cat = 'framework'; target = $frameworks },
            @{ keys = @('hono'); pat = '"hono"'; name = 'Hono'; cat = 'framework'; target = $frameworks },
            @{ keys = @('koa'); pat = '"koa"'; name = 'Koa'; cat = 'framework'; target = $frameworks },
            @{ keys = @('prisma', '@prisma/client'); pat = '"prisma"|"@prisma/client"'; name = 'Prisma'; cat = 'orm'; target = $orms },
            @{ keys = @('drizzle-orm'); pat = '"drizzle-orm"'; name = 'Drizzle'; cat = 'orm'; target = $orms },
            @{ keys = @('typeorm'); pat = '"typeorm"'; name = 'TypeORM'; cat = 'orm'; target = $orms },
            @{ keys = @('sequelize'); pat = '"sequelize"'; name = 'Sequelize'; cat = 'orm'; target = $orms },
            @{ keys = @('bullmq'); pat = '"bullmq"'; name = 'BullMQ'; cat = 'messaging'; target = $messaging },
            @{ keys = @('kafkajs'); pat = '"kafkajs"'; name = 'Kafka'; cat = 'messaging'; target = $messaging },
            @{ keys = @('amqplib'); pat = '"amqplib"'; name = 'RabbitMQ'; cat = 'messaging'; target = $messaging },
            @{ keys = @('nats'); pat = '"nats"'; name = 'NATS'; cat = 'messaging'; target = $messaging },
            @{ keys = @('ioredis', 'redis'); pat = '"ioredis"|"redis"'; name = 'Redis/Valkey'; cat = 'cache'; target = $caching },
            @{ prefix = '@opentelemetry/'; pat = '"@opentelemetry/'; name = 'OpenTelemetry'; cat = 'observability'; target = $observability },
            @{ keys = @('prom-client'); pat = '"prom-client"'; name = 'Prometheus'; cat = 'observability'; target = $observability },
            @{ keys = @('pino', 'winston'); pat = '"pino"|"winston"'; name = 'Structured Logging'; cat = 'observability'; target = $observability },
            @{ keys = @('jest'); pat = '"jest"'; name = 'Jest'; cat = 'testing'; target = $testingTools },
            @{ keys = @('vitest'); pat = '"vitest"'; name = 'Vitest'; cat = 'testing'; target = $testingTools },
            @{ prefix = '@pact-foundation/'; pat = '"@pact-foundation/'; name = 'Pact'; cat = 'testing'; target = $testingTools },
            @{ keys = @('testcontainers'); pat = '"testcontainers"'; name = 'Testcontainers'; cat = 'testing'; target = $testingTools }
        )
        foreach ($np in $nodePairs) {
            $matched = $false
            if ($parsedPkg) {
                if ($np.ContainsKey('keys')) {
                    foreach ($dk in $np.keys) {
                        if ($pkgDeps.Contains($dk)) { $matched = $true; break }
                    }
                } elseif ($np.ContainsKey('prefix')) {
                    foreach ($dk in $pkgDeps) {
                        if ($dk.StartsWith($np.prefix, [System.StringComparison]::OrdinalIgnoreCase)) { $matched = $true; break }
                    }
                }
            } elseif ($content -match $np.pat) {
                $matched = $true
            }
            if ($matched) {
                Add-UniqueItem -List $np.target -Value $np.name
                Register-Signal -Category $np.cat -Name $np.name -EvidenceType 'declared_dependency' -RelPath $relFwd
            }
        }
    } elseif ($lowerName -in @('pyproject.toml', 'requirements.txt', 'pipfile')) {
        Add-UniqueItem -List $runtimes -Value 'Python'
        $pyPairs = @(
            @{ pat = '(?i)\bfastapi\b'; name = 'FastAPI'; cat = 'framework'; target = $frameworks },
            @{ pat = '(?i)\bdjango\b'; name = 'Django'; cat = 'framework'; target = $frameworks },
            @{ pat = '(?i)\bflask\b'; name = 'Flask'; cat = 'framework'; target = $frameworks },
            @{ pat = '(?i)\bsqlalchemy\b'; name = 'SQLAlchemy'; cat = 'orm'; target = $orms },
            @{ pat = '(?i)\balembic\b'; name = 'Alembic'; cat = 'database'; target = $databases },
            @{ pat = '(?i)\bcelery\b'; name = 'Celery'; cat = 'messaging'; target = $messaging },
            @{ pat = '(?i)\bpytest\b'; name = 'pytest'; cat = 'testing'; target = $testingTools },
            @{ pat = '(?i)opentelemetry'; name = 'OpenTelemetry'; cat = 'observability'; target = $observability },
            @{ pat = '(?i)\bredis\b|\bvalkey\b'; name = 'Redis/Valkey'; cat = 'cache'; target = $caching },
            @{ pat = '(?i)\bconfluent-kafka\b|\bkafka-python\b'; name = 'Kafka'; cat = 'messaging'; target = $messaging },
            @{ pat = '(?i)\bpika\b'; name = 'RabbitMQ'; cat = 'messaging'; target = $messaging }
        )
        foreach ($pp in $pyPairs) {
            if ($content -match $pp.pat) {
                Add-UniqueItem -List $pp.target -Value $pp.name
                Register-Signal -Category $pp.cat -Name $pp.name -EvidenceType 'declared_dependency' -RelPath $relFwd
            }
        }
    } elseif ($lowerName -eq 'go.mod') {
        Add-UniqueItem -List $runtimes -Value 'Go'
        $goPairs = @(
            @{ pat = 'github\.com/gin-gonic/gin'; name = 'Gin'; cat = 'framework'; target = $frameworks },
            @{ pat = 'github\.com/labstack/echo'; name = 'Echo'; cat = 'framework'; target = $frameworks },
            @{ pat = 'github\.com/gofiber/fiber'; name = 'Fiber'; cat = 'framework'; target = $frameworks },
            @{ pat = 'github\.com/go-chi/chi'; name = 'Chi'; cat = 'framework'; target = $frameworks },
            @{ pat = 'google\.golang\.org/grpc'; name = 'gRPC'; cat = 'api'; target = $apiStyles },
            @{ pat = 'gorm\.io/gorm'; name = 'GORM'; cat = 'orm'; target = $orms },
            @{ pat = 'github\.com/jackc/pgx'; name = 'PostgreSQL (pgx)'; cat = 'database'; target = $databases },
            @{ pat = 'go\.opentelemetry\.io/otel'; name = 'OpenTelemetry'; cat = 'observability'; target = $observability },
            @{ pat = 'github\.com/nats-io/nats\.go'; name = 'NATS'; cat = 'messaging'; target = $messaging },
            @{ pat = 'github\.com/redis/go-redis'; name = 'Redis/Valkey'; cat = 'cache'; target = $caching }
        )
        foreach ($gp in $goPairs) {
            if ($content -match $gp.pat) {
                Add-UniqueItem -List $gp.target -Value $gp.name
                Register-Signal -Category $gp.cat -Name $gp.name -EvidenceType 'declared_dependency' -RelPath $relFwd
            }
        }
    } elseif ($ext -in @('.csproj', '.sln')) {
        Add-UniqueItem -List $runtimes -Value '.NET'
        if ($content -match 'Microsoft\.AspNetCore|Sdk="Microsoft\.NET\.Sdk\.Web"') {
            Add-UniqueItem -List $frameworks -Value 'ASP.NET Core'
            Register-Signal -Category 'framework' -Name 'ASP.NET Core' -EvidenceType 'declared_dependency' -RelPath $relFwd
        }
        if ($content -match 'Microsoft\.EntityFrameworkCore') {
            Add-UniqueItem -List $orms -Value 'Entity Framework Core'
            Register-Signal -Category 'orm' -Name 'Entity Framework Core' -EvidenceType 'declared_dependency' -RelPath $relFwd
        }
    } elseif ($lowerName -eq 'cargo.toml') {
        Add-UniqueItem -List $runtimes -Value 'Rust'
        if ($content -match '\baxum\b') { Add-UniqueItem -List $frameworks -Value 'Axum'; Register-Signal -Category 'framework' -Name 'Axum' -EvidenceType 'declared_dependency' -RelPath $relFwd }
        if ($content -match '\btokio\b') { Add-UniqueItem -List $frameworks -Value 'Tokio'; Register-Signal -Category 'framework' -Name 'Tokio' -EvidenceType 'declared_dependency' -RelPath $relFwd }
        if ($content -match '\bsqlx\b') { Add-UniqueItem -List $orms -Value 'SQLx'; Register-Signal -Category 'orm' -Name 'SQLx' -EvidenceType 'declared_dependency' -RelPath $relFwd }
    } elseif ($lowerName -eq 'gemfile') {
        Add-UniqueItem -List $runtimes -Value 'Ruby (reference)'
        if ($content -match '\brails\b') { Add-UniqueItem -List $frameworks -Value 'Rails (reference)'; Register-Signal -Category 'framework' -Name 'Rails' -EvidenceType 'declared_dependency' -RelPath $relFwd }
    } elseif ($lowerName -eq 'composer.json') {
        Add-UniqueItem -List $runtimes -Value 'PHP (reference)'
        if ($content -match 'laravel/framework') { Add-UniqueItem -List $frameworks -Value 'Laravel (reference)'; Register-Signal -Category 'framework' -Name 'Laravel' -EvidenceType 'declared_dependency' -RelPath $relFwd }
    } elseif ($lowerName -eq 'sqlc.yaml' -or $lowerName -eq 'sqlc.yml') {
        Add-UniqueItem -List $orms -Value 'sqlc'
        Register-Signal -Category 'orm' -Name 'sqlc' -EvidenceType 'config_presence' -RelPath $relFwd
    }

    # Contract & YAML/JSON config inspection (non-sensitive)
    if ($ext -in @('.yaml', '.yml', '.json')) {
        if ($content -match '(?m)^\s*"?openapi"?\s*:' -or $content -match '(?m)^\s*"?swagger"?\s*:') {
            Add-UniqueItem -List $apiStyles -Value 'REST/OpenAPI'
            Add-UniqueItem -List $apiContractFiles -Value $relFwd
            Register-Signal -Category 'api' -Name 'OpenAPI/Swagger' -EvidenceType 'config_presence' -RelPath $relFwd
        }
        if ($content -match '(?m)^\s*"?asyncapi"?\s*:') {
            Add-UniqueItem -List $apiStyles -Value 'AsyncAPI'
            Add-UniqueItem -List $apiContractFiles -Value $relFwd
            Register-Signal -Category 'api' -Name 'AsyncAPI' -EvidenceType 'config_presence' -RelPath $relFwd
        }
        if ($content -match 'kind:\s*(Deployment|Service|StatefulSet|Ingress|CronJob)' -and $content -match 'apiVersion:') {
            Add-UniqueItem -List $containersAndIac -Value 'Kubernetes'
            Register-Signal -Category 'infra' -Name 'Kubernetes' -EvidenceType 'observed_implementation' -RelPath $relFwd
        }
        if ($content -match 'prometheus|scrape_configs') {
            Add-UniqueItem -List $observability -Value 'Prometheus'
            Register-Signal -Category 'observability' -Name 'Prometheus' -EvidenceType 'config_presence' -RelPath $relFwd
        }
        if ($content -match 'grafana|loki|tempo|jaeger') {
            if ($content -match 'grafana') { Add-UniqueItem -List $observability -Value 'Grafana'; Register-Signal -Category 'observability' -Name 'Grafana' -EvidenceType 'config_presence' -RelPath $relFwd }
            if ($content -match 'jaeger') { Add-UniqueItem -List $observability -Value 'Jaeger'; Register-Signal -Category 'observability' -Name 'Jaeger' -EvidenceType 'config_presence' -RelPath $relFwd }
        }
    }

    # Source file import & implementation signals
    if (-not $isManifest -and $ext -in @('.java', '.kt', '.ts', '.js', '.mjs', '.cjs', '.py', '.go', '.cs', '.rs', '.rb', '.php')) {
        # Imports (ESM, Python, Java, C#, Rust, CommonJS require, and Go single/multi-line import blocks)
        $hasFrameworkImport = ($content -match '(?m)^(import|from|using|use)\s+.*(springframework|express|@nestjs|fastify|hono|fastapi|django|flask|gin-gonic|labstack/echo|gofiber|go-chi|AspNetCore|axum)') -or
                              ($content -match 'require\(\s*[''"](express|@nestjs/[^''"]+|fastify|hono|koa)[''"]\s*\)') -or
                              ($ext -eq '.go' -and $content -match '(?s)import\s*\(.*?(gin-gonic/gin|labstack/echo|gofiber/fiber|go-chi/chi).*?\)')
        if ($hasFrameworkImport) {
            if ($content -match 'springframework') { Add-UniqueItem -List $frameworks -Value 'Spring Boot'; Register-Signal -Category 'framework' -Name 'Spring Boot' -EvidenceType 'source_import' -RelPath $relFwd }
            if ($content -match '\bexpress\b') { Add-UniqueItem -List $frameworks -Value 'Express'; Register-Signal -Category 'framework' -Name 'Express' -EvidenceType 'source_import' -RelPath $relFwd }
            if ($content -match '@nestjs') { Add-UniqueItem -List $frameworks -Value 'NestJS'; Register-Signal -Category 'framework' -Name 'NestJS' -EvidenceType 'source_import' -RelPath $relFwd }
            if ($content -match 'fastify') { Add-UniqueItem -List $frameworks -Value 'Fastify'; Register-Signal -Category 'framework' -Name 'Fastify' -EvidenceType 'source_import' -RelPath $relFwd }
            if ($content -match '\bhono\b') { Add-UniqueItem -List $frameworks -Value 'Hono'; Register-Signal -Category 'framework' -Name 'Hono' -EvidenceType 'source_import' -RelPath $relFwd }
            if ($content -match '\bkoa\b') { Add-UniqueItem -List $frameworks -Value 'Koa'; Register-Signal -Category 'framework' -Name 'Koa' -EvidenceType 'source_import' -RelPath $relFwd }
            if ($content -match 'fastapi') { Add-UniqueItem -List $frameworks -Value 'FastAPI'; Register-Signal -Category 'framework' -Name 'FastAPI' -EvidenceType 'source_import' -RelPath $relFwd }
            if ($content -match 'django') { Add-UniqueItem -List $frameworks -Value 'Django'; Register-Signal -Category 'framework' -Name 'Django' -EvidenceType 'source_import' -RelPath $relFwd }
            if ($content -match '\bflask\b') { Add-UniqueItem -List $frameworks -Value 'Flask'; Register-Signal -Category 'framework' -Name 'Flask' -EvidenceType 'source_import' -RelPath $relFwd }
            if ($content -match 'gin-gonic') { Add-UniqueItem -List $frameworks -Value 'Gin'; Register-Signal -Category 'framework' -Name 'Gin' -EvidenceType 'source_import' -RelPath $relFwd }
            if ($content -match 'labstack/echo') { Add-UniqueItem -List $frameworks -Value 'Echo'; Register-Signal -Category 'framework' -Name 'Echo' -EvidenceType 'source_import' -RelPath $relFwd }
            if ($content -match 'gofiber') { Add-UniqueItem -List $frameworks -Value 'Fiber'; Register-Signal -Category 'framework' -Name 'Fiber' -EvidenceType 'source_import' -RelPath $relFwd }
            if ($content -match 'go-chi') { Add-UniqueItem -List $frameworks -Value 'Chi'; Register-Signal -Category 'framework' -Name 'Chi' -EvidenceType 'source_import' -RelPath $relFwd }
            if ($content -match 'AspNetCore') { Add-UniqueItem -List $frameworks -Value 'ASP.NET Core'; Register-Signal -Category 'framework' -Name 'ASP.NET Core' -EvidenceType 'source_import' -RelPath $relFwd }
            if ($content -match 'axum') { Add-UniqueItem -List $frameworks -Value 'Axum'; Register-Signal -Category 'framework' -Name 'Axum' -EvidenceType 'source_import' -RelPath $relFwd }
        }
        if ($content -match '(?m)^(import|from|const|let|var|using|use)\b.*(prisma|drizzle|typeorm|sequelize|sqlalchemy|gorm|sqlx|EntityFrameworkCore|hibernate|javax\.persistence|jakarta\.persistence)') {
            if ($content -match 'prisma') { Add-UniqueItem -List $orms -Value 'Prisma'; Register-Signal -Category 'orm' -Name 'Prisma' -EvidenceType 'source_import' -RelPath $relFwd }
            if ($content -match 'sqlalchemy') { Add-UniqueItem -List $orms -Value 'SQLAlchemy'; Register-Signal -Category 'orm' -Name 'SQLAlchemy' -EvidenceType 'source_import' -RelPath $relFwd }
            if ($content -match 'gorm') { Add-UniqueItem -List $orms -Value 'GORM'; Register-Signal -Category 'orm' -Name 'GORM' -EvidenceType 'source_import' -RelPath $relFwd }
        }
        if ($content -match '(kafka|amqplib|rabbitmq|\bnats\b|\bredis\b|\bvalkey\b|@aws-sdk/client-sqs|boto3.*sqs|@azure/service-bus|@google-cloud/pubsub|celery|bullmq)') {
            if ($content -match 'kafka') { Add-UniqueItem -List $messaging -Value 'Kafka'; Register-Signal -Category 'messaging' -Name 'Kafka' -EvidenceType 'source_import' -RelPath $relFwd }
            if ($content -match 'amqplib|rabbitmq') { Add-UniqueItem -List $messaging -Value 'RabbitMQ'; Register-Signal -Category 'messaging' -Name 'RabbitMQ' -EvidenceType 'source_import' -RelPath $relFwd }
            if ($content -match '\bnats\b') { Add-UniqueItem -List $messaging -Value 'NATS'; Register-Signal -Category 'messaging' -Name 'NATS' -EvidenceType 'source_import' -RelPath $relFwd }
            if ($content -match '\b(redis|valkey)\b') { Add-UniqueItem -List $caching -Value 'Redis/Valkey'; Register-Signal -Category 'cache' -Name 'Redis/Valkey' -EvidenceType 'source_import' -RelPath $relFwd }
            if ($content -match 'sqs|sns') { Add-UniqueItem -List $messaging -Value 'AWS SQS/SNS'; Register-Signal -Category 'messaging' -Name 'AWS SQS/SNS' -EvidenceType 'source_import' -RelPath $relFwd }
            if ($content -match 'service-bus|ServiceBus') { Add-UniqueItem -List $messaging -Value 'Azure Service Bus'; Register-Signal -Category 'messaging' -Name 'Azure Service Bus' -EvidenceType 'source_import' -RelPath $relFwd }
            if ($content -match 'pubsub|PubSub') { Add-UniqueItem -List $messaging -Value 'Google Pub/Sub'; Register-Signal -Category 'messaging' -Name 'Google Pub/Sub' -EvidenceType 'source_import' -RelPath $relFwd }
        }
        if ($content -match 'opentelemetry|\botel\b') {
            Add-UniqueItem -List $observability -Value 'OpenTelemetry'
            Register-Signal -Category 'observability' -Name 'OpenTelemetry' -EvidenceType 'source_import' -RelPath $relFwd
        }
        # Observed route/handler/websocket/SSE/pool implementations
        if ($content -match '(@RestController|@RequestMapping|@GetMapping|@Controller\(|app\.(get|post|put|delete)\(|router\.(get|post)\(|@(app|router)\.(get|post)|MapGet\(|http\.HandleFunc)') {
            Add-UniqueItem -List $apiStyles -Value 'REST'
            Register-Signal -Category 'api' -Name 'HTTP Routes' -EvidenceType 'observed_implementation' -RelPath $relFwd
            Add-UniqueItem -List $relevantPaths -Value $relFwd
        }
        if ($content -match '(WebSocket|Socket\.IO|ws\.Server|ServerSentEvents|EventSource|text/event-stream|StreamingResponse)') {
            if ($content -match 'WebSocket|Socket\.IO|ws\.Server') { Add-UniqueItem -List $apiStyles -Value 'WebSockets' }
            if ($content -match 'ServerSentEvents|text/event-stream|StreamingResponse') { Add-UniqueItem -List $apiStyles -Value 'SSE' }
            Register-Signal -Category 'api' -Name 'Streaming' -EvidenceType 'observed_implementation' -RelPath $relFwd
        }
        if ($content -match '(HikariConfig|pgxpool|pool_size|connectionLimit|MaxOpenConns)') {
            Add-UniqueItem -List $databases -Value 'Connection Pool'
            Register-Signal -Category 'database' -Name 'Connection Pool' -EvidenceType 'observed_implementation' -RelPath $relFwd
        }
    }

    # Cloud, security, testing & DB signals across code/config/IaC files (excluding docs/scripts)
    if ($content -match '(@aws-sdk|aws_region|arn:aws:|AWS_ACCESS_KEY|provider\s+"aws")') {
        Add-UniqueItem -List $cloudProviders -Value 'AWS'
        Register-Signal -Category 'cloud' -Name 'AWS' -EvidenceType 'config_presence' -RelPath $relFwd
    }
    if ($content -match '(@azure/|azurerm|provider\s+"azurerm"|AZURE_)') {
        Add-UniqueItem -List $cloudProviders -Value 'Azure'
        Register-Signal -Category 'cloud' -Name 'Azure' -EvidenceType 'config_presence' -RelPath $relFwd
    }
    if ($content -match '(@google-cloud/|google-cloud-|provider\s+"google"|GCP_)') {
        Add-UniqueItem -List $cloudProviders -Value 'Google Cloud'
        Register-Signal -Category 'cloud' -Name 'Google Cloud' -EvidenceType 'config_presence' -RelPath $relFwd
    }
    if ($content -match '(gitleaks|trivy|semgrep|checkov|syft|grype)') {
        if ($content -match 'gitleaks') { Add-UniqueItem -List $securityTools -Value 'Gitleaks'; Register-Signal -Category 'security' -Name 'Gitleaks' -EvidenceType 'config_presence' -RelPath $relFwd }
        if ($content -match 'trivy') { Add-UniqueItem -List $securityTools -Value 'Trivy'; Register-Signal -Category 'security' -Name 'Trivy' -EvidenceType 'config_presence' -RelPath $relFwd }
        if ($content -match 'semgrep') { Add-UniqueItem -List $securityTools -Value 'Semgrep'; Register-Signal -Category 'security' -Name 'Semgrep' -EvidenceType 'config_presence' -RelPath $relFwd }
        if ($content -match 'checkov') { Add-UniqueItem -List $securityTools -Value 'Checkov'; Register-Signal -Category 'security' -Name 'Checkov' -EvidenceType 'config_presence' -RelPath $relFwd }
        if ($content -match 'syft') { Add-UniqueItem -List $securityTools -Value 'Syft'; Register-Signal -Category 'security' -Name 'Syft' -EvidenceType 'config_presence' -RelPath $relFwd }
        if ($content -match 'grype') { Add-UniqueItem -List $securityTools -Value 'Grype'; Register-Signal -Category 'security' -Name 'Grype' -EvidenceType 'config_presence' -RelPath $relFwd }
    }
    if ($content -match '(?i)\b(k6|locust|gatling|jmeter)\b') {
        Add-UniqueItem -List $testingTools -Value 'Load Testing'
        Register-Signal -Category 'testing' -Name 'Load Testing' -EvidenceType 'config_presence' -RelPath $relFwd
    }
    if ($content -match '(?i)(postgres|postgresql|mysql|mssql|sqlserver|oracle|sqlite|mongodb|dynamodb|cassandra|opensearch|elasticsearch|clickhouse|neo4j|pgvector)') {
        if ($content -match '(?i)postgres') { Add-UniqueItem -List $databases -Value 'PostgreSQL'; Register-Signal -Category 'database' -Name 'PostgreSQL' -EvidenceType 'config_presence' -RelPath $relFwd }
        if ($content -match '(?i)mysql') { Add-UniqueItem -List $databases -Value 'MySQL'; Register-Signal -Category 'database' -Name 'MySQL' -EvidenceType 'config_presence' -RelPath $relFwd }
        if ($content -match '(?i)mssql|sqlserver') { Add-UniqueItem -List $databases -Value 'SQL Server'; Register-Signal -Category 'database' -Name 'SQL Server' -EvidenceType 'config_presence' -RelPath $relFwd }
        if ($content -match '(?i)oracle') { Add-UniqueItem -List $databases -Value 'Oracle'; Register-Signal -Category 'database' -Name 'Oracle' -EvidenceType 'config_presence' -RelPath $relFwd }
        if ($content -match '(?i)sqlite') { Add-UniqueItem -List $databases -Value 'SQLite'; Register-Signal -Category 'database' -Name 'SQLite' -EvidenceType 'config_presence' -RelPath $relFwd }
        if ($content -match '(?i)mongodb') { Add-UniqueItem -List $databases -Value 'MongoDB'; Register-Signal -Category 'database' -Name 'MongoDB' -EvidenceType 'config_presence' -RelPath $relFwd }
        if ($content -match '(?i)dynamodb') { Add-UniqueItem -List $databases -Value 'DynamoDB'; Register-Signal -Category 'database' -Name 'DynamoDB' -EvidenceType 'config_presence' -RelPath $relFwd }
        if ($content -match '(?i)cassandra') { Add-UniqueItem -List $databases -Value 'Cassandra'; Register-Signal -Category 'database' -Name 'Cassandra' -EvidenceType 'config_presence' -RelPath $relFwd }
        if ($content -match '(?i)opensearch|elasticsearch') { Add-UniqueItem -List $databases -Value 'OpenSearch/Elasticsearch'; Register-Signal -Category 'database' -Name 'OpenSearch/Elasticsearch' -EvidenceType 'config_presence' -RelPath $relFwd }
        if ($content -match '(?i)clickhouse') { Add-UniqueItem -List $databases -Value 'ClickHouse'; Register-Signal -Category 'database' -Name 'ClickHouse' -EvidenceType 'config_presence' -RelPath $relFwd }
        if ($content -match '(?i)neo4j') { Add-UniqueItem -List $databases -Value 'Neo4j'; Register-Signal -Category 'database' -Name 'Neo4j' -EvidenceType 'config_presence' -RelPath $relFwd }
        if ($content -match '(?i)pgvector') { Add-UniqueItem -List $databases -Value 'pgvector'; Register-Signal -Category 'database' -Name 'pgvector' -EvidenceType 'config_presence' -RelPath $relFwd }
    }
}

# Build 5-class evidence summary distinguishing declaration from verified/unverified source usage
$evidenceList = New-Object System.Collections.Generic.List[object]
foreach ($k in ($evidenceMap.Keys | Sort-Object)) {
    $e = $evidenceMap[$k]
    $classification = 'unverified_usage'
    $usageStatus = 'unverified_usage'
    if ($e.implemented) {
        $classification = 'observed_implementation'
        $usageStatus = 'verified_usage'
    } elseif ($e.imported) {
        $classification = 'source_import'
        $usageStatus = 'verified_usage'
    } elseif ($e.declared) {
        $classification = 'declared_dependency'
        $usageStatus = 'unverified_usage'
    } elseif ($e.configured) {
        $classification = 'config_presence'
        $usageStatus = 'config_only'
    }
    $evidenceList.Add([ordered]@{
        category                = $e.category
        name                    = $e.name
        classification          = $classification
        usage_status            = $usageStatus
        declared_dependency     = [bool]$e.declared
        source_import           = [bool]$e.imported
        observed_implementation = [bool]$e.implemented
        config_presence         = [bool]$e.configured
        paths                   = @(Get-TopItems -List $e.paths -Limit $TopK)
    }) | Out-Null
}

$confidence = 'low'
if ($filesInspected -gt 0 -and ($frameworks.Count -gt 0 -or $apiContractFiles.Count -gt 0 -or $containersAndIac.Count -gt 0)) {
    $confidence = 'high'
} elseif ($filesInspected -gt 0) {
    $confidence = 'medium'
}

$stopwatch.Stop()

$result = [ordered]@{
    repository_root    = $resolvedRoot
    discovery_source   = $discoverySource
    runtimes           = @($runtimes.ToArray())
    frameworks         = @($frameworks.ToArray())
    api_styles         = @($apiStyles.ToArray())
    api_contract_files = @(Get-TopItems -List $apiContractFiles -Limit $TopK)
    databases          = @($databases.ToArray())
    orms               = @($orms.ToArray())
    migration_paths    = @(Get-TopItems -List $migrationPaths -Limit $TopK)
    messaging          = @($messaging.ToArray())
    caching            = @($caching.ToArray())
    cloud_providers    = @($cloudProviders.ToArray())
    containers_and_iac = @($containersAndIac.ToArray())
    cicd_systems       = @($cicdSystems.ToArray())
    observability      = @($observability.ToArray())
    security_tools     = @($securityTools.ToArray())
    testing_tools      = @($testingTools.ToArray())
    config_presence    = @(Get-TopItems -List $configPresence -Limit $TopK)
    evidence           = @($evidenceList.ToArray())
    relevant_paths     = @(Get-TopItems -List $relevantPaths -Limit $TopK)
    scan_stats         = [ordered]@{
        files_inspected     = $filesInspected
        files_skipped       = $skippedCount
        bytes_inspected     = $bytesInspected
        estimated_tokens    = [int][Math]::Ceiling($bytesInspected / 4.0)
        token_estimate_note = 'Estimated as ceiling(bytes_inspected / 4); not provider-reported usage.'
        duration_ms         = [int]$stopwatch.ElapsedMilliseconds
        bounded             = $true
        max_files           = $MaxFiles
        max_file_bytes      = $MaxFileBytes
        top_k               = $TopK
    }
    inaccessible_paths = @($inaccessiblePaths.ToArray())
    confidence         = $confidence
    limitations        = @($limitations.ToArray())
}

if ($AsJson) {
    $result | ConvertTo-Json -Depth 7
} else {
    Write-Host "=== Backend Profile ($resolvedRoot) ===" -ForegroundColor Cyan
    Write-Host "Discovery: $discoverySource | Confidence: $confidence | Files: $filesInspected (skipped: $skippedCount) | $($stopwatch.ElapsedMilliseconds) ms"
    Write-Host "Runtimes:   $($runtimes -join ', ')"
    Write-Host "Frameworks: $($frameworks -join ', ')"
    Write-Host "APIs:       $($apiStyles -join ', ')"
    Write-Host "Databases:  $($databases -join ', ') | ORMs: $($orms -join ', ')"
    Write-Host "Messaging:  $($messaging -join ', ') | Cache: $($caching -join ', ')"
    Write-Host "Cloud/IaC:  $($cloudProviders -join ', ') | $($containersAndIac -join ', ')"
    Write-Host "CI/CD:      $($cicdSystems -join ', ')"
    Write-Host "Observab.:  $($observability -join ', ')"
    Write-Host "Sec/Test:   $($securityTools -join ', ') | $($testingTools -join ', ')"
}
exit 0
