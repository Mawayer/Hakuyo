@echo off
setlocal
powershell.exe -NoProfile -File "%~dp0Preview.ps1" -Mode play
if errorlevel 1 pause
