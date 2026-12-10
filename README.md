# AirPods Auto Switch for Windows

This is a best-effort Windows helper for AirPods and other Bluetooth headphones.

It cannot join Apple's official AirPods automatic switching system. Apple's feature
works between Apple devices signed in to the same Apple Account, while Windows only
sees the headphones as a normal Bluetooth audio device.

What this helper can do:

- Watch the current Windows output level.
- When this PC starts playing audio, ask Windows to connect a paired Bluetooth
  audio device whose name matches `AirPods`.
- Optionally set the matching AirPods audio endpoint as the default Windows output.
- Optionally disconnect the AirPods after this PC has been idle for a while.

What it cannot do by itself:

- Know that your iPhone or iPad started playing audio.
- Force iOS to release the AirPods in the same way Apple's private auto-switching
  does.
- Guarantee instant switching. Windows Bluetooth behavior depends on the Bluetooth
  adapter, driver, headset firmware, and whether another device is actively using
  the headphones.

## Requirements

- Windows 10 or later, with Bluetooth turned on.
- Windows PowerShell 5.1, the `powershell.exe` included with Windows.
- Headphones already paired in Windows Bluetooth settings.

Building the optional single-file package also needs IExpress (`iexpress.exe`, included
with Windows) and the .NET Framework C# compiler (`csc.exe`).

## Quick Start

### Desktop app

Double-click:

```text
Start-AirPodsAutoSwitchApp.cmd
```

Or from PowerShell:

```powershell
.\AirPodsAutoSwitchApp.ps1
```

In the app:

- Pick `所有 AirPods` to let Windows try every paired AirPods-like device, or pick
  a specific paired headset.
- Click `开启自动切换` / `关闭自动切换` to turn the watcher on or off.
- Click `立即连接` to test the selected device immediately.
- Close the window while auto switch is running to keep it in the system tray.

Settings are saved in `%APPDATA%\AirPodsAutoSwitchApp\config.json`, so they also
persist when the app is launched from the packaged `.exe`.

### Single-file package

The scripts above are how you run this project. The `.exe` is an optional package
of those same files, built on Windows:

```powershell
.\Build-AppPackage.ps1
```

The package is written to `dist\AirPodsAutoSwitchApp.exe`. `dist\` is build output
and is not committed. Build from an ASCII path that does not contain `%`. IExpress
stores that path in a SED file, treats `%` as a variable, and the file is written
as ASCII.

To publish a downloadable exe, run that build on Windows and attach
`dist\AirPodsAutoSwitchApp.exe` to a GitHub Release. Do not commit the file.

### Command line

Open PowerShell in this folder and list detected devices first:

```powershell
.\AirPodsAutoSwitch.ps1 -ListDevices
```

Run the local auto-connect loop:

```powershell
.\AirPodsAutoSwitch.ps1 -DeviceNamePattern "AirPods" -AudioEndpointNamePattern "AirPods"
```

If Windows does not connect when audio starts, retry with a service toggle:

```powershell
.\AirPodsAutoSwitch.ps1 -DeviceNamePattern "AirPods" -AudioEndpointNamePattern "AirPods" -ForceReconnect
```

Connect or disconnect once and exit. `-DisconnectNow` returns a non-zero exit code
when no matching Bluetooth audio service was disabled:

```powershell
.\AirPodsAutoSwitch.ps1 -DeviceNamePattern "AirPods" -AudioEndpointNamePattern "AirPods" -ConnectNow
.\AirPodsAutoSwitch.ps1 -DeviceNamePattern "AirPods" -DisconnectNow
```

Disconnect after 3 minutes of no local playback:

```powershell
.\AirPodsAutoSwitch.ps1 -DeviceNamePattern "AirPods" -AudioEndpointNamePattern "AirPods" -DisconnectWhenIdle -IdleDisconnectSeconds 180
```

Check that the PowerShell files parse:

```powershell
.\Test-ScriptSyntax.ps1
```

## Notes

- Pair the AirPods with Windows manually before using this helper.
- Leave Bluetooth enabled in Windows.
- Keep the AirPods out of the case and nearby.
- `-ForceReconnect` and `-DisconnectWhenIdle` toggle the Bluetooth audio service
  state for the matched device. If Windows gets confused, run the script again
  without `-DisconnectWhenIdle`, or reconnect from Windows Bluetooth settings.
- For real "whichever computer plays" switching across multiple Windows PCs, each
  PC needs a small companion app and a shared coordination channel. This script is
  the local trigger piece.
