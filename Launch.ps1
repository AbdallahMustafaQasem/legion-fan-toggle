# Starts FanToggle.ps1 with administrator rights (needed for Lenovo's fan WMI interface)
$script = Join-Path $PSScriptRoot 'FanToggle.ps1'
Start-Process powershell.exe -Verb RunAs -WindowStyle Hidden -ArgumentList "-NoProfile -ExecutionPolicy Bypass -WindowStyle Hidden -File `"$script`""
