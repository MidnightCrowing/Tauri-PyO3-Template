<#
.SYNOPSIS
    Convenience wrapper to run 'pip' using the local bundled Python environment.

.DESCRIPTION
    This script locates the local python.exe (downloaded by download_pbs.ps1)
    and forwards any arguments to 'python -m pip'.

.EXAMPLE
    .\pip.ps1 install numpy
    .\pip.ps1 list
    .\pip.ps1 install -r requirements.txt
#>

$ErrorActionPreference = "Stop"
$PythonExe = Join-Path $PSScriptRoot ".python\python.exe"

if (-not (Test-Path $PythonExe)) {
    Write-Warning "Python executable not found at: $PythonExe"
    Write-Error "Please run 'scripts/download_pbs.ps1' first to download the runtime."
    exit 1
}

# Forward all arguments to the bundled pip
& $PythonExe -m pip $args
