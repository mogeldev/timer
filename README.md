# timer

[![Build Status](https://github.com/mogeldev/timer/actions/workflows/build.yml/badge.svg)](https://github.com/mogeldev/timer/actions/workflows/build.yml)

Small always-on-top widget for running several countdown timers at once. Pure PowerShell 5.1 with Windows Forms: nothing to install on Windows 10 or 11.

## Run

```powershell
powershell -ExecutionPolicy Bypass -File timers.ps1
```

Add `-WindowStyle Hidden` before `-File` to hide the console window.

## Use

Enter a name (optional) and a duration ("Dauer"), then press Enter or **+ Add**.

| Input     | Duration               |
|-----------|------------------------|
| `90`      | 90 minutes             |
| `1:30`    | 1 minute 30 seconds    |
| `1:30:00` | 1 hour 30 minutes      |

Each timer has **Start/Pause**, **Reset** and **X** (remove). A finished timer beeps and flashes red until you reset or remove it. Timers are not saved when the window is closed.

## Test

```powershell
powershell -ExecutionPolicy Bypass -File timers.test.ps1
```

The test briefly opens the window.
