#Requires -Version 5.1
# Launcher for N95 EFI install: requests admin (UAC), runs elevated_install.ps1,
# then prints its log in this window. ASCII only.
$ErrorActionPreference = 'Stop'

$scriptDir = Split-Path -Parent $MyInvocation.MyCommand.Path
$worker    = Join-Path $scriptDir 'elevated_install.ps1'
$log       = Join-Path $scriptDir 'elevated_install.log'

if (-not (Test-Path -LiteralPath $worker)) {
    Write-Host '[ERROR] elevated_install.ps1 not found next to this launcher.' -ForegroundColor Red
    Read-Host 'Press Enter to exit'
    exit 1
}

Write-Host ''
Write-Host 'Requesting administrator rights - click YES in the UAC dialog...' -ForegroundColor Yellow

if (Test-Path -LiteralPath $log) { Remove-Item -LiteralPath $log -Force -ErrorAction SilentlyContinue }

try {
    Start-Process -FilePath 'powershell.exe' -Verb RunAs -ArgumentList @('-NoProfile','-ExecutionPolicy','Bypass','-File',('"{0}"' -f $worker)) -Wait -ErrorAction Stop
} catch {
    Write-Host ('[ERROR] Could not elevate (UAC cancelled?): ' + $_.Exception.Message) -ForegroundColor Red
    Read-Host 'Press Enter to exit'
    exit 1
}

Write-Host ''
if (Test-Path -LiteralPath $log) {
    Get-Content -LiteralPath $log -Encoding UTF8 | ForEach-Object { Write-Host $_ }
} else {
    Write-Host '[ERROR] No log was produced by the elevated process.' -ForegroundColor Red
}
Write-Host ''
Read-Host 'Press Enter to exit'
