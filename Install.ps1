# Creates the "Fan Max Toggle" desktop shortcut and starts the tray icon with Windows.
param([switch]$NoTray, [switch]$NoDesktop)
$ps = "$env:SystemRoot\System32\WindowsPowerShell\v1.0\powershell.exe"
$shell = New-Object -ComObject WScript.Shell
function New-Shortcut($path, $script, $icon) {
    $s = $shell.CreateShortcut($path)
    $s.TargetPath = $ps
    $s.Arguments = "-NoProfile -ExecutionPolicy Bypass -WindowStyle Hidden -File `"$(Join-Path $PSScriptRoot $script)`""
    $s.WorkingDirectory = $PSScriptRoot
    $s.WindowStyle = 7
    if ($icon) { $s.IconLocation = $icon }
    $s.Save()
    Write-Host "Created $path"
}
if (-not $NoDesktop) {
    New-Shortcut (Join-Path ([Environment]::GetFolderPath('Desktop')) 'Fan Max Toggle.lnk') 'Launch.ps1' "$env:SystemRoot\System32\imageres.dll,109"
}
if (-not $NoTray) {
    $startup = Join-Path ([Environment]::GetFolderPath('Startup')) 'Fan Tray.lnk'
    New-Shortcut $startup 'TrayLaunch.ps1' $null
    Start-Process $startup
    Write-Host 'Tray icon started (look behind the ^ arrow in the taskbar).'
}
