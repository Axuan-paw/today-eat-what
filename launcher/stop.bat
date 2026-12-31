@echo off
cd /d "%~dp0"
if not exist "runtime\python\python.exe" (
  echo Runtime not found.
  pause
  exit /b 1
)
"runtime\python\python.exe" "stop.py"
exit /b 0
