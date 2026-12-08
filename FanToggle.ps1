# Toggles Lenovo Legion "max fan speed" on/off and shows a Windows notification
function Show-Note([string]$title, [string]$body) {
    try {
        [Windows.UI.Notifications.ToastNotificationManager, Windows.UI.Notifications, ContentType = WindowsRuntime] | Out-Null
        [Windows.Data.Xml.Dom.XmlDocument, Windows.Data.Xml.Dom.XmlDocument, ContentType = WindowsRuntime] | Out-Null
        $t = [Security.SecurityElement]::Escape($title); $b = [Security.SecurityElement]::Escape($body)
        $xml = New-Object Windows.Data.Xml.Dom.XmlDocument
        $xml.LoadXml("<toast><visual><binding template='ToastGeneric'><text>$t</text><text>$b</text></binding></visual><audio silent='true'/></toast>")
        $app = '{1AC14E77-02E7-4E5D-B744-2EB1AE5198B7}\WindowsPowerShell\v1.0\powershell.exe'
        [Windows.UI.Notifications.ToastNotificationManager]::CreateToastNotifier($app).Show([Windows.UI.Notifications.ToastNotification]::new($xml))
    } catch {
        Add-Type -AssemblyName System.Windows.Forms
        [System.Windows.Forms.MessageBox]::Show("$title`n$body", "Fan Toggle") | Out-Null
    }
}
$dir = $PSScriptRoot; $stateFile = "$dir\max.on"; $logFile = "$dir\log.txt"
function Log($s) { Add-Content $logFile ("{0:yyyy-MM-dd HH:mm:ss} {1}" -f (Get-Date), $s) }
try {
    $gz = Get-CimInstance -Namespace root\WMI -ClassName LENOVO_GAMEZONE_DATA -ErrorAction Stop
    $status = [int](Invoke-CimMethod -InputObject $gz -MethodName GetFanCoolingStatus).Data
    $isMax = ($status -eq 1) -or (Test-Path $stateFile)
    Log "run: status=$status stateFile=$(Test-Path $stateFile) -> going $(if ($isMax) {'NORMAL'} else {'MAX'})"
    if ($isMax) {
        Invoke-CimMethod -InputObject $gz -MethodName SetFanCooling -Arguments @{ Data = [uint32]0 } | Out-Null
        $m = (Invoke-CimMethod -InputObject $gz -MethodName GetSmartFanMode).Data
        Invoke-CimMethod -InputObject $gz -MethodName SetSmartFanMode -Arguments @{ Data = [uint32]$m } | Out-Null
        Remove-Item $stateFile -ErrorAction SilentlyContinue
        Show-Note "Fan speed: NORMAL" "Max fan is off. Fans slow down gradually over about a minute."
    } else {
        Invoke-CimMethod -InputObject $gz -MethodName SetFanCooling -Arguments @{ Data = [uint32]1 } | Out-Null
        New-Item -ItemType File -Force $stateFile | Out-Null
        Show-Note "Fan speed: MAX" "Fans are ramping up to full speed. Run the shortcut again to go back to normal."
    }
    Start-Sleep 1
    Log ("after: status=" + (Invoke-CimMethod -InputObject $gz -MethodName GetFanCoolingStatus).Data)
} catch {
    Log "ERROR $($_.Exception.Message)"
    Show-Note "Fan Toggle failed" "$($_.Exception.Message) - run the shortcut as administrator."
}

