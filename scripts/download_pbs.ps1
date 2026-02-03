<#
.SYNOPSIS
    Downloads and extracts a Python Standalone Build (PBS).

.DESCRIPTION
    This script automates the process of downloading a specific version of Python from the 
    indygreg/python-build-standalone repository. It automatically detects the current 
    OS and architecture to choose the correct build.

.PARAMETER Version
    The Python version to download (e.g., "3.10.13", "3.14.2").
    Default is "3.14.2".

.PARAMETER Destination
    The directory where Python will be extracted.
    Default is ".python" in the current directory.

.PARAMETER Flavor
    The build flavor. Common options: 'install_only', 'shared-install_only'.
    Default is "install_only".

.EXAMPLE
    .\scripts\download_pbs.ps1 -Version "3.12.1"
    Downloads Python 3.12.1 to the default .python directory.

.EXAMPLE
    .\scripts\download_pbs.ps1 -Version "3.11.0" -Destination "libs/python"
    Downloads Python 3.11.0 into specifically "libs/python".
#>
[CmdletBinding()]
param (
    [string]$Version,
    [string]$Destination,
    [string]$Flavor = "install_only"
)

$ErrorActionPreference = "Stop"

# Force TLS 1.2 (Required for GitHub API on older PowerShell versions)
[Net.ServicePointManager]::SecurityProtocol = [Net.SecurityProtocolType]::Tls12

# --- Interactive Configuration ---

# 1. Python Version
if ([string]::IsNullOrWhiteSpace($Version)) {
    $defaultVer = "3.14.2"
    $inputVer = Read-Host "Enter Python Version [Default: $defaultVer]"
    if ([string]::IsNullOrWhiteSpace($inputVer)) {
        $Version = $defaultVer
    } else {
        $Version = $inputVer
    }
}
Write-Host "Selected Version: $Version" -ForegroundColor DarkGray

# 2. Destination Directory
if ([string]::IsNullOrWhiteSpace($Destination)) {
    $defaultDest = ".python"
    $inputDest = Read-Host "Enter Destination Directory [Default: $defaultDest]"
    if ([string]::IsNullOrWhiteSpace($inputDest)) {
        $Destination = $defaultDest
    } else {
        $Destination = $inputDest
    }
}
# Normalize path for display
$Destination = $Destination -replace "[\\/]$", "" 
Write-Host "Target Directory: $Destination" -ForegroundColor DarkGray

# 1. System & Architecture Detection
function Get-SystemInfo {
    $arch = if ([System.Environment]::Is64BitOperatingSystem) { "x86_64" } else { "i686" }
    
    if ($env:OS -like "*Windows*") {
        return @{ OS = "pc-windows-msvc"; Arch = $arch; Ext = "tar.gz" }
    }
    elseif ($PSVersionTable.Platform -eq "Unix") {
        if ([System.Runtime.InteropServices.RuntimeInformation]::IsOSPlatform([System.Runtime.InteropServices.OSPlatform]::OSX)) {
            $macArch = if ((uname -m) -eq 'arm64') { "aarch64" } else { "x86_64" }
            return @{ OS = "apple-darwin"; Arch = $macArch; Ext = "tar.gz" }
        }
        else {
            # Linux (defaulting to gnu)
            return @{ OS = "unknown-linux-gnu"; Arch = $arch; Ext = "tar.gz" }
        }
    }
    throw "Unsupported OS: $env:OS"
}

$sys = Get-SystemInfo
Write-Host "Detected System: $($sys.Arch)-$($sys.OS)" -ForegroundColor Cyan

# 2. Fetch GitHub Releases (with Fallback)
$releasesUrl = "https://api.github.com/repos/astral-sh/python-build-standalone/releases"
Write-Host "Querying GitHub Releases API..." -ForegroundColor Gray

$releases = $null
$targetAsset = $null

try {
    # Add User-Agent to avoid some API limits
    $releases = Invoke-RestMethod -Uri $releasesUrl -Method Get -Headers @{ "User-Agent" = "PowerShell-Script" }
} catch {
    Write-Warning "GitHub API Request Failed: $($_.Exception.Message)"
    Write-Warning "Attempting to use fallback logic..."
}

# 3. Find Matching Asset
Write-Host "Searching for Python $Version ($Flavor)..."

if ($releases) {
    foreach ($release in $releases) {
        if ($targetAsset) { break }
        
        foreach ($asset in $release.assets) {
            $name = $asset.name
            
            # Regex pattern to match filename
            # Example: cpython-3.10.13+20240106-x86_64-pc-windows-msvc-install_only.tar.gz
            $pattern = "^cpython-$([regex]::Escape($Version))\+(\d+)-$($sys.Arch)-$($sys.OS)-$($Flavor)\.$($sys.Ext)$"
            
            if ($name -match $pattern) {
                $targetAsset = $asset
                break
            }
        }
    }
}

# Fallback for specific version (3.14.2) if API failed or not found
if (-not $targetAsset -and $Version -eq "3.14.2" -and $sys.Arch -eq "x86_64" -and $sys.OS -eq "pc-windows-msvc" -and $Flavor -eq "install_only") {
    Write-Host "Using Hardcoded Fallback for Python 3.14.2 (Windows x86_64)..." -ForegroundColor Yellow
    $targetAsset = @{
        name = "cpython-3.14.2+20260127-x86_64-pc-windows-msvc-install_only.tar.gz"
        browser_download_url = "https://github.com/astral-sh/python-build-standalone/releases/download/20260127/cpython-3.14.2%2B20260127-x86_64-pc-windows-msvc-install_only.tar.gz"
    }
}

if (-not $targetAsset) {
    Write-Error "Version not found: Python $Version ($($sys.Arch)-$($sys.OS)-$Flavor)"
    Write-Host "Suggestion: Check if the version exists at https://github.com/astral-sh/python-build-standalone/releases"
    exit 1
}

Write-Host "Found Asset: $($targetAsset.name)" -ForegroundColor Green
Write-Host "Download URL: $($targetAsset.browser_download_url)" -ForegroundColor Gray

# 4. Prepare Directory
if (Test-Path $Destination) {
    Write-Host "Cleaning old directory: $Destination" -ForegroundColor Yellow
    Remove-Item -Path $Destination -Recurse -Force
}
New-Item -ItemType Directory -Path $Destination -Force | Out-Null

# 5. Download
$tempFile = Join-Path $Destination "python_pbs.tar.gz"
Write-Host "Downloading..." -ForegroundColor Cyan
Invoke-WebRequest -Uri $targetAsset.browser_download_url -OutFile $tempFile

# 6. Extract
Write-Host "Extracting..." -ForegroundColor Cyan
try {
    # Use tar to extract
    tar -xzf $tempFile -C $Destination --strip-components 1
} catch {
    Write-Error "Extraction failed. Ensure 'tar' command is available."
    exit 1
}

# 7. Cleanup
Remove-Item $tempFile
Write-Host "Deployment Complete! Python $Version installed at: $(Resolve-Path $Destination)" -ForegroundColor Green
