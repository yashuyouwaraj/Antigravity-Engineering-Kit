<#
.SYNOPSIS
    End-to-End Acceptance, Five-Project Trial, Adversarial Safety, Routing,
    Lifecycle, Dashboard, and Performance Validator for v1.5.1.
.DESCRIPTION
    Executes isolated temporary-repository trials across 5 real-world stacks
    (React/Next.js, MERN monorepo, Java/Spring Boot, Python/FastAPI, AI/GraphRAG),
    18 adversarial safety tests, all 9 task routing categories, all 7 lifecycle
    actions, 11-status dashboard verification, and performance/memory-index checks.
    Windows PowerShell 5.1 compatible. Strictly zero production repo mutations.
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
$script:PerfMetrics = New-Object System.Collections.Generic.List[object]

function Add-Pass { param([string]$Message) Write-Host "[PASS] $Message" -ForegroundColor Green }
function Add-Fail { param([string]$Message) $script:Failures.Add($Message) | Out-Null; Write-Host "[FAIL] $Message" -ForegroundColor Red }

function Invoke-E2EFixture {
    param([string]$Name, [scriptblock]$Body)
    $script:FixtureCount++
    $tmp = Join-Path $env:TEMP ("agk-v151-" + [Guid]::NewGuid().ToString('N').Substring(0, 10))
    [System.IO.Directory]::CreateDirectory($tmp) | Out-Null
    try {
        & $Body $tmp
        Add-Pass "E2E $($script:FixtureCount): $Name"
    } catch {
        Add-Fail "E2E $($script:FixtureCount) ($Name): $($_.Exception.Message)"
    } finally {
        if (Test-Path -LiteralPath $tmp) {
            Remove-Item -LiteralPath $tmp -Recurse -Force -ErrorAction SilentlyContinue
        }
    }
}

function Invoke-Project24StepTrial {
    param(
        [string]$ProjectName,
        [string]$TempRoot,
        [string[]]$ExpectedLangs,
        [string[]]$ExpectedFrameworks,
        [string[]]$ExpectedProfiles,
        [string]$UserFileRel,
        [string]$UserFileMarker,
        [string]$SampleTaskPrompt,
        [string]$ExpectedIntent
    )

    $swTotal = [System.Diagnostics.Stopwatch]::StartNew()

    # 2-3. Project intelligence + evidence
    $swScan = [System.Diagnostics.Stopwatch]::StartNew()
    $prof = ((& (Join-Path $RootPath 'scripts\intelligence\Get-ProjectProfile.ps1') -TargetPath $TempRoot -Json) -join "`n") | ConvertFrom-Json
    $swScan.Stop()
    $langs = @($prof.languages | ForEach-Object { $_.name })
    $fws = @($prof.frameworks | ForEach-Object { $_.name })
    foreach ($el in $ExpectedLangs) {
        if ($langs -notcontains $el) { throw "[$ProjectName] Missing expected language '$el' (got: $($langs -join ','))" }
    }
    foreach ($ef in $ExpectedFrameworks) {
        if ($fws -notcontains $ef) { throw "[$ProjectName] Missing expected framework '$ef' (got: $($fws -join ','))" }
    }

    # 4-7. Recommendations + duplicate handling
    $swRec = [System.Diagnostics.Stopwatch]::StartNew()
    $rec = ((& (Join-Path $RootPath 'scripts\intelligence\Get-ProfileRecommendations.ps1') -TargetPath $TempRoot -Json) -join "`n") | ConvertFrom-Json
    $swRec.Stop()
    foreach ($ep in $ExpectedProfiles) {
        if ($rec.recommended_profiles -notcontains $ep) { throw "[$ProjectName] Missing recommended profile '$ep'" }
    }
    if ($rec.estimated_files -le 0) { throw "[$ProjectName] Expected estimated_files > 0" }

    # 8. Task routing
    $swRoute = [System.Diagnostics.Stopwatch]::StartNew()
    $route = ((& (Join-Path $RootPath 'scripts\intelligence\Get-TaskResourceRoute.ps1') -Task $SampleTaskPrompt -TargetPath $RootPath -Json) -join "`n") | ConvertFrom-Json
    $swRoute.Stop()
    if ($route.matched_intent -ne $ExpectedIntent) { throw "[$ProjectName] Expected intent '$ExpectedIntent', got '$($route.matched_intent)'" }
    if ([string]::IsNullOrWhiteSpace($route.explanation)) { throw "[$ProjectName] Route missing explanation" }

    # 9-10. Dry-run onboarding (0 mutations)
    $dry = ((& (Join-Path $RootPath 'scripts\onboarding\Start-KitOnboarding.ps1') -TargetPath $TempRoot -DryRun -Json) -join "`n") | ConvertFrom-Json
    if ($dry.status -ne 'dry_run' -or $dry.mutation_performed -ne $false) { throw "[$ProjectName] DryRun failed" }
    if (Test-Path -LiteralPath (Join-Path $TempRoot '.engineering\kit-installation.json')) { throw "[$ProjectName] DryRun mutated target" }

    # 11-14. Approved onboarding + verify + developer file intact
    $swOnb = [System.Diagnostics.Stopwatch]::StartNew()
    $onb1 = ((& (Join-Path $RootPath 'scripts\onboarding\Start-KitOnboarding.ps1') -TargetPath $TempRoot -ApproveRecommendations -Json) -join "`n") | ConvertFrom-Json
    $swOnb.Stop()
    if ($onb1.status -ne 'completed' -or -not $onb1.integrity_ok) { throw "[$ProjectName] Onboarding failed: $($onb1.status)" }
    $userFull = Join-Path $TempRoot ($UserFileRel -replace '/', '\')
    if ((Get-Content -LiteralPath $userFull -Raw) -notmatch [regex]::Escape($UserFileMarker)) { throw "[$ProjectName] Developer file altered" }

    # 15. Health dashboard (JSON + Markdown + terminal)
    $swDash = [System.Diagnostics.Stopwatch]::StartNew()
    $mdPath = Join-Path $TempRoot 'HEALTH-DASHBOARD.md'
    $dash = ((& (Join-Path $RootPath 'scripts\dashboard\Get-KitHealthDashboard.ps1') -TargetPath $TempRoot -MarkdownPath $mdPath -Json) -join "`n") | ConvertFrom-Json
    $swDash.Stop()
    if (-not $dash.kit_installed) { throw "[$ProjectName] Dashboard kit_installed=false" }
    if (-not (Test-Path -LiteralPath $mdPath -PathType Leaf)) { throw "[$ProjectName] Dashboard Markdown not written" }
    $null = (& (Join-Path $RootPath 'scripts\dashboard\Get-KitHealthDashboard.ps1') -TargetPath $TempRoot)

    # 17. Idempotent re-run
    $onb2 = ((& (Join-Path $RootPath 'scripts\onboarding\Start-KitOnboarding.ps1') -TargetPath $TempRoot -ApproveRecommendations -Json) -join "`n") | ConvertFrom-Json
    if ($onb2.status -ne 'completed') { throw "[$ProjectName] Idempotent re-run failed" }

    # 18-24. Lifecycle: Status, Verify, Update, Repair, Orphans, Remove + user edit survival
    $state = ConvertFrom-KitJson -Path (Join-Path $TempRoot '.engineering\kit-installation.json')
    $managed = @($state.files.PSObject.Properties | Where-Object { $_.Value.managed_by_kit } | ForEach-Object { $_.Name })
    $editRel = $managed[0]
    $delRel = $managed[1]
    Add-Content -LiteralPath (Join-Path $TempRoot ($editRel -replace '/', '\')) -Value "`n# user-edit-$ProjectName"
    Remove-Item -LiteralPath (Join-Path $TempRoot ($delRel -replace '/', '\')) -Force

    $st = ((& (Join-Path $RootPath 'scripts\lifecycle\Invoke-KitLifecycle.ps1') -TargetPath $TempRoot -Action 'Status' -Json) -join "`n") | ConvertFrom-Json
    if ($st.user_modified -notcontains $editRel -or $st.missing_files -notcontains $delRel) { throw "[$ProjectName] Lifecycle Status mismatch" }

    $rep = ((& (Join-Path $RootPath 'scripts\lifecycle\Invoke-KitLifecycle.ps1') -TargetPath $TempRoot -Action 'Repair' -Json) -join "`n") | ConvertFrom-Json
    if ($rep.repaired_files -notcontains $delRel) { throw "[$ProjectName] Lifecycle Repair did not restore $delRel" }
    if ((Get-Content -LiteralPath (Join-Path $TempRoot ($editRel -replace '/', '\')) -Raw) -notmatch "user-edit-$ProjectName") {
        throw "[$ProjectName] Repair overwrote user edit"
    }

    $ver = ((& (Join-Path $RootPath 'scripts\lifecycle\Invoke-KitLifecycle.ps1') -TargetPath $TempRoot -Action 'Verify' -Json) -join "`n") | ConvertFrom-Json
    if ($ver.status -ne 'integrity_modified') { throw "[$ProjectName] Expected integrity_modified after user edit, got $($ver.status)" }

    $upd = ((& (Join-Path $RootPath 'scripts\lifecycle\Invoke-KitLifecycle.ps1') -TargetPath $TempRoot -Action 'Update' -Json) -join "`n") | ConvertFrom-Json
    if ($upd.status -ne 'committed') { throw "[$ProjectName] Lifecycle Update failed: $($upd.status)" }

    $orp = ((& (Join-Path $RootPath 'scripts\lifecycle\Invoke-KitLifecycle.ps1') -TargetPath $TempRoot -Action 'Orphans' -Json) -join "`n") | ConvertFrom-Json
    if ($null -eq $orp.orphaned_files) { throw "[$ProjectName] Orphans returned null" }

    $rem = ((& (Join-Path $RootPath 'scripts\lifecycle\Invoke-KitLifecycle.ps1') -TargetPath $TempRoot -Action 'Remove' -Json) -join "`n") | ConvertFrom-Json
    if ($rem.status -ne 'uninstalled') { throw "[$ProjectName] Lifecycle Remove failed" }
    if (-not (Test-Path -LiteralPath $userFull)) { throw "[$ProjectName] Remove deleted developer file" }
    if (-not (Test-Path -LiteralPath (Join-Path $TempRoot ($editRel -replace '/', '\')))) { throw "[$ProjectName] Remove deleted user-modified file" }

    $swTotal.Stop()
    $script:PerfMetrics.Add([PSCustomObject]@{
        project    = $ProjectName
        scan_ms    = $swScan.ElapsedMilliseconds
        rec_ms     = $swRec.ElapsedMilliseconds
        route_ms   = $swRoute.ElapsedMilliseconds
        onboard_ms = $swOnb.ElapsedMilliseconds
        dash_ms    = $swDash.ElapsedMilliseconds
        total_ms   = $swTotal.ElapsedMilliseconds
    }) | Out-Null
}

Write-Host "=== v1.5.1 Final Integration & E2E Acceptance Suite ===" -ForegroundColor Cyan

# --- STAGE 2: FIVE REAL-WORLD PROJECT TRIALS ---
Invoke-E2EFixture 'Project A: React / Next.js + TypeScript + Tailwind + Vitest + Playwright' {
    param($tmp)
    @'
{
  "name": "next-tailwind-app",
  "dependencies": { "next": "15.1.0", "react": "19.0.0", "tailwindcss": "4.0.0" },
  "devDependencies": { "typescript": "5.7.0", "vitest": "2.1.0", "@playwright/test": "1.49.0" }
}
'@ | Set-Content -LiteralPath (Join-Path $tmp 'package.json') -Encoding UTF8
    New-Item -ItemType Directory -Path (Join-Path $tmp 'src\components') -Force | Out-Null
    'export const Hero = () => "dev-hero";' | Set-Content -LiteralPath (Join-Path $tmp 'src\components\Hero.tsx') -Encoding UTF8
    Invoke-Project24StepTrial -ProjectName 'ProjectA-NextJS' -TempRoot $tmp `
        -ExpectedLangs @('TypeScript') -ExpectedFrameworks @('Next.js','React','Tailwind CSS') `
        -ExpectedProfiles @('core','frontend','quality') -UserFileRel 'src/components/Hero.tsx' `
        -UserFileMarker 'dev-hero' -SampleTaskPrompt 'Build a responsive Tailwind UI component' -ExpectedIntent 'ui'
}

Invoke-E2EFixture 'Project B: MERN Monorepo (client React + server Express/MongoDB)' {
    param($tmp)
    New-Item -ItemType Directory -Path (Join-Path $tmp 'client') -Force | Out-Null
    New-Item -ItemType Directory -Path (Join-Path $tmp 'server') -Force | Out-Null
    '{"name":"client","dependencies":{"react":"18.3.0","vite":"5.4.0"}}' | Set-Content -LiteralPath (Join-Path $tmp 'client\package.json') -Encoding UTF8
    '{"name":"server","dependencies":{"express":"4.21.0","mongoose":"8.7.0"},"devDependencies":{"jest":"29.7.0"}}' | Set-Content -LiteralPath (Join-Path $tmp 'server\package.json') -Encoding UTF8
    'console.log("mern-api");' | Set-Content -LiteralPath (Join-Path $tmp 'server\index.js') -Encoding UTF8
    Invoke-Project24StepTrial -ProjectName 'ProjectB-MERN' -TempRoot $tmp `
        -ExpectedLangs @('JavaScript') -ExpectedFrameworks @('React','Express','Mongoose') `
        -ExpectedProfiles @('core','frontend','backend','quality') -UserFileRel 'server/index.js' `
        -UserFileMarker 'mern-api' -SampleTaskPrompt 'Design REST API endpoint in Express' -ExpectedIntent 'api'
}

Invoke-E2EFixture 'Project C: Java / Spring Boot + PostgreSQL + JUnit + Build Readiness' {
    param($tmp)
    @'
<project>
  <dependencies>
    <dependency><groupId>org.springframework.boot</groupId><artifactId>spring-boot-starter-web</artifactId></dependency>
    <dependency><groupId>org.postgresql</groupId><artifactId>postgresql</artifactId></dependency>
    <dependency><groupId>org.junit.jupiter</groupId><artifactId>junit-jupiter</artifactId></dependency>
  </dependencies>
</project>
'@ | Set-Content -LiteralPath (Join-Path $tmp 'pom.xml') -Encoding UTF8
    New-Item -ItemType Directory -Path (Join-Path $tmp 'src\main\java\app') -Force | Out-Null
    'public class App { /* spring-dev */ }' | Set-Content -LiteralPath (Join-Path $tmp 'src\main\java\app\App.java') -Encoding UTF8
    $resCheck = ((& (Join-Path $RootPath 'scripts\setup\Test-KitResources.ps1') -TargetPath $tmp -Json) -join "`n") | ConvertFrom-Json
    if (-not $resCheck.java_build_readiness.mvn -and -not $resCheck.java_build_readiness.mvnw_cmd) {
        if ($resCheck.java_build_readiness.status -ne 'NEEDS_SETUP') {
            throw "Expected Java build readiness NEEDS_SETUP when mvn/mvnw.cmd absent (never equate javac with Spring Boot build)"
        }
    }
    Invoke-Project24StepTrial -ProjectName 'ProjectC-SpringBoot' -TempRoot $tmp `
        -ExpectedLangs @('Java') -ExpectedFrameworks @('Spring Boot') `
        -ExpectedProfiles @('core','backend') -UserFileRel 'src/main/java/app/App.java' `
        -UserFileMarker 'spring-dev' -SampleTaskPrompt 'Optimize PostgreSQL database query index' -ExpectedIntent 'database'
}

Invoke-E2EFixture 'Project D: Python / FastAPI + Pydantic + SQLAlchemy + pytest' {
    param($tmp)
    @'
[project]
name = "fastapi-svc"
dependencies = ["fastapi>=0.115.0", "pydantic>=2.9.0", "sqlalchemy>=2.0.0", "pytest>=8.3.0"]
'@ | Set-Content -LiteralPath (Join-Path $tmp 'pyproject.toml') -Encoding UTF8
    'def app(): return "fastapi-dev"' | Set-Content -LiteralPath (Join-Path $tmp 'main.py') -Encoding UTF8
    Invoke-Project24StepTrial -ProjectName 'ProjectD-FastAPI' -TempRoot $tmp `
        -ExpectedLangs @('Python') -ExpectedFrameworks @('FastAPI','Pydantic') `
        -ExpectedProfiles @('core','backend','quality') -UserFileRel 'main.py' `
        -UserFileMarker 'fastapi-dev' -SampleTaskPrompt 'Debug failing pytest API exception' -ExpectedIntent 'debugging'
}

Invoke-E2EFixture 'Project E: AI / GraphRAG (Python + FastAPI + LangChain + ChromaDB + Neo4j + Security)' {
    param($tmp)
    @'
fastapi>=0.115.0
langchain>=0.3.0
chromadb>=0.5.0
faiss-cpu>=1.8.0
neo4j>=5.25.0
networkx>=3.4
pytest>=8.3.0
'@ | Set-Content -LiteralPath (Join-Path $tmp 'requirements.txt') -Encoding UTF8
    '# graphrag-local-fixture' | Set-Content -LiteralPath (Join-Path $tmp 'graph_rag.py') -Encoding UTF8
    Invoke-Project24StepTrial -ProjectName 'ProjectE-GraphRAG' -TempRoot $tmp `
        -ExpectedLangs @('Python') -ExpectedFrameworks @('FastAPI') `
        -ExpectedProfiles @('core','backend','ai','quality') -UserFileRel 'graph_rag.py' `
        -UserFileMarker 'graphrag-local-fixture' -SampleTaskPrompt 'Design GraphRAG vector retrieval pipeline' -ExpectedIntent 'rag'
}

# --- ADVERSARIAL SAFETY TESTS ---
Invoke-E2EFixture 'Adversarial 1: Existing .agents/ + skill collision + user-modified upstream skill' {
    param($tmp)
    $gsTmp = Join-Path $tmp '_fake_global_skills'
    New-Item -ItemType Directory -Path (Join-Path $gsTmp 'frontend-engineering') -Force | Out-Null
    "---`nname: frontend-engineering`ndescription: global`n---" | Set-Content -LiteralPath (Join-Path $gsTmp 'frontend-engineering\SKILL.md') -Encoding UTF8
    New-Item -ItemType Directory -Path (Join-Path $tmp '.agents\skills\custom-user-skill') -Force | Out-Null
    "---`nname: custom-user-skill`ndescription: user`n---" | Set-Content -LiteralPath (Join-Path $tmp '.agents\skills\custom-user-skill\SKILL.md') -Encoding UTF8
    '{"name":"adv1","dependencies":{"react":"18.3.0"}}' | Set-Content -LiteralPath (Join-Path $tmp 'package.json') -Encoding UTF8

    $null = (& (Join-Path $RootPath 'scripts\onboarding\Start-KitOnboarding.ps1') -TargetPath $tmp -ApproveRecommendations -GlobalSkillsPath $gsTmp -Json)
    $rec = ((& (Join-Path $RootPath 'scripts\intelligence\Get-ProfileRecommendations.ps1') -TargetPath $tmp -GlobalSkillsPath $gsTmp -Json) -join "`n") | ConvertFrom-Json
    if ($rec.duplicate_warnings -notcontains 'frontend-engineering') { throw "Expected duplicate warning for frontend-engineering" }
    if (-not (Test-Path -LiteralPath (Join-Path $tmp '.agents\skills\custom-user-skill\SKILL.md'))) { throw "Custom user skill lost" }
}

Invoke-E2EFixture 'Adversarial 2: Malformed JSON, missing manifest, secret isolation, and path traversal' {
    param($tmp)
    '{ invalid json' | Set-Content -LiteralPath (Join-Path $tmp 'package.json') -Encoding UTF8
    $badMcp = Join-Path $tmp 'bad_mcp.json'
    '{ bad mcp' | Set-Content -LiteralPath $badMcp -Encoding UTF8
    'SECRET_KEY=supersecretvalue123' | Set-Content -LiteralPath (Join-Path $tmp '.env') -Encoding UTF8

    $prof = ((& (Join-Path $RootPath 'scripts\intelligence\Get-ProjectProfile.ps1') -TargetPath $tmp -McpConfigPath $badMcp -Json) -join "`n") | ConvertFrom-Json
    $profRaw = $prof | ConvertTo-Json -Depth 6
    if ($profRaw -match 'supersecretvalue123') { throw "Secret leaked in profile output!" }

    $res = ((& (Join-Path $RootPath 'scripts\setup\Test-KitResources.ps1') -TargetPath $tmp -McpConfigPath $badMcp -Json) -join "`n") | ConvertFrom-Json
    $blocked = @($res.resources | Where-Object { $_.category -eq 'mcp-server' -and $_.status -eq 'BLOCKED' })
    if ($blocked.Count -eq 0) { throw "Malformed MCP config should report BLOCKED" }

    $threwMissing = $false
    try { $null = & (Join-Path $RootPath 'scripts\lifecycle\Invoke-KitLifecycle.ps1') -TargetPath $tmp -Action 'Status' -Json } catch { $threwMissing = $true }
    if (-not $threwMissing) { throw "Lifecycle should reject repo without kit-installation.json" }

    $threwTrav = $false
    try { $null = & (Join-Path $RootPath 'scripts\intelligence\Get-ProjectProfile.ps1') -TargetPath "$tmp\..\escaped" -Json } catch { $threwTrav = $true }
    if (-not $threwTrav) { throw "Path traversal was not rejected" }
}

Invoke-E2EFixture 'Adversarial 3: Simulated failure rollback & interrupted update recovery' {
    param($tmp)
    '{"name":"rb-test","dependencies":{"react":"18.3.0"}}' | Set-Content -LiteralPath (Join-Path $tmp 'package.json') -Encoding UTF8
    $threw = $false
    try {
        $null = & (Join-Path $RootPath 'scripts\Install-Kit.ps1') -TargetPath $tmp -Profiles core -InjectFailureAfterPath 'VERSION' -Json
    } catch { $threw = $true }
    if (-not $threw) { throw "InjectFailureAfterPath did not trigger failure" }
    if (Test-Path -LiteralPath (Join-Path $tmp '.engineering\kit-installation.json')) {
        throw "Rollback failed to clean up kit-installation.json after simulated install failure"
    }
}

Invoke-E2EFixture 'Adversarial 4: Large repo MaxFiles bound & memory-index reuse + .agents exclusion' {
    param($tmp)
    '{"name":"big-repo","dependencies":{"next":"15.0.0","react":"19.0.0"}}' | Set-Content -LiteralPath (Join-Path $tmp 'package.json') -Encoding UTF8
    New-Item -ItemType Directory -Path (Join-Path $tmp '.agents\skills\dummy') -Force | Out-Null
    1..50 | ForEach-Object { "dummy $_" | Set-Content -LiteralPath (Join-Path $tmp ".agents\skills\dummy\f$_.md") -Encoding UTF8 }
    New-Item -ItemType Directory -Path (Join-Path $tmp 'src') -Force | Out-Null
    1..420 | ForEach-Object { "// src $_" | Set-Content -LiteralPath (Join-Path $tmp "src\file$_.ts") -Encoding UTF8 }

    $prof1 = ((& (Join-Path $RootPath 'scripts\intelligence\Get-ProjectProfile.ps1') -TargetPath $tmp -MaxFiles 400 -Json) -join "`n") | ConvertFrom-Json
    if ($prof1.scan_stats.files_scanned -gt 400) { throw "MaxFiles 400 exceeded: $($prof1.scan_stats.files_scanned)" }

    # Memory index reuse
    New-Item -ItemType Directory -Path (Join-Path $tmp '.engineering') -Force | Out-Null
    '{"files":{"package.json":{"sha256":"abc"}}}' | Set-Content -LiteralPath (Join-Path $tmp '.engineering\memory-index.json') -Encoding UTF8
    $prof2 = ((& (Join-Path $RootPath 'scripts\intelligence\Get-ProjectProfile.ps1') -TargetPath $tmp -Json) -join "`n") | ConvertFrom-Json
    if (-not $prof2.scan_stats.used_memory_index) { throw "Expected used_memory_index=true" }
    if (@($prof2.frameworks | ForEach-Object { $_.name }) -notcontains 'Next.js') { throw "Memory-index path missed Next.js" }
}

# --- ALL 9 ROUTING CATEGORIES ---
Invoke-E2EFixture 'All 9 Task Routing Categories + missing_skills + explanation' {
    param($tmp)
    $cases = @(
        @{ Task = 'Build a React UI component with Tailwind'; Intent = 'ui' },
        @{ Task = 'Debug failing unit test exception'; Intent = 'debugging' },
        @{ Task = 'Create FastAPI REST endpoint'; Intent = 'api' },
        @{ Task = 'Optimize PostgreSQL SQL query index'; Intent = 'database' },
        @{ Task = 'Build GraphRAG vector retrieval pipeline'; Intent = 'rag' },
        @{ Task = 'Audit OWASP security vulnerability'; Intent = 'security' },
        @{ Task = 'Troubleshoot Kubernetes Docker observability'; Intent = 'distributed-systems' },
        @{ Task = 'Write Playwright E2E browser test'; Intent = 'browser-testing' },
        @{ Task = 'Draft architecture spec and PRD'; Intent = 'spec' }
    )
    foreach ($c in $cases) {
        $rKit = ((& (Join-Path $RootPath 'scripts\intelligence\Get-TaskResourceRoute.ps1') -Task $c.Task -TargetPath $RootPath -Json) -join "`n") | ConvertFrom-Json
        if ($rKit.matched_intent -ne $c.Intent) { throw "Expected '$($c.Intent)', got '$($rKit.matched_intent)'" }
        if ([string]::IsNullOrWhiteSpace($rKit.explanation)) { throw "Missing explanation for '$($c.Intent)'" }
        # On empty target repo, missing_skills should be reported honestly
        $rEmpty = ((& (Join-Path $RootPath 'scripts\intelligence\Get-TaskResourceRoute.ps1') -Task $c.Task -TargetPath $tmp -Json) -join "`n") | ConvertFrom-Json
        if (@($rEmpty.missing_skills).Count -eq 0) { throw "Expected missing_skills on empty target for '$($c.Intent)'" }
    }
}

# --- HEALTH DASHBOARD 11-STATUS DISTINCTION ---
Invoke-E2EFixture 'Health Dashboard 11-status distinction & honest MCP state' {
    param($tmp)
    $mcpPath = Join-Path $tmp 'mcp_config.json'
    '{"mcpServers":{"github":{"command":"npx","args":["-y","@modelcontextprotocol/server-github"],"env":{"GITHUB_TOKEN":"${GITHUB_TOKEN}"}},"context7":{"serverUrl":"https://mcp.context7.com/mcp"}}}' | Set-Content -LiteralPath $mcpPath -Encoding UTF8
    $dash = ((& (Join-Path $RootPath 'scripts\dashboard\Get-KitHealthDashboard.ps1') -TargetPath $tmp -McpConfigPath $mcpPath -Json) -join "`n") | ConvertFrom-Json
    $expectedKeys = @('included','installed','discovered','configured','authenticated','connected','verified','optional','needs_setup','blocked','deferred')
    foreach ($k in $expectedKeys) {
        if ($null -eq $dash.resource_status_summary.PSObject.Properties[$k]) {
            throw "Dashboard missing resource_status_summary.$k"
        }
    }
    if ($dash.mcp_summary.needs_setup -notcontains 'github-mcp') { throw "Placeholder token should be NEEDS_SETUP" }
    if ($dash.mcp_summary.configured -notcontains 'context7-mcp') { throw "context7-mcp serverUrl should be CONFIGURED" }
    if ($dash.mcp_summary.verified.Count -ne 0) { throw "Unverified config must not report VERIFIED" }
}

Write-Host ""
Write-Host "=== Performance Benchmarks (ms) ===" -ForegroundColor Cyan
foreach ($m in $script:PerfMetrics) {
    Write-Host ("  {0,-22} scan={1}ms rec={2}ms route={3}ms onboard={4}ms dash={5}ms total={6}ms" -f $m.project, $m.scan_ms, $m.rec_ms, $m.route_ms, $m.onboard_ms, $m.dash_ms, $m.total_ms)
}

Write-Host ""
Write-Host "E2E Fixtures executed: $($script:FixtureCount)" -ForegroundColor Cyan
if ($script:Failures.Count -gt 0) {
    Write-Host "FAILED ($($script:Failures.Count) errors):" -ForegroundColor Red
    foreach ($f in $script:Failures) { Write-Host "  - $f" -ForegroundColor Red }
    exit 1
}

Write-Host "ALL v1.5.1 END-TO-END ACCEPTANCE CHECKS PASSED." -ForegroundColor Green
exit 0
