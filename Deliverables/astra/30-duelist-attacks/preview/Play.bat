@echo off
setlocal
cd /d "%~dp0"
powershell.exe -NoProfile -ExecutionPolicy Bypass -File ".\Run.ps1" --headless --import
if errorlevel 1 goto fail
powershell.exe -NoProfile -ExecutionPolicy Bypass -File ".\Run.ps1" --disable-vsync --max-fps 144 %*
if errorlevel 1 goto fail
exit /b 0
:fail
echo The showcase could not start. See cache\session.log.
pause
exit /b 1

