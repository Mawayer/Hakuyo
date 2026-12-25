@echo off
setlocal EnableExtensions

rem =====================================================================
rem  GODOT_PATH  -  full path to the Godot 4.8 executable.
rem  Edit this line if you move Godot. The "_console" build is used so
rem  errors stay readable in this window.
rem =====================================================================
set "GODOT_PATH=C:\Users\lioro\OneDrive\Desktop\Godot_v4.8-stable\Godot_v4.8-stable_win64_console.exe"

rem  Plays Sunshower, the umbrella game in the sunshower folder. run_game.bat still plays the current game.

set "GODOT_EXE="
if exist "%GODOT_PATH%" set "GODOT_EXE=%GODOT_PATH%"
if not defined GODOT_EXE (
    where godot >nul 2>nul
    if not errorlevel 1 set "GODOT_EXE=godot"
)

if not defined GODOT_EXE (
    echo.
    echo  [Sunshower] Could not find Godot 4.8.
    echo.
    echo  Checked GODOT_PATH:
    echo     "%GODOT_PATH%"
    echo  and "godot" on the PATH.
    echo.
    echo  Fix: open run_sunshower.bat in a text editor and set GODOT_PATH at the top
    echo  to the full path of Godot_v4.8-stable_win64_console.exe ^(or the
    echo  non-console .exe^). If Godot is inside OneDrive, make sure the folder
    echo  is downloaded locally ^("Always keep on this device"^).
    echo.
    pause
    exit /b 1
)

echo [Sunshower] Starting: "%GODOT_EXE%"
set "GODOT_PATH=%GODOT_EXE%"
powershell -NoProfile -ExecutionPolicy Bypass -File "%~dp0sunshower\tools\play.ps1" %*
set "EXIT_CODE=%ERRORLEVEL%"

if not "%EXIT_CODE%"=="0" (
    echo.
    echo [Sunshower] The game exited with error code %EXIT_CODE%. Read the messages above.
    pause
)
exit /b %EXIT_CODE%
