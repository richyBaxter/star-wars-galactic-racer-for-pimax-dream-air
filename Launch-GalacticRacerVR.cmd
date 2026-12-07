@echo off
rem Double-click launcher: runs Launch-GalacticRacerVR.ps1 with PowerShell 7 if present, else Windows PowerShell.
where pwsh >nul 2>nul
if %errorlevel%==0 (
  pwsh -NoProfile -ExecutionPolicy Bypass -File "%~dp0Launch-GalacticRacerVR.ps1" %*
) else (
  powershell -NoProfile -ExecutionPolicy Bypass -File "%~dp0Launch-GalacticRacerVR.ps1" %*
)
