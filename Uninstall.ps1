# Removes the shortcuts created by Install.ps1 and stops the tray icon.
Remove-Item (Join-Path ([Environment]::GetFolderPath('Desktop')) 'Fan Max Toggle.lnk') -ErrorAction SilentlyContinue
Remove-Item (Join-Path ([Environment]::GetFolderPath('Startup')) 'Fan Tray.lnk') -ErrorAction SilentlyContinue
Get-CimInstance Win32_Process -Filter "Name='powershell.exe'" | Where-Object { $_.CommandLine -match 'FanTray\.ps1' } | ForEach-Object { Stop-Process -Id $_.ProcessId -Force -ErrorAction SilentlyContinue }
Write-Host 'Fan Toggle shortcuts removed. If the tray icon is still showing (it runs as admin), right-click it and choose Exit.'
