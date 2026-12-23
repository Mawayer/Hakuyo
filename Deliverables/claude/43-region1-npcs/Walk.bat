@echo off
setlocal
title Hakuyo - Dusk Coast townsfolk (Pack 43)
powershell.exe -NoProfile -ExecutionPolicy Bypass -File "%~dp0Walk.ps1"
if errorlevel 1 pause
