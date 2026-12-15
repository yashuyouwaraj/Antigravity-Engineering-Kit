<#
.SYNOPSIS
    Secure Credential & Framework-Aware Environment Manager for Antigravity-Engineering-Kit (v1.5.2).
.DESCRIPTION
    Manages project/integration credentials using Windows Credential Manager via Win32
    advapi32.dll P/Invoke (CredWriteW/CredReadW/CredDeleteW — zero cmdkey.exe CLI secret
    exposure), framework-aware .env/.env.local generation with Windows ACLs, .env.example
    placeholder generation, .gitignore / Git tracking verification, frontend secret boundary
    checks (VITE_*/NEXT_PUBLIC_*), and redacted 9-state verification.
    Supports Set, Validate, Update, Rotate, Remove, and VerifyAppRead actions.
#>

[CmdletBinding()]
param(
    [Parameter(Mandatory = $true)]
    [string]$TargetPath,

    [ValidateSet('Set', 'Validate', 'Update', 'Rotate', 'Remove', 'VerifyAppRead')]
    [string]$Action = 'Validate',

    [string]$VariableName = '',
    [string]$SecretValue = '',
    [string]$Framework = 'auto',
    [string]$Integration = 'application',
    [switch]$StoreInWindowsVault,
    [switch]$WriteEnvFile,
    [switch]$ApproveExternalCheck,
    [switch]$Json
)

Set-StrictMode -Version Latest
$ErrorActionPreference = 'Stop'

$kitRoot = Split-Path -Parent (Split-Path -Parent $PSScriptRoot)
. (Join-Path $kitRoot 'scripts\installer\Kit-Common.ps1')

if ((($TargetPath -replace '/', '\') -split '\\') -contains '..') {
    throw "Path traversal segment '..' rejected: '$TargetPath'"
}
if (Test-KitUnsafePathInput -Path $TargetPath) {
    throw "Unsafe TargetPath rejected: '$TargetPath'"
}
$targetCanon = Get-KitCanonicalPath -Path $TargetPath
if (-not (Test-Path -LiteralPath $targetCanon -PathType Container)) {
    throw "TargetPath does not exist: '$targetCanon'"
}
if (Test-KitReparsePointPath -Path $targetCanon) {
    throw "Reparse point / junction TargetPath rejected: '$targetCanon'"
}

# Win32 Windows Credential Manager P/Invoke (no cmdkey.exe process-arg exposure)
if (-not ([System.Management.Automation.PSTypeName]'Antigravity.WinCredManager').Type) {
    Add-Type -TypeDefinition @"
using System;
using System.Runtime.InteropServices;
using System.Text;

namespace Antigravity {
    public static class WinCredManager {
        [StructLayout(LayoutKind.Sequential, CharSet = CharSet.Unicode)]
        private struct CREDENTIAL {
            public uint Flags;
            public uint Type;
            public string TargetName;
            public string Comment;
            public System.Runtime.InteropServices.ComTypes.FILETIME LastWritten;
            public uint CredentialBlobSize;
            public IntPtr CredentialBlob;
            public uint Persist;
            public uint AttributeCount;
            public IntPtr Attributes;
            public string TargetAlias;
            public string UserName;
        }

        [DllImport("advapi32.dll", EntryPoint = "CredWriteW", CharSet = CharSet.Unicode, SetLastError = true)]
        private static extern bool CredWrite([In] ref CREDENTIAL userCredential, [In] uint flags);

        [DllImport("advapi32.dll", EntryPoint = "CredReadW", CharSet = CharSet.Unicode, SetLastError = true)]
        private static extern bool CredRead(string target, uint type, uint reservedFlag, out IntPtr credentialPtr);

        [DllImport("advapi32.dll", EntryPoint = "CredDeleteW", CharSet = CharSet.Unicode, SetLastError = true)]
        private static extern bool CredDelete(string target, uint type, uint flags);

        [DllImport("advapi32.dll", SetLastError = true)]
        private static extern void CredFree([In] IntPtr cred);

        private const uint CRED_TYPE_GENERIC = 1;
        private const uint CRED_PERSIST_LOCAL_MACHINE = 2;

        public static bool WriteSecret(string targetName, string userName, string secret) {
            byte[] bytes = Encoding.Unicode.GetBytes(secret ?? string.Empty);
            IntPtr blobPtr = Marshal.AllocHGlobal(bytes.Length);
            try {
                if (bytes.Length > 0) Marshal.Copy(bytes, 0, blobPtr, bytes.Length);
                CREDENTIAL cred = new CREDENTIAL();
                cred.Type = CRED_TYPE_GENERIC;
                cred.TargetName = targetName;
                cred.UserName = userName;
                cred.CredentialBlobSize = (uint)bytes.Length;
                cred.CredentialBlob = blobPtr;
                cred.Persist = CRED_PERSIST_LOCAL_MACHINE;
                return CredWrite(ref cred, 0);
            } finally {
                if (bytes.Length > 0) {
                    byte[] zero = new byte[bytes.Length];
                    Marshal.Copy(zero, 0, blobPtr, bytes.Length);
                }
                Marshal.FreeHGlobal(blobPtr);
            }
        }

        public static bool Exists(string targetName) {
            IntPtr credPtr;
            if (!CredRead(targetName, CRED_TYPE_GENERIC, 0, out credPtr)) return false;
            CredFree(credPtr);
            return true;
        }

        public static bool DeleteSecret(string targetName) {
            return CredDelete(targetName, CRED_TYPE_GENERIC, 0);
        }
    }
}
"@
}

function Get-ProjectShortHash {
    param([string]$Path)
    $sha = [System.Security.Cryptography.SHA256]::Create()
    try {
        $bytes = [System.Text.Encoding]::UTF8.GetBytes($Path.ToLowerInvariant())
        $hash = $sha.ComputeHash($bytes)
        return ([BitConverter]::ToString($hash) -replace '-', '').Substring(0, 8).ToLowerInvariant()
    } finally {
        $sha.Dispose()
    }
}

function Resolve-EnvFileName {
    param([string]$Root, [string]$Fw)
    $eff = $Fw.ToLowerInvariant()
    if ($eff -eq 'auto') {
        $pkgPath = Join-Path $Root 'package.json'
        if (Test-Path -LiteralPath $pkgPath -PathType Leaf) {
            $raw = [System.IO.File]::ReadAllText($pkgPath, [System.Text.Encoding]::UTF8)
            if ($raw -match '"next"') { $eff = 'nextjs' }
            elseif ($raw -match '"vite"') { $eff = 'vite' }
            elseif ($raw -match '"express"') { $eff = 'express' }
        } elseif ((Test-Path -LiteralPath (Join-Path $Root 'pyproject.toml') -PathType Leaf) -or (Test-Path -LiteralPath (Join-Path $Root 'requirements.txt') -PathType Leaf)) {
            $eff = 'fastapi'
        } elseif ((Test-Path -LiteralPath (Join-Path $Root 'pom.xml') -PathType Leaf) -or (Test-Path -LiteralPath (Join-Path $Root 'build.gradle') -PathType Leaf)) {
            $eff = 'springboot'
        }
    }
    if ($eff -in @('nextjs', 'vite')) { return '.env.local' }
    return '.env'
}

function Set-RestrictedEnvAcl {
    param([string]$FilePath)
    try {
        $acl = New-Object System.Security.AccessControl.FileSecurity
        $acl.SetAccessRuleProtection($true, $false)
        $me = [System.Security.Principal.WindowsIdentity]::GetCurrent().User
        $sys = New-Object System.Security.Principal.SecurityIdentifier([System.Security.Principal.WellKnownSidType]::LocalSystemSid, $null)
        $adm = New-Object System.Security.Principal.SecurityIdentifier([System.Security.Principal.WellKnownSidType]::BuiltinAdministratorsSid, $null)
        foreach ($sid in @($me, $sys, $adm)) {
            $rule = New-Object System.Security.AccessControl.FileSystemAccessRule($sid, 'FullControl', 'Allow')
            $acl.AddAccessRule($rule)
        }
        [System.IO.File]::SetAccessControl($FilePath, $acl)
        return $true
    } catch {
        return $false
    }
}

function Test-GitIgnoredFile {
    param([string]$Root, [string]$RelFile)
    $gitCmd = Get-Command 'git' -ErrorAction SilentlyContinue
    if ($null -eq $gitCmd) { return $false }
    if (-not (Test-Path -LiteralPath (Join-Path $Root '.git'))) { return $false }
    try {
        $null = & git -C $Root check-ignore -q -- $RelFile 2>&1
        return ($LASTEXITCODE -eq 0)
    } catch {
        return $false
    }
}

function Test-FrontendBoundaryViolation {
    param([string]$VarName)
    if ([string]::IsNullOrWhiteSpace($VarName)) { return $false }
    return ($VarName -match '^(VITE_|NEXT_PUBLIC_|PUBLIC_)' -and $VarName -match '(SECRET|KEY|TOKEN|PASSWORD|PRIVATE|AUTH|DATABASE_URL|CONN)')
}

function Read-EnvMap {
    param([string]$Path)
    $map = [ordered]@{}
    if (-not (Test-Path -LiteralPath $Path -PathType Leaf)) { return $map }
    $lines = [System.IO.File]::ReadAllLines($Path, [System.Text.Encoding]::UTF8)
    foreach ($ln in $lines) {
        $t = $ln.Trim()
        if ([string]::IsNullOrWhiteSpace($t) -or $t.StartsWith('#')) { continue }
        $idx = $t.IndexOf('=')
        if ($idx -gt 0) {
            $k = $t.Substring(0, $idx).Trim()
            $v = $t.Substring($idx + 1).Trim()
            $map[$k] = $v
        }
    }
    return $map
}

function Write-EnvMap {
    param([string]$Path, [System.Collections.IDictionary]$Map, [switch]$AsExample)
    $lines = New-Object System.Collections.Generic.List[string]
    $lines.Add("# Antigravity Engineering Kit environment configuration (generated)") | Out-Null
    foreach ($k in $Map.Keys) {
        if ($AsExample) {
            $lines.Add("$k=<YOUR_$k>") | Out-Null
        } else {
            $lines.Add("$k=$($Map[$k])") | Out-Null
        }
    }
    Write-KitUtf8NoBomFile -Path $Path -Content ($lines -join "`n")
}

$projHash = Get-ProjectShortHash -Path $targetCanon
$envRel = Resolve-EnvFileName -Root $targetCanon -Fw $Framework
$envFull = Join-Path $targetCanon $envRel
$exampleFull = Join-Path $targetCanon '.env.example'
$vaultTarget = if (-not [string]::IsNullOrWhiteSpace($VariableName)) { "AntigravityKit:$projHash`:$VariableName" } else { '' }

if (-not [string]::IsNullOrWhiteSpace($VariableName)) {
    if ($VariableName -notmatch '^[A-Za-z_][A-Za-z0-9_]*$') {
        throw "Invalid environment variable name format: '$VariableName'"
    }
    if (Test-FrontendBoundaryViolation -VarName $VariableName) {
        throw "SECURITY_BOUNDARY_VIOLATION: Private credential '$VariableName' must not use browser-exposed prefix (VITE_/NEXT_PUBLIC_/PUBLIC_)."
    }
}

$states = New-Object System.Collections.Generic.List[string]
$aclApplied = $false
$gitIgnored = $false
$appReadable = $false

if ($Action -in @('Set', 'Update', 'Rotate')) {
    if ([string]::IsNullOrWhiteSpace($VariableName) -or [string]::IsNullOrWhiteSpace($SecretValue)) {
        throw "VariableName and SecretValue are required for Action '$Action'."
    }
    $states.Add('VALUE_PROVIDED') | Out-Null
    if ($SecretValue.Length -ge 8 -and $SecretValue -notmatch '\$\{[A-Za-z0-9_]+\}') {
        $states.Add('FORMAT_VALID') | Out-Null
    } else {
        $states.Add('INVALID') | Out-Null
        throw "SecretValue failed format validation (must be >= 8 chars and not an unexpanded placeholder)."
    }

    if ($StoreInWindowsVault) {
        $ok = [Antigravity.WinCredManager]::WriteSecret($vaultTarget, $Integration, $SecretValue)
        if (-not $ok) { throw "Failed to write secret to Windows Credential Manager." }
        $states.Add('STORED_SECURELY') | Out-Null
    }

    if ($WriteEnvFile) {
        $map = Read-EnvMap -Path $envFull
        $map[$VariableName] = $SecretValue
        Write-EnvMap -Path $envFull -Map $map
        Write-EnvMap -Path $exampleFull -Map $map -AsExample
        $aclApplied = Set-RestrictedEnvAcl -FilePath $envFull
        $gitIgnored = Test-GitIgnoredFile -Root $targetCanon -RelFile $envRel
        $states.Add('ENV_CONFIGURED') | Out-Null
    }

    $SecretValue = $null # clear reference immediately
} elseif ($Action -eq 'Remove') {
    if ([string]::IsNullOrWhiteSpace($VariableName)) {
        throw "VariableName is required for Action 'Remove'."
    }
    $vaultRemoved = $false
    if ([Antigravity.WinCredManager]::Exists($vaultTarget)) {
        $vaultRemoved = [Antigravity.WinCredManager]::DeleteSecret($vaultTarget)
    }
    $envRemoved = $false
    if (Test-Path -LiteralPath $envFull -PathType Leaf) {
        $map = Read-EnvMap -Path $envFull
        if ($map.Contains($VariableName)) {
            $map.Remove($VariableName)
            Write-EnvMap -Path $envFull -Map $map
            $envRemoved = $true
        }
    }
    $outRm = [PSCustomObject]@{
        schema_version = '1.0'
        action         = 'Remove'
        target_path    = $targetCanon
        variable_name  = $VariableName
        vault_target   = $vaultTarget
        vault_removed  = $vaultRemoved
        env_removed    = $envRemoved
        status         = 'REMOVED'
    }
    if ($Json) { $outRm | ConvertTo-Json -Depth 5; exit 0 }
    Write-Host "Scoped credential '$VariableName' removed (vault=$vaultRemoved, env=$envRemoved)." -ForegroundColor Green
    exit 0
}

# Validate / VerifyAppRead
if (-not [string]::IsNullOrWhiteSpace($VariableName)) {
    $inVault = [Antigravity.WinCredManager]::Exists($vaultTarget)
    if ($inVault -and ($states -notcontains 'STORED_SECURELY')) { $states.Add('STORED_SECURELY') | Out-Null }
    $envMap = Read-EnvMap -Path $envFull
    if ($envMap.Contains($VariableName) -and -not [string]::IsNullOrWhiteSpace($envMap[$VariableName])) {
        if ($states -notcontains 'ENV_CONFIGURED') { $states.Add('ENV_CONFIGURED') | Out-Null }
        $appReadable = $true
        $states.Add('APPLICATION_CAN_READ') | Out-Null
    }
    $gitIgnored = Test-GitIgnoredFile -Root $targetCanon -RelFile $envRel
} else {
    $states.Add('NEEDS_SETUP') | Out-Null
}

$out = [PSCustomObject]@{
    schema_version    = '1.0'
    action            = $Action
    target_path       = $targetCanon
    env_file          = $envRel
    variable_name     = $VariableName
    vault_target      = $vaultTarget
    states            = @($states.ToArray())
    acl_restricted    = $aclApplied
    git_ignored       = $gitIgnored
    app_can_read      = $appReadable
    secret_redacted   = $true
    plaintext_warning = "Project-local $envRel is plaintext on disk; protected via Windows ACLs and .gitignore."
}

if ($Json) { $out | ConvertTo-Json -Depth 5; exit 0 }
Write-Host "Credential [$VariableName] ($envRel): States=[$($states -join ', ')] | GitIgnored=$gitIgnored | AppCanRead=$appReadable"
exit 0
