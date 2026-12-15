<#
.SYNOPSIS
    Read-only Project Intelligence Engine for Antigravity-Engineering-Kit (v1.5.0).
.DESCRIPTION
    Scans a target repository with bounded reads, skipping ignored/generated directories
    and secret files, and produces an evidence-backed structured project profile with
    confidence scores and file citations. Windows PowerShell 5.1 compatible.
#>

[CmdletBinding()]
param(
    [Parameter(Mandatory = $true)]
    [string]$TargetPath,

    [int]$MaxFiles = 400,
    [int]$MaxFileBytes = 262144,
    [string]$McpConfigPath = '',
    [string]$GlobalSkillsPath = '',
    [switch]$Json
)

Set-StrictMode -Version Latest
$ErrorActionPreference = 'Stop'

$kitRoot = Split-Path -Parent (Split-Path -Parent $PSScriptRoot)
. (Join-Path $kitRoot 'scripts\installer\Kit-Common.ps1')

if ((($TargetPath -replace '/', '\') -split '\\') -contains '..') {
    throw "Path traversal segment '..' rejected: '$TargetPath'"
}
if (Test-KitUnsafePathInput -Path $TargetPath) {
    throw "Unsafe TargetPath rejected: '$TargetPath'"
}
$targetCanon = Get-KitCanonicalPath -Path $TargetPath
if (-not (Test-Path -LiteralPath $targetCanon -PathType Container)) {
    throw "TargetPath does not exist: '$targetCanon'"
}
if (Test-KitReparsePointPath -Path $targetCanon) {
    throw "Reparse point / junction TargetPath rejected: '$targetCanon'"
}

$sw = [System.Diagnostics.Stopwatch]::StartNew()
$skipDirs = @('node_modules', '.git', 'dist', 'build', 'target', '.venv', 'venv', '__pycache__', '.next', 'bin', 'obj', '.gravitas', 'upstream', '.agents', '.engineering')
$filesScanned = 0
$allRelFiles = New-Object System.Collections.Generic.List[string]

function Walk-RepoSafe {
    param([string]$Dir)
    if ($script:filesScanned -ge $MaxFiles) { return }
    $entries = @(Get-ChildItem -LiteralPath $Dir -Force -ErrorAction SilentlyContinue)
    foreach ($e in $entries) {
        if ($script:filesScanned -ge $MaxFiles) { break }
        if (($e.Attributes -band [System.IO.FileAttributes]::ReparsePoint) -ne 0) { continue }
        if ($e.PSIsContainer) {
            if ($skipDirs -contains $e.Name) { continue }
            Walk-RepoSafe -Dir $e.FullName
        } else {
            $rel = $e.FullName.Substring($targetCanon.Length).TrimStart('\', '/') -replace '\\', '/'
            if (Test-KitSensitivePath -RelativePath $rel) { continue }
            $allRelFiles.Add($rel) | Out-Null
            $script:filesScanned++
        }
    }
}

$usedMemoryIndex = $false
$memIdxPath = Join-Path $targetCanon '.engineering\memory-index.json'
if (Test-Path -LiteralPath $memIdxPath -PathType Leaf) {
    try {
        $idx = ConvertFrom-KitJson -Path $memIdxPath
        $fMap = Get-KitJsonProperty -Object $idx -Name 'files'
        if ($null -ne $fMap) {
            foreach ($prop in $fMap.PSObject.Properties) {
                if ($filesScanned -ge $MaxFiles) { break }
                $pNorm = $prop.Name -replace '\\', '/'
                if (-not (Test-KitSensitivePath -RelativePath $pNorm)) {
                    $allRelFiles.Add($pNorm) | Out-Null
                    $filesScanned++
                }
            }
            $usedMemoryIndex = $true
        }
    } catch { $usedMemoryIndex = $false }
}
if (-not $usedMemoryIndex) {
    Walk-RepoSafe -Dir $targetCanon
}

$det = @{
    languages        = @{}
    frameworks       = @{}
    runtimes         = @{}
    package_managers = @{}
    build_systems    = @{}
    databases        = @{}
    apis             = @{}
    auth             = @{}
    testing          = @{}
    cicd             = @{}
    infrastructure   = @{}
    observability    = @{}
    ai_rag           = @{}
}

function Add-Detection {
    param([string]$Bucket, [string]$Name, [double]$Confidence, [string]$Evidence)
    $map = $det[$Bucket]
    if (-not $map.ContainsKey($Name)) {
        $map[$Name] = [PSCustomObject]@{ name = $Name; confidence = $Confidence; evidence = (New-Object System.Collections.Generic.List[string]) }
    } elseif ($Confidence -gt $map[$Name].confidence) {
        $map[$Name].confidence = $Confidence
    }
    if ($map[$Name].evidence -notcontains $Evidence) {
        $map[$Name].evidence.Add($Evidence) | Out-Null
    }
}

function Read-BoundedText {
    param([string]$Rel)
    $full = Join-Path $targetCanon ($Rel -replace '/', '\')
    if (-not (Test-Path -LiteralPath $full -PathType Leaf)) { return '' }
    $fi = Get-Item -LiteralPath $full
    if ($fi.Length -gt $MaxFileBytes) { return '' }
    return [System.IO.File]::ReadAllText($full, [System.Text.Encoding]::UTF8)
}

foreach ($rel in $allRelFiles) {
    $lower = $rel.ToLowerInvariant()
    if ($lower -eq 'package.json' -or $lower.EndsWith('/package.json')) {
        Add-Detection 'package_managers' 'npm' 0.85 $rel
        Add-Detection 'runtimes' 'Node.js' 0.90 $rel
        $raw = Read-BoundedText -Rel $rel
        if ($raw) {
            try {
                $pkg = $raw | ConvertFrom-Json
                $deps = @()
                foreach ($sec in @('dependencies', 'devDependencies')) {
                    $obj = Get-KitJsonProperty -Object $pkg -Name $sec
                    if ($null -ne $obj) { $deps += @($obj.PSObject.Properties | ForEach-Object { $_.Name }) }
                }
                if ($deps -contains 'typescript') { Add-Detection 'languages' 'TypeScript' 0.95 $rel } else { Add-Detection 'languages' 'JavaScript' 0.85 $rel }
                if ($deps -contains 'next') { Add-Detection 'frameworks' 'Next.js' 0.95 $rel }
                if ($deps -contains 'react') { Add-Detection 'frameworks' 'React' 0.95 $rel }
                if ($deps -contains 'vue') { Add-Detection 'frameworks' 'Vue' 0.95 $rel }
                if ($deps -contains 'tailwindcss' -or $deps -contains '@tailwindcss/vite') { Add-Detection 'frameworks' 'Tailwind CSS' 0.95 $rel }
                if ($deps -contains 'vite') { Add-Detection 'build_systems' 'Vite' 0.95 $rel }
                if ($deps -contains 'express') { Add-Detection 'frameworks' 'Express' 0.95 $rel; Add-Detection 'apis' 'REST' 0.85 $rel }
                if ($deps -contains '@nestjs/core') { Add-Detection 'frameworks' 'NestJS' 0.95 $rel; Add-Detection 'apis' 'REST' 0.85 $rel }
                if ($deps -contains 'mongoose' -or $deps -contains 'mongodb') { Add-Detection 'databases' 'MongoDB' 0.95 $rel; Add-Detection 'frameworks' 'Mongoose' 0.90 $rel }
                if ($deps -contains 'pg' -or $deps -contains 'prisma' -or $deps -contains '@prisma/client') { Add-Detection 'databases' 'PostgreSQL' 0.85 $rel }
                if ($deps -contains 'redis' -or $deps -contains 'ioredis') { Add-Detection 'databases' 'Redis' 0.90 $rel }
                if ($deps -contains 'jest') { Add-Detection 'testing' 'Jest' 0.95 $rel }
                if ($deps -contains 'vitest') { Add-Detection 'testing' 'Vitest' 0.95 $rel }
                if ($deps -contains '@playwright/test' -or $deps -contains 'playwright') { Add-Detection 'testing' 'Playwright' 0.95 $rel }
                if ($deps -contains 'motion' -or $deps -contains 'framer-motion') { Add-Detection 'frameworks' 'Motion' 0.90 $rel }
                if ($deps -contains 'gsap') { Add-Detection 'frameworks' 'GSAP' 0.95 $rel }
                if ($deps -contains 'three') { Add-Detection 'frameworks' 'Three.js' 0.95 $rel }
                if ($deps -contains 'openai' -or $deps -contains '@langchain/core' -or $deps -contains '@google/genai') { Add-Detection 'ai_rag' 'LLM SDK' 0.90 $rel }
                if ($deps -contains 'next-auth' -or $deps -contains 'jsonwebtoken' -or $deps -contains 'passport') { Add-Detection 'auth' 'JWT/OAuth' 0.85 $rel }
            } catch {}
        }
    } elseif ($lower -eq 'pnpm-lock.yaml' -or $lower.EndsWith('/pnpm-lock.yaml')) { Add-Detection 'package_managers' 'pnpm' 0.98 $rel }
    elseif ($lower -eq 'yarn.lock' -or $lower.EndsWith('/yarn.lock')) { Add-Detection 'package_managers' 'yarn' 0.98 $rel }
    elseif ($lower -eq 'bun.lockb' -or $lower.EndsWith('/bun.lockb')) { Add-Detection 'package_managers' 'bun' 0.98 $rel }
    elseif ($lower -eq 'pyproject.toml' -or $lower.EndsWith('/pyproject.toml') -or $lower -eq 'requirements.txt' -or $lower.EndsWith('/requirements.txt')) {
        Add-Detection 'languages' 'Python' 0.95 $rel
        Add-Detection 'runtimes' 'Python' 0.95 $rel
        Add-Detection 'package_managers' 'pip' 0.85 $rel
        $raw = Read-BoundedText -Rel $rel
        if ($raw -match 'fastapi') { Add-Detection 'frameworks' 'FastAPI' 0.95 $rel; Add-Detection 'apis' 'REST/OpenAPI' 0.90 $rel }
        if ($raw -match 'pydantic') { Add-Detection 'frameworks' 'Pydantic' 0.95 $rel }
        if ($raw -match 'django') { Add-Detection 'frameworks' 'Django' 0.95 $rel }
        if ($raw -match 'flask') { Add-Detection 'frameworks' 'Flask' 0.95 $rel }
        if ($raw -match 'pytest') { Add-Detection 'testing' 'pytest' 0.95 $rel }
        if ($raw -match 'psycopg|sqlalchemy|asyncpg|alembic') { Add-Detection 'databases' 'PostgreSQL' 0.85 $rel }
        if ($raw -match 'pymongo|motor|beanie') { Add-Detection 'databases' 'MongoDB' 0.90 $rel }
        if ($raw -match 'neo4j') { Add-Detection 'databases' 'Neo4j' 0.95 $rel; Add-Detection 'ai_rag' 'GraphRAG' 0.90 $rel }
        if ($raw -match 'graphrag|networkx|igraph') { Add-Detection 'ai_rag' 'GraphRAG' 0.90 $rel }
        if ($raw -match 'langchain') { Add-Detection 'ai_rag' 'LangChain' 0.95 $rel }
        if ($raw -match 'llama-index|llama_index') { Add-Detection 'ai_rag' 'LlamaIndex' 0.95 $rel }
        if ($raw -match 'chromadb') { Add-Detection 'ai_rag' 'ChromaDB' 0.95 $rel }
        if ($raw -match 'qdrant') { Add-Detection 'ai_rag' 'Qdrant' 0.95 $rel }
        if ($raw -match 'faiss|pinecone|weaviate|milvus|pgvector') { Add-Detection 'ai_rag' 'VectorDB' 0.90 $rel }
        if ($raw -match 'openai') { Add-Detection 'ai_rag' 'OpenAI' 0.90 $rel }
        if ($raw -match 'google-genai') { Add-Detection 'ai_rag' 'Google GenAI' 0.95 $rel }
        if ($raw -match 'anthropic') { Add-Detection 'ai_rag' 'Anthropic' 0.90 $rel }
        if ($raw -match 'langchain|llama-index|llama_index|chromadb|qdrant|faiss|pinecone|weaviate|milvus|pgvector|graphrag|neo4j|openai|google-genai|anthropic') { Add-Detection 'ai_rag' 'RAG/LLM' 0.95 $rel }
    } elseif ($lower -eq 'pom.xml' -or $lower.EndsWith('/pom.xml') -or $lower -eq 'build.gradle' -or $lower.EndsWith('/build.gradle') -or $lower -eq 'build.gradle.kts' -or $lower.EndsWith('/build.gradle.kts')) {
        Add-Detection 'languages' 'Java' 0.95 $rel
        Add-Detection 'runtimes' 'Java' 0.95 $rel
        $bs = if ($lower -eq 'pom.xml' -or $lower.EndsWith('/pom.xml')) { 'Maven' } else { 'Gradle' }
        Add-Detection 'build_systems' $bs 0.95 $rel
        $raw = Read-BoundedText -Rel $rel
        if ($raw -match 'spring-boot') { Add-Detection 'frameworks' 'Spring Boot' 0.95 $rel; Add-Detection 'apis' 'REST' 0.85 $rel }
        if ($raw -match 'postgresql') { Add-Detection 'databases' 'PostgreSQL' 0.90 $rel }
        if ($raw -match 'junit') { Add-Detection 'testing' 'JUnit' 0.90 $rel }
        if ($raw -match 'spring-security') { Add-Detection 'auth' 'Spring Security' 0.90 $rel }
    } elseif ($lower -eq 'go.mod' -or $lower.EndsWith('/go.mod')) {
        Add-Detection 'languages' 'Go' 0.98 $rel; Add-Detection 'runtimes' 'Go' 0.98 $rel
    } elseif ($lower -eq 'cargo.toml' -or $lower.EndsWith('/cargo.toml')) {
        Add-Detection 'languages' 'Rust' 0.98 $rel; Add-Detection 'runtimes' 'Rust' 0.98 $rel
    } elseif ($lower.EndsWith('dockerfile') -or $lower -match 'docker-compose') {
        Add-Detection 'infrastructure' 'Docker' 0.95 $rel
    } elseif ($lower -match '\.github/workflows/.*\.ya?ml$') {
        Add-Detection 'cicd' 'GitHub Actions' 0.98 $rel
    } elseif ($lower.EndsWith('.tf')) {
        Add-Detection 'infrastructure' 'Terraform' 0.95 $rel
    } elseif ($lower -match '(^|/)k8s/.*\.ya?ml$') {
        Add-Detection 'infrastructure' 'Kubernetes' 0.90 $rel
    } elseif ($lower -match 'otel|opentelemetry') {
        Add-Detection 'observability' 'OpenTelemetry' 0.90 $rel
    } elseif ($lower -match '\.test\.(js|ts|jsx|tsx)$') {
        Add-Detection 'testing' 'node:test/Jest' 0.80 $rel
    } elseif ($lower -match 'test_.*\.py$') {
        Add-Detection 'testing' 'unittest/pytest' 0.80 $rel
    } elseif ($lower -match 'rag|retrieval|vector') {
        Add-Detection 'ai_rag' 'RAG' 0.75 $rel
    }
}

# Antigravity & global state
$kitInstalled = $false
$installedProfiles = @()
$statePath = Join-Path $targetCanon '.engineering\kit-installation.json'
if (Test-Path -LiteralPath $statePath -PathType Leaf) {
    $st = ConvertFrom-KitJson -Path $statePath
    $kitInstalled = $true
    $p = Get-KitJsonProperty -Object $st -Name 'installed_profiles'
    if ($null -ne $p) { $installedProfiles = @($p) }
}

$localSkills = @()
$localSkillsDir = Join-Path $targetCanon '.agents\skills'
if (Test-Path -LiteralPath $localSkillsDir -PathType Container) {
    $localSkills = @(Get-ChildItem -LiteralPath $localSkillsDir -Directory -ErrorAction SilentlyContinue | Sort-Object Name | ForEach-Object { $_.Name })
}

$userHome = [Environment]::GetFolderPath('UserProfile')
$globalSkills = @()
$gsDir = if (-not [string]::IsNullOrWhiteSpace($GlobalSkillsPath)) { $GlobalSkillsPath } else { Join-Path $userHome '.agents\skills' }
if (Test-Path -LiteralPath $gsDir -PathType Container) {
    $globalSkills = @(Get-ChildItem -LiteralPath $gsDir -Directory -ErrorAction SilentlyContinue | Sort-Object Name | ForEach-Object { $_.Name })
}

$effMcp = if ([string]::IsNullOrWhiteSpace($McpConfigPath)) { Join-Path $userHome '.gemini\config\mcp_config.json' } else { $McpConfigPath }
$mcpNames = @()
if (Test-Path -LiteralPath $effMcp -PathType Leaf) {
    try {
        $mDoc = ConvertFrom-KitJson -Path $effMcp
        $srv = Get-KitJsonProperty -Object $mDoc -Name 'mcpServers'
        if ($null -ne $srv) { $mcpNames = @($srv.PSObject.Properties | Sort-Object Name | ForEach-Object { $_.Name }) }
    } catch {}
}

$sw.Stop()

function To-BucketArray {
    param([string]$Bucket)
    $vals = @($det[$Bucket].Values | Sort-Object name | ForEach-Object {
        [PSCustomObject]@{ name = $_.name; confidence = $_.confidence; evidence_files = @($_.evidence.ToArray()) }
    })
    return ,$vals
}

$profile = [PSCustomObject]@{
    schema_version   = '1.0'
    kit_version      = (Get-Content -LiteralPath (Join-Path $kitRoot 'VERSION') -Raw).Trim()
    target_path      = $targetCanon
    scan_stats       = [PSCustomObject]@{ files_scanned = $filesScanned; duration_ms = $sw.ElapsedMilliseconds; used_memory_index = $usedMemoryIndex }
    languages        = To-BucketArray 'languages'
    frameworks       = To-BucketArray 'frameworks'
    runtimes         = To-BucketArray 'runtimes'
    package_managers = To-BucketArray 'package_managers'
    build_systems    = To-BucketArray 'build_systems'
    databases        = To-BucketArray 'databases'
    apis             = To-BucketArray 'apis'
    auth             = To-BucketArray 'auth'
    testing          = To-BucketArray 'testing'
    cicd             = To-BucketArray 'cicd'
    infrastructure   = To-BucketArray 'infrastructure'
    observability    = To-BucketArray 'observability'
    ai_rag           = To-BucketArray 'ai_rag'
    antigravity_state = [PSCustomObject]@{
        kit_installed          = $kitInstalled
        installed_profiles     = $installedProfiles
        local_skills           = $localSkills
        global_skills          = $globalSkills
        configured_mcp_servers = $mcpNames
    }
}

if ($Json) {
    $profile | ConvertTo-Json -Depth 7
    exit 0
}

Write-Host "=== Antigravity Project Profile ($targetCanon) ===" -ForegroundColor Cyan
Write-Host "Scanned: $filesScanned files in $($sw.ElapsedMilliseconds)ms (memory-index: $usedMemoryIndex)"
foreach ($b in @('languages','frameworks','databases','testing','infrastructure','ai_rag')) {
    $items = @($profile.$b | ForEach-Object { "$($_.name) ($([int]($_.confidence * 100))%)" })
    if ($items.Count -gt 0) { Write-Host "  ${b}: $($items -join ', ')" }
}
exit 0
