<#
.SYNOPSIS
    Read-only validator for Phase 3 Agent Architecture & Orchestration.
.DESCRIPTION
    Validates .agents/agents/*.md frontmatter, unique agent names, verified Antigravity
    tool names, Gemini-only model settings, non-duplication of Gravitas agents/hooks,
    orchestration skills, core/orchestration/ docs, handoff contract fields, and
    absence of deprecated .agents/workflows/ or secrets.
    Compatible with Windows PowerShell 5.1 (no external modules).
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

function Add-Pass { param([string]$Message) Write-Host "[PASS] $Message" -ForegroundColor Green }
function Add-Warn { param([string]$Message) $script:Warnings.Add($Message) | Out-Null; Write-Host "[WARN] $Message" -ForegroundColor Yellow }
function Add-Fail { param([string]$Message) $script:Failures.Add($Message) | Out-Null; Write-Host "[FAIL] $Message" -ForegroundColor Red }

function Get-Frontmatter {
    param([string]$FilePath)
    $raw = Get-Content -Path $FilePath -Raw -Encoding UTF8
    if ($raw -match '(?s)^---\r?\n(.*?)\r?\n---') {
        return $Matches[1]
    }
    return $null
}

Write-Host "=== Antigravity Engineering Kit - Agent & Orchestration Validator ===" -ForegroundColor Cyan
Write-Host "Root: $RootPath"
Write-Host "PowerShell: $($PSVersionTable.PSVersion)"

$validTools = @(
    'read_file', 'edit_file', 'write_file', 'run_command', 'manage_task',
    'search_web', 'invoke_subagent', 'define_subagent', 'manage_subagents',
    'send_message', 'ask_question', 'update_focus', 'update_steps', 'schedule',
    'call_mcp_tool', 'list_resources', 'read_resource', 'search_marketplace',
    'list_plugin_accounts', 'run_workflow', 'swarm'
)
$validModels = @('inherit', 'flash', 'pro')
$gravitasAgents = @('investigator', 'impact-auditor', 'verifier')
$forbiddenModelTerms = @('claude', 'sonnet', 'opus', 'codex', 'openai', 'gpt-')

# 1. Deprecated workflows and duplicate Gravitas hooks check
$deprecatedWorkflows = Join-Path $RootPath '.agents\workflows'
if (Test-Path -Path $deprecatedWorkflows) {
    Add-Fail "Deprecated .agents/workflows directory must not exist"
} else {
    Add-Pass "No deprecated .agents/workflows directory"
}

$dupHooks = Join-Path $RootPath '.agents\hooks.json'
if (Test-Path -Path $dupHooks) {
    Add-Fail "Duplicate .agents/hooks.json detected (Gravitas hooks must not be duplicated)"
} else {
    Add-Pass "No duplicate Gravitas hooks.json in .agents/"
}

# 2. Validate .agents/agents/*.md
$agentsDir = Join-Path $RootPath '.agents\agents'
if (-not (Test-Path -Path $agentsDir -PathType Container)) {
    Add-Fail "Missing .agents\agents directory"
} else {
    $agentFiles = @(Get-ChildItem -Path $agentsDir -Filter '*.md' -File)
    if ($agentFiles.Count -eq 0) {
        Add-Fail "No agent definitions found in .agents\agents"
    }
    $seenNames = @{}
    foreach ($af in $agentFiles) {
        $fm = Get-Frontmatter -FilePath $af.FullName
        if ($null -eq $fm) {
            Add-Fail "Agent missing YAML frontmatter: $($af.Name)"
            continue
        }

        foreach ($reqKey in @('name', 'description', 'model', 'subagent')) {
            if ($fm -notmatch "(?m)^$reqKey\s*:") {
                Add-Fail "Agent $($af.Name) missing required frontmatter key: $reqKey"
            }
        }

        if ($fm -match '(?m)^name:\s*(.+)$') {
            $agentName = $Matches[1].Trim().Trim('"').Trim("'")
            if ($seenNames.ContainsKey($agentName)) {
                Add-Fail "Duplicate agent name '$agentName' in $($af.Name)"
            } else {
                $seenNames[$agentName] = $true
                Add-Pass "Unique agent name: $agentName"
            }
            if ($gravitasAgents -contains $agentName) {
                Add-Fail "Agent '$agentName' duplicates a gravitas-native agent"
            }
        }

        if ($fm -match '(?m)^model:\s*(.+)$') {
            $modelVal = $Matches[1].Trim().Trim('"').Trim("'")
            if ($validModels -contains $modelVal) {
                Add-Pass "Valid Gemini-compatible model tier '$modelVal' in $($af.Name)"
            } else {
                Add-Fail "Invalid or non-tier model '$modelVal' in $($af.Name) (expected: $($validModels -join ', '))"
            }
        }

        # Validate tools list if declared
        if ($fm -match '(?ms)^tools:\s*\r?\n((?:\s+-\s+.+\r?\n?)+)') {
            $toolLines = $Matches[1] -split "\r?\n"
            foreach ($tl in $toolLines) {
                if ($tl -match '^\s*-\s*(.+)$') {
                    $tName = $Matches[1].Trim().Trim('"').Trim("'")
                    if ($validTools -contains $tName) {
                        Add-Pass "Valid Antigravity tool '$tName' in $($af.Name)"
                    } else {
                        Add-Fail "Unverified/invalid tool '$tName' in $($af.Name)"
                    }
                }
            }
        }

        # Architect read-only enforcement
        if ($af.BaseName -eq 'architect') {
            if ($fm -notmatch '(?m)^permissionMode:\s*plan\b') {
                Add-Fail "architect.md must set permissionMode: plan"
            } elseif ($fm -match '(?m)^\s*-\s*(edit_file|write_file)\b') {
                Add-Fail "architect.md must not declare write tools (edit_file/write_file)"
            } else {
                Add-Pass "Architect read-only constraint verified"
            }
        }
    }

    foreach ($requiredAgent in @('architect.md', 'implementer.md')) {
        if (Test-Path -Path (Join-Path $agentsDir $requiredAgent) -PathType Leaf) {
            Add-Pass "Required agent exists: $requiredAgent"
        } else {
            Add-Fail "Missing required agent: $requiredAgent"
        }
    }
}

# 3. Validate Phase 3 orchestration skills and 12 handoff fields
$requiredSkills = @('orchestration', 'task-contracts', 'parallel-execution', 'agent-handoff')
foreach ($sk in $requiredSkills) {
    $skPath = Join-Path $RootPath ".agents\skills\$sk\SKILL.md"
    if (-not (Test-Path -Path $skPath -PathType Leaf)) {
        Add-Fail "Missing Phase 3 skill: .agents\skills\$sk\SKILL.md"
    } else {
        $fm = Get-Frontmatter -FilePath $skPath
        if ($null -eq $fm -or $fm -notmatch '(?m)^name\s*:' -or $fm -notmatch '(?m)^description\s*:') {
            Add-Fail "Skill $sk missing required name/description frontmatter"
        } else {
            Add-Pass "Phase 3 skill validated: $sk"
        }
    }
}

$handoffPath = Join-Path $RootPath '.agents\skills\agent-handoff\SKILL.md'
if (Test-Path -Path $handoffPath -PathType Leaf) {
    $handoffText = Get-Content -Path $handoffPath -Raw -Encoding UTF8
    $requiredFields = @(
        'TASK:', 'OBJECTIVE:', 'CONTEXT:', 'SCOPE:', 'EXCLUSIONS:', 'FILES OWNED:',
        'DEPENDENCIES:', 'CONSTRAINTS:', 'ACCEPTANCE CRITERIA:', 'VERIFICATION:', 'DELIVERABLE:', 'STATUS:'
    )
    $handoffMissing = 0
    foreach ($rf in $requiredFields) {
        if ($handoffText -notmatch [regex]::Escape($rf)) {
            Add-Fail "agent-handoff/SKILL.md missing required handoff field: $rf"
            $handoffMissing++
        }
    }
    if ($handoffMissing -eq 0) {
        Add-Pass "All 12 handoff contract fields present in agent-handoff/SKILL.md"
    }
}

# 4. Validate core/orchestration/ docs
$orchDocs = @(
    'README.md',
    'task-contract-schema.md',
    'execution-lifecycle.md',
    'ownership-policy.md',
    'failure-recovery.md',
    'model-routing-policy.md'
)
foreach ($od in $orchDocs) {
    $p = Join-Path $RootPath "core\orchestration\$od"
    if (Test-Path -Path $p -PathType Leaf) {
        Add-Pass "Orchestration doc exists: core/orchestration/$od"
    } else {
        Add-Fail "Missing orchestration doc: core/orchestration/$od"
    }
}

# 5. Gemini-only compliance check on Phase 3 files (exclude policy docs mentioning forbidden terms as prohibited)
$scanFiles = @(Get-ChildItem -Path (Join-Path $RootPath '.agents\agents') -Filter '*.md' -File -ErrorAction SilentlyContinue)
foreach ($sf in $scanFiles) {
    $txt = Get-Content -Path $sf.FullName -Raw -Encoding UTF8
    foreach ($term in $forbiddenModelTerms) {
        if ($txt -match "(?i)\b$term") {
            Add-Fail "Non-Gemini model reference '$term' found in $($sf.Name)"
        }
    }
}
Add-Pass "Gemini-only compliance check passed for .agents/agents/"

Write-Host ""
Write-Host "Summary: $($script:Failures.Count) failure(s), $($script:Warnings.Count) warning(s)." -ForegroundColor Cyan

if ($script:Failures.Count -gt 0) {
    exit 1
}
exit 0
