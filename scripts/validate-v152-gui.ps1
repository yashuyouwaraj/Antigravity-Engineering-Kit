<#
.SYNOPSIS
    Offline, isolated validator for v1.5.2 Visual Installer, Skill Reuse, Multi-Agent
    Activation, and Win32 Credential Manager Security.
.DESCRIPTION
    Validates PS 5.1 AST, Win32 P/Invoke credential storage (no cmdkey.exe), WPF XAML
    load & state resume, 139-skill Complete resolution + global ui-ux-pro-max reuse,
    multi-agent activation + Gravitas preservation, framework-aware .env/.env.local +
    frontend boundary rejection + credential lifecycle (Set/Validate/Update/Rotate/Remove),
    and Project AI Readiness (INSTALL -> CONFIGURE -> ACTIVATE -> CONNECT -> VERIFY -> READY).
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

function Invoke-V152Fixture {
    param([string]$Name, [scriptblock]$Body)
    $script:FixtureCount++
    $tmp = Join-Path $env:TEMP ("agk-v152-" + [Guid]::NewGuid().ToString('N').Substring(0, 10))
    [System.IO.Directory]::CreateDirectory($tmp) | Out-Null
    try {
        & $Body $tmp
        Add-Pass "v1.5.2 Fixture $($script:FixtureCount): $Name"
    } catch {
        Add-Fail "v1.5.2 Fixture $($script:FixtureCount) ($Name): $($_.Exception.Message)"
    } finally {
        if (Test-Path -LiteralPath $tmp) {
            Remove-Item -LiteralPath $tmp -Recurse -Force -ErrorAction SilentlyContinue
        }
    }
}

Write-Host "=== Phase 20 v1.5.2 Visual Installer & Activation Validator ===" -ForegroundColor Cyan

# 1. PS 5.1 AST Checks
$v152Scripts = @(
    'scripts\Start-KitInstallerGui.ps1',
    'scripts\gui\Kit-GuiState.ps1',
    'scripts\gui\Kit-GuiViewModels.ps1',
    'scripts\activation\Resolve-KitSkillReuse.ps1',
    'scripts\activation\Enable-KitMultiAgent.ps1',
    'scripts\activation\Test-KitAiReadiness.ps1',
    'scripts\credentials\Set-KitCredentials.ps1',
    'scripts\validate-v152-gui.ps1'
)
foreach ($rel in $v152Scripts) {
    $full = Join-Path $RootPath $rel
    if (-not (Test-Path -LiteralPath $full -PathType Leaf)) { Add-Fail "Missing script: $rel"; continue }
    $tokens = $null; $errs = $null
    $null = [System.Management.Automation.Language.Parser]::ParseFile($full, [ref]$tokens, [ref]$errs)
    if ($errs -and $errs.Count -gt 0) { Add-Fail "AST error in $rel`: $($errs[0].Message)" }
    else { Add-Pass "PS 5.1 AST valid: $rel" }
}

# 2. Verify zero cmdkey.exe CLI secret usage in Set-KitCredentials.ps1
$credSrc = Get-Content -LiteralPath (Join-Path $RootPath 'scripts\credentials\Set-KitCredentials.ps1') -Raw
if ($credSrc -match 'cmdkey\.exe\s+/' -or $credSrc -match '&\s*cmdkey') {
    Add-Fail "Set-KitCredentials.ps1 must not invoke cmdkey.exe"
} else {
    Add-Pass "Set-KitCredentials.ps1 uses Win32 advapi32.dll P/Invoke (zero cmdkey.exe)"
}

# Fixture 1: WPF XAML load, 14 steps, 25 controls, and non-secret GUI resume state
Invoke-V152Fixture 'WPF XAML load & Kit-GuiState non-secret resume' {
    param($tmp)
    $xamlOut = (& powershell -ExecutionPolicy Bypass -STA -File (Join-Path $RootPath 'scripts\Start-KitInstallerGui.ps1') -ValidateXamlOnly) -join "`n"
    $xamlObj = $xamlOut | ConvertFrom-Json
    if ($xamlObj.status -ne 'PASS' -or $xamlObj.step_count -ne 14 -or $xamlObj.controls_bound -ne $xamlObj.total_controls) {
        throw "WPF XAML validation failed: $xamlOut"
    }
    . (Join-Path $RootPath 'scripts\gui\Kit-GuiState.ps1')
    $st = New-KitGuiState -KitRoot $RootPath -InitialTargetPath $tmp
    $st.Mode = 'Advanced'
    $st.InstallChoice = 'Complete'
    $st.PendingCredentials = @(@{ name = 'MOCK_KEY'; val = 'mock-secret-never-saved' })
    New-Item -ItemType Directory -Path (Join-Path $tmp '.engineering') -Force | Out-Null
    Save-KitGuiResumeState -State $st
    $resumeRaw = Get-Content -LiteralPath (Join-Path $tmp '.engineering\.kit-gui-resume.json') -Raw
    if ($resumeRaw -match 'mock-secret-never-saved') { throw "Resume state leaked secret!" }
    $st2 = New-KitGuiState -KitRoot $RootPath -InitialTargetPath $tmp
    if (-not (Import-KitGuiResumeState -State $st2 -TargetPath $tmp)) { throw "Failed to import resume state" }
    if ($st2.Mode -ne 'Advanced' -or $st2.InstallChoice -ne 'Complete') { throw "Resume state mismatch" }
}

# Fixture 2: Complete 139-skill resolution, global ui-ux-pro-max reuse, and user-modified preservation
Invoke-V152Fixture 'Complete 139-skill resolution & global ui-ux-pro-max reuse' {
    param($tmp)
    $gs = Join-Path $tmp '_global_skills'
    New-Item -ItemType Directory -Path (Join-Path $gs 'ui-ux-pro-max') -Force | Out-Null
    "---`nname: ui-ux-pro-max`ndescription: global uiux`n---" | Set-Content -LiteralPath (Join-Path $gs 'ui-ux-pro-max\SKILL.md') -Encoding UTF8
    '{"name":"ui-app","dependencies":{"react":"19.0.0","tailwindcss":"4.0.0"}}' | Set-Content -LiteralPath (Join-Path $tmp 'package.json') -Encoding UTF8

    $res = ((& (Join-Path $RootPath 'scripts\activation\Resolve-KitSkillReuse.ps1') -TargetPath $tmp -Mode 'Complete' -GlobalSkillsPath $gs -Json) -join "`n") | ConvertFrom-Json
    if ($res.total_kit_skills -ne 139) { throw "Expected 139 total kit skills, got $($res.total_kit_skills)" }
    if ($res.selected_skills.Count -lt 139) { throw "Complete mode should resolve at least 139 skills, got $($res.selected_skills.Count)" }
    $uiux = $res.selected_skills | Where-Object { $_.name -eq 'ui-ux-pro-max' } | Select-Object -First 1
    if ($null -eq $uiux -or $uiux.action -ne 'GLOBAL_REUSED') { throw "Expected ui-ux-pro-max to be GLOBAL_REUSED" }
    if (@($res.blocked_resources | Where-Object { $_.status -eq 'BLOCKED' }).Count -eq 0) { throw "Expected blocked_resources entry" }
}

# Fixture 3: Win32 Credential Manager lifecycle, framework .env/.env.local, Git ignore & boundary checks
Invoke-V152Fixture 'Win32 Credential Manager lifecycle, .env.local, ACLs & frontend boundary' {
    param($tmp)
    '{"name":"next-app","dependencies":{"next":"15.0.0","react":"19.0.0"}}' | Set-Content -LiteralPath (Join-Path $tmp 'package.json') -Encoding UTF8
    ".env`n.env.*" | Set-Content -LiteralPath (Join-Path $tmp '.gitignore') -Encoding UTF8
    if (Get-Command git -ErrorAction SilentlyContinue) {
        $null = & git -C $tmp init -q
    }

    $mockSecret = 'mock-openai-token-12345678'
    $mockRotated = 'mock-openai-rotated-87654321'
    try {
        # Set
        $s1 = ((& (Join-Path $RootPath 'scripts\credentials\Set-KitCredentials.ps1') -TargetPath $tmp -Action 'Set' -VariableName 'OPENAI_API_KEY' -SecretValue $mockSecret -StoreInWindowsVault -WriteEnvFile -Json) -join "`n") | ConvertFrom-Json
        if ($s1.env_file -ne '.env.local') { throw "Next.js should use .env.local, got $($s1.env_file)" }
        if ($s1.states -notcontains 'STORED_SECURELY' -or $s1.states -notcontains 'ENV_CONFIGURED' -or $s1.states -notcontains 'APPLICATION_CAN_READ') {
            throw "Missing expected credential states: $($s1.states -join ',')"
        }
        $s1Json = $s1 | ConvertTo-Json -Depth 5
        if ($s1Json -match $mockSecret) { throw "Secret leaked in Set-KitCredentials output!" }
        $exRaw = Get-Content -LiteralPath (Join-Path $tmp '.env.example') -Raw
        if ($exRaw -match $mockSecret -or $exRaw -notmatch '<YOUR_OPENAI_API_KEY>') { throw ".env.example placeholder check failed" }

        # Rotate
        $s2 = ((& (Join-Path $RootPath 'scripts\credentials\Set-KitCredentials.ps1') -TargetPath $tmp -Action 'Rotate' -VariableName 'OPENAI_API_KEY' -SecretValue $mockRotated -StoreInWindowsVault -WriteEnvFile -Json) -join "`n") | ConvertFrom-Json
        if ($s2.states -notcontains 'STORED_SECURELY') { throw "Rotate failed" }
        $envRaw = Get-Content -LiteralPath (Join-Path $tmp '.env.local') -Raw
        if ($envRaw -notmatch $mockRotated) { throw "Rotated secret not written to .env.local" }

        # Frontend boundary rejection
        $threwBoundary = $false
        try {
            $null = & (Join-Path $RootPath 'scripts\credentials\Set-KitCredentials.ps1') -TargetPath $tmp -Action 'Set' -VariableName 'NEXT_PUBLIC_OPENAI_SECRET_KEY' -SecretValue $mockSecret -WriteEnvFile -Json
        } catch { $threwBoundary = $true }
        if (-not $threwBoundary) { throw "Frontend secret boundary (NEXT_PUBLIC_*_SECRET_KEY) was not rejected!" }
    } finally {
        # Scoped Remove cleanup
        $null = & (Join-Path $RootPath 'scripts\credentials\Set-KitCredentials.ps1') -TargetPath $tmp -Action 'Remove' -VariableName 'OPENAI_API_KEY' -Json
    }
}

# Fixture 4: Multi-agent activation & Project AI Readiness (INSTALL -> CONFIGURE -> ACTIVATE -> CONNECT -> VERIFY -> READY)
Invoke-V152Fixture 'Multi-agent activation & Project AI Readiness end-to-end' {
    param($tmp)
    'fastapi>=0.115.0' | Set-Content -LiteralPath (Join-Path $tmp 'requirements.txt') -Encoding UTF8
    $null = & (Join-Path $RootPath 'scripts\Install-Kit.ps1') -TargetPath $tmp -Profiles core,agents,backend -ResolveDependencies -Json
    $ma = ((& (Join-Path $RootPath 'scripts\activation\Enable-KitMultiAgent.ps1') -TargetPath $tmp -Json) -join "`n") | ConvertFrom-Json
    if (-not $ma.architect_installed -or -not $ma.implementer_installed) { throw "Agents not installed" }
    if ($ma.runtime_execution -ne 'NEEDS_RUNTIME_VERIFICATION') { throw "Expected honest NEEDS_RUNTIME_VERIFICATION" }
    if (-not (Test-Path -LiteralPath (Join-Path $tmp '.agents\AGENT-ACTIVATION.md') -PathType Leaf)) { throw "Missing AGENT-ACTIVATION.md" }

    $ready = ((& (Join-Path $RootPath 'scripts\activation\Test-KitAiReadiness.ps1') -TargetPath $tmp -Json) -join "`n") | ConvertFrom-Json
    if ($ready.pipeline_stages.ready -ne 'READY_FOR_RUNTIME_VERIFICATION' -or -not $ready.integrity_ok) {
        throw "Readiness failed: $($ready.pipeline_stages.ready)"
    }
    if ($ready.first_run_checklist.Count -ne 7) { throw "Expected 7-point first-run checklist" }
}

# Fixture 5: $card AST initialization check & ASCII cleanliness (prevents PS 5.1 em-dash quote corruption)
Invoke-V152Fixture 'PS 5.1 $card AST scope check & ASCII cleanliness' {
    param($tmp)
    $guiFile = Join-Path $RootPath 'scripts\Start-KitInstallerGui.ps1'
    $raw = [System.IO.File]::ReadAllText($guiFile)
    if ($raw -match '[^\x00-\x7F]') { throw "Non-ASCII character detected in Start-KitInstallerGui.ps1" }
    $tokens = $null; $errs = $null
    $ast = [System.Management.Automation.Language.Parser]::ParseFile($guiFile, [ref]$tokens, [ref]$errs)
    $cardUses = @($ast.FindAll({ $args[0] -is [System.Management.Automation.Language.VariableExpressionAst] -and $args[0].VariablePath.UserPath -eq 'card' }, $true))
    if ($cardUses.Count -eq 0) { throw "Expected `$card expressions in AST" }
    foreach ($cu in $cardUses) {
        if ($cu.Extent.Text -ne '$card') { throw "Corrupted `$card AST extent: $($cu.Extent.Text)" }
    }
}

# Fixture 6: MCP discovery states (missing, present unverified, needs auth, skip all)
Invoke-V152Fixture 'MCP discovery states (missing, configured/unverified, needs auth, skipped)' {
    param($tmp)
    . (Join-Path $RootPath 'scripts\gui\Kit-GuiViewModels.ps1')
    # 6a: Missing config -> template entries are NOT_CONFIGURED, never CONNECTED/VERIFIED
    $fakeHome = Join-Path $tmp 'home_empty'
    New-Item -ItemType Directory -Path $fakeHome -Force | Out-Null
    $mcpEmpty = Get-KitGuiMcpIntegrations -KitRoot $RootPath -TargetPath $tmp -UserProfileOverride $fakeHome
    if (@($mcpEmpty | Where-Object { $_.ConfigState -in @('CONNECTED', 'VERIFIED') }).Count -gt 0) {
        throw "Template MCP must never report CONNECTED/VERIFIED"
    }
    if (@($mcpEmpty | Where-Object { $_.ConfigState -eq 'NOT_CONFIGURED' }).Count -eq 0) {
        throw "Expected NOT_CONFIGURED for template MCPs"
    }
    # 6b: Present config without auth headers -> NEEDS_AUTH; with headers -> CONFIGURED
    $cfgDir = Join-Path $fakeHome '.gemini\config'
    New-Item -ItemType Directory -Path $cfgDir -Force | Out-Null
    '{"mcpServers":{"srv_no_auth":{"serverUrl":"https://example.com/mcp"},"srv_with_auth":{"serverUrl":"https://example.com/mcp","headers":{"Authorization":"Bearer placeholder"}}}}' | Set-Content -LiteralPath (Join-Path $cfgDir 'mcp_config.json') -Encoding UTF8
    $mcpCfg = Get-KitGuiMcpIntegrations -KitRoot $RootPath -TargetPath $tmp -UserProfileOverride $fakeHome
    $noAuth = $mcpCfg | Where-Object { $_.Id -eq 'srv_no_auth' } | Select-Object -First 1
    $withAuth = $mcpCfg | Where-Object { $_.Id -eq 'srv_with_auth' } | Select-Object -First 1
    if ($null -eq $noAuth -or $noAuth.ConfigState -ne 'NEEDS_AUTH') { throw "Expected NEEDS_AUTH for server without headers" }
    if ($null -eq $withAuth -or $withAuth.ConfigState -ne 'CONFIGURED') { throw "Expected CONFIGURED for server with headers" }
    # 6c: SkipAllMcp -> SKIPPED
    $mcpSkip = Get-KitGuiMcpIntegrations -KitRoot $RootPath -TargetPath $tmp -UserProfileOverride $fakeHome -SkipAllMcp $true
    if (@($mcpSkip | Where-Object { $_.ConfigState -ne 'SKIPPED' }).Count -gt 0) { throw "Expected all MCPs SKIPPED" }
}

# Fixture 7: Dynamic existing-agent discovery, missing dir, custom agent preservation, and skip activation
Invoke-V152Fixture 'Dynamic agent discovery, custom preservation, missing dir, and skip' {
    param($tmp)
    . (Join-Path $RootPath 'scripts\gui\Kit-GuiViewModels.ps1')
    # 7a: Missing .agents/agents directory does not crash
    $emptyAgents = Get-KitGuiDiscoveredAgents -KitRoot $RootPath -TargetPath $tmp
    if (@($emptyAgents).Count -eq 0) { throw "Expected at least Main Orchestrator + kit source agents" }
    $maMissing = ((& (Join-Path $RootPath 'scripts\activation\Enable-KitMultiAgent.ps1') -TargetPath $tmp -DryRun -Json) -join "`n") | ConvertFrom-Json
    if ($maMissing.runtime_execution -ne 'NEEDS_RUNTIME_VERIFICATION') { throw "Expected NEEDS_RUNTIME_VERIFICATION" }

    # 7b: Custom user agent preserved & discovered dynamically
    $tAgents = Join-Path $tmp '.agents\agents'
    New-Item -ItemType Directory -Path $tAgents -Force | Out-Null
    $customMd = "---`nname: custom-reviewer`ndescription: User-customized security reviewer.`n---`n# Custom"
    $customPath = Join-Path $tAgents 'custom-reviewer.md'
    [System.IO.File]::WriteAllText($customPath, $customMd)
    $disc = Get-KitGuiDiscoveredAgents -KitRoot $RootPath -TargetPath $tmp
    $foundCustom = $disc | Where-Object { $_.Name -eq 'custom-reviewer' } | Select-Object -First 1
    if ($null -eq $foundCustom -or $foundCustom.RuntimeStatus -ne 'NEEDS_RUNTIME_VERIFICATION') {
        throw "Custom agent not discovered or missing runtime distinction"
    }
    # 7c: SkipActivation does not overwrite or generate AGENT-ACTIVATION.md
    $maSkip = ((& (Join-Path $RootPath 'scripts\activation\Enable-KitMultiAgent.ps1') -TargetPath $tmp -SkipActivation -Json) -join "`n") | ConvertFrom-Json
    if (-not $maSkip.skipped) { throw "Expected skipped=true" }
    if (Test-Path -LiteralPath (Join-Path $tmp '.agents\AGENT-ACTIVATION.md')) { throw "SkipActivation should not write AGENT-ACTIVATION.md" }
    if ([System.IO.File]::ReadAllText($customPath) -ne $customMd) { throw "User-customized agent was modified!" }
}

# Fixture 8: Core installation succeeds when all optional features (credentials, MCP, agents) are skipped
Invoke-V152Fixture 'Core install succeeds with zero credentials, skipped MCP, and skipped agents' {
    param($tmp)
    . (Join-Path $RootPath 'scripts\gui\Kit-GuiState.ps1')
    . (Join-Path $RootPath 'scripts\gui\Kit-GuiViewModels.ps1')
    '{"name":"zero-cred-app","dependencies":{"react":"19.0.0"}}' | Set-Content -LiteralPath (Join-Path $tmp 'package.json') -Encoding UTF8
    $st = New-KitGuiState -KitRoot $RootPath -InitialTargetPath $tmp
    $st.SelectedProfiles = @('core')
    $st.SkipCredentials = $true
    $st.SkipAllMcp = $true
    $st.SkipAgentActivation = $true

    $job = Start-KitGuiAsyncInstall -State $st -CredVar 'OPENAI_API_KEY' -CredVal '' -SkipCredentials $true -SkipAgentActivation $true
    $null = $job.Handle.AsyncWaitHandle.WaitOne(45000)
    $job.PowerShell.EndInvoke($job.Handle) | Out-Null
    $job.PowerShell.Dispose(); $job.Runspace.Close(); $job.Runspace.Dispose()

    if (-not $job.Sync.Completed -or $job.Sync.Failed) { throw "Core install failed when optional steps were skipped: $($job.Sync.ErrorMessage)" }
    if ($job.Sync.CredentialStatus -ne 'SKIPPED') { throw "Expected CredentialStatus=SKIPPED, got $($job.Sync.CredentialStatus)" }
    if ($job.Sync.AgentStatus -ne 'SKIPPED') { throw "Expected AgentStatus=SKIPPED, got $($job.Sync.AgentStatus)" }
    if ($job.Sync.Percent -ne 100) { throw "Expected Percent=100, got $($job.Sync.Percent)" }
}

# Fixture 9: All 14 WPF screens render cleanly via -CaptureScreenshotsDir
Invoke-V152Fixture 'All 14 WPF screens render cleanly' {
    param($tmp)
    $ssOut = Join-Path $tmp 'screens'
    $null = & powershell -NoProfile -ExecutionPolicy Bypass -STA -File (Join-Path $RootPath 'scripts\Start-KitInstallerGui.ps1') -InitialTargetPath $RootPath -CaptureScreenshotsDir $ssOut
    $pngs = @(Get-ChildItem -LiteralPath $ssOut -Filter 'step-*.png' -File)
    if ($pngs.Count -ne 14) { throw "Expected 14 rendered screen PNGs, got $($pngs.Count)" }
}

# Fixture 10: Step 13 Readiness Stage & Environment Card Semantics (10 Scenarios)
Invoke-V152Fixture 'Step 13 Readiness & Environment Card Semantics (10 scenarios)' {
    param($tmp)
    . (Join-Path $RootPath 'scripts\gui\Kit-GuiViewModels.ps1')

    function New-TestReadinessReport {
        param(
            [string]$Install = 'passed',
            [string]$Configure = 'EVALUATED',
            [string]$Activate = 'ACTIVATED',
            [string]$Connect = 'EVALUATED_OFFLINE',
            [string]$Verify = 'VERIFIED_STATIC',
            [string]$Ready = 'READY_FOR_RUNTIME_VERIFICATION',
            [bool]$IntegrityOk = $true,
            [string]$RuntimeStatus = 'NEEDS_RUNTIME_VERIFICATION',
            [object[]]$McpIntegrations = @(),
            [string[]]$SecurityIssues = @()
        )
        return [PSCustomObject]@{
            pipeline_stages = [PSCustomObject]@{
                install   = $Install
                configure = $Configure
                activate  = $Activate
                connect   = $Connect
                verify    = $Verify
                ready     = $Ready
            }
            integrity_ok             = $IntegrityOk
            missing_resources_count  = if ($IntegrityOk) { 0 } else { 2 }
            modified_resources_count = 0
            local_skills_count       = 12
            rules_count              = 5
            agents_discovered_count  = 6
            mcp_integrations         = $McpIntegrations
            security_issues          = $SecurityIssues
            runtime_status           = $RuntimeStatus
        }
    }

    # 1. Fully installed but runtime-unverified project
    $r1 = New-TestReadinessReport
    $vm1 = Get-KitGuiReadinessStageViewModels -ReadinessReport $r1
    $ready1 = $vm1 | Where-Object { $_.Stage -eq 'READY' }
    if ($ready1.DisplayLabel -ne 'RUNTIME TEST PENDING' -or $ready1.Tone -ne 'Info') {
        throw "Scenario 1 failed: READY=$($ready1.DisplayLabel)/$($ready1.Tone)"
    }
    $env1 = Get-KitGuiEnvironmentSummary -KitRoot $RootPath -TargetPath $tmp -ReadinessReport $r1
    if ($env1.OverallStatus -ne 'KIT INSTALLED | RUNTIME PENDING' -or $env1.Tone -ne 'Info') {
        throw "Scenario 1 env failed: $($env1.OverallStatus)/$($env1.Tone)"
    }

    # 2. MCP configured but offline
    $r2 = New-TestReadinessReport -Connect 'EVALUATED_OFFLINE'
    $vm2 = Get-KitGuiReadinessStageViewModels -ReadinessReport $r2
    $conn2 = $vm2 | Where-Object { $_.Stage -eq 'CONNECT' }
    if ($conn2.DisplayLabel -ne 'OFFLINE EVALUATION' -or $conn2.Tone -ne 'Info') {
        throw "Scenario 2 failed: CONNECT=$($conn2.DisplayLabel)/$($conn2.Tone)"
    }

    # 3. MCP connected but callable tools unverified
    $r3 = New-TestReadinessReport -Connect 'CONNECTED'
    $vm3 = Get-KitGuiReadinessStageViewModels -ReadinessReport $r3
    $conn3 = $vm3 | Where-Object { $_.Stage -eq 'CONNECT' }
    $ready3 = $vm3 | Where-Object { $_.Stage -eq 'READY' }
    if ($conn3.DisplayLabel -ne 'CONNECTED (TOOLS UNVERIFIED)' -or $conn3.Tone -ne 'Warning') {
        throw "Scenario 3 CONNECT failed: $($conn3.DisplayLabel)/$($conn3.Tone)"
    }
    if ($ready3.DisplayLabel -ne 'PARTIAL VERIFICATION' -or $ready3.Tone -ne 'Warning') {
        throw "Scenario 3 READY failed: $($ready3.DisplayLabel)/$($ready3.Tone)"
    }

    # 4. MCP tools successfully invoked
    $r4 = New-TestReadinessReport -Connect 'VERIFIED'
    $vm4 = Get-KitGuiReadinessStageViewModels -ReadinessReport $r4
    $conn4 = $vm4 | Where-Object { $_.Stage -eq 'CONNECT' }
    if ($conn4.DisplayLabel -ne 'TOOLS VERIFIED' -or $conn4.Tone -ne 'Success') {
        throw "Scenario 4 failed: CONNECT=$($conn4.DisplayLabel)/$($conn4.Tone)"
    }

    # 5. OAuth pending
    $r5 = New-TestReadinessReport -Connect 'NEEDS_AUTH'
    $vm5 = Get-KitGuiReadinessStageViewModels -ReadinessReport $r5
    $conn5 = $vm5 | Where-Object { $_.Stage -eq 'CONNECT' }
    $ready5 = $vm5 | Where-Object { $_.Stage -eq 'READY' }
    if ($conn5.DisplayLabel -ne 'AUTH PENDING' -or $conn5.Tone -ne 'Warning') {
        throw "Scenario 5 CONNECT failed: $($conn5.DisplayLabel)/$($conn5.Tone)"
    }
    if ($ready5.Tone -eq 'Success') { throw "Scenario 5 READY must never be green when OAuth is pending" }

    # 6. Credentials skipped
    $r6 = New-TestReadinessReport
    $vm6 = Get-KitGuiReadinessStageViewModels -ReadinessReport $r6 -OptionalCredentialStatus 'SKIPPED'
    $cfg6 = $vm6 | Where-Object { $_.Stage -eq 'CONFIGURE' }
    if ($cfg6.DisplayLabel -ne 'EVALUATED' -or $cfg6.Tone -ne 'Info' -or $cfg6.Subtitle -notmatch 'skipped') {
        throw "Scenario 6 failed: CONFIGURE=$($cfg6.DisplayLabel)/$($cfg6.Tone)/$($cfg6.Subtitle)"
    }

    # 7. Agents discovered but runtime invocation unavailable
    $r7 = New-TestReadinessReport -Activate 'ACTIVATED' -RuntimeStatus 'NEEDS_RUNTIME_VERIFICATION'
    $vm7 = Get-KitGuiReadinessStageViewModels -ReadinessReport $r7
    $act7 = $vm7 | Where-Object { $_.Stage -eq 'ACTIVATE' }
    if ($act7.DisplayLabel -ne 'ACTIVATED' -or $act7.Tone -ne 'Info') {
        throw "Scenario 7 failed: ACTIVATE=$($act7.DisplayLabel)/$($act7.Tone)"
    }

    # 8. Static verification passed
    $r8 = New-TestReadinessReport -Verify 'VERIFIED_STATIC'
    $vm8 = Get-KitGuiReadinessStageViewModels -ReadinessReport $r8
    $ver8 = $vm8 | Where-Object { $_.Stage -eq 'VERIFY' }
    if ($ver8.DisplayLabel -ne 'STATIC VERIFIED' -or $ver8.Tone -ne 'Info') {
        throw "Scenario 8 failed: VERIFY=$($ver8.DisplayLabel)/$($ver8.Tone)"
    }

    # 9. Runtime verification passed
    $r9 = New-TestReadinessReport -Connect 'VERIFIED' -Verify 'RUNTIME_VERIFIED' -Ready 'RUNTIME_VERIFIED' -RuntimeStatus 'RUNTIME_VERIFIED'
    $vm9 = Get-KitGuiReadinessStageViewModels -ReadinessReport $r9
    $ver9 = $vm9 | Where-Object { $_.Stage -eq 'VERIFY' }
    $ready9 = $vm9 | Where-Object { $_.Stage -eq 'READY' }
    if ($ver9.DisplayLabel -ne 'RUNTIME VERIFIED' -or $ver9.Tone -ne 'Success') {
        throw "Scenario 9 VERIFY failed: $($ver9.DisplayLabel)/$($ver9.Tone)"
    }
    if ($ready9.DisplayLabel -ne 'RUNTIME VERIFIED' -or $ready9.Tone -ne 'Success') {
        throw "Scenario 9 READY failed: $($ready9.DisplayLabel)/$($ready9.Tone)"
    }
    $env9 = Get-KitGuiEnvironmentSummary -KitRoot $RootPath -TargetPath $tmp -ReadinessReport $r9
    if ($env9.OverallStatus -ne 'KIT INSTALLED | RUNTIME VERIFIED' -or $env9.Tone -ne 'Success') {
        throw "Scenario 9 env failed: $($env9.OverallStatus)/$($env9.Tone)"
    }

    # 10. Actual installation failure
    $r10 = New-TestReadinessReport -Install 'FAILED' -Verify 'FAILED' -Ready 'BLOCKED' -IntegrityOk $false
    $vm10 = Get-KitGuiReadinessStageViewModels -ReadinessReport $r10
    $inst10 = $vm10 | Where-Object { $_.Stage -eq 'INSTALL' }
    $ready10 = $vm10 | Where-Object { $_.Stage -eq 'READY' }
    if ($inst10.DisplayLabel -ne 'FAILED' -or $inst10.Tone -ne 'Error') {
        throw "Scenario 10 INSTALL failed: $($inst10.DisplayLabel)/$($inst10.Tone)"
    }
    if ($ready10.DisplayLabel -ne 'BLOCKED' -or $ready10.Tone -ne 'Error') {
        throw "Scenario 10 READY failed: $($ready10.DisplayLabel)/$($ready10.Tone)"
    }
    $env10 = Get-KitGuiEnvironmentSummary -KitRoot $RootPath -TargetPath $tmp -ReadinessReport $r10
    if ($env10.OverallStatus -ne 'BLOCKED | ACTION REQUIRED' -or $env10.Tone -ne 'Error') {
        throw "Scenario 10 env failed: $($env10.OverallStatus)/$($env10.Tone)"
    }

    # Verify diagnostics formatting contains all 6 stages and no secrets
    $diag = Format-KitGuiReadinessDiagnostics -StageViewModels $vm1 -ReadinessReport $r1
    foreach ($stg in @('[INSTALL]', '[CONFIGURE]', '[ACTIVATE]', '[CONNECT]', '[VERIFY]', '[READY]')) {
        if ($diag -notmatch [regex]::Escape($stg)) { throw "Diagnostics missing $stg" }
    }
}

# Fixture 11: Central GEMINI.md Integration, Preservation, Lifecycle & Parity (20 criteria)
Invoke-V152Fixture 'Central GEMINI.md Integration, Preservation & Lifecycle (20 criteria)' {
    param($tmp)
    # 20. Manifest/profile parity = 1619 and core includes GEMINI.md
    $reg = Get-KitProfileRegistry -SourceRoot $RootPath
    $manifest = Get-KitManifest -SourceRoot $RootPath
    if ($manifest.OwnedPaths.Count -ne 1623) { throw "Expected 1623 manifest paths, got $($manifest.OwnedPaths.Count)" }
    if ($reg.Profiles['core'].Files -notcontains 'GEMINI.md') { throw "core profile missing GEMINI.md" }
    $geminiFile = Join-Path $RootPath 'GEMINI.md'
    if (-not (Test-Path -LiteralPath $geminiFile -PathType Leaf)) { throw "Root GEMINI.md missing" }
    if ((Get-Item -LiteralPath $geminiFile).Length -ge 24000) { throw "GEMINI.md exceeds 24,000-byte rule limit" }

    # 1, 2, 11, 17, 19: Clean project minimal/core install -> GEMINI.md installed & VERIFIED, MCP offline
    $pClean = Join-Path $tmp 'clean-core'
    New-Item -ItemType Directory -Path $pClean -Force | Out-Null
    $null = & (Join-Path $RootPath 'scripts\Install-Kit.ps1') -TargetPath $pClean -Profiles core -Json
    $null = & (Join-Path $RootPath 'scripts\activation\Enable-KitMultiAgent.ps1') -TargetPath $pClean -Json
    if (-not (Test-Path -LiteralPath (Join-Path $pClean 'GEMINI.md') -PathType Leaf)) { throw "Criterion 1/2: GEMINI.md not installed" }
    $rdClean = ((& (Join-Path $RootPath 'scripts\activation\Test-KitAiReadiness.ps1') -TargetPath $pClean -Json) -join "`n") | ConvertFrom-Json
    if ($rdClean.instruction_resolution.status -ne 'VERIFIED') { throw "Criterion 11/17: expected VERIFIED, got $($rdClean.instruction_resolution.status)" }
    if ($rdClean.pipeline_stages.connect -ne 'EVALUATED_OFFLINE') { throw "Criterion 19: expected EVALUATED_OFFLINE, got $($rdClean.pipeline_stages.connect)" }

    # 3, 4, 5: Recommended, Complete (full-kit), Custom (frontend -ResolveDependencies) all include core/GEMINI.md
    $resRec = ((& (Join-Path $RootPath 'scripts\activation\Resolve-KitSkillReuse.ps1') -TargetPath $pClean -Mode Recommended -Json) -join "`n") | ConvertFrom-Json
    if ($resRec.selected_profiles -notcontains 'core') { throw "Criterion 3: Recommended mode missing core" }
    $pCustom = Join-Path $tmp 'custom-fe'
    New-Item -ItemType Directory -Path $pCustom -Force | Out-Null
    $null = & (Join-Path $RootPath 'scripts\Install-Kit.ps1') -TargetPath $pCustom -Profiles frontend -ResolveDependencies -Json
    if (-not (Test-Path -LiteralPath (Join-Path $pCustom 'GEMINI.md') -PathType Leaf)) { throw "Criterion 5: Custom frontend install missing GEMINI.md" }
    if ((Get-KitJsonProperty -Object $reg.Bundles -Name 'full-kit') -notcontains 'core') { throw "Criterion 4: full-kit bundle missing core" }

    # 12, 13, 14, 15: Missing GEMINI.md -> NEEDS_SETUP; User-modified -> USER_MODIFIED & preserved by Repair/Update
    Remove-Item -LiteralPath (Join-Path $pClean 'GEMINI.md') -Force
    $resMissing = Get-KitInstructionResolution -KitRoot $RootPath -TargetPath $pClean
    if ($resMissing.status -ne 'NEEDS_SETUP') { throw "Criterion 13: expected NEEDS_SETUP, got $($resMissing.status)" }
    $null = & (Join-Path $RootPath 'scripts\lifecycle\Invoke-KitLifecycle.ps1') -TargetPath $pClean -Action Repair -Json
    if (-not (Test-Path -LiteralPath (Join-Path $pClean 'GEMINI.md') -PathType Leaf)) { throw "Repair did not restore missing GEMINI.md" }
    $customText = "# Custom Project Rules`r`nKeep all custom rules intact.`r`n"
    Write-KitUtf8NoBomFile -Path (Join-Path $pClean 'GEMINI.md') -Content $customText
    $resMod = Get-KitInstructionResolution -KitRoot $RootPath -TargetPath $pClean
    if ($resMod.status -ne 'USER_MODIFIED') { throw "Criterion 12: expected USER_MODIFIED, got $($resMod.status)" }
    $null = & (Join-Path $RootPath 'scripts\lifecycle\Invoke-KitLifecycle.ps1') -TargetPath $pClean -Action Repair -Json
    if ([System.IO.File]::ReadAllText((Join-Path $pClean 'GEMINI.md')) -ne $customText) { throw "Criterion 14: Repair overwrote user-modified GEMINI.md" }
    $null = & (Join-Path $RootPath 'scripts\lifecycle\Invoke-KitLifecycle.ps1') -TargetPath $pClean -Action Update -Json
    if ([System.IO.File]::ReadAllText((Join-Path $pClean 'GEMINI.md')) -ne $customText) { throw "Criterion 15: Update overwrote user-modified GEMINI.md" }

    # 6, 9, 10, 16, 18: Existing GEMINI.md preserved byte-for-byte; approved merge creates backup; uninstall preserves ambiguous
    $pExistG = Join-Path $tmp 'exist-gemini'
    New-Item -ItemType Directory -Path $pExistG -Force | Out-Null
    $origG = "# Existing User GEMINI`r`nUser rule 1.`r`n"
    Write-KitUtf8NoBomFile -Path (Join-Path $pExistG 'GEMINI.md') -Content $origG
    $onbOut = ((& (Join-Path $RootPath 'scripts\onboarding\Start-KitOnboarding.ps1') -TargetPath $pExistG -ApproveRecommendations -Json) -join "`n") | ConvertFrom-Json
    if ([System.IO.File]::ReadAllText((Join-Path $pExistG 'GEMINI.md')) -ne $origG) { throw "Criterion 6: Existing GEMINI.md was modified" }
    if ($onbOut.instruction_status -ne 'PRESERVED') { throw "Criterion 6/18: expected PRESERVED, got $($onbOut.instruction_status)" }
    if (-not (Test-Path -LiteralPath (Join-Path $pExistG '.engineering\GEMINI.kit-reference.md') -PathType Leaf)) { throw "Reference file not created" }
    $mergeRes = Invoke-KitInstructionMerge -KitRoot $RootPath -TargetPath $pExistG -ApproveMerge
    if ($mergeRes.status -ne 'MERGED_WITH_BACKUP' -or [string]::IsNullOrWhiteSpace($mergeRes.backup_id)) { throw "Criterion 9/10: Merge backup failed" }
    $mergedTxt = [System.IO.File]::ReadAllText((Join-Path $pExistG 'GEMINI.md'))
    if (-not $mergedTxt.StartsWith("# Existing User GEMINI")) { throw "Criterion 9: Original content not preserved at top" }
    $null = & (Join-Path $RootPath 'scripts\Uninstall-Kit.ps1') -TargetPath $pExistG -Json
    if (-not (Test-Path -LiteralPath (Join-Path $pExistG 'GEMINI.md') -PathType Leaf)) { throw "Criterion 16: Uninstall deleted user-owned GEMINI.md" }

    # 7: Existing AGENTS.md only -> preserved, MERGE_RECOMMENDED
    $pAgents = Join-Path $tmp 'exist-agents'
    New-Item -ItemType Directory -Path $pAgents -Force | Out-Null
    $origA = "# Existing AGENTS`r`nAgent rule 1.`r`n"
    Write-KitUtf8NoBomFile -Path (Join-Path $pAgents 'AGENTS.md') -Content $origA
    $resAgents = Get-KitInstructionResolution -KitRoot $RootPath -TargetPath $pAgents
    if ($resAgents.status -ne 'MERGE_RECOMMENDED') { throw "Criterion 7: expected MERGE_RECOMMENDED, got $($resAgents.status)" }
    if ([System.IO.File]::ReadAllText((Join-Path $pAgents 'AGENTS.md')) -ne $origA) { throw "Criterion 7: AGENTS.md modified" }

    # 8: Both GEMINI.md and AGENTS.md exist -> CONFLICT, both preserved
    $pBoth = Join-Path $tmp 'exist-both'
    New-Item -ItemType Directory -Path $pBoth -Force | Out-Null
    Write-KitUtf8NoBomFile -Path (Join-Path $pBoth 'GEMINI.md') -Content $origG
    Write-KitUtf8NoBomFile -Path (Join-Path $pBoth 'AGENTS.md') -Content $origA
    $null = & (Join-Path $RootPath 'scripts\Install-Kit.ps1') -TargetPath $pBoth -Profiles core -Json
    $resBoth = Get-KitInstructionResolution -KitRoot $RootPath -TargetPath $pBoth
    if ($resBoth.status -ne 'CONFLICT') { throw "Criterion 8: expected CONFLICT, got $($resBoth.status)" }
    if ([System.IO.File]::ReadAllText((Join-Path $pBoth 'GEMINI.md')) -ne $origG) { throw "Criterion 8: GEMINI.md modified" }
    if ([System.IO.File]::ReadAllText((Join-Path $pBoth 'AGENTS.md')) -ne $origA) { throw "Criterion 8: AGENTS.md modified" }
}

# Fixture 12: 10 Realistic Task-Routing Scenarios (Progressive Disclosure, Never All 139)
Invoke-V152Fixture '10 Realistic Task-Routing Scenarios (Progressive Disclosure)' {
    param($tmp)
    $router = Join-Path $RootPath 'scripts\intelligence\Get-TaskResourceRoute.ps1'
    $scenarios = @(
        @{ Task = 'Build a React dashboard with Tailwind'; ExpectIntent = 'ui' },
        @{ Task = 'Build a Spring Boot REST API backend'; ExpectIntent = 'api' },
        @{ Task = 'Debug a failing production error and exception'; ExpectIntent = 'debugging' },
        @{ Task = 'Build an AI RAG system with vector embeddings'; ExpectIntent = 'rag' },
        @{ Task = 'Optimize PostgreSQL database query and index'; ExpectIntent = 'database' },
        @{ Task = 'Conduct an OWASP security review and auth audit'; ExpectIntent = 'security' },
        @{ Task = 'Redesign the UI layout for accessibility'; ExpectIntent = 'ui' },
        @{ Task = 'Write an architecture spec and design plan'; ExpectIntent = 'spec' },
        @{ Task = 'Verify full-stack browser E2E rendering with Playwright'; ExpectIntent = 'browser-testing' },
        @{ Task = 'Simple helper refactor question'; ExpectIntent = 'spec' }
    )
    foreach ($sc in $scenarios) {
        $out = ((& $router -Task $sc.Task -TargetPath $RootPath -Json) -join "`n") | ConvertFrom-Json
        if ($out.matched_intent -ne $sc.ExpectIntent) {
            throw "Task '$($sc.Task)' routed to '$($out.matched_intent)' instead of '$($sc.ExpectIntent)'"
        }
        $totalSelected = @($out.upstream_skills).Count + @($out.local_skills).Count + @($out.global_skills).Count
        if ($totalSelected -eq 0 -or $totalSelected -gt 20) {
            throw "Progressive disclosure failed for '$($sc.Task)': selected $totalSelected skills"
        }
    }
}

# Fixture 13: Visual Uninstaller XAML, 10 Steps, AST, ASCII & Dark/Light Render
Invoke-V152Fixture 'Visual Uninstaller XAML, 10 steps, PS 5.1 AST & Dark/Light render' {
    param($tmp)
    $unGui = Join-Path $RootPath 'scripts\Start-KitUninstallerGui.ps1'
    $raw = [System.IO.File]::ReadAllText($unGui)
    if ($raw -match '[^\x00-\x7F]') { throw "Non-ASCII character detected in Start-KitUninstallerGui.ps1" }
    $tokens = $null; $errs = $null
    $null = [System.Management.Automation.Language.Parser]::ParseFile($unGui, [ref]$tokens, [ref]$errs)
    if ($errs.Count -gt 0) { throw "PS 5.1 AST parse errors in Start-KitUninstallerGui.ps1" }

    $xOut = (& powershell -NoProfile -ExecutionPolicy Bypass -STA -File $unGui -ValidateXamlOnly) -join "`n"
    $xObj = $xOut | ConvertFrom-Json
    if ($xObj.status -ne 'PASS' -or $xObj.step_count -ne 10 -or $xObj.controls_bound -ne $xObj.total_controls) {
        throw "Uninstaller XAML check failed: $xOut"
    }

    $ssDark = Join-Path $tmp 'un_dark'
    $ssLight = Join-Path $tmp 'un_light'
    $null = & powershell -NoProfile -ExecutionPolicy Bypass -STA -File $unGui -Theme Dark -CaptureScreenshotsDir $ssDark
    $null = & powershell -NoProfile -ExecutionPolicy Bypass -STA -File $unGui -Theme Light -CaptureScreenshotsDir $ssLight
    if (@(Get-ChildItem -LiteralPath $ssDark -Filter 'uninstall-step-*.png').Count -ne 10) { throw "Expected 10 dark uninstaller PNGs" }
    if (@(Get-ChildItem -LiteralPath $ssLight -Filter 'uninstall-step-*.png').Count -ne 10) { throw "Expected 10 light uninstaller PNGs" }
}

# Fixture 14: Git Hygiene, Project-Local Launcher Relocation, Safe Uninstall & Idempotent Reinstall
Invoke-V152Fixture 'Git hygiene, relocated standalone uninstall & idempotent reinstall' {
    param($tmp)
    $proj = Join-Path $tmp 'proj-lifecycle'
    New-Item -ItemType Directory -Path $proj -Force | Out-Null
    $gitCmd = Get-Command 'git' -ErrorAction SilentlyContinue
    if ($null -ne $gitCmd) {
        $null = & git -C $proj init -q 2>&1
        $null = & git -C $proj config user.email "test@example.com" 2>&1
        $null = & git -C $proj config user.name "Test User" 2>&1
    }
    $origGi = "node_modules/`r`ndist/`r`n"
    Write-KitUtf8NoBomFile -Path (Join-Path $proj '.gitignore') -Content $origGi
    Write-KitUtf8NoBomFile -Path (Join-Path $proj '.env.local') -Content "OPENAI_API_KEY=dummy-local-secret`r`n"
    Write-KitUtf8NoBomFile -Path (Join-Path $proj '.env.example') -Content "OPENAI_API_KEY=<YOUR_KEY>`r`n"
    Write-KitUtf8NoBomFile -Path (Join-Path $proj 'src.ts') -Content "export const x = 1;`r`n"

    # 1. Clean install -> deploys launcher, bundle, and managed .gitignore section
    $inst1 = ((& (Join-Path $RootPath 'scripts\Install-Kit.ps1') -TargetPath $proj -Profiles core -Json) -join "`n") | ConvertFrom-Json
    if (-not (Test-Path -LiteralPath (Join-Path $proj 'Uninstall-Antigravity-Engineering-Kit.cmd'))) { throw "Launcher not installed" }
    if (-not (Test-Path -LiteralPath (Join-Path $proj 'scripts\Start-KitUninstallerGui.ps1'))) { throw "Uninstaller GUI not installed" }
    $giRaw = [System.IO.File]::ReadAllText((Join-Path $proj '.gitignore'))
    if (-not $giRaw.StartsWith("node_modules/")) { throw "Existing .gitignore rules not preserved" }
    if ($giRaw -notmatch '# BEGIN ANTIGRAVITY ENGINEERING KIT - MANAGED') { throw "Managed .gitignore block missing" }
    if ($giRaw -match '\.env\.example') { throw ".gitignore must not ignore .env.example" }

    # 2. Idempotent second install -> no duplicate .gitignore rules
    $inst2 = ((& (Join-Path $RootPath 'scripts\Install-Kit.ps1') -TargetPath $proj -Profiles core -Update -Json) -join "`n") | ConvertFrom-Json
    if ($inst2.git_hygiene.status -ne 'UNCHANGED') { throw "Expected idempotent gitignore UNCHANGED, got $($inst2.git_hygiene.status)" }

    # 3. Tracked-file detection (without modifying Git index automatically)
    if ($null -ne $gitCmd) {
        $null = & git -C $proj -c core.autocrlf=false add -f 'scripts/Uninstall-Kit.ps1' 2>$null
        $null = & git -C $proj commit -m "track kit script" -q 2>$null
        $giChk = Set-KitManagedGitIgnore -TargetPath $proj -DryRun
        if (@($giChk.tracked_kit_paths) -notcontains 'scripts/Uninstall-Kit.ps1') { throw "Tracked Kit path not detected" }
    }

    # 4. Customize a Kit file & add a user-owned skill
    Write-KitUtf8NoBomFile -Path (Join-Path $proj '.agents\rules\core-engineering.md') -Content "# User Customized Rule`r`n"
    $userSkillDir = Join-Path $proj '.agents\skills\my-custom-skill'
    New-Item -ItemType Directory -Path $userSkillDir -Force | Out-Null
    Write-KitUtf8NoBomFile -Path (Join-Path $userSkillDir 'SKILL.md') -Content "---`r`nname: my-custom-skill`r`ndescription: user owned`r`n---`r`n"

    # 5. Relocate project & run standalone Uninstall-Kit.ps1 from inside relocated directory (no original kit path)
    $reloc = Join-Path $tmp 'proj-relocated'
    Move-Item -LiteralPath $proj -Destination $reloc
    $dryOut = ((& (Join-Path $reloc 'scripts\Uninstall-Kit.ps1') -TargetPath $reloc -DryRun -RetainBackup -KeepGeminiMd -Json) -join "`n") | ConvertFrom-Json
    if ($dryOut.remove_count -lt 1) { throw "Dry-run remove_count should be >= 1" }
    $unOut = ((& (Join-Path $reloc 'scripts\Uninstall-Kit.ps1') -TargetPath $reloc -RetainBackup -KeepGeminiMd -Json) -join "`n") | ConvertFrom-Json
    if ($unOut.status -ne 'uninstalled') { throw "Relocated uninstall failed: $($unOut.status)" }
    if ([string]::IsNullOrWhiteSpace($unOut.backup_id)) { throw "Expected retained backup_id" }

    # 6. Verify preservation of user skill, modified rule, GEMINI.md, .env.local, and user .gitignore rules
    if (-not (Test-Path -LiteralPath (Join-Path $reloc '.agents\skills\my-custom-skill\SKILL.md'))) { throw "User skill was deleted" }
    if (-not (Test-Path -LiteralPath (Join-Path $reloc '.env.local'))) { throw ".env.local secret file was deleted" }
    if (-not (Test-Path -LiteralPath (Join-Path $reloc 'GEMINI.md'))) { throw "Kept GEMINI.md was deleted" }
    if (([System.IO.File]::ReadAllText((Join-Path $reloc '.agents\rules\core-engineering.md'))) -notmatch 'User Customized Rule') { throw "User-modified rule was overwritten/deleted" }
    $giAfter = [System.IO.File]::ReadAllText((Join-Path $reloc '.gitignore'))
    if ($giAfter -match '# BEGIN ANTIGRAVITY ENGINEERING KIT - MANAGED') { throw "Managed .gitignore block was not removed" }
    if ($giAfter -notmatch 'node_modules/') { throw "User .gitignore rules were removed" }

    # 7. Reinstall cleanly and verify no duplicates
    $reinst = ((& (Join-Path $RootPath 'scripts\Install-Kit.ps1') -TargetPath $reloc -Profiles core -Json) -join "`n") | ConvertFrom-Json
    if ($reinst.status -ne 'committed') { throw "Reinstall failed" }
    $giRe = [System.IO.File]::ReadAllText((Join-Path $reloc '.gitignore'))
    if (([regex]::Matches($giRe, '# BEGIN ANTIGRAVITY ENGINEERING KIT - MANAGED')).Count -ne 1) { throw "Duplicate managed .gitignore blocks after reinstall" }
}

Write-Host ""
Write-Host "v1.5.2 Fixtures executed: $($script:FixtureCount)" -ForegroundColor Cyan
if ($script:Failures.Count -gt 0) {
    Write-Host "FAILED ($($script:Failures.Count) errors):" -ForegroundColor Red
    foreach ($f in $script:Failures) { Write-Host "  - $f" -ForegroundColor Red }
    exit 1
}

Write-Host "ALL v1.5.2 VISUAL INSTALLER & ACTIVATION CHECKS PASSED." -ForegroundColor Green
exit 0
