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
| `--autotest` | Runs automatic checks (screen-relative movement, mouse aim) and quits with code 0 if all pass. |
| `--debug` | Starts with debug drawing on (same as F2). |
| `--low` | Starts in Low quality (same as F4). |

## Controls

Keys are bound by **physical position**, so they work the same on any keyboard layout (for example Hebrew).

| Key | Action |
|---|---|
| W A S D (or arrows) | Move, relative to the screen (W = up the screen) |
| Mouse | Aim |
| Esc | Pause / resume (the game also pauses when the window loses focus) |
| F2 | Debug drawing: green arrow = logical facing, pink ring = mouse aim point |
| F3 | Performance overlay: FPS, frame time, draw calls, triangles |
| F4 | Quality: Medium (outline, MSAA 2x) / Low (no outline, no MSAA, 0.75 render scale) |
| F6 | Reload `config/tuning.tres` without restarting |
| F11 | Fullscreen on/off |
| F12 | Screenshot (saved to `%APPDATA%\Godot\app_userdata\ChibiValley\screenshots`) |

Combat keys (LMB attack, RMB block, Space dodge, Q/E/R skills) arrive in later steps.

## Tuning

- **`config/tuning.tres`**: every feel value (camera, movement, and later combat). Edit it in the Godot Inspector or a text editor, then press **F6** in game to apply it live. Times are in seconds, distances in metres.
- **`config/assets.cfg`**: model, prop and texture paths, hand bones, facing offsets. An empty or missing path uses a built-in placeholder and logs a warning.
- The lighting is "painted": characters use `shaders/toon.gdshader`, lit by the global `sun_direction`, `sun_color` and `shade_color` (Project Settings > Shader Globals). The `SunLight` node's `light_from` sets the direction.

Current movement and camera values:

| Value | Default | Effect |
|---|---|---|
| `camera_ortho_size` | 10.5 | View height in metres (smaller = closer). The hero is about 11% of the screen height. |
| `camera_follow_max_offset` | 1.5 | How far the camera drifts from the arena centre. |
| `move_speed` | 4.2 | Run speed (m/s). |
| `acceleration` / `deceleration` | 32 / 45 | How snappy starting and stopping feel. |
| `turn_speed_deg` | 720 | Turning speed toward the move direction. |
| `vertical_speed_scale` | 1.0 | Raise it (for example 1.15) if moving up and down the screen feels slower than sideways. |
| `arena_half_extent` | 4.5 | Half the floor side (4.5 = 9x9 m). |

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
2. Movement: stand-in chibi hero, screen-relative WASD, mouse aim, smooth turning, follow camera, toon and outline shaders, blob shadow, debug and performance overlays, pause, live tuning reload.
