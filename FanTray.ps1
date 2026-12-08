# Fan tray icon: left-click toggles max fan, right-click for menu
$dir = $PSScriptRoot; $stateFile = "$dir\max.on"; $logFile = "$dir\log.txt"
$mtx = New-Object System.Threading.Mutex($false, 'Global\FanTrayApp')
if (-not $mtx.WaitOne(0)) { exit }
Add-Type -AssemblyName System.Windows.Forms, System.Drawing
function Log($s) { Add-Content $logFile ("{0:yyyy-MM-dd HH:mm:ss} [tray] {1}" -f (Get-Date), $s) }
try { $gz = Get-CimInstance -Namespace root\WMI -ClassName LENOVO_GAMEZONE_DATA -ErrorAction Stop } catch { Log "ERROR $($_.Exception.Message)"; exit }
function D($m) { [int](Invoke-CimMethod -InputObject $gz -MethodName $m).Data }

function New-FanIcon([System.Drawing.Color]$color) {
    $bmp = New-Object System.Drawing.Bitmap 32, 32
    $g = [System.Drawing.Graphics]::FromImage($bmp); $g.SmoothingMode = 'AntiAlias'
    $b = New-Object System.Drawing.SolidBrush $color
    for ($i = 0; $i -lt 4; $i++) { $g.TranslateTransform(16, 16); $g.RotateTransform(90 * $i + 20); $g.FillEllipse($b, -5, -16, 10, 16); $g.ResetTransform() }
    $g.FillEllipse([System.Drawing.Brushes]::White, 12, 12, 8, 8); $g.FillEllipse($b, 13, 13, 6, 6)
    $g.Dispose(); [System.Drawing.Icon]::FromHandle($bmp.GetHicon())
}
$iconMax = New-FanIcon ([System.Drawing.Color]::OrangeRed)
$iconNormal = New-FanIcon ([System.Drawing.Color]::FromArgb(0, 120, 215))

$tray = New-Object System.Windows.Forms.NotifyIcon
$menu = New-Object System.Windows.Forms.ContextMenuStrip
$miMax = $menu.Items.Add('Max fan speed'); $miNormal = $menu.Items.Add('Normal fan speed')
[void]$menu.Items.Add('-'); $miExit = $menu.Items.Add('Exit')
$tray.ContextMenuStrip = $menu

function Refresh-Tray {
    try {
        $on = (D 'GetFanCoolingStatus') -eq 1
        $f1 = D 'GetFan1Speed'; $f2 = D 'GetFan2Speed'
        $tray.Icon = if ($on) { $iconMax } else { $iconNormal }
        $tray.Text = "Fan: $(if ($on) {'MAX'} else {'Normal'}) ($f1 / $f2 RPM)"
        $miMax.Checked = $on; $miNormal.Checked = -not $on
        if ($on) { if (-not (Test-Path $stateFile)) { New-Item -ItemType File -Force $stateFile | Out-Null } } else { Remove-Item $stateFile -ErrorAction SilentlyContinue }
        return $on
    } catch { $tray.Text = 'Fan: error'; return $false }
}
function Set-Fan([bool]$max) {
    if ($max) {
        Invoke-CimMethod -InputObject $gz -MethodName SetFanCooling -Arguments @{ Data = [uint32]1 } | Out-Null
        $tray.ShowBalloonTip(3000, 'Fan speed: MAX', 'Fans are ramping up to full speed.', 'Info')
    } else {
        Invoke-CimMethod -InputObject $gz -MethodName SetFanCooling -Arguments @{ Data = [uint32]0 } | Out-Null
        $m = D 'GetSmartFanMode'; Invoke-CimMethod -InputObject $gz -MethodName SetSmartFanMode -Arguments @{ Data = [uint32]$m } | Out-Null
        $tray.ShowBalloonTip(3000, 'Fan speed: NORMAL', 'Fans slow down gradually over about a minute.', 'Info')
    }
    Log "set $(if ($max) {'MAX'} else {'NORMAL'})"
    Start-Sleep -Milliseconds 300; [void](Refresh-Tray)
}

$tray.add_MouseClick({ param($s, $e) if ($e.Button -eq 'Left') { Set-Fan (-not ((D 'GetFanCoolingStatus') -eq 1)) } })
$miMax.add_Click({ Set-Fan $true })
$miNormal.add_Click({ Set-Fan $false })
$miExit.add_Click({ $timer.Stop(); $tray.Visible = $false; $tray.Dispose(); [System.Windows.Forms.Application]::Exit() })

$timer = New-Object System.Windows.Forms.Timer; $timer.Interval = 3000
$timer.add_Tick({ [void](Refresh-Tray) }); $timer.Start()
[void](Refresh-Tray); $tray.Visible = $true
Log 'started'
[System.Windows.Forms.Application]::Run()
