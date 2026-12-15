<#
.SYNOPSIS
    Wizard State, Resume Persistence, and Runspace Progress Helpers for v1.5.2 WPF GUI.
.DESCRIPTION
    Manages the 14-step installer state, Guided vs Advanced mode, Back/Next/Cancel/Retry/Resume
    navigation, optional credential/MCP/agent flags, and non-secret resume state persistence.
    Never stores secrets or credentials.
#>

Set-StrictMode -Version Latest

function New-KitGuiState {
    [CmdletBinding()]
    param(
        [string]$KitRoot,
        [string]$InitialTargetPath = ''
    )

    return [PSCustomObject]@{
        KitRoot                  = $KitRoot
        StepIndex                = 0
        MaxSteps                 = 14
        Mode                     = 'Guided' # Guided | Advanced
        Theme                    = 'Dark'   # Dark | Light
        TargetPath               = $InitialTargetPath
        CreateIfMissing          = $false
        InstallChoice            = 'Recommended' # Recommended | Complete | Custom
        SelectedProfiles         = @('core')
        SelectedSkills           = @()
        EnvironmentReport        = $null
        ProjectProfile           = $null
        Recommendations          = $null
        SkillResolution          = $null
        MultiAgentPlan           = $null
        DiscoveredAgents         = @()
        McpIntegrations          = @()
        ReadinessReport          = $null
        PendingCredentials       = @() # In-memory only during session; never persisted to disk
        SkipCredentials          = $true
        OptionalCredentialStatus = 'NOT_REQUIRED' # NOT_REQUIRED | SKIPPED | NEEDS_SETUP | CONFIGURED | VALIDATED | ERROR
        McpSelections            = @{} # serverId -> ConfigureNow | Skip | ConfigureLater | Remove
        SkipAllMcp               = $false
        SkipAgentActivation      = $false
        Cancelled                = $false
        IsInstalling             = $false
        LastCompletedStage       = 0
        ErrorMessage             = ''
        Logs                     = (New-Object System.Collections.Generic.List[string])
    }
}

function Save-KitGuiResumeState {
    [CmdletBinding()]
    param(
        [Parameter(Mandatory = $true)]
        $State
    )
    if ([string]::IsNullOrWhiteSpace($State.TargetPath) -or -not (Test-Path -LiteralPath $State.TargetPath -PathType Container)) {
        return
    }
    $resumePath = Join-Path $State.TargetPath '.engineering\.kit-gui-resume.json'
    $safeObj = [PSCustomObject]@{
        schema_version        = '1.0'
        mode                  = $State.Mode
        step_index            = $State.StepIndex
        install_choice        = $State.InstallChoice
        selected_profiles     = @($State.SelectedProfiles)
        skip_credentials      = [bool]$State.SkipCredentials
        skip_all_mcp          = [bool]$State.SkipAllMcp
        skip_agent_activation = [bool]$State.SkipAgentActivation
        last_completed_stage  = $State.LastCompletedStage
        saved_at_utc          = [DateTime]::UtcNow.ToString('o')
    }
    $json = $safeObj | ConvertTo-Json -Depth 5
    Write-KitUtf8NoBomFile -Path $resumePath -Content $json
}

function Import-KitGuiResumeState {
    [CmdletBinding()]
    param(
        [Parameter(Mandatory = $true)]
        $State,
        [Parameter(Mandatory = $true)]
        [string]$TargetPath
    )
    $resumePath = Join-Path $TargetPath '.engineering\.kit-gui-resume.json'
    if (-not (Test-Path -LiteralPath $resumePath -PathType Leaf)) { return $false }
    try {
        $doc = ConvertFrom-KitJson -Path $resumePath
        $State.Mode = [string](Get-KitJsonProperty -Object $doc -Name 'mode' -DefaultValue 'Guided')
        $State.InstallChoice = [string](Get-KitJsonProperty -Object $doc -Name 'install_choice' -DefaultValue 'Recommended')
        $State.SelectedProfiles = @(Get-KitJsonProperty -Object $doc -Name 'selected_profiles' -DefaultValue @('core'))
        $State.SkipCredentials = [bool](Get-KitJsonProperty -Object $doc -Name 'skip_credentials' -DefaultValue $true)
        $State.SkipAllMcp = [bool](Get-KitJsonProperty -Object $doc -Name 'skip_all_mcp' -DefaultValue $false)
        $State.SkipAgentActivation = [bool](Get-KitJsonProperty -Object $doc -Name 'skip_agent_activation' -DefaultValue $false)
        $State.LastCompletedStage = [int](Get-KitJsonProperty -Object $doc -Name 'last_completed_stage' -DefaultValue 0)
        return $true
    } catch {
        return $false
    }
}

function Get-KitGuiStepTitles {
    return @(
        '1. Welcome',
        '2. Project Directory',
        '3. Environment Detection',
        '4. Project Analysis',
        '5. Profile Selection',
        '6. Skills & Resources',
        '7. Dependency Resolution',
        '8. Credential Configuration',
        '9. MCP & Integrations',
        '10. Multi-Agent Activation',
        '11. Installation Review',
        '12. Live Progress',
        '13. Verification & Readiness',
        '14. Completion Report'
    )
}

function Get-KitGuiStepDescriptions {
    return @(
        'Initialize a verified, Gemini-only AI engineering environment in your repository without overwriting existing work.',
        'Select or create the target project directory. Existing Antigravity installations and resume states are detected automatically.',
        'Inspect local developer tools, runtimes, global skills, and Antigravity Desktop readiness.',
        'Analyze frameworks, languages, package managers, and AI infrastructure detected in the target repository.',
        'Choose between Recommended stack-matched profiles, Complete 139-skill installation, or Custom profile selection.',
        'Browse, filter, and inspect resolved kit skills alongside global skill reuse and user-modified protections.',
        'Review profile dependency chains and verify which components are required and installable.',
        'Optional: configure an integration secret in Win32 Credential Manager or .env*. Core installation requires zero API keys.',
        'Optional: inspect discovered MCP configurations, authentication requirements, and skip or defer integrations safely.',
        'Discover and reuse existing agent definitions in the repository and Gravitas plugin, with runtime availability clearly separated.',
        'Review Core Installation, Optional Configuration, and Agent Availability before running installation.',
        'Real-time installation progress driven by backend engine stages, with expandable diagnostic logs.',
        'Inspect evidence-backed verification gates and the 7-point Project AI Readiness checklist.',
        'Installation complete. Review core assets, optional integration statuses, and next actions.'
    )
}

function Get-KitGuiStepHelpText {
    return @(
        'Choose Guided mode for smart defaults or Advanced mode for granular control over profiles, skills, and diagnostics.',
        'Paths with traversal or unsafe characters are rejected. Check "Create directory" to initialize a brand-new repository.',
        'Green badges indicate tools found on PATH. Optional tools only affect specific stacks (e.g., Java/Docker).',
        'Detection is read-only and never modifies source files or reads secret values from .env* files.',
        'Recommended selects only stack-matched profiles; Complete installs all 139 original kit skills with global reuse.',
        'Skills marked GLOBAL_REUSED already exist in ~/.agents/skills and are reused without duplication.',
        'Dependencies are resolved automatically from kit-profiles.json so required core rules and scripts are always included.',
        'No API key is required for core installation. Leave secret blank or check Skip Credentials to continue without any keys.',
        'Example templates in configs/mcp.example.json are never treated as connected. Skip all MCPs anytime without blocking core setup.',
        'Existing .agents/agents/*.md files are reused and never overwritten. Runtime invocation requires an active Antigravity Desktop session.',
        'Click Install Now to run Core Installation and any selected optional steps.',
        'Progress reflects real backend stages running on a background Runspace so the window stays responsive.',
        'All checks report honest statuses (PASS, VERIFIED_STATIC, SKIPPED, or NEEDS_RUNTIME_VERIFICATION).',
        'Use Open Project Folder or Open AGENT-ACTIVATION.md to inspect the initialized environment.'
    )
}
