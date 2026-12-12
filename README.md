# ChibiValley — combat-feel proof of concept

A 2.5D chibi action RPG prototype in **Godot 4.8** (Compatibility renderer).
Toon-shaded low-poly 3D characters with painted textures, one fixed orthographic camera,
one small arena. The only goal of this build is how **combat plays and feels**.

## How to run

| File | What it does |
|---|---|
| `run_game.bat` | Double-click to play. |
| `run_editor.bat` | Opens the project in the Godot editor. |
| `run_benchmark.bat` | About 70 s, fullscreen: the hero plays itself (autopilot, god mode) for 30 s at Low and 30 s at Medium with VSync off, then prints average FPS, 1% low FPS and worst frame time (also saved to `benchmark_last.txt`). Don't touch mouse or keyboard while it runs. |

All three files have a **`GODOT_PATH`** line at the top with the full path to Godot 4.8:

```
C:\Users\lioro\OneDrive\Desktop\Godot_v4.8-stable\Godot_v4.8-stable_win64_console.exe
```

If that file is missing, the BAT falls back to `godot` on your PATH. If neither works, it prints what to fix and waits.
If the game exits with an error, the window stays open so you can read it.

Extra command-line options (after `--`), for example `run_game.bat -- --screenshot=C:/temp/shot.png`:

| Option | Effect |
|---|---|
| `--screenshot=<path>` | Saves a PNG after `--screenshot-delay` seconds (default 1.5), then quits. Add `--resolution 1920x1080` before `--` to choose the size. |
| `--autotest` | Runs 49 automatic checks (movement, mouse aim, combo, dodge, block, perfect block, counter, monster death/respawn, Q/E/R with mana and cooldowns, monster chase / telegraph / real attack / perfect block against it) and quits with code 0 if all pass. |
| `--autopilot` | The hero fights on its own (god mode). Combine with `--screenshot` for captures. |
| `--benchmark` | What `run_benchmark.bat` runs. `--bench-seconds=N` changes the 30 s per quality; `--bench-medium-first` swaps the order. |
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
| Space | Dodge roll in the move direction (or facing), invulnerable during most of the roll; passes through the monster |
| Q | **Crescent**: a red/violet slash wave that travels 6 m (25 mana, 3 s cooldown) |
| E | **Dash strike**: dash 3.6 m toward the aim, hitting everything on the path, invulnerable while dashing (30 mana, 5 s) |
| R | **Burst**: short wind-up, then a 2.6 m area blast with big knockback (50 mana, 9 s) |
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

Mana: 100 max, refills 7 per second plus 4 per hit that lands. A skill without enough mana (or still on cooldown) does nothing: its HUD icon shakes, a short "no mana" blip plays and "No mana" pops over the hero.

**The monster** (hooded cultist): idles until you come within 7 m, notices you (short pause), chases, then stops in range and **winds up for 0.7 s** while a violet sector fills on the floor. The attack is a hand swipe with a short lunge; it then **recovers for 0.75 s** (your punish window). Perfect-blocking its swipe stuns it for 1.1 s. When it dies: slow motion, dissolve, and it respawns 3 s later away from you with 1 s of spawn immunity.

**HUD**: portrait, HP bar and mana bar (top left), monster bar (top centre), all with a pale "ghost" bar that shows the damage just taken before draining; Q/E/R icons with a radial cooldown sweep (bottom centre); combo counter (right). When the hero dies: "Enter / F5 restart".

### What cancels what

| While doing | Can be cancelled by | When |
|---|---|---|
| Attack (combo hit) | Dodge, skill | Before or after the active frames, not during them |
| Attack | Next combo hit / counter | From `combo_chain_start` |
| Attack | Block | From `combo_chain_start` |
| Attack | Moving | From `combo_move_cancel` |
| Block | Dodge, skill, attack (or counter) | Any time |
| Dodge | Skill, attack | From `dodge_attack_cancel` |
| Skill | Dodge | After the skill has fired and 70% of its time has passed |
| Hurt | Dodge | After 60% of the hurt time |
| Moving / idle | Anything | Any time |

Priority when several are pressed in the same frame: **Dodge > Skill > Block > Attack**. Inputs are buffered for `input_buffer_time` (0.25 s), so a press slightly early still counts.

## Tuning

- **`config/tuning.tres`**: every feel value (camera, movement, combat, skills, monster AI, feel, quality). Edit it in the Godot Inspector or a text editor, then press **F6** in game to apply it live. Times are in seconds, distances in metres.
- **`config/assets.cfg`**: model, prop and texture paths, hand bones, prop offsets, facing offsets and the clip map. Each clip has a loop flag, and attack clips have `start` / `impact` times (seconds into the clip): the clip speed is set so `impact` lands exactly on the tuned active frame, so the visible swing always matches the hit. An empty or missing path uses a built-in placeholder and logs a warning.
- **`assets/sfx/*.wav`**: placeholder sounds, generated by `tools/gen_sfx.gd`. Replace any file with a real sound of the same name; the code only knows event names. A missing file is silent (one warning).
- The lighting is "painted": characters use `shaders/toon.gdshader`, lit by the global `sun_direction`, `sun_color` and `shade_color` (Project Settings > Shader Globals). The `SunLight` node's `light_from` sets the direction.

Current movement and camera values:

| Value | Default | Effect |
|---|---|---|
| `camera_ortho_size` | 9.4 | View height in metres (smaller = closer). The hero is about 10.9% of the screen height (measured at 1080p). |
| `camera_follow_max_offset` | 1.1 | How far the camera drifts from the arena centre (the whole floor stays visible). |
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
| `crit_chance` / `crit_multiplier` | 0.15 / 1.6 | Crits show as bigger gold numbers with "!". Counters always crit. |
| `shake_scale` / `flash_scale` | 1.0 / 1.0 | Global multipliers for shake and white flash. |
| `shake_max_offset` / `shake_decay` | 0.32 / 2.6 | Strongest shake (m) and how fast it settles. |

Skills and mana:

| Value | Default | Effect |
|---|---|---|
| `hero_max_mp` / `mp_regen` / `mp_per_hit` | 100 / 7 per s / 4 | Mana pool, refill, gain per landed hit. |
| `skill_q_cost` / `_cooldown` / `_damage` | 25 / 3 s / 22 | Crescent wave. |
| `skill_q_speed` / `_range` / `_width` | 10 m/s / 6 m / 0.95 m | How fast and far the wave flies, and its hit radius. |
| `skill_e_cost` / `_cooldown` / `_damage` | 30 / 5 s / 26 | Dash strike. |
| `skill_e_distance` / `_dash_time` / `_width` | 3.6 m / 0.18 s / 0.85 m | Dash length, time, hit radius along the path. |
| `skill_r_cost` / `_cooldown` / `_damage` | 50 / 9 s / 40 | Burst. |
| `skill_r_radius` / `_windup` / `_knockback` | 2.6 m / 0.35 s / 9 | Burst size, delay before it goes off, push. |

Monster AI:

| Value | Default | Effect |
|---|---|---|
| `monster_max_hp` | 160 | About 12 combo hits. |
| `monster_notice_range` / `_notice_time` | 7 m / 0.45 s | When it reacts, and the pause before it moves. |
| `monster_move_speed` / `_turn_speed_deg` | 2.1 m/s / 320 | Chase speed and turning. |
| `monster_attack_range` | 1.5 m | Distance at which it starts winding up. |
| `monster_windup` / `_windup_turn_deg` | 0.7 s / 80 | Telegraph time, and how fast it can still turn to track you while winding up. |
| `monster_attack_active_start` / `_end` | 0.08-0.2 s | When the swipe can hit (after the wind-up). |
| `monster_lunge_distance` / `_reach` / `_arc_deg` | 1.1 m / 1.35 m / 110 | Swipe lunge and hit area (the floor telegraph shows the reach and arc). |
| `monster_damage` / `_knockback` | 14 / 5 | Damage and push on the hero. |
| `monster_recovery` / `_attack_cooldown` | 0.75 s / 0.5 s | Punish window after a swipe; extra wait before the next wind-up. |
| `monster_respawn_delay` / `_spawn_immunity` | 3 s / 1 s | After death. |

Quality: `low_render_scale` (0.75) and `max_render_height` (1080: the 3D image never renders taller than this, so 1440p or 4K screens keep the cost of 1080p; the HUD stays sharp).

## Performance

Measured with `--benchmark` on this PC (Intel UHD Graphics, integrated), 30 s of autopilot combat per quality, VSync off:

| Quality | Window | Avg FPS | 1% low FPS | Worst frame | Peak draw calls | Peak triangles |
|---|---|---|---|---|---|---|
| Low (no outline, no MSAA, 0.75 scale) | 1920x1080 | 200 | 118 | 13.7 ms | 68 | 25k |
| Medium (outline, MSAA 2x, full scale) | 1920x1080 | 111 | 40 | 30.3 ms | 74 | 47k |
| Low, fullscreen (3D capped to 1080p) | 2560x1440 | 127 | 71 | 15.2 ms | 66 | 25k |

- **Low holds well above 60 FPS on integrated graphics**, including its 1% lows, which is the Low target.
- Medium averages 111 FPS on this integrated GPU, but its 1% low is about 40 FPS. It stays the same when Medium runs first, so it is the cost of native-resolution MSAA plus outlines, not heat. Medium is meant for an entry-level dedicated GPU; on integrated graphics, use Low (F4).
- Budgets: under 150 draw calls and 150k triangles; actual peaks are about half or less. Particles: at most 6 bursts of 24.
- Everything is created at load and reused (effect pools, arc meshes, sounds, telegraph shader), so nothing is allocated per frame and the first hit does not stutter.

## Characters and animations

Made with Meshy from the concept images (full log with task ids and prompts in `assets/SOURCES.md`, 136 credits in total), cleaned up in Blender (one GLB per character with all clips, origin at the feet, 1024 textures), toon-shaded in Godot.

| Model | Triangles | Clips |
|---|---|---|
| Hero (silver hair, red scarf) | ~12k | idle, walk, run, slash1, slash2, slash3, block, roll, hurt, death |
| Hooded cultist monster | ~8k | idle, walk, run, attack (hand swipe), hurt, death |
| Sword (right hand) | ~2k | - |
| Buckler (left hand, made from a text prompt: dark metal, red ring) | ~2k | - |

Nothing from the planned clip list is missing. All clips play in place: root motion is removed at load and the code moves the characters, so distances always match the tuning values. The roll clip is stretched to `dodge_duration`, the hurt clip to the hurt time, and attack clips are timed so their impact frame matches the active frames.

## Project layout

```
config/       tuning.tres, assets.cfg
assets/       characters (hero.glb, monster.glb), props (sword.glb, buckler.glb), sfx/*.wav,
              SOURCES.md (every Meshy task id, prompt and credit), */source/ approved raw downloads
references/   concept images (hero, monster, sword, arena framing)
scenes/       main.tscn and actor/FX scenes
scripts/      core/ (game, time manager, camera, fx, sfx, benchmark, autotest), actors/ (hero, monster, visuals), ui/ (hud)
shaders/      floor grid, background gradient, toon, outline, slash arc, ring, telegraph, blob shadow
tools/        gen_sfx.gd (regenerates the placeholder sounds)
```

## Build log

1. Scaffold: project, BAT files, floor and background, camera.
2. Movement: stand-in chibi hero, screen-relative WASD, mouse aim, smooth turning, follow camera, toon and outline shaders, blob shadow, debug and performance overlays, pause, live tuning reload.
3. Hero, monster, sword and buckler models generated and approved.
4. Combat core on the stand-ins: 3-hit combo with input buffer, lunges, aim assist and cancel windows; block, perfect block with slow motion, counter; dodge roll with i-frames and cooldown; red crescent slash trails, hit stop, camera shake, white flash, knockback; passive monster target with stagger immunity, dissolve death and respawn away from the hero; F7/F8/F9.
5. Rigged models and clips in the game: props on the hand bones, root motion stripped, clip speeds timed to impact, outline width in world units.
6. Monster AI: notice, chase, telegraphed wind-up (floor sector), lunge swipe, recovery, stun after a perfect block, death slow motion, dissolve, respawn.
7. Feel layer: pooled slash arcs, rings, sparks (max 24 per burst), damage numbers (crits bigger and gold), zoom punch on finishers, counters and crits; generated sounds on an SFX bus with pitch variation.
8. Skills Q/E/R with mana, cooldowns and no-mana feedback; HUD with ghost bars, radial cooldowns, combo counter, death prompt.
9. Polish: everything pre-built at load (effects, arc meshes, telegraph shader), no per-frame allocations, render-scale cap, autopilot, `--benchmark` and `run_benchmark.bat`, camera recalibrated to the 10-11% hero height.

## Acceptance checklist

Checked automatically (`--autotest`, 49 checks, all passing) or by the benchmark:

- [x] WASD moves relative to the screen; the hero turns toward movement; mouse aim lands within 0.15 m of the cursor point
- [x] 3-hit combo with buffered presses, lunges, damage, hit stop that always restores time scale
- [x] Dodge ~3 m with i-frames and cooldown; passes through the monster
- [x] Block (front only, chip damage), perfect block (slow motion, monster stunned), counter
- [x] Hurt i-frames prevent stun-lock
- [x] Monster chases, shows the telegraph during the wind-up, and its real attack hits an idle hero; a block raised just before impact is a perfect block
- [x] Monster death, no hits while dead, respawn with full HP away from the hero, spawn immunity
- [x] Q wave hits at range; E dash moves ~3.4 m and hits on the path; R burst hits around; cooldowns and mana refuse correctly
- [x] Draw calls and triangles far under budget (about 70 draw calls and 47k triangles at most)
- [x] Low quality holds 60+ FPS at 1080p on Intel UHD integrated graphics (see Performance)

Check by hand (needs a person playing):

- [ ] 5-minute session with no crash or stuck state (play, die, restart with Enter, pause with Esc, alt-tab)
- [ ] Hits feel heavy: hit stop, shake, flash, sparks, numbers, sounds; finisher and counter feel stronger
- [ ] The wind-up telegraph is readable and the punish window after the swipe feels fair
- [ ] Mouse aim feels right at 1600x900, 1920x1080 and fullscreen (F2 shows the aim point)
- [ ] F4 Low/Medium, F6 live tuning reload, F7/F8/F9, F11, F12 all work
- [ ] The camera framing matches `references/arena_poc.jpeg` closely enough
