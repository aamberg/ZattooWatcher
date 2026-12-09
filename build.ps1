<#
.SYNOPSIS
    Packages ZattooWatcher for Roku and optionally installs it on a Roku device.

.PARAMETER Action
    The action to perform: 'Zip' (default) to generate the package ZIP, or 'Install' to generate the ZIP and deploy it to a Roku device.

.PARAMETER Target
    IP address or hostname of the Roku device. Defaults to $env:ROKU_DEV_TARGET.

.PARAMETER Password
    Roku developer password for the 'rokudev' user. Defaults to $env:DEVPASSWORD.

.EXAMPLE
    .\build.ps1
    Generates source\dist\apps\ZattooWatcher.zip.

.EXAMPLE
    .\build.ps1 -Action Install -Target 192.168.1.50
    Generates the ZIP and installs it on the Roku device at 192.168.1.50.
#>
[CmdletBinding()]
param(
    [Parameter(Position = 0)]
    [ValidateSet('Zip', 'Install')]
    [string]$Action = 'Zip',

    [Parameter()]
    [string]$Target = $env:ROKU_DEV_TARGET,

    [Parameter()]
    [string]$Password = $env:DEVPASSWORD
)

Set-StrictMode -Version Latest
$ErrorActionPreference = 'Stop'

$AppName = 'ZattooWatcher'
$SourceDir = Join-Path $PSScriptRoot 'source'
$ZipDir = Join-Path $SourceDir 'dist\apps'
$ZipFile = Join-Path $ZipDir "$AppName.zip"

function Test-ExcludedPath {
    param(
        [string]$RelativePath
    )

    $segments = $RelativePath -split '/'
    if ($segments.Count -eq 0) {
        return $true
    }

    # Exclude build output directories inside source/
    if ($segments[0] -ieq 'dist' -or $segments[0] -ieq 'out') {
        return $true
    }

    # Exclude storeassets* and keys*
    if ($segments[0] -ilike 'storeassets*' -or $segments[0] -ilike 'keys*') {
        return $true
    }

    # Exclude dotfiles / dot-directories (e.g. .DS_Store, .git)
    foreach ($segment in $segments) {
        if ($segment.StartsWith('.')) {
            return $true
        }
    }

    $fileName = $segments[-1]
    if ($fileName -ilike '*.pkg' -or $fileName -like '*~' -or $fileName -ieq 'makefile') {
        return $true
    }

    return $false
}

function New-RokuZip {
    Write-Host "*** Creating $AppName.zip ***"

    if (-not (Test-Path -Path $SourceDir -PathType Container)) {
        throw "Source for $AppName not found at $SourceDir"
    }

    if (Test-Path -Path $ZipFile) {
        Write-Host "  >> removing old application zip $ZipFile"
        Remove-Item -Path $ZipFile -Force
    }

    if (-not (Test-Path -Path $ZipDir -PathType Container)) {
        Write-Host "  >> creating destination directory $ZipDir"
        New-Item -ItemType Directory -Path $ZipDir -Force | Out-Null
    }

    Add-Type -AssemblyName System.IO.Compression
    Add-Type -AssemblyName System.IO.Compression.FileSystem

    $resolvedSource = (Resolve-Path -Path $SourceDir).Path.TrimEnd('\', '/')
    $files = Get-ChildItem -Path $resolvedSource -Recurse -File -Force

    Write-Host "  >> creating application zip $ZipFile"
    $archive = [System.IO.Compression.ZipFile]::Open($ZipFile, [System.IO.Compression.ZipArchiveMode]::Create)
    try {
        foreach ($file in $files) {
            $relPath = $file.FullName.Substring($resolvedSource.Length + 1).Replace('\', '/')
            if (Test-ExcludedPath -RelativePath $relPath) {
                continue
            }

            if ([System.IO.Path]::GetExtension($file.Name) -ieq '.png') {
                $compression = [System.IO.Compression.CompressionLevel]::NoCompression
            }
            else {
                $compression = [System.IO.Compression.CompressionLevel]::Optimal
            }

            [System.IO.Compression.ZipFileExtensions]::CreateEntryFromFile($archive, $file.FullName, $relPath, $compression) | Out-Null
        }
    }
    finally {
        $archive.Dispose()
    }

    Write-Host "*** packaging $AppName complete ***"
}

function Test-RokuDevTarget {
    param(
        [string]$DeviceTarget
    )

    if ([string]::IsNullOrWhiteSpace($DeviceTarget)) {
        throw 'ROKU_DEV_TARGET is not set. Pass -Target <ip> or set $env:ROKU_DEV_TARGET.'
    }

    Write-Host "Checking dev server at $DeviceTarget..."

    if (-not (Test-Connection -ComputerName $DeviceTarget -Count 1 -Quiet)) {
        throw "Device at $DeviceTarget is not responding to ping."
    }

    try {
        $ecpResponse = Invoke-WebRequest -Uri "http://${DeviceTarget}:8060" -UseBasicParsing -TimeoutSec 3
    }
    catch {
        throw "Device is not responding to ECP on port 8060... is it a Roku? ($($_.Exception.Message))"
    }

    if ($ecpResponse.Content -match '<friendlyName>(.*?)</friendlyName>') {
        Write-Host "Device reports as `"$($Matches[1])`"."
    }

    try {
        Invoke-WebRequest -Uri "http://${DeviceTarget}" -UseBasicParsing -TimeoutSec 3 | Out-Null
    }
    catch {
        $statusCode = $null
        if ($_.Exception.Response -and $_.Exception.Response.StatusCode) {
            $statusCode = [int]$_.Exception.Response.StatusCode
        }

        # 401 Unauthorized is expected when developer mode is enabled with a password
        if ($statusCode -ne 401) {
            throw "Device server is not responding... is the developer installer enabled? ($($_.Exception.Message))"
        }
    }

    Write-Host 'Dev server is ready.'
}

function Install-RokuApp {
    New-RokuZip
    Test-RokuDevTarget -DeviceTarget $Target

    $curlCmd = Get-Command 'curl.exe' -ErrorAction SilentlyContinue
    if (-not $curlCmd) {
        throw 'curl.exe was not found in PATH.'
    }

    $devPassword = $Password
    if ([string]::IsNullOrEmpty($devPassword)) {
        $securePwd = Read-Host -Prompt 'Enter Roku developer password (press Enter if none)' -AsSecureString
        $bstr = [System.Runtime.InteropServices.Marshal]::SecureStringToBSTR($securePwd)
        try {
            $devPassword = [System.Runtime.InteropServices.Marshal]::PtrToStringAuto($bstr)
        }
        finally {
            [System.Runtime.InteropServices.Marshal]::ZeroFreeBSTR($bstr)
        }
    }

    $userPass = if ([string]::IsNullOrEmpty($devPassword)) { 'rokudev' } else { "rokudev:$devPassword" }

    Write-Host "Installing $AppName..."
    $tmpFile = [System.IO.Path]::GetTempFileName()
    try {
        $httpStatus = & $curlCmd.Source --user $userPass --digest --silent --show-error `
            -F 'mysubmit=Install' -F "archive=@$ZipFile" `
            --output $tmpFile `
            --write-out '%{http_code}' `
            "http://${Target}/plugin_install"

        if ($LASTEXITCODE -ne 0) {
            throw "curl.exe failed with exit code $LASTEXITCODE."
        }

        if ($httpStatus -ne '200') {
            throw "Device returned HTTP $httpStatus"
        }

        $responseHtml = Get-Content -Path $tmpFile -Raw
        if ($responseHtml -match '<font color="red">(.*?)</font>') {
            Write-Host "Result: $($Matches[1].Trim())"
        }
        else {
            Write-Host 'Install request completed (HTTP 200).'
        }
    }
    finally {
        if (Test-Path -Path $tmpFile) {
            Remove-Item -Path $tmpFile -Force -ErrorAction SilentlyContinue
        }
    }
}

switch ($Action) {
    'Zip' {
        New-RokuZip
    }
    'Install' {
        Install-RokuApp
    }
}
