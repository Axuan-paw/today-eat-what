@echo off
cd /d "%~dp0"
if not exist "runtime\python\pythonw.exe" (
  echo Runtime not found. Please extract the full startup package again.
  pause
  exit /b 1
)
if not exist "start.vbs" (
  echo start.vbs not found. Please extract the full startup package again.
  pause
  exit /b 1
)
start "" "%WINDIR%\System32\wscript.exe" "%~dp0start.vbs"
exit /b 0
