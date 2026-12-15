<#
.SYNOPSIS
    Read-only environment, profile, global-skill, and setup detector for Antigravity-Engineering-Kit.
.DESCRIPTION
    Detects Windows/PowerShell versions, installed developer CLIs, project package
    managers, global Antigravity skills and plugins, existing MCP server names
    (redacted), and kit installation state in a target repository.
    Strictly read-only; never installs software, makes network calls, or mutates config.
#>

[CmdletBinding()]
param(
    [string]$TargetPath = '',
    [string]$McpConfigPath = '',
    [switch]$Json
)

Set-StrictMode -Version Latest
$ErrorActionPreference = 'Stop'

$kitRoot = Split-Path -Parent (Split-Path -Parent $PSScriptRoot)
. (Join-Path $kitRoot 'scripts\installer\Kit-Common.ps1')

function Get-ToolCommandInfo {
    param([string]$CommandName)
    $cmd = Get-Command -Name $CommandName -ErrorAction SilentlyContinue | Select-Object -First 1
    if ($null -eq $cmd) {
        return [PSCustomObject]@{ available = $false; source = $null }
    }
    return [PSCustomObject]@{ available = $true; source = $cmd.Source }
}

$targetCanon = $null
$installedProfiles = @()
$kitInstalled = $false
$projectManagers = New-Object System.Collections.Generic.List[string]

if (-not [string]::IsNullOrWhiteSpace($TargetPath)) {
    if ((($TargetPath -replace '/', '\') -split '\\') -contains '..') {
        throw "Path traversal segment '..' rejected: '$TargetPath'"
    }
    if (Test-KitUnsafePathInput -Path $TargetPath) {
        throw "Unsafe TargetPath rejected: '$TargetPath'"
    }
    $targetCanon = Get-KitCanonicalPath -Path $TargetPath
    if (Test-Path -LiteralPath $targetCanon -PathType Container) {
        if (Test-KitReparsePointPath -Path $targetCanon) {
            throw "Reparse point / junction TargetPath rejected: '$targetCanon'"
        }
        $stateFile = Join-Path $targetCanon '.engineering\kit-installation.json'
        if (Test-Path -LiteralPath $stateFile -PathType Leaf) {
            $state = ConvertFrom-KitJson -Path $stateFile
            $kitInstalled = $true
            $p = Get-KitJsonProperty -Object $state -Name 'installed_profiles'
            if ($null -ne $p) { $installedProfiles = @($p) }
        }
        $pmChecks = @(
            @{ file = 'package.json'; label = 'npm/node' },
            @{ file = 'pnpm-lock.yaml'; label = 'pnpm' },
            @{ file = 'yarn.lock'; label = 'yarn' },
            @{ file = 'bun.lockb'; label = 'bun' },
            @{ file = 'pyproject.toml'; label = 'python-pyproject' },
            @{ file = 'requirements.txt'; label = 'pip' },
            @{ file = 'pom.xml'; label = 'maven' },
            @{ file = 'mvnw.cmd'; label = 'maven-wrapper' },
            @{ file = 'build.gradle'; label = 'gradle' },
            @{ file = 'gradlew.bat'; label = 'gradle-wrapper' }
        )
        foreach ($pmc in $pmChecks) {
            if (Test-Path -LiteralPath (Join-Path $targetCanon $pmc.file) -PathType Leaf) {
                $projectManagers.Add($pmc.label) | Out-Null
            }
        }
    }
}

$userHome = [Environment]::GetFolderPath('UserProfile')
$globalSkillsDir = Join-Path $userHome '.agents\skills'
$globalPluginsDir = Join-Path $userHome '.gemini\config\plugins'
$antigravityDir = Join-Path $userHome '.gemini'

$globalSkills = @()
if (Test-Path -LiteralPath $globalSkillsDir -PathType Container) {
    $globalSkills = @(Get-ChildItem -LiteralPath $globalSkillsDir -Directory -ErrorAction SilentlyContinue | Sort-Object Name | ForEach-Object { $_.Name })
}

$globalPlugins = @()
if (Test-Path -LiteralPath $globalPluginsDir -PathType Container) {
    $globalPlugins = @(Get-ChildItem -LiteralPath $globalPluginsDir -Directory -ErrorAction SilentlyContinue | Sort-Object Name | ForEach-Object { $_.Name })
}

$effectiveMcpPath = if ([string]::IsNullOrWhiteSpace($McpConfigPath)) { Join-Path $userHome '.gemini\config\mcp_config.json' } else { $McpConfigPath }
$configuredMcpServers = @()
if (Test-Path -LiteralPath $effectiveMcpPath -PathType Leaf) {
    try {
        $mcpObj = ConvertFrom-KitJson -Path $effectiveMcpPath
        $servers = Get-KitJsonProperty -Object $mcpObj -Name 'mcpServers'
        if ($null -ne $servers) {
            $configuredMcpServers = @($servers.PSObject.Properties | Sort-Object Name | ForEach-Object { $_.Name })
        }
    } catch {
        $configuredMcpServers = @('<invalid-json>')
    }
}

$tools = [ordered]@{
    git    = Get-ToolCommandInfo -CommandName 'git'
    node   = Get-ToolCommandInfo -CommandName 'node'
    npm    = Get-ToolCommandInfo -CommandName 'npm'
    pnpm   = Get-ToolCommandInfo -CommandName 'pnpm'
    yarn   = Get-ToolCommandInfo -CommandName 'yarn'
    bun    = Get-ToolCommandInfo -CommandName 'bun'
    python = Get-ToolCommandInfo -CommandName 'python'
    java   = Get-ToolCommandInfo -CommandName 'java'
    javac  = Get-ToolCommandInfo -CommandName 'javac'
    mvn    = Get-ToolCommandInfo -CommandName 'mvn'
    gradle = Get-ToolCommandInfo -CommandName 'gradle'
    docker = Get-ToolCommandInfo -CommandName 'docker'
    '21st' = Get-ToolCommandInfo -CommandName '21st'
}

$nextActions = New-Object System.Collections.Generic.List[string]
if (-not $kitInstalled) {
    $nextActions.Add("Run .\scripts\Install-Kit.ps1 -TargetPath `"<repo>`" -Profiles <profiles> -ResolveDependencies") | Out-Null
} else {
    $nextActions.Add("Run .\scripts\setup\Test-KitResources.ps1 -TargetPath `"$targetCanon`"") | Out-Null
}
$nextActions.Add("Review .\setup\PROFILES.md and .\setup\GETTING-STARTED.md") | Out-Null

$result = [PSCustomObject]@{
    kit_version            = (Get-Content -LiteralPath (Join-Path $kitRoot 'VERSION') -Raw).Trim()
    windows_version        = [Environment]::OSVersion.VersionString
    powershell_version     = $PSVersionTable.PSVersion.ToString()
    antigravity_detected   = (Test-Path -LiteralPath $antigravityDir -PathType Container)
    tools                  = [PSCustomObject]$tools
    global_skills          = $globalSkills
    global_plugins         = $globalPlugins
    configured_mcp_servers = $configuredMcpServers
    target_path            = $targetCanon
    kit_installed          = $kitInstalled
    installed_profiles     = $installedProfiles
    project_managers       = @($projectManagers.ToArray())
    next_actions           = @($nextActions.ToArray())
}

if ($Json) {
    $result | ConvertTo-Json -Depth 6
    exit 0
}

Write-Host "=== Antigravity Engineering Kit Setup Overview (v$($result.kit_version)) ===" -ForegroundColor Cyan
Write-Host "OS: $($result.windows_version) | PowerShell: $($result.powershell_version) | Antigravity (~/.gemini): $($result.antigravity_detected)"
Write-Host "Global Skills ($($globalSkills.Count)): $($globalSkills -join ', ')"
Write-Host "Global Plugins ($($globalPlugins.Count)): $($globalPlugins -join ', ')"
Write-Host "Configured MCP Servers (names only): $(if ($configuredMcpServers.Count -gt 0) { $configuredMcpServers -join ', ' } else { 'none' })"
if ($null -ne $targetCanon) {
    Write-Host "Target: $targetCanon | Kit Installed: $kitInstalled | Profiles: $(if ($installedProfiles.Count -gt 0) { $installedProfiles -join ', ' } else { 'none' })"
    Write-Host "Detected Project Manifests: $(if ($projectManagers.Count -gt 0) { $projectManagers -join ', ' } else { 'none' })"
}
Write-Host "Tools:"
foreach ($k in $tools.Keys) {
    $mark = if ($tools[$k].available) { '[OK]' } else { '[--]' }
    Write-Host "  $mark $k"
}
Write-Host "Next Actions:"
foreach ($na in $nextActions) { Write-Host "  - $na" }
exit 0
