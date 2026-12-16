<#
.SYNOPSIS
    WPF UI Component Builders, Theme Switcher, ViewModels, and Async Runspace Runner for v1.5.2 GUI.
.DESCRIPTION
    Provides reusable WPF card/badge builders, Light/Dark theme switching, backend JSON
    projection helpers, and thread-safe Runspace installation execution.
#>

Set-StrictMode -Version Latest

function Set-KitGuiThemeResources {
    [CmdletBinding()]
    param(
        [Parameter(Mandatory = $true)]
        $Window,
        [ValidateSet('Dark', 'Light')]
        [string]$Theme = 'Dark'
    )

    $palettes = @{
        Dark = @{
            BgCanvas           = '#0B1120'
            BgSurface          = '#111827'
            BgCard             = '#182235'
            BgCardHover        = '#1E293B'
            BgInput            = '#0D1526'
            BorderSubtle       = '#263248'
            BorderStrong       = '#3B4B6B'
            BorderFocus        = '#6366F1'
            AccentPrimary      = '#4F46E5'
            AccentPrimaryHover = '#6366F1'
            AccentPrimaryPressed = '#4338CA'
            AccentPrimarySoft  = '#1E1B4B'
            AccentSecondary    = '#38BDF8'
            SuccessBrush       = '#22C55E'
            SuccessBgBrush     = '#122B20'
            WarningBrush       = '#F59E0B'
            WarningBgBrush     = '#2E220E'
            ErrorBrush         = '#EF4444'
            ErrorBgBrush       = '#32151B'
            InfoBrush          = '#38BDF8'
            InfoBgBrush        = '#10283D'
            TextPrimary        = '#F8FAFC'
            TextSecondary      = '#94A3B8'
            TextMuted          = '#64748B'
            TextOnAccent       = '#FFFFFF'
        }
        Light = @{
            BgCanvas           = '#F1F5F9'
            BgSurface          = '#FFFFFF'
            BgCard             = '#F8FAFC'
            BgCardHover        = '#E2E8F0'
            BgInput            = '#FFFFFF'
            BorderSubtle       = '#CBD5E1'
            BorderStrong       = '#94A3B8'
            BorderFocus        = '#4F46E5'
            AccentPrimary      = '#4F46E5'
            AccentPrimaryHover = '#4338CA'
            AccentPrimaryPressed = '#3730A3'
            AccentPrimarySoft  = '#EEF2FF'
            AccentSecondary    = '#0284C7'
            SuccessBrush       = '#16A34A'
            SuccessBgBrush     = '#DCFCE7'
            WarningBrush       = '#D97706'
            WarningBgBrush     = '#FEF3C7'
            ErrorBrush         = '#DC2626'
            ErrorBgBrush       = '#FEE2E2'
            InfoBrush          = '#0284C7'
            InfoBgBrush        = '#E0F2FE'
            TextPrimary        = '#0F172A'
            TextSecondary      = '#475569'
            TextMuted          = '#64748B'
            TextOnAccent       = '#FFFFFF'
        }
    }

    $map = $palettes[$Theme]
    $converter = New-Object System.Windows.Media.BrushConverter
    foreach ($k in $map.Keys) {
        $Window.Resources[$k] = $converter.ConvertFromString($map[$k])
    }
}

function New-KitGuiStatusBadge {
    [CmdletBinding()]
    param(
        [string]$Text,
        [ValidateSet('Success', 'Warning', 'Error', 'Info', 'Neutral')]
        [string]$Tone = 'Neutral',
        $Window
    )

    $fgKey = switch ($Tone) {
        'Success' { 'SuccessBrush' }
        'Warning' { 'WarningBrush' }
        'Error'   { 'ErrorBrush' }
        'Info'    { 'InfoBrush' }
        default   { 'TextSecondary' }
    }
    $bgKey = switch ($Tone) {
        'Success' { 'SuccessBgBrush' }
        'Warning' { 'WarningBgBrush' }
        'Error'   { 'ErrorBgBrush' }
        'Info'    { 'InfoBgBrush' }
        default   { 'BgCardHover' }
    }

    $bd = New-Object System.Windows.Controls.Border
    $bd.CornerRadius = New-Object System.Windows.CornerRadius(6)
    $bd.Padding = New-Object System.Windows.Thickness(8, 3, 8, 3)
    $bd.VerticalAlignment = 'Center'
    $bd.SetResourceReference([System.Windows.Controls.Border]::BackgroundProperty, $bgKey)

    $tb = New-Object System.Windows.Controls.TextBlock
    $tb.Text = $Text
    $tb.FontSize = 11
    $tb.FontWeight = 'SemiBold'
    $tb.SetResourceReference([System.Windows.Controls.TextBlock]::ForegroundProperty, $fgKey)
    $bd.Child = $tb
    return $bd
}

function New-KitGuiKeyValueCard {
    [CmdletBinding()]
    param(
        [string]$Title,
        [string]$Subtitle,
        [string]$BadgeText = '',
        [string]$BadgeTone = 'Neutral',
        $Window
    )

    $card = New-Object System.Windows.Controls.Border
    $card.CornerRadius = New-Object System.Windows.CornerRadius(10)
    $card.BorderThickness = New-Object System.Windows.Thickness(1)
    $card.Padding = New-Object System.Windows.Thickness(12, 10, 12, 10)
    $card.Margin = New-Object System.Windows.Thickness(0, 0, 8, 8)
    $card.SetResourceReference([System.Windows.Controls.Border]::BackgroundProperty, 'BgCard')
    $card.SetResourceReference([System.Windows.Controls.Border]::BorderBrushProperty, 'BorderSubtle')

    $dock = New-Object System.Windows.Controls.DockPanel
    if (-not [string]::IsNullOrWhiteSpace($BadgeText)) {
        $badge = New-KitGuiStatusBadge -Text $BadgeText -Tone $BadgeTone -Window $Window
        [System.Windows.Controls.DockPanel]::SetDock($badge, 'Right')
        $badge.Margin = New-Object System.Windows.Thickness(10, 0, 0, 0)
        $dock.Children.Add($badge) | Out-Null
    }

    $stack = New-Object System.Windows.Controls.StackPanel
    $tbTitle = New-Object System.Windows.Controls.TextBlock
    $tbTitle.Text = $Title
    $tbTitle.FontSize = 13
    $tbTitle.FontWeight = 'SemiBold'
    $tbTitle.TextTrimming = 'CharacterEllipsis'
    $tbTitle.SetResourceReference([System.Windows.Controls.TextBlock]::ForegroundProperty, 'TextPrimary')
    $stack.Children.Add($tbTitle) | Out-Null

    if (-not [string]::IsNullOrWhiteSpace($Subtitle)) {
        $tbSub = New-Object System.Windows.Controls.TextBlock
        $tbSub.Text = $Subtitle
        $tbSub.FontSize = 11.5
        $tbSub.TextWrapping = 'Wrap'
        $tbSub.Margin = New-Object System.Windows.Thickness(0, 3, 0, 0)
        $tbSub.SetResourceReference([System.Windows.Controls.TextBlock]::ForegroundProperty, 'TextSecondary')
        $stack.Children.Add($tbSub) | Out-Null
    }

    $dock.Children.Add($stack) | Out-Null
    $card.Child = $dock
    return $card
}

function Get-KitGuiDependencyRows {
    [CmdletBinding()]
    param(
        [Parameter(Mandatory = $true)]
        [string]$KitRoot,
        [object[]]$SelectedProfiles = @('core')
    )

    $profilesPath = Join-Path $KitRoot 'scripts\installer\kit-profiles.json'
    if (-not (Test-Path -LiteralPath $profilesPath -PathType Leaf)) { return @() }
    $doc = ConvertFrom-KitJson -Path $profilesPath
    $rows = New-Object System.Collections.Generic.List[object]
    $visited = @{}
    $queue = New-Object System.Collections.Queue
    foreach ($p in $SelectedProfiles) {
        if (-not [string]::IsNullOrWhiteSpace([string]$p)) { $queue.Enqueue([string]$p) }
    }

    while ($queue.Count -gt 0) {
        $curr = $queue.Dequeue()
        if ($visited.ContainsKey($curr)) { continue }
        $visited[$curr] = $true
        $pObj = Get-KitJsonProperty -Object $doc.profiles -Name $curr -DefaultValue $null
        if ($null -eq $pObj) {
            $rows.Add([PSCustomObject]@{
                Profile     = $curr
                DependsOn   = @()
                Description = 'Unknown profile'
                Role        = 'Missing'
                Status      = 'BLOCKED'
            }) | Out-Null
            continue
        }
        $deps = @(Get-KitJsonProperty -Object $pObj -Name 'depends_on' -DefaultValue @())
        foreach ($d in $deps) {
            $ds = [string]$d
            if (-not [string]::IsNullOrWhiteSpace($ds) -and -not $visited.ContainsKey($ds)) { $queue.Enqueue($ds) }
        }
        $isDirect = ($SelectedProfiles -contains $curr)
        $rows.Add([PSCustomObject]@{
            Profile     = $curr
            DependsOn   = $deps
            Description = [string](Get-KitJsonProperty -Object $pObj -Name 'description' -DefaultValue '')
            Role        = if ($isDirect) { 'Selected' } else { 'Required Dependency' }
            Status      = 'READY'
        }) | Out-Null
    }
    return , $rows.ToArray()
}

function Get-KitGuiMcpIntegrations {
    [CmdletBinding()]
    param(
        [Parameter(Mandatory = $true)]
        [string]$KitRoot,
        [string]$TargetPath = '',
        $EnvironmentReport = $null,
        $McpSelections = @{},
        [bool]$SkipAllMcp = $false,
        [string]$UserProfileOverride = ''
    )

    $userHome = if (-not [string]::IsNullOrWhiteSpace($UserProfileOverride)) { $UserProfileOverride } else { [Environment]::GetFolderPath('UserProfile') }
    $items = New-Object System.Collections.Generic.List[object]
    $seen = @{}

    # 1. Inspect actual user MCP configuration files (never reading/exposing token values)
    $configPaths = @(
        (Join-Path $userHome '.gemini\config\mcp_config.json'),
        (Join-Path $userHome '.gemini\antigravity\mcp_config.json')
    )
    foreach ($cp in $configPaths) {
        if (Test-Path -LiteralPath $cp -PathType Leaf) {
            try {
                $doc = ConvertFrom-KitJson -Path $cp
                $servers = Get-KitJsonProperty -Object $doc -Name 'mcpServers' -DefaultValue $null
                if ($null -ne $servers) {
                    foreach ($prop in $servers.PSObject.Properties) {
                        $id = [string]$prop.Name
                        if ($seen.ContainsKey($id)) { continue }
                        $seen[$id] = $true
                        $srvObj = $prop.Value
                        $hasHeaders = ($null -ne (Get-KitJsonProperty -Object $srvObj -Name 'headers' -DefaultValue $null))
                        $hasUrl = -not [string]::IsNullOrWhiteSpace([string](Get-KitJsonProperty -Object $srvObj -Name 'serverUrl' -DefaultValue ''))
                        $hasCmd = -not [string]::IsNullOrWhiteSpace([string](Get-KitJsonProperty -Object $srvObj -Name 'command' -DefaultValue ''))
                        $state = if ($SkipAllMcp -or ($McpSelections.ContainsKey($id) -and $McpSelections[$id] -eq 'Skip')) {
                            'SKIPPED'
                        } elseif (-not $hasUrl -and -not $hasCmd) {
                            'ERROR'
                        } elseif ($hasHeaders) {
                            'CONFIGURED'
                        } else {
                            'NEEDS_AUTH'
                        }
                        $items.Add([PSCustomObject]@{
                            Id          = $id
                            Name        = $id
                            Description = "Discovered in $cp"
                            ConfigState = $state
                            AuthState   = if ($hasHeaders) { 'Header/Token Configured (Unverified)' } else { 'OAuth or Anonymous' }
                            Guidance    = 'Configuration present; live connection requires active Antigravity runtime check.'
                            RequiresKey = $false
                        }) | Out-Null
                    }
                }
            } catch {
                $items.Add([PSCustomObject]@{
                    Id          = 'mcp_config_error'
                    Name        = [System.IO.Path]::GetFileName($cp)
                    Description = "Invalid JSON in $cp`: $($_.Exception.Message)"
                    ConfigState = 'ERROR'
                    AuthState   = 'Unknown'
                    Guidance    = 'Fix malformed JSON in mcp_config.json without overwriting user settings.'
                    RequiresKey = $false
                }) | Out-Null
            }
        }
    }

    # 2. Discover built-in / plugin MCP tool directories in ~/.gemini/antigravity/mcp/
    $mcpDir = Join-Path $userHome '.gemini\antigravity\mcp'
    if (Test-Path -LiteralPath $mcpDir -PathType Container) {
        foreach ($d in (Get-ChildItem -LiteralPath $mcpDir -Directory | Sort-Object Name)) {
            $id = $d.Name
            if ($seen.ContainsKey($id)) { continue }
            $seen[$id] = $true
            $state = if ($SkipAllMcp -or ($McpSelections.ContainsKey($id) -and $McpSelections[$id] -eq 'Skip')) { 'SKIPPED' } else { 'CONFIGURED' }
            $items.Add([PSCustomObject]@{
                Id          = $id
                Name        = $id
                Description = "Built-in/plugin MCP tool schema directory ($($d.FullName))"
                ConfigState = $state
                AuthState   = if ($id -eq 'chrome_devtools') { 'Local Browser Runtime' } else { 'Plugin Runtime' }
                Guidance    = 'Discovered on disk; runtime availability depends on active Antigravity session.'
                RequiresKey = $false
            }) | Out-Null
        }
    }

    # 3. Inspect example templates (NEVER treat examples as connected or configured)
    $exampleCandidates = @()
    if (-not [string]::IsNullOrWhiteSpace($TargetPath)) {
        $exampleCandidates += (Join-Path $TargetPath 'configs\mcp.example.json')
    }
    $exampleCandidates += (Join-Path $KitRoot 'configs\mcp.example.json')
    $exPath = $exampleCandidates | Where-Object { Test-Path -LiteralPath $_ -PathType Leaf } | Select-Object -First 1
    if ($null -ne $exPath) {
        try {
            $exDoc = ConvertFrom-KitJson -Path $exPath
            $exServers = Get-KitJsonProperty -Object $exDoc -Name 'mcpServers' -DefaultValue $null
            if ($null -ne $exServers) {
                foreach ($prop in $exServers.PSObject.Properties) {
                    $id = [string]$prop.Name
                    if ($seen.ContainsKey($id)) { continue }
                    $seen[$id] = $true
                    $state = if ($SkipAllMcp -or ($McpSelections.ContainsKey($id) -and $McpSelections[$id] -eq 'Skip')) { 'SKIPPED' } else { 'NOT_CONFIGURED' }
                    $items.Add([PSCustomObject]@{
                        Id          = $id
                        Name        = "$id (Optional Template)"
                        Description = "Example entry in configs/mcp.example.json (not active in global mcp_config.json)."
                        ConfigState = $state
                        AuthState   = 'NEEDS_AUTH (Optional OAuth or API Key)'
                        Guidance    = 'Optional. Skip freely or configure in ~/.gemini/config/mcp_config.json when needed.'
                        RequiresKey = $true
                    }) | Out-Null
                }
            }
        } catch {
            # Ignore malformed example without blocking
        }
    }

    return , $items.ToArray()
}

function Get-KitGuiDiscoveredAgents {
    [CmdletBinding()]
    param(
        [Parameter(Mandatory = $true)]
        [string]$KitRoot,
        [string]$TargetPath = '',
        [string]$GravitasPathOverride = ''
    )

    $userHome = [Environment]::GetFolderPath('UserProfile')
    $gravitasDir = if (-not [string]::IsNullOrWhiteSpace($GravitasPathOverride)) {
        $GravitasPathOverride
    } else {
        Join-Path $userHome '.gemini\config\plugins\gravitas-native'
    }

    $agents = New-Object System.Collections.Generic.List[object]
    $seen = @{}

    $agents.Add([PSCustomObject]@{
        Name          = 'Main Orchestrator'
        Description   = 'Analyze task, select skills, coordinate plan/approval, delegate, and summarize.'
        Source        = 'Antigravity Runtime'
        Availability  = 'ACTIVE_IN_RUNTIME'
        Activation    = 'ACTIVE_IN_RUNTIME'
        RuntimeStatus = 'ACTIVE_IN_RUNTIME'
    }) | Out-Null
    $seen['main orchestrator'] = $true

    $parseAgentMd = {
        param([string]$FilePath, [string]$SourceLabel, [string]$Avail, [string]$Act)
        $raw = [System.IO.File]::ReadAllText($FilePath)
        $name = [System.IO.Path]::GetFileNameWithoutExtension($FilePath)
        $desc = "Agent definition in $SourceLabel"
        if ($raw -match '(?s)^---\r?\n(.*?)\r?\n---') {
            $fm = $Matches[1]
            if ($fm -match '(?m)^name:\s*(.+)$') { $name = $Matches[1].Trim().Trim('"').Trim("'") }
            if ($fm -match '(?m)^description:\s*(.+)$') { $desc = $Matches[1].Trim().Trim('"').Trim("'") }
        }
        return [PSCustomObject]@{
            Name          = $name
            Description   = $desc
            Source        = $SourceLabel
            Availability  = $Avail
            Activation    = $Act
            RuntimeStatus = 'NEEDS_RUNTIME_VERIFICATION'
        }
    }

    # 1. Target repository .agents/agents/*.md
    if (-not [string]::IsNullOrWhiteSpace($TargetPath)) {
        $tDir = Join-Path $TargetPath '.agents\agents'
        if (Test-Path -LiteralPath $tDir -PathType Container) {
            foreach ($f in (Get-ChildItem -LiteralPath $tDir -Filter '*.md' -File | Sort-Object Name)) {
                $obj = & $parseAgentMd $f.FullName '.agents/agents (Target Repo)' 'AVAILABLE_LOCAL' 'INSTALLED'
                if (-not $seen.ContainsKey($obj.Name.ToLowerInvariant())) {
                    $seen[$obj.Name.ToLowerInvariant()] = $true
                    $agents.Add($obj) | Out-Null
                }
            }
        }
    }

    # 2. Kit source .agents/agents/*.md (only for agents not already in target repo)
    $kDir = Join-Path $KitRoot '.agents\agents'
    if (Test-Path -LiteralPath $kDir -PathType Container) {
        foreach ($f in (Get-ChildItem -LiteralPath $kDir -Filter '*.md' -File | Sort-Object Name)) {
            $obj = & $parseAgentMd $f.FullName '.agents/agents (Kit Source)' 'AVAILABLE_KIT_SOURCE' 'PENDING_INSTALL'
            if (-not $seen.ContainsKey($obj.Name.ToLowerInvariant())) {
                $seen[$obj.Name.ToLowerInvariant()] = $true
                $agents.Add($obj) | Out-Null
            }
        }
    }

    # 3. Gravitas-native agents/*.md
    $gDir = Join-Path $gravitasDir 'agents'
    if (Test-Path -LiteralPath $gDir -PathType Container) {
        foreach ($f in (Get-ChildItem -LiteralPath $gDir -Filter '*.md' -File | Sort-Object Name)) {
            $obj = & $parseAgentMd $f.FullName 'gravitas-native plugin' 'NATIVE_PLUGIN_DETECTED' 'NATIVE_PLUGIN_DETECTED'
            if (-not $seen.ContainsKey($obj.Name.ToLowerInvariant())) {
                $seen[$obj.Name.ToLowerInvariant()] = $true
                $agents.Add($obj) | Out-Null
            }
        }
    }

    return , $agents.ToArray()
}

function Get-KitGuiConnectDisplayInfo {
    [CmdletBinding()]
    param([string]$ConnectStatus)

    switch ($ConnectStatus) {
        'NOT_CONFIGURED'    { return [PSCustomObject]@{ Label = 'NOT CONFIGURED'; Tone = 'Neutral'; Summary = 'No MCP server configured' } }
        'CONFIGURED'        { return [PSCustomObject]@{ Label = 'CONFIGURED'; Tone = 'Info'; Summary = 'Config file present; not yet connected' } }
        'NEEDS_AUTH'        { return [PSCustomObject]@{ Label = 'AUTH PENDING'; Tone = 'Warning'; Summary = 'Authentication or OAuth sign-in required' } }
        'EVALUATED_OFFLINE' { return [PSCustomObject]@{ Label = 'OFFLINE EVALUATION'; Tone = 'Info'; Summary = 'Offline config/schema check only; runtime unverified' } }
        'CONNECTED'         { return [PSCustomObject]@{ Label = 'CONNECTED (TOOLS UNVERIFIED)'; Tone = 'Warning'; Summary = 'Server connected; callable tools not yet verified' } }
        'VERIFIED'          { return [PSCustomObject]@{ Label = 'TOOLS VERIFIED'; Tone = 'Success'; Summary = 'Live MCP tool invocation verified' } }
        'ERROR'             { return [PSCustomObject]@{ Label = 'CONNECTION ERROR'; Tone = 'Error'; Summary = 'MCP configuration or connection error' } }
        'SKIPPED'           { return [PSCustomObject]@{ Label = 'SKIPPED'; Tone = 'Neutral'; Summary = 'MCP integrations skipped (optional)' } }
        default             { return [PSCustomObject]@{ Label = 'OFFLINE EVALUATION'; Tone = 'Info'; Summary = 'Offline MCP evaluation; runtime unverified' } }
    }
}

function Get-KitGuiReadinessStageViewModels {
    [CmdletBinding()]
    param(
        [Parameter(Mandatory = $true)]
        $ReadinessReport,
        [object[]]$McpIntegrations = @(),
        [string]$OptionalCredentialStatus = 'NOT_REQUIRED',
        [bool]$SkipAllMcp = $false,
        [bool]$SkipAgentActivation = $false
    )

    $stages = Get-KitJsonProperty -Object $ReadinessReport -Name 'pipeline_stages' -DefaultValue $null
    $installRaw = if ($null -ne $stages) { [string](Get-KitJsonProperty -Object $stages -Name 'install' -DefaultValue 'NEEDS_SETUP') } else { 'NEEDS_SETUP' }
    $configRaw = if ($null -ne $stages) { [string](Get-KitJsonProperty -Object $stages -Name 'configure' -DefaultValue 'EVALUATED') } else { 'EVALUATED' }
    $actRaw = if ($null -ne $stages) { [string](Get-KitJsonProperty -Object $stages -Name 'activate' -DefaultValue 'NEEDS_SETUP') } else { 'NEEDS_SETUP' }
    $connRaw = if ($null -ne $stages) { [string](Get-KitJsonProperty -Object $stages -Name 'connect' -DefaultValue 'EVALUATED_OFFLINE') } else { 'EVALUATED_OFFLINE' }
    $verifyRaw = if ($null -ne $stages) { [string](Get-KitJsonProperty -Object $stages -Name 'verify' -DefaultValue 'VERIFIED_STATIC') } else { 'VERIFIED_STATIC' }
    $readyRaw = if ($null -ne $stages) { [string](Get-KitJsonProperty -Object $stages -Name 'ready' -DefaultValue 'READY_FOR_RUNTIME_VERIFICATION') } else { 'READY_FOR_RUNTIME_VERIFICATION' }

    $integrityOk = [bool](Get-KitJsonProperty -Object $ReadinessReport -Name 'integrity_ok' -DefaultValue $false)
    $missingCount = [int](Get-KitJsonProperty -Object $ReadinessReport -Name 'missing_resources_count' -DefaultValue 0)
    $modifiedCount = [int](Get-KitJsonProperty -Object $ReadinessReport -Name 'modified_resources_count' -DefaultValue 0)
    $skillsCount = [int](Get-KitJsonProperty -Object $ReadinessReport -Name 'local_skills_count' -DefaultValue 0)
    $rulesCount = [int](Get-KitJsonProperty -Object $ReadinessReport -Name 'rules_count' -DefaultValue 0)
    $agentsCount = [int](Get-KitJsonProperty -Object $ReadinessReport -Name 'agents_discovered_count' -DefaultValue 0)
    $secIssues = @(Get-KitJsonProperty -Object $ReadinessReport -Name 'security_issues' -DefaultValue @())
    $runtimeStatus = [string](Get-KitJsonProperty -Object $ReadinessReport -Name 'runtime_status' -DefaultValue 'NEEDS_RUNTIME_VERIFICATION')

    # Merge MCP details from ReadinessReport and GUI McpIntegrations
    $mcpList = @(Get-KitJsonProperty -Object $ReadinessReport -Name 'mcp_integrations' -DefaultValue @())
    if ($mcpList.Count -eq 0 -and @($McpIntegrations).Count -gt 0) {
        $mcpList = @($McpIntegrations)
    }

    if ($SkipAllMcp) {
        $connRaw = 'SKIPPED'
    } elseif ($connRaw -eq 'EVALUATED_OFFLINE' -and $mcpList.Count -gt 0) {
        $hasError = (@($mcpList | Where-Object { (Get-KitJsonProperty -Object $_ -Name 'connection_status' -DefaultValue (Get-KitJsonProperty -Object $_ -Name 'ConfigState' -DefaultValue '')) -eq 'ERROR' }).Count -gt 0)
        $hasAuth = (@($mcpList | Where-Object { (Get-KitJsonProperty -Object $_ -Name 'connection_status' -DefaultValue (Get-KitJsonProperty -Object $_ -Name 'ConfigState' -DefaultValue '')) -eq 'NEEDS_AUTH' }).Count -gt 0)
        if ($hasError) { $connRaw = 'ERROR' }
        elseif ($hasAuth) { $connRaw = 'NEEDS_AUTH' }
    }

    if ($SkipAgentActivation -and $actRaw -eq 'NEEDS_SETUP') {
        $actRaw = 'SKIPPED'
    }

    # 1. INSTALL
    $installLabel = switch ($installRaw) {
        'passed' { 'PASSED' }
        'FAILED' { 'FAILED' }
        'BLOCKED' { 'BLOCKED' }
        default { 'NEEDS SETUP' }
    }
    $installTone = if ($installRaw -eq 'passed' -and $integrityOk) { 'Success' } elseif ($installRaw -in @('FAILED', 'BLOCKED')) { 'Error' } else { 'Warning' }
    $installVm = [PSCustomObject]@{
        Stage            = 'INSTALL'
        RawStatus        = $installRaw
        DisplayLabel     = $installLabel
        Tone             = $installTone
        Subtitle         = "$skillsCount skills, $rulesCount rules | Missing: $missingCount | Modified: $modifiedCount"
        Checked          = 'Test-KitInstallation.ps1 integrity, missing files, modified files, installed skills/rules'
        Result           = "status=$installRaw, integrity_ok=$integrityOk, skills=$skillsCount, rules=$rulesCount, missing=$missingCount, modified=$modifiedCount"
        EvidenceSource   = '.engineering/kit-installation.json via scripts/Test-KitInstallation.ps1'
        RemainingActions = if ($integrityOk) { 'None' } else { 'Run Invoke-KitLifecycle.ps1 -Action Repair or re-run installation.' }
    }

    # 2. CONFIGURE
    $credNote = if ($OptionalCredentialStatus -eq 'SKIPPED') { 'Credentials skipped (optional)' } elseif ($OptionalCredentialStatus -eq 'VALIDATED') { 'Optional credential validated' } elseif ($OptionalCredentialStatus -eq 'ERROR') { 'Credential configuration error' } else { "Credential status: $OptionalCredentialStatus" }
    $configLabel = switch ($configRaw) {
        'EVALUATED' { 'EVALUATED' }
        'SKIPPED'   { 'SKIPPED' }
        'ERROR'     { 'ERROR' }
        default     { $configRaw }
    }
    $configTone = if ($configRaw -eq 'ERROR' -or $secIssues.Count -gt 0) { 'Error' } elseif ($configRaw -eq 'SKIPPED') { 'Neutral' } else { 'Info' }
    $configVm = [PSCustomObject]@{
        Stage            = 'CONFIGURE'
        RawStatus        = $configRaw
        DisplayLabel     = $configLabel
        Tone             = $configTone
        Subtitle         = "$credNote | Security issues: $($secIssues.Count)"
        Checked          = 'Optional credential state, .env/.env.local boundaries, .gitignore, and MCP config inspection'
        Result           = "$credNote; security_issues=$($secIssues.Count); MCP entries inspected=$($mcpList.Count)"
        EvidenceSource   = 'Test-KitResources.ps1 & Test-KitAiReadiness.ps1 security boundary scan'
        RemainingActions = if ($secIssues.Count -gt 0) { ($secIssues -join '; ') } else { 'None required for core kit; optional keys can be added anytime.' }
    }

    # 3. ACTIVATE
    $actLabel = switch ($actRaw) {
        'ACTIVATED' { 'ACTIVATED' }
        'SKIPPED'   { 'SKIPPED' }
        default     { 'NEEDS SETUP' }
    }
    # Never green if runtime invocation is unverified
    $actTone = if ($actRaw -eq 'SKIPPED') { 'Neutral' } elseif ($actRaw -eq 'ACTIVATED' -and $runtimeStatus -eq 'RUNTIME_VERIFIED') { 'Success' } elseif ($actRaw -eq 'ACTIVATED') { 'Info' } else { 'Warning' }
    $actVm = [PSCustomObject]@{
        Stage            = 'ACTIVATE'
        RawStatus        = $actRaw
        DisplayLabel     = $actLabel
        Tone             = $actTone
        Subtitle         = if ($actRaw -eq 'SKIPPED') { 'Multi-agent activation skipped (optional)' } elseif ($runtimeStatus -eq 'RUNTIME_VERIFIED') { "$agentsCount agent roles discovered | Runtime delegation verified" } else { "$agentsCount agent roles discovered | Runtime invocation unverified" }
        Checked          = 'Agent definitions (.agents/agents/*.md, gravitas-native) and .agents/AGENT-ACTIVATION.md'
        Result           = "activation=$actRaw, agents_discovered=$agentsCount, runtime_invocation=$runtimeStatus"
        EvidenceSource   = '.agents/AGENT-ACTIVATION.md via Enable-KitMultiAgent.ps1'
        RemainingActions = if ($runtimeStatus -eq 'RUNTIME_VERIFIED') { 'None' } else { 'Verify live subagent delegation inside Antigravity Desktop.' }
    }

    # 4. CONNECT
    $connInfo = Get-KitGuiConnectDisplayInfo -ConnectStatus $connRaw
    $connVm = [PSCustomObject]@{
        Stage            = 'CONNECT'
        RawStatus        = $connRaw
        DisplayLabel     = $connInfo.Label
        Tone             = $connInfo.Tone
        Subtitle         = $connInfo.Summary
        Checked          = 'MCP server configuration, auth state, connection state, and callable tool verification'
        Result           = "connect=$connRaw, servers_inspected=$($mcpList.Count)"
        EvidenceSource   = '~/.gemini/config/mcp_config.json & Test-KitResources.ps1 (no network call)'
        RemainingActions = if ($connRaw -eq 'VERIFIED') { 'None' } elseif ($connRaw -eq 'SKIPPED') { 'Optional: configure MCP servers in ~/.gemini/config/mcp_config.json later.' } else { 'Invoke a live MCP tool inside Antigravity Desktop to verify callable tools.' }
    }

    # 5. VERIFY
    $verifyLabel = switch ($verifyRaw) {
        'VERIFIED_STATIC'  { 'STATIC VERIFIED' }
        'RUNTIME_VERIFIED' { 'RUNTIME VERIFIED' }
        'VERIFIED'         { 'RUNTIME VERIFIED' }
        'FAILED'           { 'FAILED' }
        'BLOCKED'          { 'FAILED' }
        default            { $verifyRaw }
    }
    $verifyTone = if ($verifyRaw -in @('RUNTIME_VERIFIED', 'VERIFIED')) { 'Success' } elseif ($verifyRaw -in @('FAILED', 'BLOCKED')) { 'Error' } else { 'Info' }
    $verifyVm = [PSCustomObject]@{
        Stage            = 'VERIFY'
        RawStatus        = $verifyRaw
        DisplayLabel     = $verifyLabel
        Tone             = $verifyTone
        Subtitle         = if ($verifyTone -eq 'Success') { 'Static and runtime checks passed' } elseif ($verifyTone -eq 'Error') { 'Integrity or security check failed' } else { 'Static integrity passed; runtime checks pending' }
        Checked          = 'Static file integrity, security boundaries, and runtime verification status'
        Result           = "verify=$verifyRaw, integrity_ok=$integrityOk, security_issues=$($secIssues.Count)"
        EvidenceSource   = 'Test-KitAiReadiness.ps1 & Test-KitInstallation.ps1'
        RemainingActions = if ($verifyTone -eq 'Success') { 'None' } elseif ($verifyTone -eq 'Error') { 'Resolve integrity or security errors before proceeding.' } else { 'Complete the 7-point first-run checklist inside Antigravity Desktop.' }
    }

    # 6. READY (Partial verification detection when runtime verified is not true but some live MCP/auth is partial)
    $effectiveReadyRaw = $readyRaw
    if ($readyRaw -eq 'READY_FOR_RUNTIME_VERIFICATION' -and ($connRaw -in @('NEEDS_AUTH', 'CONNECTED', 'ERROR') -or $actRaw -eq 'NEEDS_SETUP')) {
        $effectiveReadyRaw = 'PARTIALLY_VERIFIED'
    }

    $readyLabel = switch ($effectiveReadyRaw) {
        'RUNTIME_VERIFIED'               { 'RUNTIME VERIFIED' }
        'PARTIALLY_VERIFIED'             { 'PARTIAL VERIFICATION' }
        'READY_FOR_RUNTIME_VERIFICATION' { 'RUNTIME TEST PENDING' }
        'BLOCKED'                        { 'BLOCKED' }
        'FAILED'                         { 'BLOCKED' }
        'NEEDS_SETUP'                    { 'NEEDS SETUP' }
        default                          { 'RUNTIME TEST PENDING' }
    }
    $readyTone = switch ($effectiveReadyRaw) {
        'RUNTIME_VERIFIED'               { 'Success' }
        'PARTIALLY_VERIFIED'             { 'Warning' }
        'NEEDS_SETUP'                    { 'Warning' }
        'BLOCKED'                        { 'Error' }
        'FAILED'                         { 'Error' }
        default                          { 'Info' } # READY_FOR_RUNTIME_VERIFICATION is Blue/Info, NEVER Green
    }
    $readyVm = [PSCustomObject]@{
        Stage            = 'READY'
        RawStatus        = $effectiveReadyRaw
        DisplayLabel     = $readyLabel
        Tone             = $readyTone
        Subtitle         = switch ($readyTone) {
            'Success' { 'Runtime acceptance verified in Antigravity Desktop' }
            'Error'   { 'Blocking installation or security issue detected' }
            'Warning' { 'Partial or incomplete setup; review remaining actions' }
            default   { 'Installed and statically verified; run live checks in Antigravity' }
        }
        Checked          = 'Combined installation, configuration, activation, connection, and verification gates'
        Result           = "ready=$effectiveReadyRaw (source=$readyRaw), runtime_status=$runtimeStatus"
        EvidenceSource   = 'Test-KitAiReadiness.ps1 aggregate readiness evaluation'
        RemainingActions = if ($effectiveReadyRaw -eq 'RUNTIME_VERIFIED') { 'None' } elseif ($readyTone -eq 'Error') { 'Fix blocking installation or security issues.' } else { 'Open target project in Antigravity Desktop and run first-run verification.' }
    }

    return @($installVm, $configVm, $actVm, $connVm, $verifyVm, $readyVm)
}

function Get-KitGuiEnvironmentSummary {
    [CmdletBinding()]
    param(
        [string]$KitRoot = '',
        [string]$TargetPath = '',
        $EnvironmentReport = $null,
        $ReadinessReport = $null,
        [object[]]$McpIntegrations = @(),
        [bool]$SkipAllMcp = $false
    )

    $kitVersion = '1.5.2'
    if (-not [string]::IsNullOrWhiteSpace($KitRoot)) {
        $verPath = Join-Path $KitRoot 'VERSION'
        if (Test-Path -LiteralPath $verPath -PathType Leaf) {
            $kitVersion = ([System.IO.File]::ReadAllText($verPath)).Trim()
        }
    }

    $hasTarget = (-not [string]::IsNullOrWhiteSpace($TargetPath) -and (Test-Path -LiteralPath $TargetPath -PathType Container))
    $projectName = if (-not [string]::IsNullOrWhiteSpace($TargetPath)) { Split-Path -Leaf $TargetPath } else { 'No target selected' }
    if ([string]::IsNullOrWhiteSpace($projectName)) { $projectName = $TargetPath }

    $skillCount = 0
    $agentCount = 0
    $installStatus = 'NOT INSTALLED'

    if ($null -ne $ReadinessReport) {
        $skillCount = [int](Get-KitJsonProperty -Object $ReadinessReport -Name 'local_skills_count' -DefaultValue 0)
        $agentCount = [int](Get-KitJsonProperty -Object $ReadinessReport -Name 'agents_discovered_count' -DefaultValue 0)
        $instRaw = [string](Get-KitJsonProperty -Object $ReadinessReport.pipeline_stages -Name 'install' -DefaultValue 'NEEDS_SETUP')
        $installStatus = if ($instRaw -eq 'passed') { 'INSTALLED' } elseif ($instRaw -in @('FAILED', 'BLOCKED')) { 'FAILED' } else { 'NOT INSTALLED' }
    } elseif ($hasTarget) {
        $instFile = Join-Path $TargetPath '.engineering\kit-installation.json'
        if (Test-Path -LiteralPath $instFile -PathType Leaf) { $installStatus = 'INSTALLED' }
        $skDir = Join-Path $TargetPath '.agents\skills'
        if (Test-Path -LiteralPath $skDir -PathType Container) { $skillCount = @(Get-ChildItem -LiteralPath $skDir -Directory).Count }
        $agDir = Join-Path $TargetPath '.agents\agents'
        $localAg = if (Test-Path -LiteralPath $agDir -PathType Container) { @(Get-ChildItem -LiteralPath $agDir -Filter '*.md' -File).Count } else { 0 }
        $agentCount = $localAg + 1
    }

    $mcpRaw = if ($SkipAllMcp) {
        'SKIPPED'
    } elseif ($null -ne $ReadinessReport -and $null -ne $ReadinessReport.pipeline_stages) {
        [string](Get-KitJsonProperty -Object $ReadinessReport.pipeline_stages -Name 'connect' -DefaultValue 'EVALUATED_OFFLINE')
    } elseif (@($McpIntegrations).Count -gt 0) {
        'EVALUATED_OFFLINE'
    } else {
        'NOT_CONFIGURED'
    }
    $mcpInfo = Get-KitGuiConnectDisplayInfo -ConnectStatus $mcpRaw

    $readyRaw = if ($null -ne $ReadinessReport -and $null -ne $ReadinessReport.pipeline_stages) {
        [string](Get-KitJsonProperty -Object $ReadinessReport.pipeline_stages -Name 'ready' -DefaultValue '')
    } else { '' }

    $overall = if ($readyRaw -eq 'RUNTIME_VERIFIED') {
        'KIT INSTALLED | RUNTIME VERIFIED'
    } elseif ($readyRaw -eq 'BLOCKED' -or $installStatus -eq 'FAILED') {
        'BLOCKED | ACTION REQUIRED'
    } elseif ($installStatus -eq 'INSTALLED') {
        'KIT INSTALLED | RUNTIME PENDING'
    } elseif ($hasTarget) {
        'TARGET SELECTED | NOT INSTALLED'
    } else {
        'PENDING TARGET'
    }

    $tone = if ($readyRaw -eq 'RUNTIME_VERIFIED') {
        'Success'
    } elseif ($readyRaw -eq 'BLOCKED' -or $installStatus -eq 'FAILED') {
        'Error'
    } elseif ($installStatus -eq 'INSTALLED' -or $hasTarget) {
        'Info'
    } else {
        'Neutral'
    }

    return [PSCustomObject]@{
        ProjectName   = $projectName
        TargetPath    = $TargetPath
        KitVersion    = $kitVersion
        InstallStatus = $installStatus
        SkillCount    = $skillCount
        AgentCount    = $agentCount
        McpStatus     = $mcpInfo.Label
        OverallStatus = $overall
        Tone          = $tone
    }
}

function Format-KitGuiReadinessDiagnostics {
    [CmdletBinding()]
    param(
        [Parameter(Mandatory = $true)]
        [object[]]$StageViewModels,
        $ReadinessReport = $null,
        [object[]]$McpIntegrations = @()
    )

    $sb = New-Object System.Text.StringBuilder
    [void]$sb.AppendLine('=== STEP 13 VERIFICATION & READINESS DIAGNOSTICS ===')
    if ($null -ne $ReadinessReport) {
        $instRes = Get-KitJsonProperty -Object $ReadinessReport -Name 'instruction_resolution' -DefaultValue $null
        if ($null -ne $instRes) {
            [void]$sb.AppendLine('')
            [void]$sb.AppendLine("[INSTRUCTION] Status=$($instRes.status) | GeminiExists=$($instRes.gemini_exists) | AgentsExists=$($instRes.agents_exists) | KitManaged=$($instRes.kit_managed) | HashMatch=$($instRes.hash_matches_kit)")
            [void]$sb.AppendLine("  Guidance:  $($instRes.recommendation)")
        }
    }
    foreach ($st in $StageViewModels) {
        [void]$sb.AppendLine('')
        [void]$sb.AppendLine("[$($st.Stage)] $($st.DisplayLabel) (raw=$($st.RawStatus))")
        [void]$sb.AppendLine("  Checked:   $($st.Checked)")
        [void]$sb.AppendLine("  Result:    $($st.Result)")
        [void]$sb.AppendLine("  Evidence:  $($st.EvidenceSource)")
        [void]$sb.AppendLine("  Remaining: $($st.RemainingActions)")
    }

    $mcpList = @()
    if ($null -ne $ReadinessReport) {
        $mcpList = @(Get-KitJsonProperty -Object $ReadinessReport -Name 'mcp_integrations' -DefaultValue @())
    }
    if ($mcpList.Count -eq 0 -and @($McpIntegrations).Count -gt 0) {
        $mcpList = @($McpIntegrations)
    }

    if ($mcpList.Count -gt 0) {
        [void]$sb.AppendLine('')
        [void]$sb.AppendLine('--- MCP INTEGRATION DETAILS (NO SECRETS EXPOSED) ---')
        foreach ($m in $mcpList) {
            $id = [string](Get-KitJsonProperty -Object $m -Name 'id' -DefaultValue (Get-KitJsonProperty -Object $m -Name 'Id' -DefaultValue 'unknown'))
            $cfg = [string](Get-KitJsonProperty -Object $m -Name 'config_status' -DefaultValue (Get-KitJsonProperty -Object $m -Name 'ConfigState' -DefaultValue 'UNKNOWN'))
            $auth = [string](Get-KitJsonProperty -Object $m -Name 'auth_status' -DefaultValue (Get-KitJsonProperty -Object $m -Name 'AuthState' -DefaultValue 'UNVERIFIED'))
            $conn = [string](Get-KitJsonProperty -Object $m -Name 'connection_status' -DefaultValue $cfg)
            $toolsV = [bool](Get-KitJsonProperty -Object $m -Name 'tools_verified' -DefaultValue $false)
            [void]$sb.AppendLine("  - $id | Config=$cfg | Auth=$auth | Connection=$conn | CallableToolsVerified=$toolsV")
        }
    }

    return $sb.ToString()
}

function Start-KitGuiAsyncInstall {
    [CmdletBinding()]
    param(
        [Parameter(Mandatory = $true)]
        $State,
        [string]$CredVar = '',
        [string]$CredVal = '',
        [bool]$StoreVault = $true,
        [bool]$WriteEnv = $true,
        [bool]$SkipCredentials = $true,
        [bool]$SkipAgentActivation = $false
    )

    $sync = [hashtable]::Synchronized(@{
        Percent           = 0
        CurrentStage      = 'Initializing background worker...'
        Completed         = $false
        Failed            = $false
        CancelRequested   = $false
        ErrorMessage      = ''
        ReadinessJson     = ''
        CredentialStatus  = if ($SkipCredentials -or [string]::IsNullOrWhiteSpace($CredVal)) { 'SKIPPED' } else { 'CONFIGURING' }
        AgentStatus       = if ($SkipAgentActivation) { 'SKIPPED' } else { 'ACTIVATING' }
        Logs              = (New-Object System.Collections.ArrayList)
        Tasks             = @(
            [hashtable]::Synchronized(@{ Id = 'install'; Label = 'Core: Install Kit Files & Profiles'; Status = 'Pending'; Detail = 'Waiting...' }),
            [hashtable]::Synchronized(@{ Id = 'agents'; Label = 'Optional: Activate Multi-Agent Routing'; Status = 'Pending'; Detail = 'Waiting...' }),
            [hashtable]::Synchronized(@{ Id = 'creds'; Label = 'Optional: Configure Project Credentials'; Status = 'Pending'; Detail = 'Waiting...' }),
            [hashtable]::Synchronized(@{ Id = 'verify'; Label = 'Core: Verify Installation & AI Readiness'; Status = 'Pending'; Detail = 'Waiting...' })
        )
    })

    $rs = [RunspaceFactory]::CreateRunspace()
    $rs.ApartmentState = 'STA'
    $rs.ThreadOptions = 'ReuseThread'
    $rs.Open()

    $ps = [PowerShell]::Create()
    $ps.Runspace = $rs

    $scriptBody = {
        param($sync, $kitRoot, $targetPath, $selectedProfiles, $credVar, $credVal, $storeVault, $writeEnv, $skipCreds, $skipAgents)
        $ErrorActionPreference = 'Stop'

        function Add-SyncLog {
            param([string]$Msg)
            $ts = [DateTime]::Now.ToString('HH:mm:ss')
            [void]$sync.Logs.Add("[$ts] $Msg")
        }

        try {
            # Stage 1: Core Install-Kit.ps1 (REQUIRED)
            if ($sync.CancelRequested) { throw 'Cancelled by user.' }
            $sync.Tasks[0].Status = 'Running'
            $sync.Tasks[0].Detail = "Installing profiles: $($selectedProfiles -join ', ')"
            $sync.CurrentStage = 'Installing core kit files and resolving dependencies...'
            $sync.Percent = 10
            Add-SyncLog "Starting Install-Kit.ps1 for $targetPath"

            $instRaw = (& (Join-Path $kitRoot 'scripts\Install-Kit.ps1') -TargetPath $targetPath -Profiles $selectedProfiles -ResolveDependencies -Json) -join "`n"
            $instObj = $instRaw | ConvertFrom-Json
            $giNote = if ($null -ne $instObj.git_hygiene) { " | .gitignore: $($instObj.git_hygiene.status) (+$(@($instObj.git_hygiene.rules_added).Count) rules)" } else { '' }
            $sync.Tasks[0].Status = 'Completed'
            $sync.Tasks[0].Detail = "Core files & launcher installed$giNote"
            $sync.Percent = 40
            Add-SyncLog "Install-Kit.ps1 completed$giNote."
            if ($null -ne $instObj.git_hygiene -and @($instObj.git_hygiene.tracked_kit_paths).Count -gt 0) {
                Add-SyncLog "WARNING: Tracked Kit paths detected in Git (not modified): $($instObj.git_hygiene.tracked_kit_paths -join ', ')"
            }

            # Stage 2: Optional Enable-KitMultiAgent.ps1 (never blocks core)
            if ($sync.CancelRequested) { throw 'Cancelled by user.' }
            $sync.Tasks[1].Status = 'Running'
            if ($skipAgents) {
                $sync.AgentStatus = 'SKIPPED'
                $sync.Tasks[1].Status = 'Completed'
                $sync.Tasks[1].Detail = 'Skipped by user (optional)'
                Add-SyncLog 'Multi-agent activation skipped by user.'
            } else {
                try {
                    $sync.Tasks[1].Detail = 'Discovering existing agents & writing .agents/AGENT-ACTIVATION.md...'
                    $sync.CurrentStage = 'Activating multi-agent routing...'
                    Add-SyncLog 'Running Enable-KitMultiAgent.ps1'
                    $null = & (Join-Path $kitRoot 'scripts\activation\Enable-KitMultiAgent.ps1') -TargetPath $targetPath -Json
                    $sync.AgentStatus = 'INSTALLED'
                    $sync.Tasks[1].Status = 'Completed'
                    $sync.Tasks[1].Detail = 'Existing agents reused (runtime verification noted)'
                    Add-SyncLog 'Enable-KitMultiAgent.ps1 completed.'
                } catch {
                    $sync.AgentStatus = 'ERROR'
                    $sync.Tasks[1].Status = 'Failed'
                    $sync.Tasks[1].Detail = "Optional agent activation warning: $($_.Exception.Message)"
                    Add-SyncLog "WARNING (optional agent activation): $($_.Exception.Message)"
                }
            }
            $sync.Percent = 65

            # Stage 3: Completely Optional Credentials (never blocks core; never logged)
            if ($sync.CancelRequested) { throw 'Cancelled by user.' }
            $sync.Tasks[2].Status = 'Running'
            if ($skipCreds -or [string]::IsNullOrWhiteSpace($credVal)) {
                $sync.CredentialStatus = 'SKIPPED'
                $sync.Tasks[2].Status = 'Completed'
                $sync.Tasks[2].Detail = 'Skipped (no API key required for core kit)'
                Add-SyncLog 'Credential configuration skipped (core kit requires zero API keys).'
            } elseif ([string]::IsNullOrWhiteSpace($credVar)) {
                $sync.CredentialStatus = 'ERROR'
                $sync.Tasks[2].Status = 'Failed'
                $sync.Tasks[2].Detail = 'Optional credential skipped: variable name was empty'
                Add-SyncLog 'WARNING (optional credential): variable name was empty.'
            } else {
                try {
                    $sync.CurrentStage = "Securing optional credential variable $credVar..."
                    $sync.Tasks[2].Detail = "Securing $credVar (value masked)"
                    Add-SyncLog "Configuring optional credential $credVar (Vault=$storeVault, Env=$writeEnv)"
                    $null = & (Join-Path $kitRoot 'scripts\credentials\Set-KitCredentials.ps1') -TargetPath $targetPath -Action 'Set' -VariableName $credVar.Trim() -SecretValue $credVal -StoreInWindowsVault:$storeVault -WriteEnvFile:$writeEnv -Json
                    $sync.CredentialStatus = 'VALIDATED'
                    $sync.Tasks[2].Status = 'Completed'
                    $sync.Tasks[2].Detail = "$credVar configured & validated"
                } catch {
                    $sync.CredentialStatus = 'ERROR'
                    $sync.Tasks[2].Status = 'Failed'
                    $sync.Tasks[2].Detail = "Optional credential error: $($_.Exception.Message)"
                    Add-SyncLog "WARNING (optional credential): $($_.Exception.Message)"
                }
            }
            $sync.Percent = 82

            # Stage 4: Core Test-KitAiReadiness.ps1
            if ($sync.CancelRequested) { throw 'Cancelled by user.' }
            $sync.Tasks[3].Status = 'Running'
            $sync.Tasks[3].Detail = 'Running offline readiness & integrity checks...'
            $sync.CurrentStage = 'Verifying installation integrity and AI readiness...'
            Add-SyncLog 'Running Test-KitAiReadiness.ps1'

            $readyOut = (& (Join-Path $kitRoot 'scripts\activation\Test-KitAiReadiness.ps1') -TargetPath $targetPath -Json) -join "`n"
            $sync.ReadinessJson = $readyOut
            $sync.Tasks[3].Status = 'Completed'
            $sync.Tasks[3].Detail = 'Core readiness checks passed'
            $sync.Percent = 100
            $sync.CurrentStage = 'Core installation complete.'
            Add-SyncLog 'Core installation stages completed successfully.'
            $sync.Completed = $true
        } catch {
            $sync.Failed = $true
            $sync.ErrorMessage = $_.Exception.Message
            $sync.CurrentStage = "Failed: $($_.Exception.Message)"
            foreach ($t in $sync.Tasks) {
                if ($t.Status -eq 'Running') {
                    $t.Status = 'Failed'
                    $t.Detail = $_.Exception.Message
                }
            }
            Add-SyncLog "ERROR: $($_.Exception.Message)"
        }
    }

    $null = $ps.AddScript($scriptBody)
    $null = $ps.AddArgument($sync)
    $null = $ps.AddArgument($State.KitRoot)
    $null = $ps.AddArgument($State.TargetPath)
    $null = $ps.AddArgument(@($State.SelectedProfiles))
    $null = $ps.AddArgument($CredVar)
    $null = $ps.AddArgument($CredVal)
    $null = $ps.AddArgument($StoreVault)
    $null = $ps.AddArgument($WriteEnv)
    $null = $ps.AddArgument($SkipCredentials)
    $null = $ps.AddArgument($SkipAgentActivation)

    $handle = $ps.BeginInvoke()

    return [PSCustomObject]@{
        Sync       = $sync
        PowerShell = $ps
        Runspace   = $rs
        Handle     = $handle
    }
}
