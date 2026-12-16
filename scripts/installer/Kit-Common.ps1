<#
.SYNOPSIS
    Shared runtime library for Antigravity-Engineering-Kit portable installer.
.DESCRIPTION
    Dependency-free Windows PowerShell 5.1 library providing path normalization,
    canonical containment, reparse-point detection, SHA256 hashing, StrictMode-safe
    JSON access, atomic UTF-8 no-BOM writes, exclusive locking, manifest and
    profile registry validation, deterministic topological dependency resolution,
    backup/restore, and transaction journaling.
#>

Set-StrictMode -Version Latest

function Test-KitUnsafePathInput {
    [CmdletBinding()]
    param(
        [AllowEmptyString()]
        [string]$Path
    )

    if ([string]::IsNullOrWhiteSpace($Path)) { return $true }
    if ($Path.IndexOf([char]0) -ge 0) { return $true }
    if ($Path.StartsWith('\\') -or $Path.StartsWith('//')) { return $true }

    # Reject drive-relative paths like "C:foo" (colon at index 1 not followed by \ or /)
    if ($Path.Length -ge 2 -and $Path[1] -eq ':') {
        if ($Path.Length -lt 3 -or ($Path[2] -ne '\' -and $Path[2] -ne '/')) {
            return $true
        }
        # Reject alternate data streams (any colon after drive prefix)
        if ($Path.Substring(2).IndexOf(':') -ge 0) {
            return $true
        }
    } else {
        # No drive prefix: any colon indicates ADS or drive-relative/scheme
        if ($Path.IndexOf(':') -ge 0) {
            return $true
        }
    }

    return $false
}

function Get-KitCanonicalPath {
    [CmdletBinding()]
    param(
        [Parameter(Mandatory = $true)]
        [string]$Path
    )

    if (Test-KitUnsafePathInput -Path $Path) {
        throw "Unsafe path input rejected: '$Path'"
    }

    $full = [System.IO.Path]::GetFullPath($Path)
    $root = [System.IO.Path]::GetPathRoot($full)
    if ($full.Length -gt $root.Length) {
        $full = $full.TrimEnd('\', '/')
    }
    return $full
}

function Test-KitPathContainment {
    [CmdletBinding()]
    param(
        [Parameter(Mandatory = $true)]
        [string]$RootPath,
        [Parameter(Mandatory = $true)]
        [string]$ChildPath,
        [switch]$AllowEqual
    )

    $canonRoot = Get-KitCanonicalPath -Path $RootPath
    $canonChild = Get-KitCanonicalPath -Path $ChildPath

    if ([string]::Equals($canonRoot, $canonChild, [System.StringComparison]::OrdinalIgnoreCase)) {
        return [bool]$AllowEqual
    }

    $prefix = $canonRoot
    if (-not $prefix.EndsWith('\')) {
        $prefix = $prefix + '\'
    }

    return $canonChild.StartsWith($prefix, [System.StringComparison]::OrdinalIgnoreCase)
}

function Assert-KitSafeRelativePath {
    [CmdletBinding()]
    param(
        [Parameter(Mandatory = $true)]
        [string]$RelativePath
    )

    if (Test-KitUnsafePathInput -Path $RelativePath) {
        throw "Unsafe relative path rejected: '$RelativePath'"
    }
    if ($RelativePath.StartsWith('\') -or $RelativePath.StartsWith('/')) {
        throw "Absolute-like relative path rejected: '$RelativePath'"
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

function Test-KitSensitivePath {
    [CmdletBinding()]
    param(
        [Parameter(Mandatory = $true)]
        [string]$RelativePath
    )

    $norm = ($RelativePath -replace '\\', '/').ToLowerInvariant()
    $leaf = [System.IO.Path]::GetFileName($norm)

    if ($leaf -like '.env*') { return $true }
    if ($leaf -like '*.pem' -or $leaf -like '*.key' -or $leaf -like '*.pfx' -or $leaf -like '*.p12') { return $true }
    if ($leaf -like 'id_rsa*' -or $leaf -like 'id_ed25519*') { return $true }
    if ($leaf -eq 'mcp_config.json') { return $true }
    if ($leaf -like '*credentials*' -or $leaf -like '*secret*') { return $true }
    return $false
}

function Test-KitReparsePointPath {
    [CmdletBinding()]
    param(
        [Parameter(Mandatory = $true)]
        [string]$Path
    )

    $canon = Get-KitCanonicalPath -Path $Path
    $root = [System.IO.Path]::GetPathRoot($canon)
    $rest = $canon.Substring($root.Length)

    if ([System.IO.Directory]::Exists($root)) {
        $rootAttr = [System.IO.File]::GetAttributes($root)
        if (($rootAttr -band [System.IO.FileAttributes]::ReparsePoint) -ne 0) {
            return $true
        }
    }

    if ([string]::IsNullOrEmpty($rest)) {
        return $false
    }

    $current = $root.TrimEnd('\')
    $segments = $rest -split '\\'
    foreach ($seg in $segments) {
        if ([string]::IsNullOrEmpty($seg)) { continue }
        $current = $current + '\' + $seg
        if ([System.IO.Directory]::Exists($current) -or [System.IO.File]::Exists($current)) {
            $attr = [System.IO.File]::GetAttributes($current)
            if (($attr -band [System.IO.FileAttributes]::ReparsePoint) -ne 0) {
                return $true
            }
        }
    }

    return $false
}

function Assert-KitValidTargetRoot {
    [CmdletBinding()]
    param(
        [Parameter(Mandatory = $true)]
        [string]$TargetPath,
        [string]$SourceRoot = ''
    )

    if (Test-KitUnsafePathInput -Path $TargetPath) {
        throw "Unsafe TargetPath rejected: '$TargetPath'"
    }

    # Reject explicit .. segments even if they resolve inside something
    $rawParts = ($TargetPath -replace '/', '\') -split '\\'
    foreach ($part in $rawParts) {
        if ($part -eq '..') {
            throw "Path traversal segment '..' rejected in TargetPath: '$TargetPath'"
        }
    }

    $canonTarget = Get-KitCanonicalPath -Path $TargetPath

    if (Test-KitReparsePointPath -Path $canonTarget) {
        throw "Reparse point (junction or symlink) detected in TargetPath: '$canonTarget'"
    }

    if (-not [string]::IsNullOrWhiteSpace($SourceRoot)) {
        $canonSource = Get-KitCanonicalPath -Path $SourceRoot
        if (Test-KitPathContainment -RootPath $canonSource -ChildPath $canonTarget -AllowEqual) {
            throw "Self-targeting rejected: TargetPath '$canonTarget' cannot be the source kit repository or inside it ('$canonSource')."
        }
    }

    $userProfile = [Environment]::GetFolderPath('UserProfile')
    if (-not [string]::IsNullOrWhiteSpace($userProfile)) {
        $canonProfile = Get-KitCanonicalPath -Path $userProfile
        if ([string]::Equals($canonTarget, $canonProfile, [System.StringComparison]::OrdinalIgnoreCase)) {
            throw "TargetPath cannot be the user profile directory: '$canonProfile'"
        }

        $globalGemini = Join-Path $canonProfile '.gemini'
        if (Test-KitPathContainment -RootPath $globalGemini -ChildPath $canonTarget -AllowEqual) {
            throw "TargetPath cannot be or reside inside global .gemini directory: '$globalGemini'"
        }

        $globalAgents = Join-Path $canonProfile '.agents'
        if (Test-KitPathContainment -RootPath $globalAgents -ChildPath $canonTarget -AllowEqual) {
            throw "TargetPath cannot be or reside inside global .agents directory: '$globalAgents'"
        }
    }

    return $canonTarget
}

function Get-KitFileSha256 {
    [CmdletBinding()]
    param(
        [Parameter(Mandatory = $true)]
        [string]$Path
    )

    $sha = [System.Security.Cryptography.SHA256]::Create()
    $stream = [System.IO.File]::OpenRead($Path)
    try {
        $hashBytes = $sha.ComputeHash($stream)
        return ([System.BitConverter]::ToString($hashBytes) -replace '-', '').ToUpperInvariant()
    } finally {
        $stream.Dispose()
        $sha.Dispose()
    }
}

function Get-KitJsonProperty {
    [CmdletBinding()]
    param(
        [AllowNull()]
        $Object,
        [Parameter(Mandatory = $true)]
        [string]$Name,
        $DefaultValue = $null
    )

    if ($null -eq $Object) { return $DefaultValue }

    if ($Object -is [System.Collections.IDictionary]) {
        if ($Object.Contains($Name)) { return $Object[$Name] }
        return $DefaultValue
    }

    $prop = $Object.PSObject.Properties[$Name]
    if ($null -ne $prop) {
        return $prop.Value
    }

    return $DefaultValue
}

function ConvertFrom-KitJson {
    [CmdletBinding()]
    param(
        [Parameter(Mandatory = $true)]
        [string]$Path
    )

    $raw = [System.IO.File]::ReadAllText($Path, (New-Object System.Text.UTF8Encoding($false)))
    return ($raw | ConvertFrom-Json)
}

function Write-KitUtf8NoBomFile {
    [CmdletBinding()]
    param(
        [Parameter(Mandatory = $true)]
        [string]$Path,
        [Parameter(Mandatory = $true)]
        [AllowEmptyString()]
        [string]$Content
    )

    $canonPath = Get-KitCanonicalPath -Path $Path
    $parent = [System.IO.Path]::GetDirectoryName($canonPath)
    if (Test-KitReparsePointPath -Path $parent) {
        throw "Refusing write under reparse-point parent: '$parent'"
    }
    if (-not [System.IO.Directory]::Exists($parent)) {
        [System.IO.Directory]::CreateDirectory($parent) | Out-Null
    }
    if ([System.IO.File]::Exists($canonPath)) {
        $attr = [System.IO.File]::GetAttributes($canonPath)
        if (($attr -band [System.IO.FileAttributes]::ReparsePoint) -ne 0) {
            throw "Refusing write to reparse-point file: '$canonPath'"
        }
    }

    $tmpPath = Join-Path $parent ('.tmp-' + [Guid]::NewGuid().ToString('N') + '.tmp')
    $bakPath = Join-Path $parent ('.bak-' + [Guid]::NewGuid().ToString('N') + '.tmp')
    $utf8NoBom = New-Object System.Text.UTF8Encoding($false)
    try {
        [System.IO.File]::WriteAllText($tmpPath, $Content, $utf8NoBom)
        if ([System.IO.File]::Exists($canonPath)) {
            [System.IO.File]::Replace($tmpPath, $canonPath, $bakPath)
        } else {
            [System.IO.File]::Move($tmpPath, $canonPath)
        }
    } finally {
        if ([System.IO.File]::Exists($tmpPath)) {
            [System.IO.File]::Delete($tmpPath)
        }
        if ([System.IO.File]::Exists($bakPath)) {
            [System.IO.File]::Delete($bakPath)
        }
    }
}

function Copy-KitFileAtomic {
    [CmdletBinding()]
    param(
        [Parameter(Mandatory = $true)]
        [string]$SourcePath,
        [Parameter(Mandatory = $true)]
        [string]$DestinationPath
    )

    $canonDest = Get-KitCanonicalPath -Path $DestinationPath
    $parent = [System.IO.Path]::GetDirectoryName($canonDest)
    if (Test-KitReparsePointPath -Path $parent) {
        throw "Refusing copy under reparse-point parent: '$parent'"
    }
    if (-not [System.IO.Directory]::Exists($parent)) {
        [System.IO.Directory]::CreateDirectory($parent) | Out-Null
    }
    if ([System.IO.File]::Exists($canonDest)) {
        $attr = [System.IO.File]::GetAttributes($canonDest)
        if (($attr -band [System.IO.FileAttributes]::ReparsePoint) -ne 0) {
            throw "Refusing overwrite of reparse-point file: '$canonDest'"
        }
    }

    $srcHash = Get-KitFileSha256 -Path $SourcePath
    $tmpPath = Join-Path $parent ('.tmp-' + [Guid]::NewGuid().ToString('N') + '.tmp')
    $bakPath = Join-Path $parent ('.bak-' + [Guid]::NewGuid().ToString('N') + '.tmp')
    try {
        [System.IO.File]::Copy($SourcePath, $tmpPath, $true)
        $tmpHash = Get-KitFileSha256 -Path $tmpPath
        if ($tmpHash -ne $srcHash) {
            throw "Atomic copy hash mismatch for '$canonDest'"
        }
        if ([System.IO.File]::Exists($canonDest)) {
            [System.IO.File]::Replace($tmpPath, $canonDest, $bakPath)
        } else {
            [System.IO.File]::Move($tmpPath, $canonDest)
        }
    } finally {
        if ([System.IO.File]::Exists($tmpPath)) {
            [System.IO.File]::Delete($tmpPath)
        }
        if ([System.IO.File]::Exists($bakPath)) {
            [System.IO.File]::Delete($bakPath)
        }
    }
}

function Enter-KitInstallLock {
    [CmdletBinding()]
    param(
        [Parameter(Mandatory = $true)]
        [string]$TargetRoot,
        [string]$Operation = 'install'
    )

    $engDir = Join-Path $TargetRoot '.engineering'
    if (Test-KitReparsePointPath -Path $engDir) {
        throw "Reparse point detected at '$engDir'"
    }
    if (-not [System.IO.Directory]::Exists($engDir)) {
        [System.IO.Directory]::CreateDirectory($engDir) | Out-Null
    }

    $lockPath = Join-Path $engDir '.kit-install.lock'
    $payload = @{
        pid        = $PID
        operation  = $Operation
        created_at = [DateTime]::UtcNow.ToString('o')
    } | ConvertTo-Json -Compress

    $fs = $null
    try {
        $fs = [System.IO.File]::Open($lockPath, [System.IO.FileMode]::CreateNew, [System.IO.FileAccess]::Write, [System.IO.FileShare]::None)
        $bytes = (New-Object System.Text.UTF8Encoding($false)).GetBytes($payload)
        $fs.Write($bytes, 0, $bytes.Length)
    } catch [System.IO.IOException] {
        throw "Installation lock already exists at '$lockPath'. Another operation may be in progress."
    } finally {
        if ($null -ne $fs) {
            $fs.Dispose()
        }
    }

    return $lockPath
}

function Exit-KitInstallLock {
    [CmdletBinding()]
    param(
        [AllowEmptyString()]
        [string]$LockPath
    )

    if ([string]::IsNullOrWhiteSpace($LockPath)) { return }
    if ([System.IO.File]::Exists($LockPath)) {
        [System.IO.File]::Delete($LockPath)
    }
}

function Get-KitManifest {
    [CmdletBinding()]
    param(
        [Parameter(Mandatory = $true)]
        [string]$SourceRoot
    )

    $manifestPath = Join-Path $SourceRoot 'MANIFEST.yaml'
    if (-not [System.IO.File]::Exists($manifestPath)) {
        throw "MANIFEST.yaml not found at '$manifestPath'"
    }

    $lines = [System.IO.File]::ReadAllLines($manifestPath, [System.Text.Encoding]::UTF8)
    $version = ''
    $phase = ''
    $ownedPaths = New-Object System.Collections.Generic.List[string]
    $protectedPaths = New-Object System.Collections.Generic.List[string]
    $seen = @{}
    $section = ''

    foreach ($line in $lines) {
        if ($line -match "`t") {
            throw "MANIFEST.yaml contains invalid tab characters."
        }
        if ($line -match '^\s*version:\s*(.+)$' -and [string]::IsNullOrWhiteSpace($version)) {
            $version = $Matches[1].Trim().Trim('"').Trim("'")
        } elseif ($line -match '^\s*phase:\s*(.+)$' -and [string]::IsNullOrWhiteSpace($phase)) {
            $phase = $Matches[1].Trim().Trim('"').Trim("'")
        } elseif ($line -match '^protected_paths:\s*$') {
            $section = 'protected'
        } elseif ($line -match '^owned_files:\s*$') {
            $section = 'owned'
        } elseif ($section -eq 'protected' -and $line -match '^\s*-\s*(.+)$') {
            $pp = $Matches[1].Trim().Trim('"').Trim("'")
            $protectedPaths.Add($pp) | Out-Null
        } elseif ($section -eq 'owned' -and $line -match '^\s*-\s*path:\s*(.+)$') {
            $rawRel = $Matches[1].Trim().Trim('"').Trim("'")
            $normRel = Assert-KitSafeRelativePath -RelativePath $rawRel
            if ($seen.ContainsKey($normRel)) {
                throw "Duplicate path in MANIFEST.yaml: '$normRel'"
            }
            $seen[$normRel] = $true

            $fullSrc = Join-Path $SourceRoot ($normRel -replace '/', '\')
            if (-not (Test-KitPathContainment -RootPath $SourceRoot -ChildPath $fullSrc)) {
                throw "MANIFEST.yaml path escapes source root: '$normRel'"
            }
            if (-not [System.IO.File]::Exists($fullSrc)) {
                throw "MANIFEST.yaml references missing file: '$normRel'"
            }
            $ownedPaths.Add($normRel) | Out-Null
        }
    }

    if ([string]::IsNullOrWhiteSpace($version)) {
        throw "MANIFEST.yaml missing kit.version"
    }
    if ($ownedPaths.Count -eq 0) {
        throw "MANIFEST.yaml contains zero owned_files"
    }

    return [PSCustomObject]@{
        Version        = $version
        Phase          = $phase
        ProtectedPaths = @($protectedPaths.ToArray())
        OwnedPaths     = @($ownedPaths.ToArray())
    }
}

function Get-KitProfileRegistry {
    [CmdletBinding()]
    param(
        [Parameter(Mandatory = $true)]
        [string]$SourceRoot,
        [switch]$SkipManifestParity
    )

    $regPath = Join-Path $SourceRoot 'scripts\installer\kit-profiles.json'
    if (-not [System.IO.File]::Exists($regPath)) {
        throw "Profile registry not found at '$regPath'"
    }

    $reg = ConvertFrom-KitJson -Path $regPath
    $regVersion = [string](Get-KitJsonProperty -Object $reg -Name 'kit_version' -DefaultValue '')
    $profilesObj = Get-KitJsonProperty -Object $reg -Name 'profiles'
    $bundlesObj = Get-KitJsonProperty -Object $reg -Name 'bundles'
    $kitOnlyRaw = @(Get-KitJsonProperty -Object $reg -Name 'kit_only_files' -DefaultValue @())

    if ($null -eq $profilesObj) {
        throw "Profile registry missing 'profiles' object."
    }

    $profileMap = @{}
    $allAccounted = @{}
    $orderedIds = New-Object System.Collections.Generic.List[string]

    foreach ($prop in $profilesObj.PSObject.Properties) {
        $profileId = $prop.Name
        $pDef = $prop.Value
        $orderedIds.Add($profileId) | Out-Null

        $deps = @(Get-KitJsonProperty -Object $pDef -Name 'depends_on' -DefaultValue @())
        $files = @(Get-KitJsonProperty -Object $pDef -Name 'files' -DefaultValue @())
        $cleanFiles = New-Object System.Collections.Generic.List[string]

        foreach ($f in $files) {
            $rel = Assert-KitSafeRelativePath -RelativePath ([string]$f)
            if ($rel.StartsWith('project-context/', [System.StringComparison]::OrdinalIgnoreCase) -or $rel.StartsWith('.gravitas/', [System.StringComparison]::OrdinalIgnoreCase)) {
                throw "Protected path '$rel' is forbidden in profile '$profileId'."
            }
            if ($allAccounted.ContainsKey($rel)) {
                throw "Duplicate file assignment '$rel' across profiles ('$($allAccounted[$rel])' and '$profileId')."
            }
            $allAccounted[$rel] = "profile:$profileId"
            $cleanFiles.Add($rel) | Out-Null
        }

        $profileMap[$profileId] = [PSCustomObject]@{
            Id          = $profileId
            DependsOn   = @($deps | ForEach-Object { [string]$_ })
            Files       = @($cleanFiles.ToArray())
            Description = [string](Get-KitJsonProperty -Object $pDef -Name 'description' -DefaultValue '')
        }
    }

    # Validate dependency references and check for cycles
    foreach ($profileId in $orderedIds) {
        foreach ($dep in $profileMap[$profileId].DependsOn) {
            if (-not $profileMap.ContainsKey($dep)) {
                throw "Profile '$profileId' depends on unknown profile '$dep'."
            }
        }
    }
    $null = Resolve-KitProfiles -Registry ([PSCustomObject]@{ Profiles = $profileMap; OrderedIds = @($orderedIds.ToArray()); Bundles = $bundlesObj }) -RequestedProfiles @($orderedIds.ToArray()) -ResolveDependencies

    $kitOnlyList = New-Object System.Collections.Generic.List[string]
    foreach ($kf in $kitOnlyRaw) {
        $rel = Assert-KitSafeRelativePath -RelativePath ([string]$kf)
        if ($allAccounted.ContainsKey($rel)) {
            throw "Duplicate file assignment '$rel' in kit_only_files (already in $($allAccounted[$rel]))."
        }
        $allAccounted[$rel] = 'kit_only_files'
        $kitOnlyList.Add($rel) | Out-Null
    }

    if (-not $SkipManifestParity) {
        $versionFile = Join-Path $SourceRoot 'VERSION'
        if (-not [System.IO.File]::Exists($versionFile)) {
            throw "VERSION file not found at '$versionFile'"
        }
        $verText = ([System.IO.File]::ReadAllText($versionFile, [System.Text.Encoding]::UTF8)).Trim()
        $manifest = Get-KitManifest -SourceRoot $SourceRoot

        if ($regVersion -ne $verText -or $regVersion -ne $manifest.Version) {
            throw "Version parity mismatch: VERSION='$verText', MANIFEST='$($manifest.Version)', kit-profiles.json='$regVersion'."
        }

        foreach ($mPath in $manifest.OwnedPaths) {
            if (-not $allAccounted.ContainsKey($mPath)) {
                throw "MANIFEST.yaml path '$mPath' is not accounted for in kit-profiles.json."
            }
        }
        foreach ($rPath in $allAccounted.Keys) {
            if ($manifest.OwnedPaths -notcontains $rPath) {
                throw "kit-profiles.json path '$rPath' is not present in MANIFEST.yaml."
            }
        }
    }

    return [PSCustomObject]@{
        Version      = $regVersion
        Profiles     = $profileMap
        OrderedIds   = @($orderedIds.ToArray())
        Bundles      = $bundlesObj
        KitOnlyFiles = @($kitOnlyList.ToArray())
        Raw          = $reg
    }
}

function Resolve-KitProfiles {
    [CmdletBinding()]
    param(
        [Parameter(Mandatory = $true)]
        $Registry,
        [Parameter(Mandatory = $true)]
        [string[]]$RequestedProfiles,
        [switch]$ResolveDependencies,
        [string[]]$AlreadyInstalledProfiles = @()
    )

    $expanded = New-Object System.Collections.Generic.List[string]
    $bundles = $Registry.Bundles

    foreach ($reqRaw in $RequestedProfiles) {
        if ([string]::IsNullOrWhiteSpace($reqRaw)) { continue }
        foreach ($req in ($reqRaw -split ',')) {
            if ([string]::IsNullOrWhiteSpace($req)) { continue }
            $id = $req.Trim()
            $bundleMembers = $null
            if ($null -ne $bundles) {
                $bundleMembers = Get-KitJsonProperty -Object $bundles -Name $id
            }
            if ($null -ne $bundleMembers) {
                foreach ($bm in @($bundleMembers)) {
                    $bId = [string]$bm
                    if (-not $Registry.Profiles.ContainsKey($bId)) {
                        throw "Bundle '$id' references unknown profile '$bId'."
                    }
                    if ($expanded -notcontains $bId) { $expanded.Add($bId) | Out-Null }
                }
            } else {
                if (-not $Registry.Profiles.ContainsKey($id)) {
                    throw "Unknown profile ID: '$id'"
                }
                if ($expanded -notcontains $id) { $expanded.Add($id) | Out-Null }
            }
        }
    }

    if ($expanded.Count -eq 0) {
        throw "No valid profiles selected."
    }

    # Verify dependency availability if -ResolveDependencies is not set
    if (-not $ResolveDependencies) {
        $available = @{}
        foreach ($p in $expanded) { $available[$p] = $true }
        foreach ($p in $AlreadyInstalledProfiles) { $available[$p] = $true }

        $missingDeps = New-Object System.Collections.Generic.List[string]
        foreach ($p in $expanded) {
            foreach ($dep in $Registry.Profiles[$p].DependsOn) {
                if (-not $available.ContainsKey($dep)) {
                    $missingDeps.Add("$p -> $dep") | Out-Null
                }
            }
        }
        if ($missingDeps.Count -gt 0) {
            throw ("Missing required profile dependencies: " + ($missingDeps -join ', ') + ". Re-run with -ResolveDependencies to include them.")
        }
    }

    # Deterministic DFS topological sort with cycle detection
    $state = @{}
    $sorted = New-Object System.Collections.Generic.List[string]
    $visitStack = New-Object System.Collections.Generic.List[string]

    function Visit-ProfileNode {
        param([string]$NodeId)
        if ($state.ContainsKey($NodeId)) {
            if ($state[$NodeId] -eq 'visiting') {
                throw "Dependency cycle detected involving profile '$NodeId'."
            }
            return
        }
        $state[$NodeId] = 'visiting'
        $visitStack.Add($NodeId) | Out-Null
        $deps = @($Registry.Profiles[$NodeId].DependsOn | Sort-Object)
        foreach ($dep in $deps) {
            if (-not $Registry.Profiles.ContainsKey($dep)) {
                throw "Unknown dependency '$dep' referenced by '$NodeId'."
            }
            if ($ResolveDependencies -or ($expanded -contains $dep)) {
                Visit-ProfileNode -NodeId $dep
            }
        }
        $state[$NodeId] = 'visited'
        $sorted.Add($NodeId) | Out-Null
    }

    foreach ($p in $expanded) {
        Visit-ProfileNode -NodeId $p
    }

    return @($sorted.ToArray())
}

function Compare-KitSemVer {
    [CmdletBinding()]
    param(
        [Parameter(Mandatory = $true)]
        [string]$Left,
        [Parameter(Mandatory = $true)]
        [string]$Right
    )

    $lParts = $Left.Trim() -split '\.'
    $rParts = $Right.Trim() -split '\.'
    for ($i = 0; $i -lt 3; $i++) {
        $lv = if ($i -lt $lParts.Count) { [int]$lParts[$i] } else { 0 }
        $rv = if ($i -lt $rParts.Count) { [int]$rParts[$i] } else { 0 }
        if ($lv -lt $rv) { return -1 }
        if ($lv -gt $rv) { return 1 }
    }
    return 0
}

function New-KitBackup {
    [CmdletBinding()]
    param(
        [Parameter(Mandatory = $true)]
        [string]$TargetRoot,
        [Parameter(Mandatory = $true)]
        [AllowEmptyCollection()]
        [string[]]$RelativePaths,
        [string]$Reason = 'install'
    )

    $backupId = [DateTime]::UtcNow.ToString('yyyyMMddTHHmmssZ') + '-' + ([Guid]::NewGuid().ToString('N').Substring(0, 8))
    $backupsRoot = Join-Path $TargetRoot '.engineering\.kit-backups'
    $backupDir = Join-Path $backupsRoot $backupId
    $filesDir = Join-Path $backupDir 'files'
    [System.IO.Directory]::CreateDirectory($filesDir) | Out-Null

    $entries = New-Object System.Collections.Generic.List[object]
    foreach ($rawRel in $RelativePaths) {
        $rel = Assert-KitSafeRelativePath -RelativePath $rawRel
        if (Test-KitSensitivePath -RelativePath $rel) { continue }

        $targetFile = Join-Path $TargetRoot ($rel -replace '/', '\')
        if ([System.IO.File]::Exists($targetFile)) {
            $destFile = Join-Path $filesDir ($rel -replace '/', '\')
            Copy-KitFileAtomic -SourcePath $targetFile -DestinationPath $destFile
            $fi = New-Object System.IO.FileInfo($targetFile)
            $entries.Add([PSCustomObject]@{
                path    = $rel
                existed = $true
                sha256  = (Get-KitFileSha256 -Path $targetFile)
                size    = $fi.Length
            }) | Out-Null
        } else {
            $entries.Add([PSCustomObject]@{
                path    = $rel
                existed = $false
                sha256  = ''
                size    = 0
            }) | Out-Null
        }
    }

    $manifest = [PSCustomObject]@{
        schema_version = '1.0'
        backup_id      = $backupId
        created_at     = [DateTime]::UtcNow.ToString('o')
        reason         = $Reason
        entries        = @($entries.ToArray())
    }
    $manifestPath = Join-Path $backupDir 'backup-manifest.json'
    Write-KitUtf8NoBomFile -Path $manifestPath -Content ($manifest | ConvertTo-Json -Depth 6)

    return [PSCustomObject]@{
        BackupId     = $backupId
        BackupDir    = $backupDir
        ManifestPath = $manifestPath
        EntryCount   = $entries.Count
    }
}

function Test-KitBackupIntegrity {
    [CmdletBinding()]
    param(
        [Parameter(Mandatory = $true)]
        [string]$TargetRoot,
        [Parameter(Mandatory = $true)]
        [string]$BackupId
    )

    if ($BackupId -notmatch '^[A-Za-z0-9._-]+$') {
        return [PSCustomObject]@{ Valid = $false; Reason = "Invalid backup ID format: '$BackupId'" }
    }

    $backupDir = Join-Path $TargetRoot (".engineering\.kit-backups\" + $BackupId)
    $manifestPath = Join-Path $backupDir 'backup-manifest.json'
    if (-not [System.IO.File]::Exists($manifestPath)) {
        return [PSCustomObject]@{ Valid = $false; Reason = "Backup manifest missing: '$manifestPath'" }
    }

    try {
        $manifest = ConvertFrom-KitJson -Path $manifestPath
    } catch {
        return [PSCustomObject]@{ Valid = $false; Reason = "Backup manifest is corrupted JSON: $($_.Exception.Message)" }
    }

    $entries = @(Get-KitJsonProperty -Object $manifest -Name 'entries' -DefaultValue @())
    foreach ($entry in $entries) {
        $rel = Assert-KitSafeRelativePath -RelativePath ([string](Get-KitJsonProperty -Object $entry -Name 'path'))
        $existed = [bool](Get-KitJsonProperty -Object $entry -Name 'existed' -DefaultValue $false)
        if ($existed) {
            $backedFile = Join-Path $backupDir ("files\" + ($rel -replace '/', '\'))
            if (-not [System.IO.File]::Exists($backedFile)) {
                return [PSCustomObject]@{ Valid = $false; Reason = "Backed-up file missing: '$rel'" }
            }
            $expectedHash = [string](Get-KitJsonProperty -Object $entry -Name 'sha256')
            $actualHash = Get-KitFileSha256 -Path $backedFile
            if ($actualHash -ne $expectedHash) {
                return [PSCustomObject]@{ Valid = $false; Reason = "Backup hash mismatch for '$rel'" }
            }
        }
    }

    return [PSCustomObject]@{ Valid = $true; Manifest = $manifest; BackupDir = $backupDir }
}

function Restore-KitBackup {
    [CmdletBinding()]
    param(
        [Parameter(Mandatory = $true)]
        [string]$TargetRoot,
        [Parameter(Mandatory = $true)]
        [string]$BackupId
    )

    $check = Test-KitBackupIntegrity -TargetRoot $TargetRoot -BackupId $BackupId
    if (-not $check.Valid) {
        throw "Backup integrity verification failed for '$BackupId': $($check.Reason)"
    }

    $manifest = $check.Manifest
    $backupDir = $check.BackupDir
    $entries = @(Get-KitJsonProperty -Object $manifest -Name 'entries' -DefaultValue @())
    $restored = 0
    $removed = 0

    foreach ($entry in $entries) {
        $rel = Assert-KitSafeRelativePath -RelativePath ([string](Get-KitJsonProperty -Object $entry -Name 'path'))
        $targetFile = Join-Path $TargetRoot ($rel -replace '/', '\')
        if (-not (Test-KitPathContainment -RootPath $TargetRoot -ChildPath $targetFile)) {
            throw "Restore path escapes target root: '$rel'"
        }

        $existed = [bool](Get-KitJsonProperty -Object $entry -Name 'existed' -DefaultValue $false)
        if ($existed) {
            $backedFile = Join-Path $backupDir ("files\" + ($rel -replace '/', '\'))
            Copy-KitFileAtomic -SourcePath $backedFile -DestinationPath $targetFile
            $restored++
        } else {
            if ([System.IO.File]::Exists($targetFile)) {
                [System.IO.File]::Delete($targetFile)
                $removed++
            }
        }
    }

    return [PSCustomObject]@{
        BackupId      = $BackupId
        RestoredCount = $restored
        RemovedCount  = $removed
    }
}

function Invoke-KitBackupPruning {
    [CmdletBinding()]
    param(
        [Parameter(Mandatory = $true)]
        [string]$TargetRoot,
        [int]$Retention = 5,
        [string[]]$ProtectedBackupIds = @()
    )

    if ($Retention -lt 1) { $Retention = 1 }
    $backupsRoot = Join-Path $TargetRoot '.engineering\.kit-backups'
    if (-not [System.IO.Directory]::Exists($backupsRoot)) { return 0 }

    $dirs = @(Get-ChildItem -Path $backupsRoot -Directory | Sort-Object Name -Descending)
    if ($dirs.Count -le $Retention) { return 0 }

    $pruned = 0
    for ($i = $Retention; $i -lt $dirs.Count; $i++) {
        $dir = $dirs[$i]
        if ($ProtectedBackupIds -contains $dir.Name) { continue }
        [System.IO.Directory]::Delete($dir.FullName, $true)
        $pruned++
    }
    return $pruned
}

function Write-KitTransactionJournal {
    [CmdletBinding()]
    param(
        [Parameter(Mandatory = $true)]
        [string]$TargetRoot,
        [Parameter(Mandatory = $true)]
        [string]$TransactionId,
        [Parameter(Mandatory = $true)]
        [ValidateSet('in_progress', 'validating', 'committed', 'rolled_back')]
        [string]$Status,
        [string]$BackupId = '',
        [string]$Operation = 'install',
        [string[]]$PlannedPaths = @()
    )

    $txPath = Join-Path $TargetRoot '.engineering\.kit-transaction.json'
    $obj = [PSCustomObject]@{
        schema_version = '1.0'
        transaction_id = $TransactionId
        operation      = $Operation
        status         = $Status
        backup_id      = $BackupId
        updated_at     = [DateTime]::UtcNow.ToString('o')
        planned_paths  = @($PlannedPaths)
    }
    Write-KitUtf8NoBomFile -Path $txPath -Content ($obj | ConvertTo-Json -Depth 5)
    return $txPath
}

function Get-KitTransactionJournal {
    [CmdletBinding()]
    param(
        [Parameter(Mandatory = $true)]
        [string]$TargetRoot
    )

    $txPath = Join-Path $TargetRoot '.engineering\.kit-transaction.json'
    if (-not [System.IO.File]::Exists($txPath)) { return $null }
    return (ConvertFrom-KitJson -Path $txPath)
}

function Get-KitTransactionState {
    [CmdletBinding()]
    param(
        [Parameter(Mandatory = $true)]
        [string]$TargetRoot
    )

    $txPath = Join-Path $TargetRoot '.engineering\.kit-transaction.json'
    if (-not [System.IO.File]::Exists($txPath)) {
        return [PSCustomObject]@{
            Exists       = $false
            IsValid      = $true
            IsIncomplete = $false
            Status       = ''
            Journal      = $null
            Error        = ''
        }
    }

    try {
        $tx = ConvertFrom-KitJson -Path $txPath
    } catch {
        return [PSCustomObject]@{
            Exists       = $true
            IsValid      = $false
            IsIncomplete = $true
            Status       = 'invalid'
            Journal      = $null
            Error        = "Corrupted transaction journal JSON: $($_.Exception.Message)"
        }
    }

    $status = [string](Get-KitJsonProperty -Object $tx -Name 'status' -DefaultValue '')
    $validStates = @('in_progress', 'validating', 'committed', 'rolled_back')
    if ($validStates -notcontains $status) {
        return [PSCustomObject]@{
            Exists       = $true
            IsValid      = $false
            IsIncomplete = $true
            Status       = $status
            Journal      = $tx
            Error        = "Unknown or missing transaction status: '$status'"
        }
    }

    $isIncomplete = ($status -in @('in_progress', 'validating'))
    return [PSCustomObject]@{
        Exists       = $true
        IsValid      = $true
        IsIncomplete = $isIncomplete
        Status       = $status
        Journal      = $tx
        Error        = ''
    }
}

function Remove-KitEmptyDirectories {
    [CmdletBinding()]
    param(
        [Parameter(Mandatory = $true)]
        [string]$TargetRoot,
        [Parameter(Mandatory = $true)]
        [AllowEmptyCollection()]
        [string[]]$CandidateFiles
    )

    $canonRoot = Get-KitCanonicalPath -Path $TargetRoot
    $dirsToCheck = New-Object System.Collections.Generic.HashSet[string]([System.StringComparer]::OrdinalIgnoreCase)

    foreach ($rel in $CandidateFiles) {
        $full = Join-Path $canonRoot ($rel -replace '/', '\')
        $dir = [System.IO.Path]::GetDirectoryName($full)
        while ($dir -and (Test-KitPathContainment -RootPath $canonRoot -ChildPath $dir)) {
            if ([string]::Equals($dir, $canonRoot, [System.StringComparison]::OrdinalIgnoreCase)) { break }
            if ($dir.EndsWith('\.engineering', [System.StringComparison]::OrdinalIgnoreCase)) { break }
            $dirsToCheck.Add($dir) | Out-Null
            $dir = [System.IO.Path]::GetDirectoryName($dir)
        }
    }

    $sorted = @($dirsToCheck | Sort-Object Length -Descending)
    foreach ($d in $sorted) {
        if ([System.IO.Directory]::Exists($d)) {
            if (Test-KitReparsePointPath -Path $d) { continue }
            $items = [System.IO.Directory]::GetFileSystemEntries($d)
            if ($items.Count -eq 0) {
                [System.IO.Directory]::Delete($d, $false)
            }
        }
    }
}

function Get-KitInstructionResolution {
    [CmdletBinding()]
    param(
        [Parameter(Mandatory = $true)]
        [string]$KitRoot,
        [Parameter(Mandatory = $true)]
        [string]$TargetPath,
        [switch]$WriteReferenceIfPreserved
    )

    if ((($TargetPath -replace '/', '\') -split '\\') -contains '..') {
        throw "Path traversal segment '..' rejected: '$TargetPath'"
    }
    if (Test-KitUnsafePathInput -Path $TargetPath) {
        throw "Unsafe TargetPath rejected: '$TargetPath'"
    }
    $targetCanon = Get-KitCanonicalPath -Path $TargetPath
    if (-not (Test-Path -LiteralPath $targetCanon -PathType Container)) {
        return [PSCustomObject]@{
            target_path            = $targetCanon
            gemini_exists          = $false
            agents_exists          = $false
            kit_managed            = $false
            hash_matches_kit       = $false
            hash_matches_installed = $false
            status                 = 'BLOCKED'
            recommendation         = 'Target directory does not exist.'
            reference_file         = ''
        }
    }

    $kitGemini = Join-Path $KitRoot 'GEMINI.md'
    $kitHash = if (Test-Path -LiteralPath $kitGemini -PathType Leaf) { Get-KitFileSha256 -Path $kitGemini } else { '' }
    $targetGemini = Join-Path $targetCanon 'GEMINI.md'
    $targetAgents = Join-Path $targetCanon 'AGENTS.md'

    $geminiExists = Test-Path -LiteralPath $targetGemini -PathType Leaf
    $agentsExists = Test-Path -LiteralPath $targetAgents -PathType Leaf
    $diskHash = if ($geminiExists) { Get-KitFileSha256 -Path $targetGemini } else { '' }

    $kitManaged = $false
    $instHash = ''
    $statePath = Join-Path $targetCanon '.engineering\kit-installation.json'
    if (Test-Path -LiteralPath $statePath -PathType Leaf) {
        try {
            $st = ConvertFrom-KitJson -Path $statePath
            $filesObj = Get-KitJsonProperty -Object $st -Name 'files' -DefaultValue $null
            if ($null -ne $filesObj) {
                $rec = Get-KitJsonProperty -Object $filesObj -Name 'GEMINI.md' -DefaultValue $null
                if ($null -ne $rec) {
                    $kitManaged = [bool](Get-KitJsonProperty -Object $rec -Name 'managed_by_kit' -DefaultValue $false)
                    $instHash = [string](Get-KitJsonProperty -Object $rec -Name 'sha256' -DefaultValue '')
                }
            }
        } catch {
            $kitManaged = $false
        }
    }

    $hashMatchesKit = ($geminiExists -and -not [string]::IsNullOrWhiteSpace($kitHash) -and ($diskHash -eq $kitHash))
    $hashMatchesInst = ($geminiExists -and -not [string]::IsNullOrWhiteSpace($instHash) -and ($diskHash -eq $instHash))

    $status = 'NEEDS_SETUP'
    $recommendation = 'Install canonical GEMINI.md via core profile.'
    if (-not $geminiExists -and $agentsExists) {
        $status = 'MERGE_RECOMMENDED'
        $recommendation = 'Existing AGENTS.md preserved; review .engineering/GEMINI.kit-reference.md or approve adding GEMINI.md for Antigravity discovery.'
    } elseif ($geminiExists -and $agentsExists -and -not $kitManaged) {
        $status = 'CONFLICT'
        $recommendation = 'Both custom GEMINI.md and AGENTS.md exist and were preserved; review for conflicting instructions before merging.'
    } elseif ($geminiExists -and $kitManaged) {
        if ($hashMatchesInst -and $hashMatchesKit) {
            $status = 'VERIFIED'
            $recommendation = 'Canonical kit GEMINI.md installed and hash-verified.'
        } elseif ($hashMatchesInst) {
            $status = 'INSTALLED'
            $recommendation = 'Kit GEMINI.md installed (newer canonical version available in kit).'
        } else {
            $status = 'USER_MODIFIED'
            $recommendation = 'Kit GEMINI.md was customized by user and will be preserved.'
        }
    } elseif ($geminiExists -and -not $kitManaged) {
        if ($hashMatchesKit) {
            $status = 'INSTALLED'
            $recommendation = 'Canonical GEMINI.md content present (unmanaged).'
        } else {
            $status = 'PRESERVED'
            $recommendation = 'Existing user-owned GEMINI.md preserved byte-for-byte; use .engineering/GEMINI.kit-reference.md or user-approved merge.'
        }
    }

    $refPathOut = ''
    if ($WriteReferenceIfPreserved -and ($status -in @('PRESERVED', 'MERGE_RECOMMENDED', 'CONFLICT', 'USER_MODIFIED')) -and (Test-Path -LiteralPath $kitGemini -PathType Leaf)) {
        $engDir = Join-Path $targetCanon '.engineering'
        if (-not (Test-Path -LiteralPath $engDir -PathType Container)) {
            [System.IO.Directory]::CreateDirectory($engDir) | Out-Null
        }
        $refFile = Join-Path $engDir 'GEMINI.kit-reference.md'
        Copy-KitFileAtomic -SourcePath $kitGemini -DestinationPath $refFile
        $refPathOut = '.engineering/GEMINI.kit-reference.md'
    }

    return [PSCustomObject]@{
        target_path            = $targetCanon
        gemini_exists          = $geminiExists
        agents_exists          = $agentsExists
        kit_managed            = $kitManaged
        hash_matches_kit       = $hashMatchesKit
        hash_matches_installed = $hashMatchesInst
        status                 = $status
        recommendation         = $recommendation
        reference_file         = $refPathOut
    }
}

function Invoke-KitInstructionMerge {
    [CmdletBinding()]
    param(
        [Parameter(Mandatory = $true)]
        [string]$KitRoot,
        [Parameter(Mandatory = $true)]
        [string]$TargetPath,
        [switch]$ApproveMerge
    )

    if (-not $ApproveMerge) {
        throw "Instruction merge requires explicit -ApproveMerge authorization."
    }
    $targetCanon = Assert-KitValidTargetRoot -TargetPath $TargetPath -SourceRoot $KitRoot
    $kitGemini = Join-Path $KitRoot 'GEMINI.md'
    if (-not (Test-Path -LiteralPath $kitGemini -PathType Leaf)) {
        throw "Canonical kit GEMINI.md not found at '$kitGemini'."
    }
    $targetGemini = Join-Path $targetCanon 'GEMINI.md'
    $backupId = ''
    if (Test-Path -LiteralPath $targetGemini -PathType Leaf) {
        $bInfo = New-KitBackup -TargetRoot $targetCanon -RelativePaths @('GEMINI.md') -Reason 'instruction-merge'
        $backupId = $bInfo.BackupId
        $existingRaw = [System.IO.File]::ReadAllText($targetGemini, [System.Text.Encoding]::UTF8)
        $marker = '<!-- Antigravity-Engineering-Kit Orchestration Reference -->'
        if ($existingRaw -match [regex]::Escape($marker)) {
            return [PSCustomObject]@{ status = 'ALREADY_MERGED'; backup_id = $backupId; target_file = 'GEMINI.md' }
        }
        $kitRaw = [System.IO.File]::ReadAllText($kitGemini, [System.Text.Encoding]::UTF8)
        $kitBody = $kitRaw -replace '(?s)^---\r?\n.*?\r?\n---\r?\n*', ''
        $merged = $existingRaw.TrimEnd() + "`r`n`r`n---`r`n`r`n$marker`r`n`r`n" + $kitBody
        Write-KitUtf8NoBomFile -Path $targetGemini -Content $merged
        return [PSCustomObject]@{ status = 'MERGED_WITH_BACKUP'; backup_id = $backupId; target_file = 'GEMINI.md' }
    } else {
        Copy-KitFileAtomic -SourcePath $kitGemini -DestinationPath $targetGemini
        return [PSCustomObject]@{ status = 'INSTALLED'; backup_id = ''; target_file = 'GEMINI.md' }
    }
}

function Get-KitManagedGitIgnorePatterns {
    [CmdletBinding()]
    param()

    return @(
        'Uninstall-Antigravity-Engineering-Kit.cmd',
        'scripts/Start-KitUninstallerGui.ps1',
        'scripts/Uninstall-Kit.ps1',
        'scripts/gui/Kit-GuiTheme.xaml',
        '.engineering/kit-installation.json',
        '.engineering/.kit-transaction.json',
        '.engineering/.kit-install.lock',
        '.engineering/.kit-gui-resume.json',
        '.engineering/.kit-backups/',
        '.engineering/ONBOARDING-REPORT.md',
        '.engineering/GEMINI.kit-reference.md'
    )
}

function Set-KitManagedGitIgnore {
    [CmdletBinding()]
    param(
        [Parameter(Mandatory = $true)]
        [string]$TargetPath,
        [switch]$DryRun
    )

    if ((($TargetPath -replace '/', '\') -split '\\') -contains '..') {
        throw "Path traversal segment '..' rejected: '$TargetPath'"
    }
    if (Test-KitUnsafePathInput -Path $TargetPath) {
        throw "Unsafe TargetPath rejected: '$TargetPath'"
    }
    $targetCanon = Get-KitCanonicalPath -Path $TargetPath
    if (-not [System.IO.Directory]::Exists($targetCanon)) {
        throw "TargetPath does not exist: '$targetCanon'"
    }
    if (Test-KitReparsePointPath -Path $targetCanon) {
        throw "Reparse point / junction TargetPath rejected: '$targetCanon'"
    }

    $beginMarker = '# BEGIN ANTIGRAVITY ENGINEERING KIT - MANAGED'
    $endMarker   = '# END ANTIGRAVITY ENGINEERING KIT - MANAGED'
    $patterns    = Get-KitManagedGitIgnorePatterns
    $giPath      = Join-Path $targetCanon '.gitignore'

    $existingRaw = ''
    $hasFile = [System.IO.File]::Exists($giPath)
    if ($hasFile) {
        if (Test-KitReparsePointPath -Path $giPath) {
            throw "Reparse point detected on .gitignore: '$giPath'"
        }
        $existingRaw = [System.IO.File]::ReadAllText($giPath, [System.Text.Encoding]::UTF8)
    }

    $hasBegin = ($existingRaw -match "(?m)^$([regex]::Escape($beginMarker))\s*$")
    $hasEnd   = ($existingRaw -match "(?m)^$([regex]::Escape($endMarker))\s*$")

    $trackedPaths = New-Object System.Collections.Generic.List[string]
    $remediation  = New-Object System.Collections.Generic.List[string]
    $gitCmd = Get-Command 'git' -ErrorAction SilentlyContinue
    if ($null -ne $gitCmd -and (Test-Path -LiteralPath (Join-Path $targetCanon '.git'))) {
        foreach ($pat in $patterns) {
            $chk = $pat.TrimEnd('/')
            $tracked = & git -C $targetCanon ls-files -- $chk 2>$null
            if ($LASTEXITCODE -eq 0 -and $tracked) {
                foreach ($tp in @($tracked)) {
                    $tps = ([string]$tp).Trim()
                    if (-not [string]::IsNullOrWhiteSpace($tps) -and -not $trackedPaths.Contains($tps)) {
                        $trackedPaths.Add($tps) | Out-Null
                        $remediation.Add("git rm --cached `"$tps`"") | Out-Null
                    }
                }
            }
        }
    }

    if ($hasBegin -xor $hasEnd) {
        return [PSCustomObject]@{
            status               = 'CONFLICT'
            gitignore_path       = '.gitignore'
            rules_added          = @()
            rules_existing       = @()
            managed_paths        = @($patterns)
            tracked_kit_paths    = @($trackedPaths.ToArray())
            remediation_commands = @($remediation.ToArray())
            conflicts            = @('Incomplete ANTIGRAVITY ENGINEERING KIT managed .gitignore markers; preserved existing .gitignore untouched.')
        }
    }

    $rulesAdded    = New-Object System.Collections.Generic.List[string]
    $rulesExisting = New-Object System.Collections.Generic.List[string]

    $existingLines = if ($hasFile) { @($existingRaw -split "\r?\n") } else { @() }
    $existingNonManaged = New-Object System.Collections.Generic.List[string]
    $inBlock = $false
    $existingBlockRules = New-Object System.Collections.Generic.HashSet[string]([System.StringComparer]::Ordinal)

    foreach ($ln in $existingLines) {
        $trimmed = $ln.Trim()
        if ($trimmed -eq $beginMarker) { $inBlock = $true; continue }
        if ($trimmed -eq $endMarker)   { $inBlock = $false; continue }
        if ($inBlock) {
            if (-not [string]::IsNullOrWhiteSpace($trimmed)) { $existingBlockRules.Add($trimmed) | Out-Null }
        } else {
            $existingNonManaged.Add($ln) | Out-Null
        }
    }

    $outsideSet = New-Object System.Collections.Generic.HashSet[string]([System.StringComparer]::Ordinal)
    foreach ($ln in $existingNonManaged) {
        $t = $ln.Trim()
        if (-not [string]::IsNullOrWhiteSpace($t)) { $outsideSet.Add($t) | Out-Null }
    }

    $blockLines = New-Object System.Collections.Generic.List[string]
    $blockLines.Add($beginMarker) | Out-Null
    foreach ($pat in $patterns) {
        if ($outsideSet.Contains($pat)) {
            $rulesExisting.Add($pat) | Out-Null
            continue
        }
        $blockLines.Add($pat) | Out-Null
        if ($existingBlockRules.Contains($pat)) {
            $rulesExisting.Add($pat) | Out-Null
        } else {
            $rulesAdded.Add($pat) | Out-Null
        }
    }
    $blockLines.Add($endMarker) | Out-Null

    $nl = if ($existingRaw -match "`r`n") { "`r`n" } else { "`r`n" }
    $prefix = ($existingNonManaged -join $nl).TrimEnd()
    $managedBlock = ($blockLines -join $nl)
    $newContent = if ([string]::IsNullOrWhiteSpace($prefix)) {
        $managedBlock + $nl
    } else {
        $prefix + $nl + $nl + $managedBlock + $nl
    }

    $status = if (-not $hasFile) {
        'ADDED'
    } elseif ($newContent -eq $existingRaw) {
        'UNCHANGED'
    } elseif ($hasBegin -and $hasEnd) {
        'UPDATED'
    } else {
        'ADDED'
    }

    if ($DryRun) {
        return [PSCustomObject]@{
            status               = 'DRY_RUN'
            planned_status       = $status
            gitignore_path       = '.gitignore'
            rules_added          = @($rulesAdded.ToArray())
            rules_existing       = @($rulesExisting.ToArray())
            managed_paths        = @($patterns)
            tracked_kit_paths    = @($trackedPaths.ToArray())
            remediation_commands = @($remediation.ToArray())
            conflicts            = @()
        }
    }

    if ($status -ne 'UNCHANGED') {
        Write-KitUtf8NoBomFile -Path $giPath -Content $newContent
    }

    return [PSCustomObject]@{
        status               = $status
        gitignore_path       = '.gitignore'
        rules_added          = @($rulesAdded.ToArray())
        rules_existing       = @($rulesExisting.ToArray())
        managed_paths        = @($patterns)
        tracked_kit_paths    = @($trackedPaths.ToArray())
        remediation_commands = @($remediation.ToArray())
        conflicts            = @()
    }
}

function Remove-KitManagedGitIgnore {
    [CmdletBinding()]
    param(
        [Parameter(Mandatory = $true)]
        [string]$TargetPath,
        [switch]$DryRun
    )

    if ((($TargetPath -replace '/', '\') -split '\\') -contains '..') {
        throw "Path traversal segment '..' rejected: '$TargetPath'"
    }
    if (Test-KitUnsafePathInput -Path $TargetPath) {
        throw "Unsafe TargetPath rejected: '$TargetPath'"
    }
    $targetCanon = Get-KitCanonicalPath -Path $TargetPath
    $giPath = Join-Path $targetCanon '.gitignore'
    if (-not [System.IO.File]::Exists($giPath)) {
        return [PSCustomObject]@{ status = 'NOT_PRESENT'; gitignore_path = '.gitignore'; removed_rules = 0 }
    }
    if (Test-KitReparsePointPath -Path $giPath) {
        throw "Reparse point detected on .gitignore: '$giPath'"
    }

    $beginMarker = '# BEGIN ANTIGRAVITY ENGINEERING KIT - MANAGED'
    $endMarker   = '# END ANTIGRAVITY ENGINEERING KIT - MANAGED'
    $raw = [System.IO.File]::ReadAllText($giPath, [System.Text.Encoding]::UTF8)
    $hasBegin = ($raw -match "(?m)^$([regex]::Escape($beginMarker))\s*$")
    $hasEnd   = ($raw -match "(?m)^$([regex]::Escape($endMarker))\s*$")

    if (-not $hasBegin -and -not $hasEnd) {
        return [PSCustomObject]@{ status = 'NOT_PRESENT'; gitignore_path = '.gitignore'; removed_rules = 0 }
    }
    if ($hasBegin -xor $hasEnd) {
        return [PSCustomObject]@{ status = 'CONFLICT'; gitignore_path = '.gitignore'; removed_rules = 0 }
    }

    $lines = @($raw -split "\r?\n")
    $kept = New-Object System.Collections.Generic.List[string]
    $inBlock = $false
    $removedCount = 0
    foreach ($ln in $lines) {
        $t = $ln.Trim()
        if ($t -eq $beginMarker) { $inBlock = $true; continue }
        if ($t -eq $endMarker)   { $inBlock = $false; continue }
        if ($inBlock) {
            if (-not [string]::IsNullOrWhiteSpace($t)) { $removedCount++ }
        } else {
            $kept.Add($ln) | Out-Null
        }
    }

    if ($DryRun) {
        return [PSCustomObject]@{ status = 'DRY_RUN'; gitignore_path = '.gitignore'; removed_rules = $removedCount }
    }

    $nl = if ($raw -match "`r`n") { "`r`n" } else { "`r`n" }
    $outTxt = ($kept -join $nl).TrimEnd()
    if (-not [string]::IsNullOrEmpty($outTxt)) { $outTxt += $nl }
    Write-KitUtf8NoBomFile -Path $giPath -Content $outTxt
    return [PSCustomObject]@{ status = 'REMOVED'; gitignore_path = '.gitignore'; removed_rules = $removedCount }
}
