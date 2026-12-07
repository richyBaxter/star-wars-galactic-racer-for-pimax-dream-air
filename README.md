# STAR WARS: Galactic Racer VR launcher for Pimax (UEVR over OpenXR)

## What it does

`Launch-GalacticRacerVR.cmd` starts STAR WARS: Galactic Racer through Steam, answers the game's "WARNING: Known issues with graphics driver" box with No, waits for the game window and then a further 30 seconds for the title screen, and starts UEVR's own injector in attach mode so it injects using the OpenXR runtime you saved in it. It then closes the injector window, waits until UEVR's log reports the OpenXR session is ready, closes the UEVR menu that opens on injection (Insert), and leaves the game window in focus so the gamepad reaches the game. The script injects nothing itself; the injection is done by UEVR's injector.

## Requirements

- Windows.
- STAR WARS: Galactic Racer on Steam.
- A Pimax headset with Pimax Play installed and Pimax OpenXR set as the active OpenXR runtime (Pimax Play, General tab).
- UEVR nightly from https://github.com/praydog/UEVR-nightly, extracted to `C:\UEVR` (or pass `-UevrDir`).
- The .NET 6 Desktop Runtime (x64). Without it `UEVRInjector.exe` closes silently with no window or message.
- joeyhodge's Galactic Racer backend: `UEVRBackend.dll` from https://github.com/joeyhodge/UEVR, release tag `102226SWGRNoBarsJustCarsp4`. Close the injector, then copy it over the nightly's `UEVRBackend.dll` in the UEVR folder (keep a copy of the original).
- The SWGR-VR-Cockpit profile v2.2.0 from https://github.com/unuruu5760/SWGR-VR-Cockpit (`SWGR-Win64-Shipping.zip`), imported with the injector's Import Config button.

## One-time setup

1. Run `UEVRInjector.exe`, tick OpenXR, and close the injector normally with its window close button. It only saves the runtime choice on a normal close; if it is killed it goes back to OpenVR.
2. In the game's Options > Visuals, set Display Mode to Windowed, Aspect Ratio 16:9, and Frame Generation off.
3. In the profile's `config.txt` (`%APPDATA%\UnrealVRMod\SWGR-Win64-Shipping\config.txt`), with the game closed, set:

   ```
   FrameworkConfig_EnableL3R3Toggle=true
   FrameworkConfig_L3R3LongPress=true
   OpenXR_ResolutionScale=0.750000
   VR_Compatibility_SWGRLetterboxingFix=true
   ```

   With the long press, a quick accidental L3+R3 during a race no longer opens the UEVR menu. A resolution scale of 0.75 gave 3820 x 3067 per eye on a Pimax Dream Air (1.0 gave 5106 x 4100). The letterboxing fix is joeyhodge's option for the right eye going black in cinematic shots; add the line if it is not in the file. These are the values the launcher was tested with.
4. Close the UEVR menu with Insert (or a long L3+R3), not with the window's X: the X only collapses it, and a collapsed menu is still open and still takes the gamepad.

## Usage

Double-click `Launch-GalacticRacerVR.cmd`, put the headset on and look straight ahead. Do not click into other windows once the game is running: the game is windowed and only gets gamepad input while it has focus.

Optional parameters (pass them to the `.cmd` or the `.ps1`):

| Parameter | Default | What it does |
|---|---|---|
| `-UevrDir` | `C:\UEVR` | Folder holding `UEVRInjector.exe` |
| `-AudioDevice` | none | Part of a playback device name to switch Windows audio to first. Needs the AudioDeviceCmdlets PowerShell module; skipped with a message otherwise |
| `-MaxGpu0UsedMiB` | 0 (off) | Stop before starting the game if GPU 0 already has more than this many MiB in use. Skipped if `nvidia-smi` is missing |
| `-DelayAfterWindow` | 30 | Seconds to wait after the game window appears before injecting |

Example: `Launch-GalacticRacerVR.cmd -AudioDevice "Speakers" -MaxGpu0UsedMiB 16000`

To recentre the view with the gamepad: hold L3+R3 to open the UEVR menu, hold RT and press Y, then hold L3+R3 to close the menu.

## Known limits

As tested on 7 December 2026 against game build Auto-399168 (Steam build 27200067):

- The right eye can go black in transitions, such as the race start and crash replays.
- Post-race screens can crash the game.
- Frame rate was around 35-42 fps in races at 90 Hz on an RTX 4090 at UEVR resolution scale 0.75.
- DLSS upscaling and frame generation caused crashes.
- The optional NoBlackBars pak from the profile stopped the game launching after the 7 December update.
- Anything that takes window focus, or an open UEVR menu, stops the gamepad reaching the game.

## Credits

- praydog for UEVR.
- joeyhodge for the Galactic Racer UEVR backend.
- unuruu5760 and Nero, madscy and elliotttate for the SWGR-VR-Cockpit profile.

## Disclaimer

This is an unofficial tool. It is not affiliated with or endorsed by Lucasfilm, EA/Secret Mode, Fuse Games or Pimax. Use it at your own risk.
