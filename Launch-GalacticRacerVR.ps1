<#
.SYNOPSIS
  Starts STAR WARS: Galactic Racer in VR on a Pimax headset (UEVR over OpenXR) with no manual steps.

.DESCRIPTION
  1. Optionally switches Windows audio to a named playback device.
  2. Optionally checks that GPU 0 is not already busy (for example with another app holding VRAM).
  3. Starts the game through Steam unless it is already running.
  4. Answers the game's "WARNING: Known issues with graphics driver" box with No, waits for the
     game window, then waits a further delay for the title screen.
  5. Starts UEVR's own injector in attach mode. The injector does the injection, using the runtime
     (OpenXR) saved in its settings. This script never injects anything itself.
  6. Closes the injector window, waits for the OpenXR session, closes UEVR's auto-opened menu with
     Insert, and gives the game window focus so the gamepad reaches the game.

.PARAMETER UevrDir
  Folder holding UEVRInjector.exe. Default C:\UEVR.

.PARAMETER AudioDevice
  Optional part of a playback device name (for example "Speakers"). Needs the AudioDeviceCmdlets
  module; skipped with a message if the module is missing or no device matches.

.PARAMETER MaxGpu0UsedMiB
  Optional. Stop if GPU 0 already has more than this many MiB in use. 0 (default) skips the check;
  it is also skipped if nvidia-smi is not found.

.PARAMETER DelayAfterWindow
  Seconds to wait after the game window appears before starting the injector. Default 30.
#>
param(
  [string]$UevrDir = 'C:\UEVR',
  [string]$AudioDevice = '',
  [int]$MaxGpu0UsedMiB = 0,
  [int]$DelayAfterWindow = 30
)

$exe = 'SWGR-Win64-Shipping'
$injector = Join-Path $UevrDir 'UEVRInjector.exe'

function Say($m) { Write-Host ("[{0}] {1}" -f (Get-Date -Format HH:mm:ss), $m) }
function Stop-Launcher($m) { Say "STOP: $m"; Read-Host 'Press Enter to close'; exit 1 }

# Window focus and key presses only (user32 SetForegroundWindow / keybd_event). No injection.
if (-not ('Win' -as [type])) {
  Add-Type @"
using System; using System.Runtime.InteropServices;
public static class Win {
  [DllImport("user32.dll")] public static extern bool SetForegroundWindow(IntPtr h);
  [DllImport("user32.dll")] public static extern void keybd_event(byte k, byte s, uint f, UIntPtr e);
}
"@
}

# Windows only lets a process take the foreground after a key event, so tap Alt first.
function Focus-Game($proc) {
  [Win]::keybd_event(0x12, 0, 0, [UIntPtr]::Zero); [Win]::keybd_event(0x12, 0, 2, [UIntPtr]::Zero)
  [Win]::SetForegroundWindow($proc.MainWindowHandle) | Out-Null
}

function Get-GameWindow {
  Get-Process $exe -ErrorAction SilentlyContinue | Where-Object MainWindowHandle -ne 0 | Select-Object -First 1
}

if (-not (Test-Path $injector)) { Stop-Launcher "UEVRInjector.exe not found in $UevrDir (use -UevrDir)." }

# 1. Audio (optional)
if ($AudioDevice) {
  try {
    Import-Module AudioDeviceCmdlets -ErrorAction Stop
    $d = Get-AudioDevice -List | Where-Object { $_.Type -eq 'Playback' -and $_.Name -like "*$AudioDevice*" } | Select-Object -First 1
    if ($d) { Set-AudioDevice -Index $d.Index | Out-Null; Say "Audio: $($d.Name.Trim())" }
    else { Say "Audio: no playback device matching '$AudioDevice' - left as is" }
  } catch { Say "Audio: skipped ($($_.Exception.Message))" }
}

# 2. GPU check (optional) - a GPU already full of other work starves the game and can crash UEVR
if ($MaxGpu0UsedMiB -gt 0) {
  if (Get-Command nvidia-smi -ErrorAction SilentlyContinue) {
    $used = [int]((nvidia-smi --query-gpu=memory.used --format=csv,noheader,nounits -i 0).Trim())
    if ($used -gt $MaxGpu0UsedMiB) { Stop-Launcher "GPU0 already has $used MiB in use (limit $MaxGpu0UsedMiB). Free the GPU and run again." }
    Say "GPU0 in use: $used MiB - OK"
  } else { Say 'GPU check: nvidia-smi not found - skipped' }
}

# 3. Start the game unless it is already running; close any open injector window first
Get-Process UEVRInjector -ErrorAction SilentlyContinue | ForEach-Object { $null = $_.CloseMainWindow() }
if (-not (Get-Process $exe -ErrorAction SilentlyContinue)) { Start-Process 'steam://rungameid/4078430'; Say 'Starting the game via Steam' }
else { Say 'Game already running' }

# 4. Wait for the game window (up to 10 minutes, to allow for a Steam update)
$g = $null; $end = (Get-Date).AddMinutes(10)
while ((Get-Date) -lt $end) { $g = Get-GameWindow; if ($g) { break }; Start-Sleep 2 }
if (-not $g) { Stop-Launcher 'the game window did not appear (Steam update or launch failure?)' }

if ($g.Modules | Where-Object ModuleName -eq 'UEVRBackend.dll') {
  Say 'UEVR is already injected into this game process'
} else {
  # The game may open a modal "WARNING: Known issues with graphics driver" (Yes/No) box and renders
  # nothing until it is answered. Answer No (Yes opens a browser). Then wait for the "STAR WARS" title.
  $end = (Get-Date).AddSeconds(45)
  while ((Get-Date) -lt $end) {
    $g = Get-GameWindow
    if ($g -and $g.MainWindowTitle -like 'WARNING: Known issues*') {
      [Win]::SetForegroundWindow($g.MainWindowHandle) | Out-Null; Start-Sleep -Milliseconds 400
      [Win]::keybd_event(0x4E, 0, 0, [UIntPtr]::Zero); [Win]::keybd_event(0x4E, 0, 2, [UIntPtr]::Zero)   # N = No
      Say 'Dismissed the game''s graphics-driver warning (No)'; Start-Sleep 2
    } elseif ($g -and $g.MainWindowTitle -like 'STAR WARS*') { break }
    Start-Sleep 1
  }
  if (-not $g) { Stop-Launcher 'the game window closed before UEVR could start' }
  Say "Game window up (pid $($g.Id)); waiting $DelayAfterWindow s for the title screen"
  Start-Sleep $DelayAfterWindow

  # 5. UEVR's own injector in attach mode: it injects as soon as it sees the game, using the saved
  #    OpenXR choice (tick OpenXR in the injector once and close it normally so the choice is saved).
  Start-Process $injector -ArgumentList "--attach=$exe.exe" -WorkingDirectory $UevrDir
  Say 'UEVR injector started in attach mode'
  $end = (Get-Date).AddSeconds(60); $ok = $false
  while ((Get-Date) -lt $end) {
    Start-Sleep 2
    $p = Get-Process -Id $g.Id -ErrorAction SilentlyContinue
    if (-not $p) { break }
    if ($p.Modules | Where-Object ModuleName -eq 'UEVRBackend.dll') { $ok = $true; break }
  }
  if (-not $ok) { Stop-Launcher 'UEVR did not load into the game within 60 s' }
  $mods = ((Get-Process -Id $g.Id).Modules | Where-Object ModuleName -match 'UEVR|openxr_loader|PiOpenXR').ModuleName -join ', '
  Say "Injected. Loaded: $mods"
  Start-Sleep 3

  # 6. Close the injector window (UEVR keeps running inside the game)
  Get-Process UEVRInjector -ErrorAction SilentlyContinue | ForEach-Object { $null = $_.CloseMainWindow() }

  # 7. UEVR opens its own menu when it injects, and an open menu takes the gamepad (RT becomes a UEVR
  #    shortcut). Wait for the OpenXR session, then close the menu with Insert.
  $log = Join-Path $env:APPDATA "UnrealVRMod\$exe\log.txt"
  $end = (Get-Date).AddSeconds(45); $ready = $false
  while ((Get-Date) -lt $end) {
    Start-Sleep 1
    if ((Test-Path $log) -and (Select-String -Path $log -Pattern 'Session is READY' -Quiet)) { $ready = $true; break }
  }
  Say ("OpenXR session " + $(if ($ready) { 'ready' } else { 'not confirmed within 45 s' }))
  Start-Sleep 5
  $g = Get-GameWindow
  if ($g) {
    Focus-Game $g; Start-Sleep -Milliseconds 500
    [Win]::keybd_event(0x2D, 0, 0, [UIntPtr]::Zero); Start-Sleep -Milliseconds 60; [Win]::keybd_event(0x2D, 0, 2, [UIntPtr]::Zero)   # Insert
    Say 'Closed the UEVR menu (Insert). If the UEVR panel is still showing, press Insert once.'
  }
}

# 8. Leave the game window in front so the gamepad reaches it
Start-Sleep 2
$g = Get-GameWindow
if ($g) { Focus-Game $g }
Say 'Game has focus. Put the headset on, look straight ahead, and play. (Insert = UEVR menu; close it with Insert.)'
Start-Sleep 5
