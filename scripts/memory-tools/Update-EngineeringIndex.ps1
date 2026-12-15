<#
.SYNOPSIS
    Transactional incremental indexer for .engineering/ project memory.
.DESCRIPTION
    Maintains .engineering/memory-index.json and .engineering/index-state.json.
    - Supports Git repositories (committed, staged, unstaged, untracked, renamed, deleted).
    - Supports non-Git repositories via SHA256 fallback.
    - Reuses .gravitas/repo-index.json (read-only) without duplicating it.
    - Never creates parallel task-state files and never overwrites user-authored .engineering/*.md files.
    - Excludes secrets, credentials, private keys, and binary files.
    - Uses .index.lock + .tmp staging for transactional writes and crash recovery.
    Compatible with Windows PowerShell 5.1 (no external modules).
#>

[CmdletBinding()]
param(
    [string]$TargetPath = '',
    [string]$EngineeringDir = '',
    [switch]$ForceFull,
    [switch]$DryRun,
    [int]$MaxFileSizeKB = 512
)

Set-StrictMode -Version Latest
$ErrorActionPreference = 'Stop'

if ([string]::IsNullOrWhiteSpace($TargetPath)) {
    $TargetPath = Split-Path -Parent (Split-Path -Parent $PSScriptRoot)
}
$TargetPath = (Resolve-Path -LiteralPath $TargetPath).Path

if ([string]::IsNullOrWhiteSpace($EngineeringDir)) {
    $EngineeringDir = Join-Path $TargetPath '.engineering'
}

$utf8NoBom = New-Object System.Text.UTF8Encoding($false)

function Write-Utf8NoBom {
    param([string]$Path, [string]$Content)
    [System.IO.File]::WriteAllText($Path, $Content, $utf8NoBom)
}

function Normalize-RelPath {
    param([string]$RelPath)
    $p = $RelPath.Trim()
    if ($p.StartsWith('.\') -or $p.StartsWith('./')) {
        $p = $p.Substring(2)
    }
    return ($p -replace '\\', '/')
}

function Invoke-GitSafe {
    param([string]$RepoRoot, [string[]]$GitArgs)
    $prevPref = $ErrorActionPreference
    $ErrorActionPreference = 'Continue'
    try {
        $allArgs = @('-c', 'core.quotepath=false', '-C', $RepoRoot) + $GitArgs
        $output = & git @allArgs 2>$null
        $code = $LASTEXITCODE
        return @{
            ExitCode = $code
            Lines    = @($output | Where-Object { -not [string]::IsNullOrWhiteSpace($_) })
        }
    } finally {
        $ErrorActionPreference = $prevPref
    }
}

$excludedDirs = @(
    '.git', '.gravitas', '.engineering', 'node_modules', '.venv', 'venv',
    '__pycache__', 'dist', 'build', 'bin', 'obj', 'out', '.next', 'target'
)

$binaryExtensions = @(
    '.exe', '.dll', '.so', '.dylib', '.pdb', '.lib', '.a', '.o', '.obj',
    '.bin', '.dat', '.png', '.jpg', '.jpeg', '.gif', '.bmp', '.ico', '.webp',
    '.svgz', '.pdf', '.zip', '.tar', '.gz', '.7z', '.rar', '.woff', '.woff2',
    '.ttf', '.eot', '.mp3', '.mp4', '.wav', '.avi', '.mov', '.sqlite', '.db',
    '.nupkg', '.whl', '.pyc', '.class', '.jar'
)

$secretContentPatterns = @(
    'AIza[0-9A-Za-z\-_]{20,}',
    'sk-[0-9A-Za-z]{16,}',
    'ghp_[0-9A-Za-z]{20,}',
    'github_pat_[0-9A-Za-z_]{20,}',
    'xox[baprs]-[0-9A-Za-z-]{10,}',
    '-----BEGIN [A-Z ]*PRIVATE KEY-----'
)

function Test-IsExcludedPath {
    param([string]$RelPath)
    $norm = Normalize-RelPath -RelPath $RelPath
    $segments = $norm -split '/'
    foreach ($seg in $segments) {
        if ($excludedDirs -contains $seg) {
            return $true
        }
    }

    $fileName = $segments[$segments.Length - 1]
    $ext = [System.IO.Path]::GetExtension($fileName).ToLowerInvariant()

    if ($binaryExtensions -contains $ext) {
        return $true
    }

    if ($fileName -match '^\.env(\.|$)') { return $true }
    if ($fileName -match '\.(pem|key|pfx|p12|jks|kdbx|keystore|crt|secret|secrets)$') { return $true }
    if ($fileName -match '^id_(rsa|ed25519|ecdsa|dsa)') { return $true }
    if ($fileName -match '^(secrets?|credentials?)\.(json|ya?ml|toml|ini|xml|txt|env|conf)$') { return $true }
    if ($fileName -match '^\.(npmrc|pypirc|netrc|dockercfg)$') { return $true }

    return $false
}

function Test-IsBinaryOrSecretFile {
    param([string]$FullPath, [int]$MaxBytes)
    try {
        $fi = Get-Item -LiteralPath $FullPath -ErrorAction Stop
        if ($fi.Length -gt $MaxBytes) {
            return $true
        }
        if ($fi.Length -eq 0) {
            return $false
        }

        $sampleLen = [int][math]::Min($fi.Length, 4096)
        $buffer = New-Object byte[] $sampleLen
        $fs = [System.IO.File]::OpenRead($FullPath)
        try {
            $readCount = $fs.Read($buffer, 0, $sampleLen)
        } finally {
            $fs.Dispose()
        }

        for ($i = 0; $i -lt $readCount; $i++) {
            if ($buffer[$i] -eq 0) {
                return $true
            }
        }

        $text = [System.IO.File]::ReadAllText($FullPath, [System.Text.Encoding]::UTF8)
        foreach ($pat in $secretContentPatterns) {
            if ($text -match $pat) {
                return $true
            }
        }
        return $false
    } catch {
        return $true
    }
}

function Get-FileSha256 {
    param([string]$FullPath)
    return (Get-FileHash -LiteralPath $FullPath -Algorithm SHA256).Hash.ToLowerInvariant()
}

# Ensure .engineering directory exists (never overwrite user-authored .md files)
if (-not $DryRun) {
    if (-not (Test-Path -LiteralPath $EngineeringDir -PathType Container)) {
        New-Item -Path $EngineeringDir -ItemType Directory -Force | Out-Null
    }
}

$indexPath = Join-Path $EngineeringDir 'memory-index.json'
$statePath = Join-Path $EngineeringDir 'index-state.json'
$lockPath  = Join-Path $EngineeringDir '.index.lock'
$indexTmp  = "$indexPath.tmp"
$stateTmp  = "$statePath.tmp"

$recoveredFromCrash = $false
$lockAcquired = $false

try {
    # 1. Crash recovery & lock acquisition
    if (-not $DryRun) {
        if (Test-Path -LiteralPath $lockPath -PathType Leaf) {
            $stale = $true
            try {
                $lockObj = Get-Content -LiteralPath $lockPath -Raw -Encoding UTF8 | ConvertFrom-Json
                if ($null -ne $lockObj.pid) {
                    $proc = Get-Process -Id ([int]$lockObj.pid) -ErrorAction SilentlyContinue
                    if ($null -ne $proc) {
                        $ageMin = ((Get-Date).ToUniversalTime() - ([datetime]::Parse($lockObj.started_at).ToUniversalTime())).TotalMinutes
                        if ($ageMin -lt 15) {
                            $stale = $false
                        }
                    }
                }
            } catch {
                $stale = $true
            }

            if (-not $stale) {
                throw "Active indexing lock exists at $lockPath"
            }

            Remove-Item -LiteralPath $lockPath -Force -ErrorAction SilentlyContinue
            $recoveredFromCrash = $true
        }

        if ((Test-Path -LiteralPath $indexTmp) -or (Test-Path -LiteralPath $stateTmp)) {
            Remove-Item -LiteralPath $indexTmp -Force -ErrorAction SilentlyContinue
            Remove-Item -LiteralPath $stateTmp -Force -ErrorAction SilentlyContinue
            $recoveredFromCrash = $true
        }

        $lockPayload = ([ordered]@{
            pid        = $PID
            started_at = (Get-Date).ToUniversalTime().ToString('o')
            mode       = 'indexing'
        }) | ConvertTo-Json -Depth 4
        Write-Utf8NoBom -Path $lockPath -Content $lockPayload
        $lockAcquired = $true
    }

    # 2. Load previous index and state if present
    $fileMap = @{}
    if (Test-Path -LiteralPath $indexPath -PathType Leaf) {
        try {
            $prevIndex = Get-Content -LiteralPath $indexPath -Raw -Encoding UTF8 | ConvertFrom-Json
            if ($null -ne $prevIndex.files) {
                foreach ($prop in $prevIndex.files.PSObject.Properties) {
                    $fileMap[$prop.Name] = [ordered]@{
                        sha256       = $prop.Value.sha256
                        size_bytes   = [long]$prop.Value.size_bytes
                        extension    = $prop.Value.extension
                        status       = $prop.Value.status
                        last_indexed = $prop.Value.last_indexed
                    }
                }
            }
        } catch {
            $fileMap = @{}
            $recoveredFromCrash = $true
        }
    }

    $prevLastCommit = $null
    if (Test-Path -LiteralPath $statePath -PathType Leaf) {
        try {
            $prevState = Get-Content -LiteralPath $statePath -Raw -Encoding UTF8 | ConvertFrom-Json
            if ($null -ne $prevState.last_commit) {
                $prevLastCommit = [string]$prevState.last_commit
            }
        } catch {
            $prevLastCommit = $null
            $recoveredFromCrash = $true
        }
    }

    # 3. Read-only reuse of .gravitas/repo-index.json
    $gravitasRef = $null
    $gravitasVersion = $null
    $gravitasIndexPath = Join-Path $TargetPath '.gravitas\repo-index.json'
    if (Test-Path -LiteralPath $gravitasIndexPath -PathType Leaf) {
        try {
            $gObj = Get-Content -LiteralPath $gravitasIndexPath -Raw -Encoding UTF8 | ConvertFrom-Json
            $gravitasRef = '.gravitas/repo-index.json'
            if ($null -ne $gObj.version) {
                $gravitasVersion = $gObj.version
            }
        } catch {
            $gravitasRef = '.gravitas/repo-index.json'
        }
    }

    # 4. Detect Git vs Non-Git mode
    $isGit = $false
    $gitCmd = Get-Command git -ErrorAction SilentlyContinue
    if ($null -ne $gitCmd) {
        $res = Invoke-GitSafe -RepoRoot $TargetPath -GitArgs @('rev-parse', '--is-inside-work-tree')
        if ($res.ExitCode -eq 0 -and ($res.Lines -join '') -eq 'true') {
            $isGit = $true
        }
    }

    $stats = [ordered]@{
        added            = 0
        modified         = 0
        renamed          = 0
        deleted          = 0
        skipped_excluded = 0
        unchanged        = 0
    }

    $maxBytes = $MaxFileSizeKB * 1024
    $nowIso = (Get-Date).ToUniversalTime().ToString('o')
    $currentHead = $null

    if ($isGit) {
        $headRes = Invoke-GitSafe -RepoRoot $TargetPath -GitArgs @('rev-parse', '--verify', 'HEAD')
        if ($headRes.ExitCode -eq 0 -and $headRes.Lines.Count -gt 0) {
            $currentHead = $headRes.Lines[0].Trim()
        }

        $doFullGit = $ForceFull.IsPresent -or ($fileMap.Count -eq 0)
        if (-not $doFullGit -and -not [string]::IsNullOrWhiteSpace($prevLastCommit) -and $null -ne $currentHead) {
            $ancRes = Invoke-GitSafe -RepoRoot $TargetPath -GitArgs @('merge-base', '--is-ancestor', $prevLastCommit, 'HEAD')
            if ($ancRes.ExitCode -ne 0) {
                $doFullGit = $true
            }
        } elseif (-not $doFullGit -and [string]::IsNullOrWhiteSpace($prevLastCommit) -and $null -ne $currentHead) {
            $doFullGit = $true
        }

        if ($doFullGit) {
            $trackedRes = Invoke-GitSafe -RepoRoot $TargetPath -GitArgs @('ls-files')
            $untrackedRes = Invoke-GitSafe -RepoRoot $TargetPath -GitArgs @('ls-files', '--others', '--exclude-standard')
            $candidateSet = New-Object 'System.Collections.Generic.HashSet[string]' ([System.StringComparer]::OrdinalIgnoreCase)

            foreach ($p in ($trackedRes.Lines + $untrackedRes.Lines)) {
                $norm = Normalize-RelPath -RelPath $p
                if (-not [string]::IsNullOrWhiteSpace($norm)) {
                    [void]$candidateSet.Add($norm)
                }
            }

            # Prune deleted/unlisted entries
            $existingKeys = @($fileMap.Keys)
            foreach ($k in $existingKeys) {
                if (-not $candidateSet.Contains($k)) {
                    $fileMap.Remove($k)
                    $stats.deleted++
                }
            }

            $untrackedLookup = New-Object 'System.Collections.Generic.HashSet[string]' ([System.StringComparer]::OrdinalIgnoreCase)
            foreach ($u in $untrackedRes.Lines) {
                [void]$untrackedLookup.Add((Normalize-RelPath -RelPath $u))
            }

            foreach ($rel in $candidateSet) {
                if (Test-IsExcludedPath -RelPath $rel) {
                    if ($fileMap.ContainsKey($rel)) {
                        $fileMap.Remove($rel)
                        $stats.deleted++
                    }
                    $stats.skipped_excluded++
                    continue
                }

                $full = Join-Path $TargetPath ($rel -replace '/', '\')
                if (-not (Test-Path -LiteralPath $full -PathType Leaf)) {
                    if ($fileMap.ContainsKey($rel)) {
                        $fileMap.Remove($rel)
                        $stats.deleted++
                    }
                    continue
                }

                if (Test-IsBinaryOrSecretFile -FullPath $full -MaxBytes $maxBytes) {
                    if ($fileMap.ContainsKey($rel)) {
                        $fileMap.Remove($rel)
                        $stats.deleted++
                    }
                    $stats.skipped_excluded++
                    continue
                }

                $sha = Get-FileSha256 -FullPath $full
                $size = (Get-Item -LiteralPath $full).Length
                $ext = [System.IO.Path]::GetExtension($rel).ToLowerInvariant()
                $st = if ($untrackedLookup.Contains($rel)) { 'untracked' } else { 'tracked' }

                if ($fileMap.ContainsKey($rel)) {
                    $old = $fileMap[$rel]
                    if ($old.sha256 -eq $sha -and [long]$old.size_bytes -eq $size -and $old.status -eq $st) {
                        $stats.unchanged++
                    } else {
                        $fileMap[$rel] = [ordered]@{
                            sha256       = $sha
                            size_bytes   = [long]$size
                            extension    = $ext
                            status       = $st
                            last_indexed = $nowIso
                        }
                        $stats.modified++
                    }
                } else {
                    $fileMap[$rel] = [ordered]@{
                        sha256       = $sha
                        size_bytes   = [long]$size
                        extension    = $ext
                        status       = $st
                        last_indexed = $nowIso
                    }
                    $stats.added++
                }
            }
        } else {
            # Incremental Git mode: committed + staged + unstaged + untracked
            $diffLines = New-Object System.Collections.Generic.List[string]

            if (-not [string]::IsNullOrWhiteSpace($prevLastCommit) -and $null -ne $currentHead -and $prevLastCommit -ne $currentHead) {
                $cRes = Invoke-GitSafe -RepoRoot $TargetPath -GitArgs @('diff', '--name-status', '-M', $prevLastCommit, $currentHead)
                foreach ($l in $cRes.Lines) { $diffLines.Add($l) | Out-Null }
            }

            if ($null -ne $currentHead) {
                $sRes = Invoke-GitSafe -RepoRoot $TargetPath -GitArgs @('diff', '--cached', '--name-status', '-M')
                foreach ($l in $sRes.Lines) { $diffLines.Add($l) | Out-Null }
            } else {
                # Unborn HEAD: staged files via ls-files --cached
                $scRes = Invoke-GitSafe -RepoRoot $TargetPath -GitArgs @('ls-files', '--cached')
                foreach ($p in $scRes.Lines) { $diffLines.Add("A`t$p") | Out-Null }
            }

            $uRes = Invoke-GitSafe -RepoRoot $TargetPath -GitArgs @('diff', '--name-status', '-M')
            foreach ($l in $uRes.Lines) { $diffLines.Add($l) | Out-Null }

            $utRes = Invoke-GitSafe -RepoRoot $TargetPath -GitArgs @('ls-files', '--others', '--exclude-standard')
            $untrackedSet = New-Object 'System.Collections.Generic.HashSet[string]' ([System.StringComparer]::OrdinalIgnoreCase)
            foreach ($p in $utRes.Lines) {
                $norm = Normalize-RelPath -RelPath $p
                [void]$untrackedSet.Add($norm)
                $diffLines.Add("U`t$norm") | Out-Null
            }

            $touched = New-Object 'System.Collections.Generic.HashSet[string]' ([System.StringComparer]::OrdinalIgnoreCase)

            foreach ($line in $diffLines) {
                $parts = $line -split "`t"
                if ($parts.Count -lt 2) { continue }
                $code = $parts[0].Trim()

                if ($code -match '^R') {
                    if ($parts.Count -lt 3) { continue }
                    $oldRel = Normalize-RelPath -RelPath $parts[1]
                    $newRel = Normalize-RelPath -RelPath $parts[2]
                    if ($fileMap.ContainsKey($oldRel)) {
                        $fileMap.Remove($oldRel)
                    }
                    [void]$touched.Add($oldRel)
                    [void]$touched.Add($newRel)

                    if (Test-IsExcludedPath -RelPath $newRel) {
                        $stats.skipped_excluded++
                        continue
                    }
                    $full = Join-Path $TargetPath ($newRel -replace '/', '\')
                    if ((Test-Path -LiteralPath $full -PathType Leaf) -and -not (Test-IsBinaryOrSecretFile -FullPath $full -MaxBytes $maxBytes)) {
                        $fileMap[$newRel] = [ordered]@{
                            sha256       = (Get-FileSha256 -FullPath $full)
                            size_bytes   = [long](Get-Item -LiteralPath $full).Length
                            extension    = [System.IO.Path]::GetExtension($newRel).ToLowerInvariant()
                            status       = 'tracked'
                            last_indexed = $nowIso
                        }
                        $stats.renamed++
                    } else {
                        $stats.skipped_excluded++
                    }
                } elseif ($code -eq 'D') {
                    $rel = Normalize-RelPath -RelPath $parts[1]
                    [void]$touched.Add($rel)
                    if ($fileMap.ContainsKey($rel)) {
                        $fileMap.Remove($rel)
                        $stats.deleted++
                    }
                } else {
                    $rel = Normalize-RelPath -RelPath $(if ($parts.Count -ge 3) { $parts[2] } else { $parts[1] })
                    [void]$touched.Add($rel)

                    if (Test-IsExcludedPath -RelPath $rel) {
                        if ($fileMap.ContainsKey($rel)) {
                            $fileMap.Remove($rel)
                            $stats.deleted++
                        }
                        $stats.skipped_excluded++
                        continue
                    }

                    $full = Join-Path $TargetPath ($rel -replace '/', '\')
                    if (-not (Test-Path -LiteralPath $full -PathType Leaf)) {
                        if ($fileMap.ContainsKey($rel)) {
                            $fileMap.Remove($rel)
                            $stats.deleted++
                        }
                        continue
                    }

                    if (Test-IsBinaryOrSecretFile -FullPath $full -MaxBytes $maxBytes) {
                        if ($fileMap.ContainsKey($rel)) {
                            $fileMap.Remove($rel)
                            $stats.deleted++
                        }
                        $stats.skipped_excluded++
                        continue
                    }

                    $sha = Get-FileSha256 -FullPath $full
                    $size = (Get-Item -LiteralPath $full).Length
                    $ext = [System.IO.Path]::GetExtension($rel).ToLowerInvariant()
                    $st = if ($untrackedSet.Contains($rel)) { 'untracked' } else { 'tracked' }

                    if ($fileMap.ContainsKey($rel)) {
                        $old = $fileMap[$rel]
                        if ($old.sha256 -eq $sha -and [long]$old.size_bytes -eq $size -and $old.status -eq $st) {
                            $stats.unchanged++
                        } else {
                            $fileMap[$rel] = [ordered]@{
                                sha256       = $sha
                                size_bytes   = [long]$size
                                extension    = $ext
                                status       = $st
                                last_indexed = $nowIso
                            }
                            $stats.modified++
                        }
                    } else {
                        $fileMap[$rel] = [ordered]@{
                            sha256       = $sha
                            size_bytes   = [long]$size
                            extension    = $ext
                            status       = $st
                            last_indexed = $nowIso
                        }
                        $stats.added++
                    }
                }
            }

            # Prune any previously indexed files that were deleted outside git diff (e.g. deleted untracked files)
            # and count remaining unchanged entries
            $allKeys = @($fileMap.Keys)
            foreach ($k in $allKeys) {
                if (-not $touched.Contains($k)) {
                    $full = Join-Path $TargetPath ($k -replace '/', '\')
                    if (-not (Test-Path -LiteralPath $full -PathType Leaf)) {
                        $fileMap.Remove($k)
                        $stats.deleted++
                    } else {
                        $stats.unchanged++
                    }
                }
            }
        }
    } else {
        # Non-Git fallback mode (SHA256)
        $seen = New-Object 'System.Collections.Generic.HashSet[string]' ([System.StringComparer]::OrdinalIgnoreCase)
        $allFiles = @(Get-ChildItem -LiteralPath $TargetPath -File -Recurse -Force -ErrorAction SilentlyContinue)

        foreach ($f in $allFiles) {
            $rel = Normalize-RelPath -RelPath ($f.FullName.Substring($TargetPath.Length).TrimStart('\', '/'))
            if (Test-IsExcludedPath -RelPath $rel) {
                $stats.skipped_excluded++
                continue
            }
            if (Test-IsBinaryOrSecretFile -FullPath $f.FullName -MaxBytes $maxBytes) {
                $stats.skipped_excluded++
                continue
            }

            [void]$seen.Add($rel)
            $sha = Get-FileSha256 -FullPath $f.FullName
            $size = $f.Length
            $ext = $f.Extension.ToLowerInvariant()

            if ($fileMap.ContainsKey($rel)) {
                $old = $fileMap[$rel]
                if ($old.sha256 -eq $sha -and [long]$old.size_bytes -eq $size) {
                    $stats.unchanged++
                } else {
                    $fileMap[$rel] = [ordered]@{
                        sha256       = $sha
                        size_bytes   = [long]$size
                        extension    = $ext
                        status       = 'sha256-tracked'
                        last_indexed = $nowIso
                    }
                    $stats.modified++
                }
            } else {
                $fileMap[$rel] = [ordered]@{
                    sha256       = $sha
                    size_bytes   = [long]$size
                    extension    = $ext
                    status       = 'sha256-tracked'
                    last_indexed = $nowIso
                }
                $stats.added++
            }
        }

        $existingKeys = @($fileMap.Keys)
        foreach ($k in $existingKeys) {
            if (-not $seen.Contains($k)) {
                $fileMap.Remove($k)
                $stats.deleted++
            }
        }
    }

    # 5. Build deterministic sorted output
    $sortedFiles = [ordered]@{}
    foreach ($k in ($fileMap.Keys | Sort-Object)) {
        $sortedFiles[$k] = $fileMap[$k]
    }

    $indexObj = [ordered]@{
        schema_version              = 1
        generated_at                = $nowIso
        root                        = $TargetPath
        mode                        = $(if ($isGit) { 'git' } else { 'sha256-fallback' })
        gravitas_repo_index_ref     = $gravitasRef
        gravitas_repo_index_version = $gravitasVersion
        file_count                  = $sortedFiles.Count
        files                       = $sortedFiles
    }

    $stateObj = [ordered]@{
        schema_version       = 1
        mode                 = $(if ($isGit) { 'git' } else { 'sha256-fallback' })
        last_commit          = $currentHead
        last_run_at          = $nowIso
        last_status          = 'completed'
        recovered_from_crash = $recoveredFromCrash
        stats                = $stats
    }

    if ($DryRun) {
        Write-Host "[DRY-RUN] Mode: $($stateObj.mode) | Files: $($sortedFiles.Count) | Added: $($stats.added) | Modified: $($stats.modified) | Renamed: $($stats.renamed) | Deleted: $($stats.deleted) | Unchanged: $($stats.unchanged) | Excluded: $($stats.skipped_excluded)" -ForegroundColor Cyan
        exit 0
    }

    # 6. Transactional write (.tmp -> validate JSON -> atomic move)
    $indexJson = $indexObj | ConvertTo-Json -Depth 10
    $stateJson = $stateObj | ConvertTo-Json -Depth 6

    Write-Utf8NoBom -Path $indexTmp -Content $indexJson
    Write-Utf8NoBom -Path $stateTmp -Content $stateJson

    $null = Get-Content -LiteralPath $indexTmp -Raw -Encoding UTF8 | ConvertFrom-Json
    $null = Get-Content -LiteralPath $stateTmp -Raw -Encoding UTF8 | ConvertFrom-Json

    Move-Item -LiteralPath $indexTmp -Destination $indexPath -Force
    Move-Item -LiteralPath $stateTmp -Destination $statePath -Force

    Write-Host "[PASS] Indexed $($sortedFiles.Count) file(s) ($($stateObj.mode)) | +$($stats.added) ~$($stats.modified) R$($stats.renamed) -$($stats.deleted) =$($stats.unchanged) (excluded: $($stats.skipped_excluded), recovered: $recoveredFromCrash)" -ForegroundColor Green
    exit 0
} finally {
    if ($lockAcquired -and (Test-Path -LiteralPath $lockPath -PathType Leaf)) {
        Remove-Item -LiteralPath $lockPath -Force -ErrorAction SilentlyContinue
    }
}
