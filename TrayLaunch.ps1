# Starts the FanTray.ps1 tray icon with administrator rights
$script = Join-Path $PSScriptRoot 'FanTray.ps1'
Start-Process powershell.exe -Verb RunAs -WindowStyle Hidden -ArgumentList "-NoProfile -ExecutionPolicy Bypass -WindowStyle Hidden -STA -File `"$script`""
