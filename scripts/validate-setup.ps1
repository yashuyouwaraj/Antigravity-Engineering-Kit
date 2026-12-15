<#
.SYNOPSIS
    Offline, isolated validator for v1.3.0 setup system and resource onboarding.
.DESCRIPTION
    Validates PowerShell 5.1 AST, resource-registry.json schema, upstream-registry.json
    parity, profile-to-resource mapping, setup documentation presence, and isolated
    fixtures for missing/installed detection, MCP config validation, credential redaction,
    path safety, and offline behavior.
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

function Invoke-SetupFixture {
    param([string]$Name, [scriptblock]$Body)
    $script:FixtureCount++
    $tmp = Join-Path $env:TEMP ("agk-p15-" + [Guid]::NewGuid().ToString('N').Substring(0, 10))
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

Write-Host "=== Phase 15 Setup & Onboarding Validator ===" -ForegroundColor Cyan

# 1. PS 5.1 AST Checks
$setupScripts = @(
    'scripts\setup\Show-KitSetup.ps1',
    'scripts\setup\Test-KitResources.ps1',
    'scripts\setup\Get-KitSetupGuide.ps1',
    'scripts\validate-setup.ps1'
)
foreach ($rel in $setupScripts) {
    $full = Join-Path $RootPath $rel
    $tokens = $null; $errs = $null
    $null = [System.Management.Automation.Language.Parser]::ParseFile($full, [ref]$tokens, [ref]$errs)
    if ($errs.Count -eq 0) { Add-Pass "PS 5.1 AST valid: $rel" } else { Add-Fail "PS 5.1 AST errors in $rel ($($errs.Count))" }
}

# 2. Required setup documentation files
$reqDocs = @(
    'setup\README.md',
    'setup\GETTING-STARTED.md',
    'setup\RESOURCE-CATALOG.md',
    'setup\PROFILES.md',
    'setup\MCP-SETUP.md',
    'setup\CLI-SETUP.md',
    'setup\COMPONENT-LIBRARIES.md',
    'setup\AUTH-AND-ENV-GUIDE.md',
    'setup\TROUBLESHOOTING.md',
    'setup\UPDATES-AND-MAINTENANCE.md',
    'setup\resource-registry.json',
    'setup\checklists\fresh-repo-onboarding.md'
)
foreach ($doc in $reqDocs) {
    if (Test-Path -LiteralPath (Join-Path $RootPath $doc) -PathType Leaf) {
        Add-Pass "Setup doc exists: $doc"
    } else {
        Add-Fail "Missing setup doc: $doc"
    }
}

# 3. Resource registry schema, upstream parity, and profile mapping
$resReg = ConvertFrom-KitJson -Path (Join-Path $RootPath 'setup\resource-registry.json')
$upReg = ConvertFrom-KitJson -Path (Join-Path $RootPath 'upstream\manifests\upstream-registry.json')
$kpReg = ConvertFrom-KitJson -Path (Join-Path $RootPath 'scripts\installer\kit-profiles.json')

if ($resReg.schema_version -ne '1.0' -or [int]$resReg.phase -lt 15) {
    Add-Fail "Unexpected resource-registry schema_version/phase"
} else {
    Add-Pass "Resource registry schema_version=$($resReg.schema_version), phase=$($resReg.phase)"
}

$mappedUpPkgs = @($resReg.resources | Where-Object { $null -ne $_.upstream_registry_package } | ForEach-Object { $_.upstream_registry_package })
$missingUp = @($upReg.packages | Where-Object { $mappedUpPkgs -notcontains $_.name } | ForEach-Object { $_.name })
if ($missingUp.Count -eq 0) {
    Add-Pass "100% parity with upstream-registry.json ($($upReg.packages.Count) packages)"
} else {
    Add-Fail "Missing upstream-registry packages in setup/resource-registry.json: $($missingUp -join ', ')"
}

$validProfileNames = @($kpReg.profiles.PSObject.Properties | ForEach-Object { $_.Name })
$badProfiles = @()
foreach ($r in $resReg.resources) {
    foreach ($p in @($r.profiles)) {
        if ($validProfileNames -notcontains $p) { $badProfiles += "$($r.id):$p" }
    }
}
if ($badProfiles.Count -eq 0) {
    Add-Pass "All resource profile mappings match kit-profiles.json"
} else {
    Add-Fail "Unknown profile mappings: $($badProfiles -join ', ')"
}

$installScript = Join-Path $RootPath 'scripts\Install-Kit.ps1'
$showScript = Join-Path $RootPath 'scripts\setup\Show-KitSetup.ps1'
$testResScript = Join-Path $RootPath 'scripts\setup\Test-KitResources.ps1'
$guideScript = Join-Path $RootPath 'scripts\setup\Get-KitSetupGuide.ps1'

# Fixture 1: Offline Show-KitSetup and Get-KitSetupGuide
Invoke-SetupFixture "Offline Show-KitSetup and Get-KitSetupGuide" {
    param($tmp)
    $sOut = (& $showScript -Json) -join "`n"
    $sObj = $sOut | ConvertFrom-Json
    $expectedVer = (Get-Content -LiteralPath (Join-Path $RootPath 'VERSION') -Raw).Trim()
    if ($sObj.kit_version -ne $expectedVer) { throw "Expected kit_version $expectedVer, got $($sObj.kit_version)" }
    $gOut = (& $guideScript -Profile 'creative-web' -Json) -join "`n"
    $gObj = $gOut | ConvertFrom-Json
    if ($gObj.profile.id -ne 'creative-web' -or $gObj.resources.Count -lt 5) { throw "Unexpected creative-web guide output" }
}

# Fixture 2: Installed vs missing resource detection in fresh repo
Invoke-SetupFixture "Installed vs missing resource detection" {
    param($tmp)
    $target = Join-Path $tmp 'app'
    $null = & $installScript -TargetPath $target -Profiles @('creative-web', 'integrations') -ResolveDependencies -Json
    $emptyMcp = Join-Path $tmp 'empty_mcp.json'
    Write-KitUtf8NoBomFile -Path $emptyMcp -Content '{"mcpServers":{}}'
    $rOut = (& $testResScript -TargetPath $target -McpConfigPath $emptyMcp -Json) -join "`n"
    $rObj = $rOut | ConvertFrom-Json
    $imp = $rObj.resources | Where-Object { $_.id -eq 'impeccable' }
    $gh = $rObj.resources | Where-Object { $_.id -eq 'github-mcp' }
    $blk = $rObj.resources | Where-Object { $_.id -eq 'awwwards-scroll-skills-rejected' }
    if ($imp.status -ne 'DISCOVERED') { throw "Expected impeccable DISCOVERED, got $($imp.status)" }
    if ($gh.status -ne 'NEEDS_SETUP') { throw "Expected github-mcp NEEDS_SETUP, got $($gh.status)" }
    if ($blk.status -ne 'BLOCKED') { throw "Expected rejected repo BLOCKED, got $($blk.status)" }
}

# Fixture 3: MCP validation & credential redaction (never logs secret, never reports CONNECTED)
Invoke-SetupFixture "MCP validation and credential redaction" {
    param($tmp)
    $fakeSecret = 'ghp_FAKE_SECRET_DO_NOT_LEAK_1234567890'
    $mcpFile = Join-Path $tmp 'mcp_config.json'
    $mcpJson = @"
{
  "mcpServers": {
    "github": {
      "serverUrl": "https://api.githubcopilot.com/mcp/",
      "headers": { "Authorization": "Bearer $fakeSecret" }
    },
    "stitch": {
      "serverUrl": "https://stitch.googleapis.com/mcp",
      "headers": { "X-Goog-Api-Key": "`${STITCH_API_KEY}" }
    },
    "firecrawl": {
      "url": "https://mcp.firecrawl.dev/v2/mcp-oauth"
    }
  }
}
"@
    Write-KitUtf8NoBomFile -Path $mcpFile -Content $mcpJson
    $rOut = (& $testResScript -McpConfigPath $mcpFile -Json) -join "`n"
    if ($rOut -match [regex]::Escape($fakeSecret)) { throw "Secret leaked in Test-KitResources output!" }
    $sOut = (& $showScript -McpConfigPath $mcpFile -Json) -join "`n"
    if ($sOut -match [regex]::Escape($fakeSecret)) { throw "Secret leaked in Show-KitSetup output!" }
    $rObj = $rOut | ConvertFrom-Json
    $gh = $rObj.resources | Where-Object { $_.id -eq 'github-mcp' }
    $st = $rObj.resources | Where-Object { $_.id -eq 'stitch-mcp' }
    $fc = $rObj.resources | Where-Object { $_.id -eq 'firecrawl-mcp' }
    if ($gh.status -ne 'AUTHENTICATED') { throw "Expected github-mcp AUTHENTICATED (not CONNECTED), got $($gh.status)" }
    if ($st.status -ne 'NEEDS_SETUP') { throw "Expected stitch-mcp NEEDS_SETUP for unexpanded placeholder, got $($st.status)" }
    if ($fc.status -ne 'NEEDS_SETUP') { throw "Expected firecrawl-mcp NEEDS_SETUP for legacy url field, got $($fc.status)" }
}

# Fixture 4: Windows path safety rejection
Invoke-SetupFixture "Windows path safety rejection" {
    param($tmp)
    $threwTrav = $false
    try { $null = & $testResScript -TargetPath (Join-Path $tmp 'a\..\b') -Json } catch { $threwTrav = $true }
    if (-not $threwTrav) { throw "Expected traversal path rejection" }
    $threwUnc = $false
    try { $null = & $showScript -TargetPath '\\localhost\c$\temp\evil' -Json } catch { $threwUnc = $true }
    if (-not $threwUnc) { throw "Expected UNC path rejection" }
}

# Fixture 5: Complete 10-state status model verification
Invoke-SetupFixture "Complete 10-state status model" {
    param($tmp)
    $mcpFile = Join-Path $tmp 'mcp_conn.json'
    Write-KitUtf8NoBomFile -Path $mcpFile -Content '{"mcpServers":{"github":{"serverUrl":"https://api.githubcopilot.com/mcp/","headers":{"Authorization":"Bearer ghp_test_123"}}}}'
    $rOut = ((& $testResScript -McpConfigPath $mcpFile -ConnectedMcpServers @('github') -VerifiedResources @('awwwards') -DeferredResources @('exa-mcp') -Json) -join "`n") | ConvertFrom-Json
    $byId = @{}
    foreach ($r in $rOut.resources) { $byId[$r.id] = $r.status }
    if ($byId['github-mcp'] -ne 'CONNECTED') { throw "Expected CONNECTED, got $($byId['github-mcp'])" }
    if ($byId['awwwards'] -ne 'VERIFIED') { throw "Expected VERIFIED, got $($byId['awwwards'])" }
    if ($byId['exa-mcp'] -ne 'DEFERRED') { throw "Expected DEFERRED, got $($byId['exa-mcp'])" }
    if ($byId['magicui'] -ne 'INCLUDED') { throw "Expected INCLUDED, got $($byId['magicui'])" }
    if ($byId['awwwards-scroll-skills-rejected'] -ne 'BLOCKED') { throw "Expected BLOCKED" }
}

# Fixture 6: Release version parity across all authoritative & derived metadata
Invoke-SetupFixture "Release version parity" {
    param($tmp)
    $ver = (Get-Content -LiteralPath (Join-Path $RootPath 'VERSION') -Raw).Trim()
    $kp = ConvertFrom-KitJson -Path (Join-Path $RootPath 'scripts\installer\kit-profiles.json')
    $rr = ConvertFrom-KitJson -Path (Join-Path $RootPath 'setup\resource-registry.json')
    $ur = ConvertFrom-KitJson -Path (Join-Path $RootPath 'upstream\manifests\upstream-registry.json')
    $manRaw = Get-Content -LiteralPath (Join-Path $RootPath 'MANIFEST.yaml') -Raw
    if ($manRaw -notmatch "(?m)^\s*version:\s*$([regex]::Escape($ver))\s*$") { throw "MANIFEST.yaml version mismatch vs $ver" }
    if ($kp.kit_version -ne $ver) { throw "kit-profiles.json kit_version ($($kp.kit_version)) != $ver" }
    if ($rr.kit_version -ne $ver) { throw "resource-registry.json kit_version ($($rr.kit_version)) != $ver" }
    if ($ur.kit_version -ne $ver) { throw "upstream-registry.json kit_version ($($ur.kit_version)) != $ver" }
}

# Fixture 7: MCP status-transition model (CONFIGURED -> AUTHENTICATED -> CONNECTED -> VERIFIED)
Invoke-SetupFixture "MCP status transition model" {
    param($tmp)
    $mcpFile = Join-Path $tmp 'mcp_transitions.json'
    Write-KitUtf8NoBomFile -Path $mcpFile -Content '{"mcpServers":{"context7":{"serverUrl":"https://mcp.context7.com/mcp"},"github":{"serverUrl":"https://api.githubcopilot.com/mcp/","headers":{"Authorization":"Bearer ghp_redacted_123"}},"exa":{"serverUrl":"https://mcp.exa.ai/mcp?dynamicHighlights=true"},"firecrawl":{"serverUrl":"https://mcp.firecrawl.dev/v2/mcp-oauth"}}}'
    $rOut = ((& $testResScript -McpConfigPath $mcpFile -ConnectedMcpServers @('exa') -VerifiedResources @('firecrawl-mcp') -Json) -join "`n") | ConvertFrom-Json
    $byId = @{}
    foreach ($r in $rOut.resources) { $byId[$r.id] = $r.status }
    if ($byId['context7-mcp'] -ne 'CONFIGURED') { throw "Expected context7 CONFIGURED, got $($byId['context7-mcp'])" }
    if ($byId['github-mcp'] -ne 'AUTHENTICATED') { throw "Expected github AUTHENTICATED, got $($byId['github-mcp'])" }
    if ($byId['exa-mcp'] -ne 'CONNECTED') { throw "Expected exa CONNECTED, got $($byId['exa-mcp'])" }
    if ($byId['firecrawl-mcp'] -ne 'VERIFIED') { throw "Expected firecrawl VERIFIED, got $($byId['firecrawl-mcp'])" }
}

Write-Host ""
Write-Host "Phase 15 Setup Summary: $($script:FixtureCount) fixtures run, $($script:Failures.Count) failure(s)." -ForegroundColor Cyan
if ($script:Failures.Count -gt 0) { exit 1 }
exit 0
