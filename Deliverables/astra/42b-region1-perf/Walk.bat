@echo off
setlocal
title Hakuyo - Dusk Coast 42b
powershell.exe -NoProfile -ExecutionPolicy Bypass -File "%~dp0Walk.ps1"
if errorlevel 1 pause
