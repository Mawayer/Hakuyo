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
| `--autotest` | Runs automatic checks (movement, mouse aim, combo, dodge, block, perfect block, counter, monster death/respawn) and quits with code 0 if all pass. |
| `--debug` | Starts with debug drawing on (same as F2). |
| `--low` | Starts in Low quality (same as F4). |

## Controls

Keys are bound by **physical position**, so they work the same on any keyboard layout (for example Hebrew).

| Key | Action |
|---|---|
| W A S D (or arrows) | Move, relative to the screen (W = up the screen) |
| Mouse | Aim |
| Left mouse | Attack: 3-hit combo (press again during a swing to chain; presses are buffered) |
| Right mouse (hold) | Block the front. Raise it just before a hit lands = **perfect block** (slow motion, monster stunned), then left mouse = **counter** |
| Space | Dodge roll in the move direction (or facing), invulnerable during most of the roll |
| Enter / F5 | Restart after the hero dies |
| Esc | Pause / resume (the game also pauses when the window loses focus) |
| F2 | Debug drawing: green arrow = logical facing, pink ring = mouse aim point |
| F3 | Performance overlay: FPS, frame time, draw calls, triangles |
| F4 | Quality: Medium (outline, MSAA 2x) / Low (no outline, no MSAA, 0.75 render scale) |
| F6 | Reload `config/tuning.tres` without restarting |
| F7 | Monster passive on/off (never attacks) |
| F8 | God mode on/off (hero takes no damage) |
| F9 | Respawn the monster now |
| F11 | Fullscreen on/off |
| F12 | Screenshot (saved to `%APPDATA%\Godot\app_userdata\ChibiValley\screenshots`) |

Q/E/R skills arrive in a later step. The monster does not attack yet (its AI is step 6); for now it is a target that flinches, gets knocked back, dies and respawns.

### What cancels what

| While doing | Can be cancelled by | When |
|---|---|---|
| Attack (combo hit) | Dodge | Before or after the active frames, not during them |
| Attack | Next combo hit / counter | From `combo_chain_start` |
| Attack | Block | From `combo_chain_start` |
| Attack | Moving | From `combo_move_cancel` |
| Block | Dodge, attack (or counter) | Any time |
| Dodge | Attack | From `dodge_attack_cancel` |
| Hurt | Dodge | After 60% of the hurt time |

Priority when several are pressed: Dodge > Block > Attack.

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

Combat values (arrays are per combo hit 1, 2, 3):

| Value | Default | Effect |
|---|---|---|
| `combo_duration` | 0.40, 0.42, 0.62 | Length of each attack (s). |
| `combo_active_start` / `_end` | 0.09-0.19, 0.09-0.19, 0.16-0.28 | When the blade can hit. |
| `combo_chain_start` | 0.20, 0.20, 0.40 | From when the next hit can start. |
| `combo_lunge_distance` | 0.45, 0.5, 0.85 | Forward step per hit (m). |
| `combo_damage` | 10, 12, 24 | Damage per hit. |
| `combo_range` / `combo_arc_deg` | 1.55-1.8 m / 130-170 | Reach and swing width. |
| `combo_knockback` | 2.5, 3, 7.5 | Push on the target (m/s). |
| `combo_hitstop` | 0.05, 0.06, 0.09 | Freeze frame on hit (s). |
| `combo_shake` | 0.22, 0.26, 0.55 | Camera shake per hit (0-1), times `shake_scale`. |
| `input_buffer_time` | 0.25 | How long a press is remembered. |
| `aim_assist_deg` | 25 | Attack snaps up to this far toward an enemy in front. |
| `perfect_block_window` | 0.18 | Block raised this recently = perfect block. |
| `perfect_slowmo_scale` / `_duration` | 0.25 / 0.4 | Slow motion after a perfect block. |
| `counter_window` / `counter_damage_mult` | 1.0 s / 2.0 | Counter after a perfect block. |
| `block_damage_mult` / `block_arc_deg` | 0.2 / 150 | Chip damage while blocking; blocked arc. |
| `dodge_distance` / `dodge_duration` | 3.0 / 0.36 | Roll length and time. |
| `dodge_iframe_end` / `dodge_cooldown` | 0.30 / 0.55 | Invulnerable until; wait before the next roll. |
| `hero_hurt_iframes` | 0.8 | Invulnerable after being hit (no stun-lock). |
| `monster_stagger_immunity` | 0.6 | Monster cannot be re-staggered this soon (finishers and counters still stagger). |
| `shake_scale` / `flash_scale` | 1.0 / 1.0 | Global multipliers for shake and white flash. |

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
4. Combat core on the stand-ins: 3-hit combo with input buffer, lunges, aim assist and cancel windows; block, perfect block with slow motion, counter; dodge roll with i-frames and cooldown; red crescent slash trails, hit stop, camera shake, white flash, knockback; passive monster target with stagger immunity, dissolve death and respawn away from the hero; F7/F8/F9.
