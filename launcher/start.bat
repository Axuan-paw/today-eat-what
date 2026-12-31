@echo off
cd /d "%~dp0"
if not exist "runtime\python\pythonw.exe" (
  echo Runtime not found. Please extract the full startup package again.
  pause
  exit /b 1
)
start "" "runtime\python\pythonw.exe" "launcher.py"
exit /b 0
