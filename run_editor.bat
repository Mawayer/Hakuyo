@echo off
setlocal EnableExtensions

rem =====================================================================
rem  GODOT_PATH  -  full path to the Godot 4.8 executable (same as run_game.bat).
rem =====================================================================
set "GODOT_PATH=C:\Users\lioro\OneDrive\Desktop\Godot_v4.8-stable\Godot_v4.8-stable_win64_console.exe"

set "PROJECT_DIR=%~dp0."

set "GODOT_EXE="
if exist "%GODOT_PATH%" set "GODOT_EXE=%GODOT_PATH%"
if not defined GODOT_EXE (
    where godot >nul 2>nul
    if not errorlevel 1 set "GODOT_EXE=godot"
)

if not defined GODOT_EXE (
    echo.
    echo  [ChibiValley] Could not find Godot 4.8.
    echo  Checked GODOT_PATH "%GODOT_PATH%" and "godot" on the PATH.
    echo  Fix: edit GODOT_PATH at the top of run_editor.bat.
    echo.
    pause
    exit /b 1
)

echo [ChibiValley] Opening the editor: "%GODOT_EXE%"
set "GODOT_PATH=%GODOT_EXE%"
powershell -NoProfile -ExecutionPolicy Bypass -File "%~dp0tools\godot.ps1" --editor %*
set "EXIT_CODE=%ERRORLEVEL%"
if not "%EXIT_CODE%"=="0" (
    echo.
    echo [ChibiValley] The editor exited with error code %EXIT_CODE%.
    pause
)
exit /b %EXIT_CODE%
