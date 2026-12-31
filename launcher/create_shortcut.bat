@echo off
cd /d "%~dp0"
powershell.exe -NoProfile -ExecutionPolicy Bypass -File "create_shortcut.ps1" -PackageDir "%~dp0."
pause
