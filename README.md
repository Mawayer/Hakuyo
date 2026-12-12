# ChibiValley — combat-feel proof of concept

A 2.5D chibi action RPG prototype in **Godot 4.8** (Compatibility renderer).
Toon-shaded low-poly 3D characters with painted textures, one fixed orthographic camera,
one small arena. The only goal of this build is how **combat plays and feels**.

## How to run

| File | What it does |
|---|---|
| `run_game.bat` | Double-click to play. |
| `run_editor.bat` | Opens the project in the Godot editor. |

Both files have a **`GODOT_PATH`** line at the top with the full path to Godot 4.8:

```
C:\Users\lioro\OneDrive\Desktop\Godot_v4.8-stable\Godot_v4.8-stable_win64_console.exe
```

If that file is missing, the BAT falls back to `godot` on your PATH. If neither works, it prints what to fix and waits.
If the game exits with an error, the window stays open so you can read it.

Extra command-line options (after `--`), for example `run_game.bat -- --screenshot=C:/temp/shot.png`:

| Option | Effect |
|---|---|
| `--screenshot=<path>` | Saves a PNG after `--screenshot-delay` seconds (default 1.5), then quits. Add `--resolution 1920x1080` before `--` to choose the size. |

## Controls

| Key | Action |
|---|---|
| F11 | Fullscreen on/off |
| F12 | Screenshot (saved to `%APPDATA%\Godot\app_userdata\ChibiValley\screenshots`) |

More controls are added with each build step. The full list will be here.

## Tuning

All feel values will live in `config/tuning.tres`, and all asset paths in `config/assets.cfg`. (Added in step 2.)

## Project layout

```
config/       tuning.tres, assets.cfg
assets/       characters, props, sfx, SOURCES.md
references/   concept images (hero, monster, sword, arena framing)
scenes/       main.tscn and actor/FX scenes
scripts/      core/, actors/, fx/, ui/
shaders/      floor grid, background gradient, toon, outline, FX
```

## Build log

1. Scaffold: project, BAT files, floor and background, camera.
