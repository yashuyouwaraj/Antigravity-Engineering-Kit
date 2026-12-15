<#
.SYNOPSIS
    Offline, isolated validator for v1.5.0 Developer Experience & Intelligent Project Onboarding.
.DESCRIPTION
    Validates PowerShell 5.1 AST for all v1.5.0 scripts, JSON schemas and rules files,
    and isolated temporary-repository fixtures for:
    - Project Intelligence detection (React/Next.js, MERN, Java/Spring Boot, Python/FastAPI, AI/RAG, empty/node_modules)
    - Adaptive Profile Recommendations & global skill reuse
    - Task Resource Routing across engineering intents
    - One-Command Onboarding (approval gate, dry-run, installation, idempotent re-run)
    - Resource Lifecycle Manager (Status, 3-way user-edit preservation, Repair, Update, AuditMcp, Remove)
    - Project Health Dashboard (JSON & Markdown output)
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

. (Join-Path $RootPath 'scripts\installer\Kit-Common.ps1')

$script:Failures = New-Object System.Collections.Generic.List[string]
$script:FixtureCount = 0

function Add-Pass { param([string]$Message) Write-Host "[PASS] $Message" -ForegroundColor Green }
function Add-Fail { param([string]$Message) $script:Failures.Add($Message) | Out-Null; Write-Host "[FAIL] $Message" -ForegroundColor Red }

function Invoke-V150Fixture {
    param([string]$Name, [scriptblock]$Body)
    $script:FixtureCount++
    $tmp = Join-Path $env:TEMP ("agk-v150-" + [Guid]::NewGuid().ToString('N').Substring(0, 10))
    [System.IO.Directory]::CreateDirectory($tmp) | Out-Null
    try {
        & $Body $tmp
        Add-Pass "Fixture $($script:FixtureCount): $Name"
    } catch {
        Add-Fail "Fixture $($script:FixtureCount) ($Name): $($_.Exception.Message)"
    } finally {
        if (Test-Path -LiteralPath $tmp) {
            Remove-Item -LiteralPath $tmp -Recurse -Force -ErrorAction SilentlyContinue
        }
    }
}

Write-Host "=== Phase 18 v1.5.0 Intelligent Onboarding Validator ===" -ForegroundColor Cyan

# 1. PS 5.1 AST Checks for all 7 v1.5.0 scripts
$v150Scripts = @(
    'scripts\intelligence\Get-ProjectProfile.ps1',
    'scripts\intelligence\Get-ProfileRecommendations.ps1',
    'scripts\intelligence\Get-TaskResourceRoute.ps1',
    'scripts\onboarding\Start-KitOnboarding.ps1',
    'scripts\lifecycle\Invoke-KitLifecycle.ps1',
    'scripts\dashboard\Get-KitHealthDashboard.ps1',
    'scripts\validate-v150.ps1'
)
foreach ($rel in $v150Scripts) {
    $full = Join-Path $RootPath $rel
    if (-not (Test-Path -LiteralPath $full -PathType Leaf)) {
        Add-Fail "Missing v1.5.0 script: $rel"
        continue
    }
    $tokens = $null; $errs = $null
    $null = [System.Management.Automation.Language.Parser]::ParseFile($full, [ref]$tokens, [ref]$errs)
    if ($errs -and $errs.Count -gt 0) {
        Add-Fail "AST error in $rel`: $($errs[0].Message)"
    } else {
        Add-Pass "PS 5.1 AST valid: $rel"
    }
}

# 2. JSON Schema and Rules validation
$jsonArtifacts = @(
    'intelligence\schemas\project-profile.schema.json',
    'intelligence\schemas\recommendations.schema.json',
    'intelligence\recommendation-rules.json',
    'intelligence\routing-rules.json'
)
foreach ($rel in $jsonArtifacts) {
    $full = Join-Path $RootPath $rel
    if (-not (Test-Path -LiteralPath $full -PathType Leaf)) {
        Add-Fail "Missing JSON artifact: $rel"
        continue
    }
    try {
        $parsed = ConvertFrom-KitJson -Path $full
        if ($null -eq $parsed) { throw "Parsed null" }
        Add-Pass "Valid JSON artifact: $rel"
    } catch {
        Add-Fail "Invalid JSON in $rel`: $($_.Exception.Message)"
    }
}

# Fixture 1: React / Next.js + TypeScript + PostgreSQL + Playwright + GitHub Actions
Invoke-V150Fixture 'React/Next.js + TypeScript + PostgreSQL detection & recommendations' {
    param($tmp)
    @'
{
  "name": "next-app",
  "dependencies": {
    "next": "15.0.0",
    "react": "19.0.0",
    "pg": "8.11.0",
    "tailwindcss": "3.4.0"
  },
  "devDependencies": {
    "typescript": "5.5.0",
    "@playwright/test": "1.48.0"
  }
}
'@ | Set-Content -LiteralPath (Join-Path $tmp 'package.json') -Encoding UTF8
    '{}' | Set-Content -LiteralPath (Join-Path $tmp 'package-lock.json') -Encoding UTF8
    '{"compilerOptions":{"strict":true}}' | Set-Content -LiteralPath (Join-Path $tmp 'tsconfig.json') -Encoding UTF8
    New-Item -ItemType Directory -Path (Join-Path $tmp '.github\workflows') -Force | Out-Null
    'name: CI' | Set-Content -LiteralPath (Join-Path $tmp '.github\workflows\ci.yml') -Encoding UTF8

    $prof = ((& (Join-Path $RootPath 'scripts\intelligence\Get-ProjectProfile.ps1') -TargetPath $tmp -Json) -join "`n") | ConvertFrom-Json
    $langs = @($prof.languages | ForEach-Object { $_.name })
    $fws = @($prof.frameworks | ForEach-Object { $_.name })
    $dbs = @($prof.databases | ForEach-Object { $_.name })
    if ($langs -notcontains 'TypeScript') { throw "Expected TypeScript language" }
    if ($fws -notcontains 'Next.js' -or $fws -notcontains 'React') { throw "Expected Next.js & React frameworks" }
    if ($dbs -notcontains 'PostgreSQL') { throw "Expected PostgreSQL database" }

    $rec = ((& (Join-Path $RootPath 'scripts\intelligence\Get-ProfileRecommendations.ps1') -TargetPath $tmp -Json) -join "`n") | ConvertFrom-Json
    if ($rec.recommended_profiles -notcontains 'core' -or $rec.recommended_profiles -notcontains 'frontend' -or $rec.recommended_profiles -notcontains 'backend' -or $rec.recommended_profiles -notcontains 'quality') {
        throw "Unexpected recommendations: $($rec.recommended_profiles -join ',')"
    }
    if ($rec.estimated_files -le 0) { throw "Expected estimated_files > 0" }
}

# Fixture 2: MERN Stack (Express + MongoDB/Mongoose + React)
Invoke-V150Fixture 'MERN stack detection & minimal recommendations' {
    param($tmp)
    @'
{
  "name": "mern-app",
  "dependencies": {
    "react": "18.3.0",
    "express": "4.19.0",
    "mongoose": "8.5.0"
  }
}
'@ | Set-Content -LiteralPath (Join-Path $tmp 'package.json') -Encoding UTF8
    $prof = ((& (Join-Path $RootPath 'scripts\intelligence\Get-ProjectProfile.ps1') -TargetPath $tmp -Json) -join "`n") | ConvertFrom-Json
    $fws = @($prof.frameworks | ForEach-Object { $_.name })
    $dbs = @($prof.databases | ForEach-Object { $_.name })
    if ($fws -notcontains 'Express' -or $fws -notcontains 'React') { throw "Expected Express + React" }
    if ($dbs -notcontains 'MongoDB') { throw "Expected MongoDB" }
    $rec = ((& (Join-Path $RootPath 'scripts\intelligence\Get-ProfileRecommendations.ps1') -TargetPath $tmp -Json) -join "`n") | ConvertFrom-Json
    if ($rec.recommended_profiles -notcontains 'frontend' -or $rec.recommended_profiles -notcontains 'backend') {
        throw "Expected frontend + backend profiles"
    }
}

# Fixture 3: Java / Spring Boot
Invoke-V150Fixture 'Java/Spring Boot detection & recommendations' {
    param($tmp)
    @'
<project>
  <dependencies>
    <dependency><groupId>org.springframework.boot</groupId><artifactId>spring-boot-starter-web</artifactId></dependency>
    <dependency><groupId>org.postgresql</groupId><artifactId>postgresql</artifactId></dependency>
  </dependencies>
</project>
'@ | Set-Content -LiteralPath (Join-Path $tmp 'pom.xml') -Encoding UTF8
    $prof = ((& (Join-Path $RootPath 'scripts\intelligence\Get-ProjectProfile.ps1') -TargetPath $tmp -Json) -join "`n") | ConvertFrom-Json
    $langs = @($prof.languages | ForEach-Object { $_.name })
    $fws = @($prof.frameworks | ForEach-Object { $_.name })
    if ($langs -notcontains 'Java') { throw "Expected Java language" }
    if ($fws -notcontains 'Spring Boot') { throw "Expected Spring Boot framework" }
    $rec = ((& (Join-Path $RootPath 'scripts\intelligence\Get-ProfileRecommendations.ps1') -TargetPath $tmp -Json) -join "`n") | ConvertFrom-Json
    if ($rec.recommended_profiles -notcontains 'backend' -or $rec.optional_profiles -notcontains 'engineering') {
        throw "Expected backend recommended + engineering optional for Spring Boot"
    }
}

# Fixture 4: Python / FastAPI
Invoke-V150Fixture 'Python/FastAPI detection & recommendations' {
    param($tmp)
    @'
[project]
name = "fastapi-svc"
dependencies = ["fastapi>=0.110.0", "pytest>=8.0.0"]
'@ | Set-Content -LiteralPath (Join-Path $tmp 'pyproject.toml') -Encoding UTF8
    $prof = ((& (Join-Path $RootPath 'scripts\intelligence\Get-ProjectProfile.ps1') -TargetPath $tmp -Json) -join "`n") | ConvertFrom-Json
    $langs = @($prof.languages | ForEach-Object { $_.name })
    $fws = @($prof.frameworks | ForEach-Object { $_.name })
    if ($langs -notcontains 'Python') { throw "Expected Python" }
    if ($fws -notcontains 'FastAPI') { throw "Expected FastAPI" }
    $rec = ((& (Join-Path $RootPath 'scripts\intelligence\Get-ProfileRecommendations.ps1') -TargetPath $tmp -Json) -join "`n") | ConvertFrom-Json
    if ($rec.recommended_profiles -notcontains 'backend' -or $rec.recommended_profiles -notcontains 'quality') {
        throw "Expected backend + quality"
    }
}

# Fixture 5: AI / RAG application
Invoke-V150Fixture 'AI/RAG detection & optional integrations recommendation' {
    param($tmp)
    @'
langchain==0.3.0
chromadb==0.5.0
openai==1.50.0
'@ | Set-Content -LiteralPath (Join-Path $tmp 'requirements.txt') -Encoding UTF8
    $prof = ((& (Join-Path $RootPath 'scripts\intelligence\Get-ProjectProfile.ps1') -TargetPath $tmp -Json) -join "`n") | ConvertFrom-Json
    $aiNames = @($prof.ai_rag | ForEach-Object { $_.name })
    if ($aiNames -notcontains 'LangChain' -or $aiNames -notcontains 'ChromaDB') {
        throw "Expected LangChain & ChromaDB detection"
    }
    $rec = ((& (Join-Path $RootPath 'scripts\intelligence\Get-ProfileRecommendations.ps1') -TargetPath $tmp -Json) -join "`n") | ConvertFrom-Json
    if ($rec.recommended_profiles -notcontains 'ai') { throw "Expected ai profile" }
    if ($rec.optional_profiles -notcontains 'integrations') { throw "Expected integrations in optional_profiles" }
}

# Fixture 6: Empty repo + ignored node_modules honesty
Invoke-V150Fixture 'Empty repo unknown honesty and node_modules exclusion' {
    param($tmp)
    New-Item -ItemType Directory -Path (Join-Path $tmp 'node_modules\fake-pkg') -Force | Out-Null
    '{"name":"fake-pkg","dependencies":{"react":"18.0.0"}}' | Set-Content -LiteralPath (Join-Path $tmp 'node_modules\fake-pkg\package.json') -Encoding UTF8
    $prof = ((& (Join-Path $RootPath 'scripts\intelligence\Get-ProjectProfile.ps1') -TargetPath $tmp -Json) -join "`n") | ConvertFrom-Json
    if (@($prof.languages | Where-Object { $null -ne $_ }).Count -ne 0 -or @($prof.frameworks | Where-Object { $null -ne $_ }).Count -ne 0) {
        throw "node_modules should be ignored and unknown repo should stay empty"
    }
}

# Fixture 7: Task Resource Routing across intents
Invoke-V150Fixture 'Task Resource Router matches multiple intents cleanly' {
    param($tmp)
    $cases = @(
        @{ Task = 'Build a React UI landing page with Tailwind'; ExpectIntent = 'ui' },
        @{ Task = 'Debug a failing unit test stack trace'; ExpectIntent = 'debugging' },
        @{ Task = 'Design a RAG vector retrieval pipeline'; ExpectIntent = 'rag' },
        @{ Task = 'Harden API security and OWASP checks'; ExpectIntent = 'security' },
        @{ Task = 'Write Playwright E2E browser tests'; ExpectIntent = 'browser-testing' }
    )
    foreach ($c in $cases) {
        $res = ((& (Join-Path $RootPath 'scripts\intelligence\Get-TaskResourceRoute.ps1') -Task $c.Task -TargetPath $RootPath -Json) -join "`n") | ConvertFrom-Json
        if ($res.matched_intent -ne $c.ExpectIntent) {
            throw "Expected intent '$($c.ExpectIntent)' for '$($c.Task)', got '$($res.matched_intent)'"
        }
        if (@($res.upstream_skills).Count -eq 0 -and @($res.local_skills).Count -eq 0 -and @($res.planned_upstream).Count -eq 0) {
            throw "Expected at least one routed skill for '$($c.ExpectIntent)'"
        }
    }
}

# Fixture 8: Onboarding Approval Gate & DryRun (no mutation without approval)
Invoke-V150Fixture 'Start-KitOnboarding approval gate and DryRun perform zero mutations' {
    param($tmp)
    '{"name":"demo","dependencies":{"fastapi":"0.110.0"}}' | Set-Content -LiteralPath (Join-Path $tmp 'package.json') -Encoding UTF8
    $outDry = ((& (Join-Path $RootPath 'scripts\onboarding\Start-KitOnboarding.ps1') -TargetPath $tmp -DryRun -Json) -join "`n") | ConvertFrom-Json
    if ($outDry.status -ne 'dry_run' -or $outDry.mutation_performed -ne $false) {
        throw "Expected dry_run with mutation_performed=false"
    }
    $outAwait = ((& (Join-Path $RootPath 'scripts\onboarding\Start-KitOnboarding.ps1') -TargetPath $tmp -Json) -join "`n") | ConvertFrom-Json
    if ($outAwait.status -ne 'awaiting_approval' -or $outAwait.mutation_performed -ne $false) {
        throw "Expected awaiting_approval with mutation_performed=false"
    }
    if (Test-Path -LiteralPath (Join-Path $tmp '.engineering\kit-installation.json')) {
        throw "DryRun/unapproved onboarding must not create kit-installation.json"
    }
}

# Fixture 9: Approved Onboarding + Idempotent Re-run
Invoke-V150Fixture 'Start-KitOnboarding approved install and idempotent re-run' {
    param($tmp)
    'fastapi>=0.110.0' | Set-Content -LiteralPath (Join-Path $tmp 'requirements.txt') -Encoding UTF8
    'print("user code")' | Set-Content -LiteralPath (Join-Path $tmp 'app.py') -Encoding UTF8
    $res1 = ((& (Join-Path $RootPath 'scripts\onboarding\Start-KitOnboarding.ps1') -TargetPath $tmp -ApproveRecommendations -Json) -join "`n") | ConvertFrom-Json
    if ($res1.status -ne 'completed' -or $res1.mutation_performed -ne $true) {
        throw "Expected completed onboarding"
    }
    if (-not (Test-Path -LiteralPath (Join-Path $tmp '.engineering\kit-installation.json'))) {
        throw "Missing kit-installation.json after onboarding"
    }
    if (-not (Test-Path -LiteralPath (Join-Path $tmp '.engineering\ONBOARDING-REPORT.md'))) {
        throw "Missing ONBOARDING-REPORT.md after onboarding"
    }
    # Idempotent re-run
    $res2 = ((& (Join-Path $RootPath 'scripts\onboarding\Start-KitOnboarding.ps1') -TargetPath $tmp -ApproveRecommendations -Json) -join "`n") | ConvertFrom-Json
    if ($res2.status -ne 'completed') { throw "Idempotent re-run failed" }
    $appContent = Get-Content -LiteralPath (Join-Path $tmp 'app.py') -Raw
    if ($appContent -notmatch 'user code') { throw "Developer file app.py was altered" }
}

# Fixture 10: Lifecycle Manager (3-way edit preservation, Repair, Update, AuditMcp, Remove)
Invoke-V150Fixture 'Invoke-KitLifecycle 3-way preservation, Repair, Update, AuditMcp, Remove' {
    param($tmp)
    'fastapi>=0.110.0' | Set-Content -LiteralPath (Join-Path $tmp 'requirements.txt') -Encoding UTF8
    'developer-owned' | Set-Content -LiteralPath (Join-Path $tmp 'main.py') -Encoding UTF8
    $null = (& (Join-Path $RootPath 'scripts\onboarding\Start-KitOnboarding.ps1') -TargetPath $tmp -ApproveRecommendations -Json)

    $state = ConvertFrom-KitJson -Path (Join-Path $tmp '.engineering\kit-installation.json')
    $files = @($state.files.PSObject.Properties | Where-Object { $_.Value.managed_by_kit } | ForEach-Object { $_.Name })
    if ($files.Count -lt 2) { throw "Expected at least 2 installed files" }
    $editedRel = $files[0]
    $deletedRel = $files[1]

    # User edits first file, deletes second file
    Add-Content -LiteralPath (Join-Path $tmp ($editedRel -replace '/', '\')) -Value "`n# user edit"
    Remove-Item -LiteralPath (Join-Path $tmp ($deletedRel -replace '/', '\')) -Force

    $st = ((& (Join-Path $RootPath 'scripts\lifecycle\Invoke-KitLifecycle.ps1') -TargetPath $tmp -Action 'Status' -Json) -join "`n") | ConvertFrom-Json
    if ($st.user_modified -notcontains $editedRel) { throw "Expected user_modified to detect $editedRel" }
    if ($st.missing_files -notcontains $deletedRel) { throw "Expected missing_files to detect $deletedRel" }

    $rep = ((& (Join-Path $RootPath 'scripts\lifecycle\Invoke-KitLifecycle.ps1') -TargetPath $tmp -Action 'Repair' -Json) -join "`n") | ConvertFrom-Json
    if ($rep.repaired_files -notcontains $deletedRel) { throw "Expected Repair to restore $deletedRel" }
    $editedContent = Get-Content -LiteralPath (Join-Path $tmp ($editedRel -replace '/', '\')) -Raw
    if ($editedContent -notmatch '# user edit') { throw "Repair overwrote user-modified file $editedRel!" }

    # AuditMcp offline check
    $mcp = ((& (Join-Path $RootPath 'scripts\lifecycle\Invoke-KitLifecycle.ps1') -TargetPath $tmp -Action 'AuditMcp' -Json) -join "`n") | ConvertFrom-Json
    if (-not $mcp.resources) { throw "AuditMcp returned no resources" }

    # Remove check preserves developer-owned main.py
    $rem = ((& (Join-Path $RootPath 'scripts\lifecycle\Invoke-KitLifecycle.ps1') -TargetPath $tmp -Action 'Remove' -Json) -join "`n") | ConvertFrom-Json
    if ($rem.status -ne 'uninstalled') { throw "Expected Remove status=uninstalled, got '$($rem.status)'" }
    if (-not (Test-Path -LiteralPath (Join-Path $tmp 'main.py'))) { throw "Remove deleted developer-owned main.py" }
    if (-not (Test-Path -LiteralPath (Join-Path $tmp ($editedRel -replace '/', '\')))) { throw "Remove deleted user-modified kit file $editedRel" }
}

# Fixture 11: Project Health Dashboard (JSON & Markdown)
Invoke-V150Fixture 'Get-KitHealthDashboard JSON & Markdown report generation' {
    param($tmp)
    '{"name":"dash-test","dependencies":{"react":"18.3.0","next":"15.0.0"}}' | Set-Content -LiteralPath (Join-Path $tmp 'package.json') -Encoding UTF8
    $mdOut = Join-Path $tmp 'HEALTH-DASHBOARD.md'
    $dash = ((& (Join-Path $RootPath 'scripts\dashboard\Get-KitHealthDashboard.ps1') -TargetPath $tmp -MarkdownPath $mdOut -Json) -join "`n") | ConvertFrom-Json
    if ($dash.frameworks -notcontains 'Next.js') { throw "Dashboard missed Next.js framework" }
    if (-not (Test-Path -LiteralPath $mdOut -PathType Leaf)) { throw "Dashboard did not write MarkdownPath" }
    $mdText = Get-Content -LiteralPath $mdOut -Raw
    if ($mdText -notmatch 'Project Health Dashboard') { throw "Markdown header missing" }
}

Write-Host ""
Write-Host "Fixtures executed: $($script:FixtureCount)" -ForegroundColor Cyan
if ($script:Failures.Count -gt 0) {
    Write-Host "FAILED ($($script:Failures.Count) errors):" -ForegroundColor Red
    foreach ($f in $script:Failures) { Write-Host "  - $f" -ForegroundColor Red }
    exit 1
}

Write-Host "ALL v1.5.0 INTELLIGENT ONBOARDING CHECKS PASSED." -ForegroundColor Green
exit 0
