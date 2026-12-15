<#
.SYNOPSIS
    Read-only validator for Phase 10 — Backend & Infrastructure Intelligence.
.DESCRIPTION
    Validates Phase 10 core documents, 6 on-demand skills, YAML frontmatter,
    PowerShell 5.1 AST syntax, Gemini-only & Phase 11/12 boundaries, and
    25 isolated temporary-fixture tests under $env:TEMP with finally cleanup.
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
$script:FixtureTotal = 28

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

function Test-PowerShellAst {
    param([string]$FilePath)
    $tokens = $null
    $errors = $null
    [void][System.Management.Automation.Language.Parser]::ParseFile($FilePath, [ref]$tokens, [ref]$errors)
    return @($errors)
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
    [System.IO.File]::WriteAllText($full, $Content, (New-Object System.Text.UTF8Encoding($false)))
}

function Invoke-ScannerJson {
    param([string]$ScannerPath, [string]$TargetDir, [int]$TopK = 10, [int]$MaxFiles = 250)
    $jsonText = & powershell -NoProfile -ExecutionPolicy Bypass -File $ScannerPath -TargetPath $TargetDir -TopK $TopK -MaxFiles $MaxFiles -AsJson
    if ($LASTEXITCODE -ne 0) {
        throw "Scanner exited with code $LASTEXITCODE for $TargetDir"
    }
    return ($jsonText | ConvertFrom-Json)
}

function Assert-Fixture {
    param([string]$Name, [bool]$Condition, [string]$Detail = '')
    if ($Condition) {
        $script:FixturePassed++
        Add-Pass "Fixture ${Name}"
    } else {
        Add-Fail "Fixture ${Name} failed: $Detail"
    }
}

Write-Host "=== Phase 10 Backend & Infrastructure Intelligence Validator ===" -ForegroundColor Cyan

# 1. Core documents
$coreDocs = @(
    'core\backend\README.md',
    'core\backend\api-contracts-and-validation.md',
    'core\backend\databases-and-migrations.md',
    'core\backend\distributed-systems-and-messaging.md',
    'core\backend\cloud-containers-observability-and-security.md',
    'core\backend\backend-qa-and-fixtures.md'
)
foreach ($doc in $coreDocs) {
    $full = Join-Path $RootPath $doc
    if (Test-Path -LiteralPath $full -PathType Leaf) {
        Add-Pass "Core doc exists: $doc"
    } else {
        Add-Fail "Missing core doc: $doc"
    }
}

# 2. Six on-demand skills & frontmatter
$backendSkills = @(
    'backend-architecture',
    'api-contract-engineering',
    'database-engineering',
    'distributed-systems-and-messaging',
    'cloud-and-containers',
    'observability-and-backend-security'
)
foreach ($sk in $backendSkills) {
    $skPath = Join-Path $RootPath ".agents\skills\$sk\SKILL.md"
    if (-not (Test-Path -LiteralPath $skPath -PathType Leaf)) {
        Add-Fail "Missing skill: $sk"
    } elseif (-not (Test-SkillFrontmatter -FilePath $skPath)) {
        Add-Fail "Invalid YAML frontmatter in skill: $sk"
    } else {
        $skRaw = Get-Content -LiteralPath $skPath -Raw -Encoding UTF8
        if ($skRaw -match 'file:///core/backend/') {
            Add-Fail "Broken root-anchored file:///core/backend/ link in skill: $sk"
        } elseif ($skRaw -notmatch '\.\./\.\./\.\./core/backend/') {
            Add-Fail "Missing relative ../../../core/backend/ reference in skill: $sk"
        } else {
            Add-Pass "Skill, frontmatter & relative doc link OK: $sk"
        }
    }
}

# 3. Ensure no separate AI/RAG skill, 5 rules & 2 agents preserved, Gemini-only compliance
$forbiddenSkill = Join-Path $RootPath '.agents\skills\ai-rag'
if (Test-Path -LiteralPath $forbiddenSkill) {
    Add-Fail "Forbidden separate AI/RAG skill directory exists"
} else {
    Add-Pass "AI/RAG boundary respected (no separate AI/RAG skill)"
}

$ruleCount = @(Get-ChildItem -LiteralPath (Join-Path $RootPath '.agents\rules') -Filter '*.md' -File).Count
$agentCount = @(Get-ChildItem -LiteralPath (Join-Path $RootPath '.agents\agents') -Filter '*.md' -File).Count
if ($ruleCount -ne 5) { Add-Fail "Always-on rule count changed: expected 5, got $ruleCount" } else { Add-Pass "Always-on rule count preserved (5)" }
if ($agentCount -ne 2) { Add-Fail "Custom agent count changed: expected 2, got $agentCount" } else { Add-Pass "Agent count preserved (2)" }

$geminiCheckFiles = New-Object System.Collections.Generic.List[string]
foreach ($doc in $coreDocs) { $geminiCheckFiles.Add((Join-Path $RootPath $doc)) | Out-Null }
foreach ($sk in $backendSkills) { $geminiCheckFiles.Add((Join-Path $RootPath ".agents\skills\$sk\SKILL.md")) | Out-Null }
$nonGeminiFound = $false
foreach ($gf in $geminiCheckFiles) {
    if (Test-Path -LiteralPath $gf -PathType Leaf) {
        $gRaw = Get-Content -LiteralPath $gf -Raw -Encoding UTF8
        if ($gRaw -match '(?i)\b(claude|sonnet|opus|codex|openai|gpt-4|gpt-3)\b') {
            Add-Fail "Non-Gemini model reference found in $gf"
            $nonGeminiFound = $true
        }
    }
}
if (-not $nonGeminiFound) {
    Add-Pass "Gemini-only compliance verified across Phase 10 docs and skills"
}

# 4. Scanner existence & PowerShell 5.1 AST checks
$scannerPath = Join-Path $RootPath 'scripts\backend\Get-BackendProfile.ps1'
if (-not (Test-Path -LiteralPath $scannerPath -PathType Leaf)) {
    Add-Fail "Missing scanner: scripts/backend/Get-BackendProfile.ps1"
} else {
    Add-Pass "Scanner exists: scripts/backend/Get-BackendProfile.ps1"
}

$astTargets = @(
    $scannerPath,
    (Join-Path $RootPath 'scripts\validate-backend.ps1'),
    (Join-Path $RootPath 'scripts\validate.ps1')
)
foreach ($t in $astTargets) {
    if (Test-Path -LiteralPath $t -PathType Leaf) {
        $errs = @(Test-PowerShellAst -FilePath $t)
        if ($errs.Count -eq 0) {
            Add-Pass "PowerShell 5.1 AST clean: $(Split-Path -Leaf $t)"
        } else {
            Add-Fail "PowerShell AST errors in $(Split-Path -Leaf $t): $($errs[0].Message)"
        }
    }
}

# 5. Check read-only scanner invariants (no Write-File / Set-Content / Out-File / Remove-Item in Get-BackendProfile.ps1)
if (Test-Path -LiteralPath $scannerPath -PathType Leaf) {
    $scannerRaw = Get-Content -LiteralPath $scannerPath -Raw -Encoding UTF8
    if ($scannerRaw -match '\b(Set-Content|Add-Content|Out-File|Remove-Item|New-Item|WriteAllText)\b') {
        Add-Fail "Scanner contains write/mutation cmdlet or API"
    } else {
        Add-Pass "Scanner read-only invariant verified"
    }
    if ($scannerRaw -match 'PSObject\.Properties') {
        Add-Pass "Scanner handles memory-index PSObject.Properties map schema"
    } else {
        Add-Fail "Scanner missing PSObject.Properties memory-index handling"
    }
}

# 6. Run 25 isolated temporary fixture tests
if (Test-Path -LiteralPath $scannerPath -PathType Leaf) {
    $tempRoot = Join-Path $env:TEMP ("aek-p10-fixtures-" + [System.Guid]::NewGuid().ToString('N'))
    New-Item -ItemType Directory -Path $tempRoot -Force | Out-Null
    try {
        # 1. Java Spring Boot
        $d1 = New-FixtureDir $tempRoot 'f01-spring'
        Write-FixtureFile $d1 'pom.xml' '<project><dependencies><dependency><artifactId>spring-boot-starter-web</artifactId></dependency><dependency><artifactId>spring-boot-starter-security</artifactId></dependency><dependency><artifactId>spring-boot-starter-data-jpa</artifactId></dependency><dependency><artifactId>junit-jupiter</artifactId></dependency><dependency><artifactId>micrometer-core</artifactId></dependency></dependencies></project>'
        Write-FixtureFile $d1 'src/main/java/App.java' 'import org.springframework.web.bind.annotation.RestController; @RestController public class App {}'
        $r1 = Invoke-ScannerJson $scannerPath $d1
        Assert-Fixture '01 Java Spring Boot' (($r1.runtimes -contains 'Java') -and ($r1.frameworks -contains 'Spring Boot') -and ($r1.security_tools -contains 'Spring Security') -and ($r1.orms -contains 'Hibernate/JPA')) "Got: $($r1.frameworks -join ',')"

        # 2. Maven/Gradle discovery
        $d2 = New-FixtureDir $tempRoot 'f02-gradle'
        Write-FixtureFile $d2 'build.gradle.kts' 'dependencies { implementation("org.springframework.boot:spring-boot-starter") }'
        $r2 = Invoke-ScannerJson $scannerPath $d2
        Assert-Fixture '02 Maven/Gradle discovery' (($r2.runtimes -contains 'Java') -and (@($r2.evidence | Where-Object { $_.name -eq 'Gradle' }).Count -gt 0)) "Gradle not detected"

        # 3. Node.js Express
        $d3 = New-FixtureDir $tempRoot 'f03-express'
        Write-FixtureFile $d3 'package.json' '{"dependencies":{"express":"^4.19.0","@prisma/client":"^5.0.0"},"devDependencies":{"jest":"^29.0.0"}}'
        Write-FixtureFile $d3 'src/index.ts' "import express from 'express'; const app = express(); app.get('/health', (_req, res) => res.send('ok'));"
        $r3 = Invoke-ScannerJson $scannerPath $d3
        Assert-Fixture '03 Node.js Express' (($r3.runtimes -contains 'Node.js') -and ($r3.frameworks -contains 'Express') -and ($r3.orms -contains 'Prisma') -and ($r3.testing_tools -contains 'Jest')) "Got: $($r3.frameworks -join ',')"

        # 4. NestJS project
        $d4 = New-FixtureDir $tempRoot 'f04-nestjs'
        Write-FixtureFile $d4 'package.json' '{"dependencies":{"@nestjs/core":"^10.0.0","typeorm":"^0.3.0","bullmq":"^5.0.0"}}'
        Write-FixtureFile $d4 'src/app.controller.ts' "import { Controller } from '@nestjs/common'; @Controller('items') export class AppController {}"
        $r4 = Invoke-ScannerJson $scannerPath $d4
        Assert-Fixture '04 NestJS project' (($r4.frameworks -contains 'NestJS') -and ($r4.orms -contains 'TypeORM') -and ($r4.messaging -contains 'BullMQ')) "Got: $($r4.frameworks -join ',')"

        # 5. Python FastAPI
        $d5 = New-FixtureDir $tempRoot 'f05-fastapi'
        Write-FixtureFile $d5 'pyproject.toml' "[project]`ndependencies = [`"fastapi`", `"sqlalchemy`", `"alembic`", `"pytest`"]"
        Write-FixtureFile $d5 'app/main.py' "from fastapi import FastAPI`napp = FastAPI()`n@app.get('/ping')`ndef ping(): return {'ok': True}"
        $r5 = Invoke-ScannerJson $scannerPath $d5
        Assert-Fixture '05 Python FastAPI' (($r5.runtimes -contains 'Python') -and ($r5.frameworks -contains 'FastAPI') -and ($r5.orms -contains 'SQLAlchemy') -and ($r5.testing_tools -contains 'pytest')) "Got: $($r5.frameworks -join ',')"

        # 6. Django project
        $d6 = New-FixtureDir $tempRoot 'f06-django'
        Write-FixtureFile $d6 'requirements.txt' "Django==5.0.0`ncelery==5.3.0"
        Write-FixtureFile $d6 'core/views.py' "import django`n"
        $r6 = Invoke-ScannerJson $scannerPath $d6
        Assert-Fixture '06 Django project' (($r6.frameworks -contains 'Django') -and ($r6.messaging -contains 'Celery')) "Got: $($r6.frameworks -join ',')"

        # 7. Go service
        $d7 = New-FixtureDir $tempRoot 'f07-go'
        Write-FixtureFile $d7 'go.mod' "module example.com/svc`nrequire (`ngithub.com/gin-gonic/gin v1.9.1`ngoogle.golang.org/grpc v1.60.0`ngorm.io/gorm v1.25.0`ngithub.com/jackc/pgx/v5 v5.5.0`n)"
        Write-FixtureFile $d7 'sqlc.yaml' "version: '2'"
        $r7 = Invoke-ScannerJson $scannerPath $d7
        Assert-Fixture '07 Go service' (($r7.runtimes -contains 'Go') -and ($r7.frameworks -contains 'Gin') -and ($r7.api_styles -contains 'gRPC') -and ($r7.orms -contains 'GORM') -and ($r7.orms -contains 'sqlc')) "Got: $($r7.frameworks -join ',')"

        # 8. .NET project
        $d8 = New-FixtureDir $tempRoot 'f08-dotnet'
        Write-FixtureFile $d8 'Api.csproj' '<Project Sdk="Microsoft.NET.Sdk.Web"><ItemGroup><PackageReference Include="Microsoft.EntityFrameworkCore" Version="8.0.0" /></ItemGroup></Project>'
        $r8 = Invoke-ScannerJson $scannerPath $d8
        Assert-Fixture '08 .NET project' (($r8.runtimes -contains '.NET') -and ($r8.frameworks -contains 'ASP.NET Core') -and ($r8.orms -contains 'Entity Framework Core')) "Got: $($r8.frameworks -join ',')"

        # 9. Rust project
        $d9 = New-FixtureDir $tempRoot 'f09-rust'
        Write-FixtureFile $d9 'Cargo.toml' "[package]`nname = `"svc`"`n[dependencies]`naxum = `"0.7`"`ntokio = `"1`"`nsqlx = `"0.7`""
        $r9 = Invoke-ScannerJson $scannerPath $d9
        Assert-Fixture '09 Rust project' (($r9.runtimes -contains 'Rust') -and ($r9.frameworks -contains 'Axum') -and ($r9.frameworks -contains 'Tokio') -and ($r9.orms -contains 'SQLx')) "Got: $($r9.frameworks -join ',')"

        # 10. Ruby/PHP reference
        $d10 = New-FixtureDir $tempRoot 'f10-ref'
        Write-FixtureFile $d10 'Gemfile' "gem 'rails', '~> 7.1'"
        Write-FixtureFile $d10 'composer.json' '{"require":{"laravel/framework":"^11.0"}}'
        $r10 = Invoke-ScannerJson $scannerPath $d10
        Assert-Fixture '10 Ruby/PHP reference' (($r10.frameworks -contains 'Rails (reference)') -and ($r10.frameworks -contains 'Laravel (reference)')) "Got: $($r10.frameworks -join ',')"

        # 11. OpenAPI & AsyncAPI
        $d11 = New-FixtureDir $tempRoot 'f11-contracts'
        Write-FixtureFile $d11 'openapi.yaml' "openapi: 3.1.0`ninfo:`n  title: Test"
        Write-FixtureFile $d11 'asyncapi.yaml' "asyncapi: 3.0.0`ninfo:`n  title: Events"
        $r11 = Invoke-ScannerJson $scannerPath $d11
        Assert-Fixture '11 OpenAPI & AsyncAPI' (($r11.api_styles -contains 'REST/OpenAPI') -and ($r11.api_styles -contains 'AsyncAPI') -and ($r11.api_contract_files.Count -ge 2)) "Contracts missing"

        # 12. GraphQL & Protobuf
        $d12 = New-FixtureDir $tempRoot 'f12-gql-proto'
        Write-FixtureFile $d12 'schema.graphql' 'type Query { hello: String }'
        Write-FixtureFile $d12 'proto/service.proto' 'syntax = "proto3"; service Greeter {}'
        $r12 = Invoke-ScannerJson $scannerPath $d12
        Assert-Fixture '12 GraphQL & Protobuf' (($r12.api_styles -contains 'GraphQL') -and ($r12.api_styles -contains 'gRPC/Protobuf')) "Got: $($r12.api_styles -join ',')"

        # 13. Relational DB, pool & ORM
        $d13 = New-FixtureDir $tempRoot 'f13-db-pool'
        Write-FixtureFile $d13 'prisma/schema.prisma' 'datasource db { provider = "postgresql" }'
        Write-FixtureFile $d13 'src/db.ts' 'const pool = { connectionLimit: 10 }; // postgres'
        $r13 = Invoke-ScannerJson $scannerPath $d13
        Assert-Fixture '13 DB, pool & ORM' (($r13.orms -contains 'Prisma') -and ($r13.databases -contains 'PostgreSQL') -and ($r13.databases -contains 'Connection Pool')) "Got: $($r13.databases -join ',')"

        # 14. Migrations & SQL
        $d14 = New-FixtureDir $tempRoot 'f14-migrations'
        Write-FixtureFile $d14 'migrations/001_init.sql' 'CREATE TABLE users (id BIGINT PRIMARY KEY);'
        $r14 = Invoke-ScannerJson $scannerPath $d14
        Assert-Fixture '14 Migrations & SQL' (($r14.migration_paths -contains 'migrations/001_init.sql')) "Migration path missing"

        # 15. Kafka/RabbitMQ/NATS
        $d15 = New-FixtureDir $tempRoot 'f15-brokers'
        Write-FixtureFile $d15 'package.json' '{"dependencies":{"kafkajs":"^2.2.0","amqplib":"^0.10.0","nats":"^2.18.0"}}'
        $r15 = Invoke-ScannerJson $scannerPath $d15
        Assert-Fixture '15 Kafka/RabbitMQ/NATS' (($r15.messaging -contains 'Kafka') -and ($r15.messaging -contains 'RabbitMQ') -and ($r15.messaging -contains 'NATS')) "Got: $($r15.messaging -join ',')"

        # 16. Redis/Valkey & background jobs
        $d16 = New-FixtureDir $tempRoot 'f16-cache-jobs'
        Write-FixtureFile $d16 'package.json' '{"dependencies":{"ioredis":"^5.3.0","bullmq":"^5.0.0"}}'
        $r16 = Invoke-ScannerJson $scannerPath $d16
        Assert-Fixture '16 Redis/Valkey & jobs' (($r16.caching -contains 'Redis/Valkey') -and ($r16.messaging -contains 'BullMQ')) "Got cache: $($r16.caching -join ',')"

        # 17. Docker & Kubernetes
        $d17 = New-FixtureDir $tempRoot 'f17-k8s'
        Write-FixtureFile $d17 'Dockerfile' 'FROM node:20-alpine'
        Write-FixtureFile $d17 'docker-compose.yml' "services:`n  app:`n    build: ."
        Write-FixtureFile $d17 'k8s/deploy.yaml' "apiVersion: apps/v1`nkind: Deployment`nmetadata:`n  name: app"
        Write-FixtureFile $d17 'charts/app/Chart.yaml' "apiVersion: v2`nname: app"
        $r17 = Invoke-ScannerJson $scannerPath $d17
        Assert-Fixture '17 Docker & Kubernetes' (($r17.containers_and_iac -contains 'Docker') -and ($r17.containers_and_iac -contains 'Docker Compose') -and ($r17.containers_and_iac -contains 'Kubernetes') -and ($r17.containers_and_iac -contains 'Helm')) "Got: $($r17.containers_and_iac -join ',')"

        # 18. Terraform/OpenTofu & CI/CD
        $d18 = New-FixtureDir $tempRoot 'f18-iac-cicd'
        Write-FixtureFile $d18 'infra/main.tf' 'provider "aws" { region = "us-east-1" }'
        Write-FixtureFile $d18 '.github/workflows/ci.yml' "name: CI`non: [push]"
        $r18 = Invoke-ScannerJson $scannerPath $d18
        Assert-Fixture '18 Terraform & CI/CD' (($r18.containers_and_iac -contains 'Terraform/OpenTofu') -and ($r18.cloud_providers -contains 'AWS') -and ($r18.cicd_systems -contains 'GitHub Actions')) "Got: $($r18.cicd_systems -join ',')"

        # 19. OpenTelemetry & observability
        $d19 = New-FixtureDir $tempRoot 'f19-otel'
        Write-FixtureFile $d19 'package.json' '{"dependencies":{"@opentelemetry/sdk-node":"^0.50.0","prom-client":"^15.0.0","pino":"^9.0.0"}}'
        Write-FixtureFile $d19 'otel/prometheus.yml' "scrape_configs:`n  - job_name: 'app'"
        $r19 = Invoke-ScannerJson $scannerPath $d19
        Assert-Fixture '19 OpenTelemetry & O11y' (($r19.observability -contains 'OpenTelemetry') -and ($r19.observability -contains 'Prometheus') -and ($r19.observability -contains 'Structured Logging')) "Got: $($r19.observability -join ',')"

        # 20. Secret redaction & excluded directories
        $d20 = New-FixtureDir $tempRoot 'f20-secrets'
        Write-FixtureFile $d20 '.env' "DB_PASSWORD=SUPER_SECRET_VALUE_999`nAPI_KEY=sk-live-123456"
        Write-FixtureFile $d20 'application.properties' "spring.datasource.password=ANOTHER_SECRET_888"
        Write-FixtureFile $d20 'node_modules/fake/package.json' '{"dependencies":{"express":"1.0.0"}}'
        $r20Raw = & powershell -NoProfile -ExecutionPolicy Bypass -File $scannerPath -TargetPath $d20 -AsJson
        $r20Joined = ($r20Raw -join "`n")
        $noSecrets = ($r20Joined -notmatch 'SUPER_SECRET_VALUE_999') -and ($r20Joined -notmatch 'ANOTHER_SECRET_888') -and ($r20Joined -notmatch 'sk-live-123456')
        $r20 = $r20Joined | ConvertFrom-Json
        $excludedOk = -not ($r20.frameworks -contains 'Express')
        Assert-Fixture '20 Secret redaction & exclusions' ($noSecrets -and $excludedOk) "Secret leaked or node_modules scanned"

        # 21. Memory index map handling (PSObject.Properties + deleted filter)
        $d21 = New-FixtureDir $tempRoot 'f21-memindex'
        Write-FixtureFile $d21 'package.json' '{"dependencies":{"fastify":"^4.0.0"}}'
        Write-FixtureFile $d21 'deleted-ghost.json' '{"dependencies":{"koa":"^2.0.0"}}'
        Write-FixtureFile $d21 '.engineering/memory-index.json' '{"version":"1.0","files":{"package.json":{"status":"active"},"deleted-ghost.json":{"status":"deleted"}}}'
        $r21 = Invoke-ScannerJson $scannerPath $d21
        Assert-Fixture '21 Memory index map handling' (($r21.discovery_source -eq 'memory_index') -and ($r21.frameworks -contains 'Fastify') -and (-not ($r21.frameworks -contains 'Koa'))) "Discovery: $($r21.discovery_source)"

        # 22. Top-K & MaxFiles bounds
        $d22 = New-FixtureDir $tempRoot 'f22-bounds'
        for ($i = 1; $i -le 12; $i++) {
            Write-FixtureFile $d22 "migrations/00${i}_step.sql" "SELECT ${i};"
        }
        $r22 = Invoke-ScannerJson $scannerPath $d22 -TopK 3 -MaxFiles 5
        Assert-Fixture '22 Top-K & MaxFiles bounds' (($r22.migration_paths.Count -le 3) -and ($r22.scan_stats.files_inspected -le 5)) "Counts: $($r22.migration_paths.Count), $($r22.scan_stats.files_inspected)"

        # 23. Evidence classification: declared_dependency vs verified_usage vs unverified_usage
        $d23 = New-FixtureDir $tempRoot 'f23-evidence'
        Write-FixtureFile $d23 'package.json' '{"dependencies":{"express":"^4.19.0","hono":"^4.0.0"}}'
        Write-FixtureFile $d23 'src/app.ts' "import express from 'express'; const app = express(); app.get('/x', () => {});"
        Write-FixtureFile $d23 'openapi.yaml' "openapi: 3.0.3`ninfo:`n  title: E"
        $r23 = Invoke-ScannerJson $scannerPath $d23
        $honoEv = @($r23.evidence | Where-Object { $_.name -eq 'Hono' })
        $expressEv = @($r23.evidence | Where-Object { $_.name -eq 'Express' })
        $routesEv = @($r23.evidence | Where-Object { $_.name -eq 'HTTP Routes' })
        $openapiEv = @($r23.evidence | Where-Object { $_.name -eq 'OpenAPI/Swagger' })
        $c23 = ($honoEv.Count -eq 1 -and $honoEv[0].classification -eq 'declared_dependency' -and $honoEv[0].usage_status -eq 'unverified_usage' -and $honoEv[0].declared_dependency -and -not $honoEv[0].source_import) -and
               ($expressEv.Count -eq 1 -and $expressEv[0].classification -eq 'source_import' -and $expressEv[0].usage_status -eq 'verified_usage' -and $expressEv[0].declared_dependency -and $expressEv[0].source_import) -and
               ($routesEv.Count -eq 1 -and $routesEv[0].classification -eq 'observed_implementation' -and $routesEv[0].usage_status -eq 'verified_usage') -and
               ($openapiEv.Count -eq 1 -and $openapiEv[0].classification -eq 'config_presence')
        Assert-Fixture '23 Evidence classification (declared vs verified/unverified)' $c23 "Classification mismatch"

        # 24. Empty repository
        $d24 = New-FixtureDir $tempRoot 'f24-empty'
        $r24 = Invoke-ScannerJson $scannerPath $d24
        Assert-Fixture '24 Empty repository' (($r24.scan_stats.files_inspected -eq 0) -and ($r24.confidence -eq 'low')) "Unexpected non-empty"

        # 25. Non-existent / inaccessible path
        $d25 = Join-Path $tempRoot 'f25-does-not-exist'
        $r25 = Invoke-ScannerJson $scannerPath $d25
        Assert-Fixture '25 Inaccessible/missing path' (($r25.discovery_source -eq 'none') -and ($r25.limitations.Count -ge 1)) "Expected limitation"

        # 26. Undeclared source import & CommonJS require()
        $d26 = New-FixtureDir $tempRoot 'f26-undeclared-cjs'
        Write-FixtureFile $d26 'package.json' '{"name":"cjs-app","dependencies":{}}'
        Write-FixtureFile $d26 'src/server.js' "const express = require('express');`nconst app = express();"
        $r26 = Invoke-ScannerJson $scannerPath $d26
        $exp26 = @($r26.evidence | Where-Object { $_.name -eq 'Express' })
        Assert-Fixture '26 Undeclared CommonJS require()' ($exp26.Count -eq 1 -and -not $exp26[0].declared_dependency -and $exp26[0].source_import -and $exp26[0].classification -eq 'source_import' -and $exp26[0].usage_status -eq 'verified_usage') "Undeclared CJS mismatch"

        # 27. Go multiline import block & no duplicate classifications across multiple files
        $d27 = New-FixtureDir $tempRoot 'f27-go-multiline'
        Write-FixtureFile $d27 'go.mod' "module example.com/app`nrequire github.com/gin-gonic/gin v1.9.1"
        Write-FixtureFile $d27 'cmd/main.go' "package main`nimport (`n`t`"fmt`"`n`t`"github.com/gin-gonic/gin`"`n)`nfunc main() {}"
        Write-FixtureFile $d27 'cmd/routes.go' "package main`nimport `"github.com/gin-gonic/gin`"`nfunc r() {}"
        $r27 = Invoke-ScannerJson $scannerPath $d27
        $gin27 = @($r27.evidence | Where-Object { $_.name -eq 'Gin' })
        Assert-Fixture '27 Go multiline import & no duplicate classifications' ($gin27.Count -eq 1 -and $gin27[0].declared_dependency -and $gin27[0].source_import -and $gin27[0].classification -eq 'source_import' -and $gin27[0].usage_status -eq 'verified_usage') "Go multiline or duplicate mismatch"

        # 28. package.json JSON parsing ignores description/keywords false positives
        $d28 = New-FixtureDir $tempRoot 'f28-pkg-json'
        Write-FixtureFile $d28 'package.json' '{"name":"doc-only","description":"Not using express or fastify","keywords":["express","prisma"],"dependencies":{"hono":"^4.0.0"}}'
        $r28 = Invoke-ScannerJson $scannerPath $d28
        Assert-Fixture '28 package.json JSON parsing avoids false positives' (($r28.frameworks -contains 'Hono') -and -not ($r28.frameworks -contains 'Express') -and -not ($r28.frameworks -contains 'Fastify') -and -not ($r28.orms -contains 'Prisma')) "False positive in package.json"
    } finally {
        if (Test-Path -LiteralPath $tempRoot) {
            Remove-Item -LiteralPath $tempRoot -Recurse -Force -ErrorAction SilentlyContinue
        }
    }
}

Write-Host ""
Write-Host "Phase 10 Fixture Summary: $script:FixturePassed / $script:FixtureTotal passed." -ForegroundColor Cyan
Write-Host "Summary: $($script:Failures.Count) failure(s), $($script:Warnings.Count) warning(s)." -ForegroundColor Cyan

if ($script:Failures.Count -gt 0) {
    exit 1
}
exit 0
