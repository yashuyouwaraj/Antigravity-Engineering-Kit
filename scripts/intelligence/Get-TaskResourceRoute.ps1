<#
.SYNOPSIS
    Intelligent Resource Router for Antigravity-Engineering-Kit (v1.5.0).
.DESCRIPTION
    Selects the smallest relevant set of genuine upstream skills, local skills, global
    skills, and Antigravity subagents for a given task description without loading all
    139 skills into context.
#>

[CmdletBinding()]
param(
    [Parameter(Mandatory = $true)]
    [string]$Task,

    [string]$TargetPath = '',
    [string]$GlobalSkillsPath = '',
    [switch]$Json
)

Set-StrictMode -Version Latest
$ErrorActionPreference = 'Stop'

$kitRoot = Split-Path -Parent (Split-Path -Parent $PSScriptRoot)
. (Join-Path $kitRoot 'scripts\installer\Kit-Common.ps1')

$routesCfg = ConvertFrom-KitJson -Path (Join-Path $kitRoot 'intelligence\routing-rules.json')
$taskLower = $Task.ToLowerInvariant()

$bestRoute = $null
$bestScore = 0
$matchedKeywords = @()
foreach ($rt in $routesCfg.routes) {
    $score = 0
    $kws = New-Object System.Collections.Generic.List[string]
    foreach ($kw in $rt.keywords) {
        if ($taskLower -match "\b$([regex]::Escape($kw))\b" -or $taskLower.Contains($kw)) {
            $score++
            $kws.Add($kw) | Out-Null
        }
    }
    if ($score -gt $bestScore) {
        $bestScore = $score
        $bestRoute = $rt
        $matchedKeywords = @($kws.ToArray())
    }
}

$fallbackUsed = $false
if ($null -eq $bestRoute) {
    $bestRoute = $routesCfg.routes | Where-Object { $_.intent -eq 'spec' } | Select-Object -First 1
    $fallbackUsed = $true
}

$checkRoot = $kitRoot
if (-not [string]::IsNullOrWhiteSpace($TargetPath)) {
    if ((($TargetPath -replace '/', '\') -split '\\') -contains '..') {
        throw "Path traversal segment '..' rejected: '$TargetPath'"
    }
    if (Test-KitUnsafePathInput -Path $TargetPath) {
        throw "Unsafe TargetPath rejected: '$TargetPath'"
    }
    $checkRoot = Get-KitCanonicalPath -Path $TargetPath
    if (Test-Path -LiteralPath $checkRoot -PathType Container) {
        if (Test-KitReparsePointPath -Path $checkRoot) {
            throw "Reparse point / junction TargetPath rejected: '$checkRoot'"
        }
    }
}

$userHome = [Environment]::GetFolderPath('UserProfile')
$globalDir = if (-not [string]::IsNullOrWhiteSpace($GlobalSkillsPath)) { $GlobalSkillsPath } else { Join-Path $userHome '.agents\skills' }

$availableUpstream = @($bestRoute.upstream_skills | Where-Object {
    Test-Path -LiteralPath (Join-Path $checkRoot ".agents\skills\$_\SKILL.md") -PathType Leaf
})
$availableLocal = @($bestRoute.local_skills | Where-Object {
    Test-Path -LiteralPath (Join-Path $checkRoot ".agents\skills\$_\SKILL.md") -PathType Leaf
})
$availableGlobal = @($bestRoute.global_skills | Where-Object {
    Test-Path -LiteralPath (Join-Path $globalDir "$_\SKILL.md") -PathType Leaf
})

$allPlanned = @($bestRoute.upstream_skills) + @($bestRoute.local_skills)
$missingSkills = @($allPlanned | Where-Object {
    ($availableUpstream -notcontains $_) -and ($availableLocal -notcontains $_) -and (-not (Test-Path -LiteralPath (Join-Path $globalDir "$_\SKILL.md") -PathType Leaf))
})
$conflictWarnings = @((@($availableUpstream) + @($availableLocal)) | Where-Object {
    Test-Path -LiteralPath (Join-Path $globalDir "$_\SKILL.md") -PathType Leaf
} | Select-Object -Unique)

$explanation = if ($fallbackUsed) {
    "No domain keywords matched; defaulted to 'spec' planning route with subagent '$($bestRoute.recommended_subagent)'."
} else {
    "Matched intent '$($bestRoute.intent)' (score=$bestScore, keywords=[$($matchedKeywords -join ', ')]); selected $($availableUpstream.Count) upstream, $($availableLocal.Count) local, and $($availableGlobal.Count) global skill(s) for subagent '$($bestRoute.recommended_subagent)'."
}

$outObj = [PSCustomObject]@{
    schema_version       = '1.0'
    task                 = $Task
    matched_intent       = $bestRoute.intent
    match_score          = $bestScore
    matched_keywords     = @($matchedKeywords)
    fallback_used        = $fallbackUsed
    recommended_subagent = $bestRoute.recommended_subagent
    upstream_skills      = $availableUpstream
    local_skills         = $availableLocal
    global_skills        = $availableGlobal
    planned_upstream     = @($bestRoute.upstream_skills)
    missing_skills       = @($missingSkills)
    duplicate_warnings   = @($conflictWarnings)
    explanation          = $explanation
}

if ($Json) {
    $outObj | ConvertTo-Json -Depth 5
    exit 0
}

Write-Host "=== Intelligent Resource Route ===" -ForegroundColor Cyan
Write-Host "Intent: $($outObj.matched_intent) (score=$bestScore) | Subagent: $($outObj.recommended_subagent)"
Write-Host "Upstream Skills: $($availableUpstream -join ', ')"
if ($availableLocal.Count -gt 0) { Write-Host "Local Skills:    $($availableLocal -join ', ')" }
if ($availableGlobal.Count -gt 0) { Write-Host "Global Skills:   $($availableGlobal -join ', ')" }
exit 0
