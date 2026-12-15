<#
.SYNOPSIS
    Offline, read-only installation validator for Antigravity-Engineering-Kit.
.DESCRIPTION
    Validates an installed target repository without requiring access to the
    original kit checkout or Kit-Common.ps1. Independently enforces canonical
    target-root containment, traversal/UNC/rooted/ADS rejection, reparse-point
    segment checks, sensitive-file exclusions, and transaction state integrity.
    Strictly read-only and never executes scripts from the target repository.
#>

[CmdletBinding()]
param(
    [Parameter(Mandatory = $true)]
    [string]$TargetPath,

    [switch]$AllowValidating,

    [switch]$Json
)

Set-StrictMode -Version Latest
$ErrorActionPreference = 'Stop'

function Get-SafeProp {
    param($Obj, [string]$Name, $Default = $null)
    if ($null -eq $Obj) { return $Default }
    if ($Obj -is [System.Collections.IDictionary]) {
        if ($Obj.Contains($Name)) { return $Obj[$Name] }
        return $Default
    }
    $p = $Obj.PSObject.Properties[$Name]
    if ($null -ne $p) { return $p.Value }
    return $Default
}

function Test-LocalUnsafePathInput {
    param([AllowEmptyString()][string]$Path)
    if ([string]::IsNullOrWhiteSpace($Path)) { return $true }
    if ($Path.IndexOf([char]0) -ge 0) { return $true }
    if ($Path.StartsWith('\\') -or $Path.StartsWith('//')) { return $true }
    if ($Path.Length -ge 2 -and $Path[1] -eq ':') {
        if ($Path.Length -lt 3 -or ($Path[2] -ne '\' -and $Path[2] -ne '/')) { return $true }
        if ($Path.Substring(2).IndexOf(':') -ge 0) { return $true }
    } elseif ($Path.IndexOf(':') -ge 0) {
        return $true
    }
    return $false
}

function Get-LocalCanonicalPath {
    param([string]$Path)
    if (Test-LocalUnsafePathInput -Path $Path) {
        throw "Unsafe path input rejected: '$Path'"
    }
    $rawParts = ($Path -replace '/', '\') -split '\\'
    foreach ($part in $rawParts) {
        if ($part -eq '..') {
            throw "Path traversal segment '..' rejected in path: '$Path'"
        }
    }
    $full = [System.IO.Path]::GetFullPath($Path)
    $root = [System.IO.Path]::GetPathRoot($full)
    if ($full.Length -gt $root.Length) {
        $full = $full.TrimEnd('\', '/')
    }
    return $full
}

function Test-LocalPathContainment {
    param(
        [string]$RootPath,
        [string]$ChildPath,
        [switch]$AllowEqual
    )
    $canonRoot = Get-LocalCanonicalPath -Path $RootPath
    $canonChild = Get-LocalCanonicalPath -Path $ChildPath
    if ([string]::Equals($canonRoot, $canonChild, [System.StringComparison]::OrdinalIgnoreCase)) {
        return [bool]$AllowEqual
    }
    $prefix = $canonRoot
    if (-not $prefix.EndsWith('\')) { $prefix = $prefix + '\' }
    return $canonChild.StartsWith($prefix, [System.StringComparison]::OrdinalIgnoreCase)
}

function Assert-LocalSafeRelativePath {
    param([string]$RelativePath)
    if (Test-LocalUnsafePathInput -Path $RelativePath) {
        throw "Unsafe relative path rejected: '$RelativePath'"
    }
    if ($RelativePath.StartsWith('\') -or $RelativePath.StartsWith('/')) {
        throw "Rooted relative path rejected: '$RelativePath'"
    }
    if ([System.IO.Path]::IsPathRooted($RelativePath)) {
        throw "Rooted relative path rejected: '$RelativePath'"
    }
    $norm = $RelativePath -replace '\\', '/'
    $segments = $norm -split '/'
    foreach ($seg in $segments) {
        if ([string]::IsNullOrWhiteSpace($seg) -or $seg -eq '.' -or $seg -eq '..') {
            throw "Invalid path segment '$seg' in relative path '$RelativePath'"
        }
        if ($seg -match '[<>:"|?*]') {
            throw "Illegal character in relative path '$RelativePath'"
        }
    }
    return $norm
}

function Test-LocalSensitivePath {
    param([string]$RelativePath)
    $norm = ($RelativePath -replace '\\', '/').ToLowerInvariant()
    $leaf = [System.IO.Path]::GetFileName($norm)
    if ($leaf -like '.env*') { return $true }
    if ($leaf -like '*.pem' -or $leaf -like '*.key' -or $leaf -like '*.pfx' -or $leaf -like '*.p12') { return $true }
    if ($leaf -like 'id_rsa*' -or $leaf -like 'id_ed25519*') { return $true }
    if ($leaf -eq 'mcp_config.json') { return $true }
    if ($leaf -like '*credentials*' -or $leaf -like '*secret*') { return $true }
    return $false
}

function Test-LocalReparsePointPath {
    param([string]$Path)
    $canon = Get-LocalCanonicalPath -Path $Path
    $root = [System.IO.Path]::GetPathRoot($canon)
    $rest = $canon.Substring($root.Length)
    if ([System.IO.Directory]::Exists($root)) {
        $rootAttr = [System.IO.File]::GetAttributes($root)
        if (($rootAttr -band [System.IO.FileAttributes]::ReparsePoint) -ne 0) { return $true }
    }
    if ([string]::IsNullOrEmpty($rest)) { return $false }
    $current = $root.TrimEnd('\')
    foreach ($seg in ($rest -split '\\')) {
        if ([string]::IsNullOrEmpty($seg)) { continue }
        $current = $current + '\' + $seg
        if ([System.IO.Directory]::Exists($current) -or [System.IO.File]::Exists($current)) {
            $attr = [System.IO.File]::GetAttributes($current)
            if (($attr -band [System.IO.FileAttributes]::ReparsePoint) -ne 0) { return $true }
        }
    }
    return $false
}

function Get-LocalSha256 {
    param([string]$Path)
    $sha = [System.Security.Cryptography.SHA256]::Create()
    $fs = [System.IO.File]::OpenRead($Path)
    try {
        return ([System.BitConverter]::ToString($sha.ComputeHash($fs)) -replace '-', '').ToUpperInvariant()
    } finally {
        $fs.Dispose()
        $sha.Dispose()
    }
}

$errors = New-Object System.Collections.Generic.List[string]
$warnings = New-Object System.Collections.Generic.List[string]
$missingFiles = New-Object System.Collections.Generic.List[string]
$modifiedFiles = New-Object System.Collections.Generic.List[string]

$canonTarget = $TargetPath
try {
    $canonTarget = Get-LocalCanonicalPath -Path $TargetPath
    if (Test-LocalReparsePointPath -Path $canonTarget) {
        throw "Reparse point detected in TargetPath: '$canonTarget'"
    }
} catch {
    $errors.Add($_.Exception.Message) | Out-Null
}

if ($errors.Count -eq 0 -and -not [System.IO.Directory]::Exists($canonTarget)) {
    $errors.Add("Target directory does not exist: '$canonTarget'") | Out-Null
}

$state = $null
$installedVersion = ''
$installedProfiles = @()
$statePath = Join-Path $canonTarget '.engineering\kit-installation.json'

if ($errors.Count -eq 0) {
    if (Test-LocalReparsePointPath -Path $statePath) {
        $errors.Add("Reparse point detected on installation state path.") | Out-Null
    } elseif (-not [System.IO.File]::Exists($statePath)) {
        $errors.Add("Missing installation state: '.engineering/kit-installation.json'") | Out-Null
    } else {
        try {
            $rawState = [System.IO.File]::ReadAllText($statePath, [System.Text.Encoding]::UTF8)
            $state = $rawState | ConvertFrom-Json
            $installedVersion = [string](Get-SafeProp -Obj $state -Name 'kit_version' -Default '')
            $installedProfiles = @(Get-SafeProp -Obj $state -Name 'installed_profiles' -Default @() | ForEach-Object { [string]$_ })
            $txStatus = [string](Get-SafeProp -Obj $state -Name 'transaction_status' -Default '')

            if ([string]::IsNullOrWhiteSpace($installedVersion)) {
                $errors.Add("Installation state missing 'kit_version'.") | Out-Null
            }
            if ($installedProfiles.Count -eq 0) {
                $errors.Add("Installation state has no 'installed_profiles'.") | Out-Null
            }
            $incompleteStates = if ($AllowValidating) { @('in_progress') } else { @('in_progress', 'validating') }
            if ($incompleteStates -contains $txStatus) {
                $errors.Add("Interrupted transaction detected in installation state (transaction_status='$txStatus').") | Out-Null
            }
        } catch {
            $errors.Add("Corrupted installation state JSON: $($_.Exception.Message)") | Out-Null
        }
    }
}

# Check interrupted or invalid transaction journal if present
$txJournalPath = Join-Path $canonTarget '.engineering\.kit-transaction.json'
if ($errors.Count -eq 0 -and [System.IO.File]::Exists($txJournalPath)) {
    if (Test-LocalReparsePointPath -Path $txJournalPath) {
        $errors.Add("Reparse point detected on transaction journal.") | Out-Null
    } else {
        try {
            $txObj = ([System.IO.File]::ReadAllText($txJournalPath, [System.Text.Encoding]::UTF8)) | ConvertFrom-Json
            $jStatus = [string](Get-SafeProp -Obj $txObj -Name 'status' -Default '')
            $validStates = @('in_progress', 'validating', 'committed', 'rolled_back')
            if ($validStates -notcontains $jStatus) {
                $errors.Add("Invalid transaction journal status '$jStatus' at '.engineering/.kit-transaction.json'.") | Out-Null
            } else {
                $incompleteStates = if ($AllowValidating) { @('in_progress') } else { @('in_progress', 'validating') }
                if ($incompleteStates -contains $jStatus) {
                    $errors.Add("Incomplete transaction journal detected at '.engineering/.kit-transaction.json' (status='$jStatus').") | Out-Null
                }
            }
        } catch {
            $errors.Add("Corrupted transaction journal at '.engineering/.kit-transaction.json': $($_.Exception.Message)") | Out-Null
        }
    }
}

# Verify recorded files and SHA256 hashes
if ($errors.Count -eq 0 -and $null -ne $state) {
    $filesObj = Get-SafeProp -Obj $state -Name 'files'
    if ($null -eq $filesObj) {
        $errors.Add("Installation state missing 'files' map.") | Out-Null
    } else {
        foreach ($prop in $filesObj.PSObject.Properties) {
            $rel = $prop.Name
            $rec = $prop.Value
            try {
                $rel = Assert-LocalSafeRelativePath -RelativePath $rel
            } catch {
                $errors.Add("Unsafe path in installation state: '$rel'") | Out-Null
                continue
            }
            if (Test-LocalSensitivePath -RelativePath $rel) {
                $errors.Add("Sensitive path forbidden in installation state: '$rel'") | Out-Null
                continue
            }

            $managed = [bool](Get-SafeProp -Obj $rec -Name 'managed_by_kit' -Default $false)
            $expectedHash = [string](Get-SafeProp -Obj $rec -Name 'sha256' -Default '')
            $full = Join-Path $canonTarget ($rel -replace '/', '\')

            if (-not (Test-LocalPathContainment -RootPath $canonTarget -ChildPath $full)) {
                $errors.Add("Recorded path escapes target root: '$rel'") | Out-Null
                continue
            }
            if (Test-LocalReparsePointPath -Path $full) {
                $errors.Add("Reparse point detected on installed file: '$rel'") | Out-Null
                continue
            }

            if ($managed) {
                if (-not [System.IO.File]::Exists($full)) {
                    $missingFiles.Add($rel) | Out-Null
                } else {
                    $actualHash = Get-LocalSha256 -Path $full
                    if (-not [string]::IsNullOrWhiteSpace($expectedHash) -and $actualHash -ne $expectedHash) {
                        $modifiedFiles.Add($rel) | Out-Null
                    }
                }
            }
        }
    }
}

# Verify required files from local installed kit-profiles.json (if present)
$localRegPath = Join-Path $canonTarget 'scripts\installer\kit-profiles.json'
if ($errors.Count -eq 0 -and [System.IO.File]::Exists($localRegPath) -and $installedProfiles.Count -gt 0) {
    if (Test-LocalReparsePointPath -Path $localRegPath) {
        $errors.Add("Reparse point detected on local kit-profiles.json.") | Out-Null
    } else {
        try {
            $localReg = ([System.IO.File]::ReadAllText($localRegPath, [System.Text.Encoding]::UTF8)) | ConvertFrom-Json
            $profilesObj = Get-SafeProp -Obj $localReg -Name 'profiles'
            if ($null -ne $profilesObj) {
                foreach ($profileId in $installedProfiles) {
                    $pDef = Get-SafeProp -Obj $profilesObj -Name $profileId
                    if ($null -eq $pDef) {
                        $warnings.Add("Installed profile '$profileId' not found in local kit-profiles.json.") | Out-Null
                        continue
                    }
                    foreach ($rf in @(Get-SafeProp -Obj $pDef -Name 'files' -Default @())) {
                        $rel = [string]$rf
                        try { $rel = Assert-LocalSafeRelativePath -RelativePath $rel } catch {
                            $errors.Add("Unsafe path in local kit-profiles.json: '$rel'") | Out-Null
                            continue
                        }
                        if (Test-LocalSensitivePath -RelativePath $rel) {
                            $errors.Add("Sensitive path forbidden in local kit-profiles.json: '$rel'") | Out-Null
                            continue
                        }
                        $full = Join-Path $canonTarget ($rel -replace '/', '\')
                        if (-not (Test-LocalPathContainment -RootPath $canonTarget -ChildPath $full)) {
                            $errors.Add("Local kit-profiles.json path escapes target root: '$rel'") | Out-Null
                            continue
                        }
                        if (Test-LocalReparsePointPath -Path $full) {
                            $errors.Add("Reparse point detected on profile file: '$rel'") | Out-Null
                            continue
                        }
                        if (-not [System.IO.File]::Exists($full) -and ($missingFiles -notcontains $rel)) {
                            $missingFiles.Add($rel) | Out-Null
                        }
                    }
                }
            }
        } catch {
            $errors.Add("Failed to parse local kit-profiles.json: $($_.Exception.Message)") | Out-Null
        }
    }
}

# Rule size constraints (24,000 bytes per rule, 80,000 bytes aggregate)
$rulesDir = Join-Path $canonTarget '.agents\rules'
if ($errors.Count -eq 0 -and [System.IO.Directory]::Exists($rulesDir) -and (-not (Test-LocalReparsePointPath -Path $rulesDir))) {
    $aggBytes = 0
    foreach ($rf in @(Get-ChildItem -Path $rulesDir -Filter '*.md' -File)) {
        if (Test-LocalReparsePointPath -Path $rf.FullName) { continue }
        $aggBytes += $rf.Length
        if ($rf.Length -gt 24000) {
            $errors.Add("Rule exceeds 24,000 bytes: '$($rf.Name)' ($($rf.Length) bytes)") | Out-Null
        }
    }
    if ($aggBytes -gt 80000) {
        $errors.Add("Aggregate rules exceed 80,000 bytes ($aggBytes bytes)") | Out-Null
    }
}

# Skill frontmatter checks
$skillsDir = Join-Path $canonTarget '.agents\skills'
if ($errors.Count -eq 0 -and [System.IO.Directory]::Exists($skillsDir) -and (-not (Test-LocalReparsePointPath -Path $skillsDir))) {
    foreach ($sd in @(Get-ChildItem -Path $skillsDir -Directory)) {
        if (Test-LocalReparsePointPath -Path $sd.FullName) { continue }
        $skillMd = Join-Path $sd.FullName 'SKILL.md'
        if (-not [System.IO.File]::Exists($skillMd)) {
            $errors.Add("Skill directory missing SKILL.md: '$($sd.Name)'") | Out-Null
            continue
        }
        $rawSkill = [System.IO.File]::ReadAllText($skillMd, [System.Text.Encoding]::UTF8)
        if ($rawSkill -notmatch '(?s)^---\r?\n(.*?)\r?\n---') {
            $errors.Add("Skill missing YAML frontmatter: '$($sd.Name)'") | Out-Null
        } else {
            $fm = $Matches[1]
            if ($fm -notmatch '(?m)^name\s*:' -or $fm -notmatch '(?m)^description\s*:') {
                $errors.Add("Skill frontmatter missing name or description: '$($sd.Name)'") | Out-Null
            }
        }
    }
}

# Gemini-only model check on installed agents
$agentsDir = Join-Path $canonTarget '.agents\agents'
if ($errors.Count -eq 0 -and [System.IO.Directory]::Exists($agentsDir) -and (-not (Test-LocalReparsePointPath -Path $agentsDir))) {
    foreach ($af in @(Get-ChildItem -Path $agentsDir -Filter '*.md' -File)) {
        if (Test-LocalReparsePointPath -Path $af.FullName) { continue }
        $rawAgent = [System.IO.File]::ReadAllText($af.FullName, [System.Text.Encoding]::UTF8)
        if ($rawAgent -match '(?m)^model\s*:\s*(.+)$') {
            $m = $Matches[1].Trim().ToLowerInvariant()
            if ($m -notmatch 'gemini|inherit|pro|flash') {
                $errors.Add("Non-Gemini model '$m' configured in agent '$($af.Name)'") | Out-Null
            }
        }
    }
}

# Gravitas compatibility checks
if ($errors.Count -eq 0) {
    if ([System.IO.File]::Exists((Join-Path $canonTarget '.agents\hooks.json'))) {
        $warnings.Add("Duplicate .agents/hooks.json detected; Gravitas manages hooks externally.") | Out-Null
    }
    if ([System.IO.Directory]::Exists((Join-Path $canonTarget '.agents\workflows'))) {
        $warnings.Add("Deprecated .agents/workflows directory detected.") | Out-Null
    }
}

$integrityOk = ($errors.Count -eq 0 -and $missingFiles.Count -eq 0 -and $modifiedFiles.Count -eq 0)
$status = if ($errors.Count -gt 0 -or $missingFiles.Count -gt 0) {
    'failed'
} elseif ($modifiedFiles.Count -gt 0) {
    'integrity_modified'
} elseif ($warnings.Count -gt 0) {
    'passed_with_warnings'
} else {
    'passed'
}

$report = [PSCustomObject]@{
    status             = $status
    integrity_ok       = $integrityOk
    target             = $canonTarget
    kit_version        = $installedVersion
    installed_profiles = @($installedProfiles)
    missing_files      = @($missingFiles.ToArray())
    modified_files     = @($modifiedFiles.ToArray())
    errors             = @($errors.ToArray())
    warnings           = @($warnings.ToArray())
}

if ($Json) {
    $report | ConvertTo-Json -Depth 6
} else {
    Write-Host "=== Antigravity Engineering Kit Offline Installation Check ===" -ForegroundColor Cyan
    Write-Host "Target: $canonTarget | Version: $installedVersion | Status: $status"
    Write-Host "Missing: $($missingFiles.Count) | Modified: $($modifiedFiles.Count) | Errors: $($errors.Count) | Warnings: $($warnings.Count)"
}

if (-not $integrityOk) {
    exit 1
}
exit 0
