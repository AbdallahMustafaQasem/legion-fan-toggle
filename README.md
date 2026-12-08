# Legion Fan Toggle

One-click **max fan speed** toggle for Lenovo Legion laptops on Windows. It gives you a desktop shortcut and a system tray icon, with no extra software to install. It uses only PowerShell and Lenovo's built-in firmware (WMI) interface, the same switch Lenovo Vantage uses.

- **Desktop shortcut:** double-click to switch between max fan speed and normal.
- **Tray icon:** left-click to toggle and right-click for a menu. The icon is orange-red when max fan is on and blue when it's off. Hover over it to see the current fan speeds (RPM).
- **Windows notifications:** you get a notification each time the mode changes.
- **Starts with Windows:** the tray icon starts automatically when you sign in.

> Tested on a **Lenovo Legion 5 15ARH05H (82B1)**. It should work on other Legion models that have the `LENOVO_GAMEZONE_DATA` WMI class with `SetFanCooling` (see [Compatibility](#compatibility)).

## Install

1. Download this repository, either as a ZIP (**Code → Download ZIP**) or with git:
   ```powershell
   git clone https://github.com/AbdallahMustafaQasem/legion-fan-toggle.git
   ```
   Put the folder somewhere permanent, such as `Documents\legion-fan-toggle`. The shortcuts point to this folder.
2. Open PowerShell in that folder and run:
   ```powershell
   powershell -ExecutionPolicy Bypass -File .\Install.ps1
   ```
   This creates:
   - a **Fan Max Toggle** shortcut on your desktop
   - a **Fan Tray** shortcut in your Startup folder, and starts the tray icon right away

   Options: `-NoTray` (desktop shortcut only) or `-NoDesktop` (tray icon only).

The tray icon first appears in the hidden-icons menu (the **^** arrow next to the clock). Drag it onto the taskbar to keep it visible.

## Usage

| Action | Result |
| --- | --- |
| Double-click **Fan Max Toggle** on the desktop | Toggles max fan ↔ normal |
| Left-click the tray icon | Toggles max fan ↔ normal |
| Right-click the tray icon | Menu: **Max fan speed** / **Normal fan speed** / **Exit** |
| Hover over the tray icon | Shows the mode and both fan speeds, e.g. `Fan: MAX (5500 / 5400 RPM)` |

When you switch back to normal, the fans slow down gradually over about a minute. The firmware lowers the speed step by step, so this is expected.

## How it works

Lenovo Legion firmware exposes a WMI class, `root\WMI : LENOVO_GAMEZONE_DATA`, that the scripts call:

| Method | Used for |
| --- | --- |
| `GetFanCoolingStatus` | Read whether max fan is on (`1`) or off (`0`) |
| `SetFanCooling(1 / 0)` | Turn max fan on or off |
| `GetSmartFanMode` / `SetSmartFanMode` | Re-apply the current power mode (Quiet / Balanced / Performance) when going back to normal, so the normal fan curve takes over again |
| `GetFan1Speed` / `GetFan2Speed` | Fan RPM shown in the tray tooltip |

These methods need administrator rights, so the launchers start the real scripts with `Start-Process -Verb RunAs`.

To check the current state yourself, run this in an elevated PowerShell:

```powershell
$gz = Get-CimInstance -Namespace root\WMI -ClassName LENOVO_GAMEZONE_DATA
(Invoke-CimMethod -InputObject $gz -MethodName GetFanCoolingStatus).Data   # 1 = max, 0 = normal
(Invoke-CimMethod -InputObject $gz -MethodName GetFan1Speed).Data          # RPM
```

## Files

| File | Purpose |
| --- | --- |
| `FanToggle.ps1` | Toggles max fan once and shows a notification (needs admin) |
| `Launch.ps1` | Starts `FanToggle.ps1` as admin; the desktop shortcut runs this |
| `FanTray.ps1` | The tray icon app (needs admin, single instance) |
| `TrayLaunch.ps1` | Starts `FanTray.ps1` as admin; the Startup shortcut runs this |
| `Install.ps1` | Creates the desktop and Startup shortcuts |
| `Uninstall.ps1` | Removes the shortcuts and stops the tray icon |

At runtime the scripts also create `log.txt` (a line per action, useful for troubleshooting) and `max.on` (a marker file that exists while max fan is on). Both are git-ignored.

## Compatibility

To check whether your laptop has the interface, run this in an **elevated** PowerShell:

```powershell
Get-CimClass -Namespace root\WMI -ClassName LENOVO_GAMEZONE_DATA |
  Select-Object -ExpandProperty CimClassMethods | Where-Object Name -like '*FanCooling*'
```

If it lists `SetFanCooling` and `GetFanCoolingStatus`, the scripts should work. Note that some models report `IsSupportFanCooling = 0` but still respond to `SetFanCooling`; the tested Legion 5 does this.

Newer Legion models (2022 and later) may use a different interface (`LENOVO_FAN_METHOD`). They aren't supported yet; pull requests are welcome.

## Troubleshooting

- **A Windows "Yes/No" (UAC) prompt appears:** click **Yes**. Admin rights are required. Whether you see a prompt depends on your UAC settings.
- **Nothing happens:** check `log.txt` in the project folder. If there's no new line, the script didn't start. Make sure the folder still exists at the path the shortcut points to, and run `Install.ps1` again if you moved it.
- **The fans stay loud after switching to normal:** wait about a minute. In **Performance** mode (Fn+Q) the fans also run faster under load. Switch to Quiet or Balanced for lower noise.
- **There's a popup instead of a notification:** this is the fallback when Windows notifications are unavailable, for example when Focus / Do Not Disturb is on.

## Uninstall

```powershell
powershell -ExecutionPolicy Bypass -File .\Uninstall.ps1
```

Then delete the folder.

## Disclaimer

This project isn't affiliated with or endorsed by Lenovo. It calls the laptop's own firmware interface, the same one Lenovo Vantage uses, but you use it at your own risk. Running fans at maximum speed is safe but increases noise and wear.

## License

[MIT](LICENSE)
