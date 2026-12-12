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
| `--autotest` | Runs 67 automatic checks (movement, mouse aim, combo, dash, block, jog speed and leg animation, Movement Lab, hitbox accuracy for every swing and the monster's swipe, monster death/respawn, chase / telegraph / real attack / blocking it) and quits with code 0 if all pass. |
| `--measure-hits` | Re-measures the attack clips (hit windows, reach, arc, the monster's hand path with its lunge) and writes them into `config/assets.cfg`. Run it after changing an attack clip, its `impact` time or the lunge. |
| `--gait-check` | Prints how well walk and run stay in step when mixed into a jog (see Movement Lab). |
| `--autopilot` | The hero fights on its own (god mode). Combine with `--screenshot` for captures. |
| `--benchmark` | What `run_benchmark.bat` runs. `--bench-seconds=N` changes the 30 s per quality; `--bench-medium-first` swaps the order. |
| `--debug` | Starts with the hitbox view on (same as F2). |
| `--lab` | Starts with the Movement Lab open (same as F1). |
| `--low` | Starts in Low quality (same as F4). |

## Controls

Keys are bound by **physical position**, so they work the same on any keyboard layout (for example Hebrew).

| Key | Action |
|---|---|
| W A S D (or arrows) | Move, relative to the screen (W = up the screen) |
| Mouse | Aim |
| Left mouse | Attack: 3-hit combo (press again during a swing to chain; presses are buffered) |
| Right mouse (hold) | Shield block: hits from the front do 20% damage and push you back a little. A swipe that reaches the raised buckler is blocked too. Nothing from behind |
| Space | **Dash** (the dodge): 2.6 m in 0.2 s in the move direction (or facing), invulnerable for all of it, passes through the monster; 0.45 s cooldown (the pip under the HP bar) |
| Enter / F5 | Restart after the hero dies |
| Esc | Pause / resume (the game also pauses when the window loses focus) |
| F1 | **Movement Lab**: tune speed, jog, idle and dash live (see below) |
| F2 | Hitbox view: body capsules (white hero, violet monster; cyan = invulnerable), the live blade (yellow), the blade's swept path for the last swing (red), the monster's hand (pink), yellow crosses where hits landed; green arrow = facing, pink ring = aim point |
| F3 | Performance overlay: FPS, frame time, draw calls, triangles |
| F4 | Quality: Medium (outline, MSAA 2x) / Low (no outline, no MSAA, 0.75 render scale) |
| F6 | Reload `config/tuning.tres` without restarting |
| F7 | Monster passive on/off (never attacks) |
| F8 | God mode on/off (hero takes no damage) |
| F9 | Respawn the monster now |
| F11 | Fullscreen on/off |
| F12 | Screenshot (saved to `%APPDATA%\Godot\app_userdata\ChibiValley\screenshots`) |

The move set is exactly three things: the **3-hit combo**, the **dash** and the **shield block**.

**The monster** (hooded cultist): idles until you come within 7 m, notices you (short pause), chases, then **winds up for 0.7 s** while a violet sector fills on the floor. It only starts when its swipe can really reach you, and it turns so the farthest point of its swipe lines up with you. The sector is the real danger zone: the measured hand path including the lunge, plus the hand's and your body's radius (about 1.3 m). Its left mitten hits whatever it actually touches. It then **recovers for 0.75 s** (your punish window). When it dies: slow motion, dissolve, and it respawns 3 s later away from you with 1 s of spawn immunity.

**HUD**: portrait, HP bar (top left) with the dash pip under it (empties when you dash, refills over the cooldown, flashes when ready), monster bar (top centre); both bars have a pale "ghost" bar that shows the damage just taken before draining. Combo counter on the right. When the hero dies: "Enter / F5 restart".

### What cancels what

| While doing | Can be cancelled by | When |
|---|---|---|
| Attack (combo hit) | Dash | Before or after the blade's hit window, not during it |
| Attack | Next combo hit | From `combo_chain_start` |
| Attack | Block | From `combo_chain_start` |
| Attack | Moving | From `combo_move_cancel` |
| Block | Dash, attack | Any time (releasing RMB goes back to moving) |
| Dash | Attack | From `dash_attack_cancel` (0.14 s) |
| Hurt | Dash | After 60% of the hurt time |
| Moving / idle | Anything | Any time |

Priority when several are pressed in the same frame: **Dash > Block > Attack**. Inputs are buffered for `input_buffer_time` (0.25 s), so a press slightly early still counts.

## Movement Lab (F1)

Press **F1** while playing. A panel opens on the right; the monster waits (passive) and mouse clicks go to the panel, but WASD and Space still move and dash the hero, so you can run around while you adjust.

- **Sliders** (all live): move speed, acceleration, deceleration, turn speed, **jog blend**, leg animation rate, dash distance, dash time, dash recovery, dash cooldown.
- **Pickers**: idle clip (`idle_calm` default, `idle_hip`, `idle_relaxed`, `idle_ready`, `idle_look`, and the old crouched `idle_combat`), the run clip the jog mixes with (`run`, `run2`, `run3`), and the dash clip (`dash_a` default, `dash_b`, or the old `roll`).
- **Readout**: speed right now, the walk/run mix at top speed, and steps per second.
- **Save** writes the values into `config/tuning.tres` (the new defaults). **Copy values** puts a short text block on the clipboard: paste it to me and I'll set exactly that. **Reset** goes back to the values the game started with.

How the jog works: legs blend from idle to walk to run with speed. At top speed the blend sits at `jog_blend` between the walk clip (0) and the run clip (1); 0.6 = 40% walk + 60% run. Walk and run are stretched to one shared step cycle and offset so the same foot lands at the same moment (measured per clip, `loco_phase` in `assets.cfg`), so the mix is a clean jog, not shuffling feet. `--gait-check` measures this: a 50/50 mix keeps 96-112% of the average stride for all three run clips (deliberately out of step it drops to 22-53%). The legs' speed follows the ground speed (`loco_anim_rate` multiplies it).

## Hitboxes

What you see hit is what hits:

- **Bodies** are capsules from just below the Hips bone to the top of the head, following the animation every tick (hero radius 0.26 m, monster 0.34 m; `hurt_radius` in `assets.cfg`).
- **The sword** is a line from just above the hilt to the tip, taken from the real sword mesh (0.40 m), 0.05 m thick, following the hand. Each physics tick, the blade's move from last tick to this one is swept in 4 steps against every body capsule, plus the path of the tip between them, so a fast swing can't pass through a body between ticks.
- **The monster's swipe** is its left forearm-to-mitten line (extended 0.12 m, 0.12 m thick), swept the same way against your body, and against your buckler while you block.
- **When** the blade can hit comes from the animation itself: `--measure-hits` steps each attack clip, follows the blade tip and writes `hit_start` / `hit_end` into `assets.cfg`. That span runs from the reviewed impact frame back to where the cut starts and forward through the follow-through, while the tip moves at least 40% / 25% of its speed at impact. It ends at most 0.3 s after impact. The tool also writes the swing's reach, arc and height, which shape the slash trail and the monster's floor warning.
- Animation runs on the physics tick (120 per second), so the pose the hit check reads is exactly the pose of that tick, at any frame rate.

Measured (blade tip from the hero's centre, before the lunge):

| Swing | Hit window (clip s) | Tip reach | Notes |
|---|---|---|---|
| slash1 | 0.650-1.050 | 0.67 m | right-to-left cut in front, at chest height |
| slash2 | 0.342-0.758 | 0.52 m | sweep across the front, then the blade flips up over the left shoulder |
| slash3 (finisher) | 1.083-1.308 | 0.42 m | low spinning cut, blade near the floor; the 0.85 m lunge carries it |
| monster swipe | 0.225-0.408 | 0.47 m (0.92 m with the lunge) | left mitten sweeps from its left to its right |

The autotest proves it in the running game. For each swing it first swings with nothing in range and records where the blade really went. Then it checks four placements:
- a body 0.12 m inside that reach **is** hit;
- 0.12 m past it is **not**;
- a body behind the hero is not;
- a body on the side the swing never covers is not, even at a distance that would be hit in front.

For the monster: an idle hero 0.12 m inside the hand's reach is hit, one 0.3 m past it is not, and a dashing hero is not.

## Tuning

- **`config/tuning.tres`**: every feel value (camera, movement, combat, monster AI, feel, quality). Edit it in the Godot Inspector or a text editor, then press **F6** in game to apply it live. Times are in seconds, distances in metres.
- **`config/assets.cfg`**: model, prop and texture paths, prop offsets, facing offsets, hurtbox sizes, the monster's hand hitbox, the shield sphere, gait phases and the clip map. Attack clips have `start` / `impact` times (seconds into the clip, reviewed by eye): the clip speed is set so `impact` lands exactly on the tuned `combo_active_start`. The measured `hit_start`, `hit_end`, `reach`, `arc_deg` and so on are written by `--measure-hits`. An empty or missing path uses a built-in placeholder and logs a warning.
- **`assets/sfx/*.wav`**: placeholder sounds, generated by `tools/gen_sfx.gd`. Replace any file with a real sound of the same name; the code only knows event names. A missing file is silent (one warning).
- The lighting is "painted": characters use `shaders/toon.gdshader`, lit by the global `sun_direction`, `sun_color` and `shade_color` (Project Settings > Shader Globals). The `SunLight` node's `light_from` sets the direction.

Current movement and camera values:

| Value | Default | Effect |
|---|---|---|
| `camera_ortho_size` | 9.4 | View height in metres (smaller = closer). The hero is about 10.9% of the screen height (measured at 1080p). |
| `camera_follow_max_offset` | 1.1 | How far the camera drifts from the arena centre (the whole floor stays visible). |
| `move_speed` | 3.0 | Top speed (m/s): a jog. |
| `jog_blend` | 0.6 | Legs at top speed: 0 = walk clip, 1 = run clip, between = a jog. |
| `loco_anim_rate` | 1.0 | Leg speed multiplier (1 = feet matched to the ground speed). |
| `hero_idle_clip` / `hero_run_clip` / `hero_dash_clip` | idle_calm / run / dash_a | Which clips are used (the Lab's pickers). |
| `acceleration` / `deceleration` | 32 / 45 | How snappy starting and stopping feel. |
| `turn_speed_deg` | 720 | Turning speed toward the move direction. |
| `vertical_speed_scale` | 1.0 | Raise it (for example 1.15) if moving up and down the screen feels slower than sideways. |
| `arena_half_extent` | 4.5 | Half the floor side (4.5 = 9x9 m). |

Combat values (arrays are per combo hit 1, 2, 3):

| Value | Default | Effect |
|---|---|---|
| `combo_duration` | 0.40, 0.42, 0.62 | Length of each attack (s). |
| `combo_active_start` | 0.09, 0.09, 0.16 | When the swing's impact frame lands; the blade can hit through the clip's measured hit window around it. |
| `combo_chain_start` | 0.20, 0.20, 0.40 | From when the next hit can start. |
| `combo_lunge_distance` | 0.45, 0.5, 0.85 | Forward step per hit (m). |
| `combo_damage` | 10, 12, 24 | Damage per hit. |
| `combo_knockback` | 2.5, 3, 7.5 | Push on the target (m/s). |
| `combo_hitstop` | 0.05, 0.06, 0.09 | Freeze frame on hit (s). |
| `combo_shake` | 0.22, 0.26, 0.55 | Camera shake per hit (0-1), times `shake_scale`. |
| `input_buffer_time` | 0.25 | How long a press is remembered. |
| `aim_assist_deg` | 25 | Attack snaps up to this far toward an enemy in front. |
| `block_damage_mult` / `block_arc_deg` | 0.2 / 150 | Chip damage while blocking; blocked arc. |
| `block_move_speed_mult` / `block_knockback` | 0.35 / 2.0 | Walk speed while blocking; push-back on a blocked hit. |
| `dash_distance` / `dash_duration` | 2.6 m / 0.2 s | Dash length and time (invulnerable for all of it). |
| `dash_recovery` / `dash_cooldown` | 0.1 s / 0.45 s | Short slow-down after it; wait before the next dash. |
| `dash_attack_cancel` | 0.14 | From this time an attack can cut the dash short. |
| `hero_hurt_iframes` | 0.8 | Invulnerable after being hit (no stun-lock). |
| `monster_stagger_immunity` | 0.6 | Monster cannot be re-staggered this soon (finishers still stagger). |
| `crit_chance` / `crit_multiplier` | 0.15 / 1.6 | Crits show as bigger gold numbers with "!". |
| `shake_scale` / `flash_scale` | 1.0 / 1.0 | Global multipliers for shake and white flash. |
| `shake_max_offset` / `shake_decay` | 0.32 / 2.6 | Strongest shake (m) and how fast it settles. |

Monster AI:

| Value | Default | Effect |
|---|---|---|
| `monster_max_hp` | 160 | About 12 combo hits. |
| `monster_notice_range` / `_notice_time` | 7 m / 0.45 s | When it reacts, and the pause before it moves. |
| `monster_move_speed` / `_turn_speed_deg` | 2.1 m/s / 320 | Chase speed and turning. |
| `monster_attack_range` | 1.5 m | Distance at which it starts winding up, capped at the swipe's real reach (1.2 m now), so it never swings short. |
| `monster_windup` / `_windup_turn_deg` | 0.7 s / 80 | Telegraph time, and how fast it can still turn to track you while winding up. |
| `monster_attack_active_start` | 0.08 s | When the swipe's impact frame lands after the wind-up; the mitten can hit through the measured window around it. |
| `monster_lunge_distance` / `_lunge_time` | 1.1 m / 0.14 s | The lunge; after changing it, run `--measure-hits` so the floor warning and attack range follow. |
| `monster_damage` / `_knockback` | 14 / 5 | Damage and push on the hero. |
| `monster_recovery` / `_attack_cooldown` | 0.75 s / 0.5 s | Punish window after a swipe; extra wait before the next wind-up. |
| `monster_respawn_delay` / `_spawn_immunity` | 3 s / 1 s | After death. |

Quality: `low_render_scale` (0.75) and `max_render_height` (1080: the 3D image never renders taller than this, so 1440p or 4K screens keep the cost of 1080p; the HUD stays sharp).

## Performance

Measured with `--benchmark` on this PC (Intel UHD Graphics, integrated), 15 s of autopilot combat per quality, VSync off (revision 1 build: animation tree, 120 Hz physics):

| Quality | Window | Avg FPS | 1% low FPS | Worst frame | Peak draw calls | Peak triangles |
|---|---|---|---|---|---|---|
| Low (no outline, no MSAA, 0.75 scale) | 1920x1080 | 202 | 122 | 11.5 ms | 48 | 24k |
| Medium (outline, MSAA 2x, full scale) | 1920x1080 | 118 | 40 | 31.0 ms | 54 | 46k |
| Low, fullscreen (3D capped to 1080p) | 2560x1440 | 111-134 | 55-65 | 22 ms | 50 | 26k |

- **Low holds well above 60 FPS at 1080p on integrated graphics**, including its 1% lows, which is the Low target.
- Fullscreen at 2560x1440 the Low average stays above 110, but the 1% low swings between 55 and 65 from run to run (4 runs). Two runs at 60 Hz physics gave 55 and 59, so it is this GPU at that window size, not the 120 Hz tick or the animation tree.
- Medium averages 111 FPS on this integrated GPU, but its 1% low is about 40 FPS. It stays the same when Medium runs first, so it is the cost of native-resolution MSAA plus outlines, not heat. Medium is meant for an entry-level dedicated GPU; on integrated graphics, use Low (F4).
- Budgets: under 150 draw calls and 150k triangles; actual peaks are about half or less. Particles: at most 6 bursts of 24.
- Everything is created at load and reused (effect pools, arc meshes, sounds, telegraph shader), so nothing is allocated per frame and the first hit does not stutter.

## Characters and animations

Made with Meshy from the concept images (full log with task ids and prompts in `assets/SOURCES.md`, 166 credits in total), cleaned up in Blender (one GLB per character with all clips, origin at the feet, 1024 textures), toon-shaded in Godot.

| Model | Triangles | Clips |
|---|---|---|
| Hero (silver hair, red scarf) | ~12k | idles: idle_calm (default), idle_hip, idle_relaxed, idle_ready, idle_look, idle_combat (the old crouched one); walk, run, run2, run3; slash1, slash2, slash3; block; dash_a (default), dash_b, roll; hurt, death |
| Hooded cultist monster | ~8k | idle, walk, run, attack (hand swipe), hurt, death |
| Sword (right hand) | ~2k | - |
| Buckler (left hand, made from a text prompt: dark metal, red ring) | ~2k | - |

Nothing from the planned clip list is missing. All clips play in place: root motion is removed at load and the code moves the characters, so distances always match the tuning values. The dash clip is stretched to the dash time plus recovery, the hurt clip to the hurt time, and attack clips are timed so their impact frame lands on `combo_active_start`.

## Project layout

```
config/       tuning.tres, assets.cfg
assets/       characters (hero.glb, monster.glb), props (sword.glb, buckler.glb), sfx/*.wav,
              SOURCES.md (every Meshy task id, prompt and credit), */source/ approved raw downloads
references/   concept images (hero, monster, sword, arena framing)
scenes/       main.tscn and actor/FX scenes
scripts/      core/ (game, time manager, camera, fx, sfx, benchmark, autotest, measure_hits),
              actors/ (hero, monster, character visual, hitbox, hitbox debug view), ui/ (hud, movement lab)
shaders/      floor grid, background gradient, toon, outline, slash arc, ring, telegraph, blob shadow
tools/        gen_sfx.gd (regenerates the placeholder sounds), foot_phase.gd (gait phase of each clip)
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
10. Revision 1:
    - **Animation:** upright idle (new Meshy clips; the crouched one kept as an option); move speed 3.0 m/s with a real walk/run jog blend (AnimationTree, gait-synced); F1 Movement Lab.
    - **Move set:** only the 3-hit combo, the dash (replaces the roll) and a plain shield block. Skills, mana, perfect block, counter and the stunned state are gone.
    - **Hitboxes:** sword and mitten swept against animated body capsules, with hit windows measured from the clips (`--measure-hits`). The buckler blocks what touches it. The monster aims its swipe's sweet spot and only swings when it can connect; its floor warning is the real danger zone. Animation runs on a 120 Hz physics tick.
    - **Tools:** F2 hitbox view, and autotest hitbox-accuracy checks.

## Acceptance checklist

Checked automatically (`--autotest`, 67 checks, all passing) or by the benchmark:

- [x] WASD moves relative to the screen; the hero turns toward movement; mouse aim lands within 0.15 m of the cursor point
- [x] 3-hit combo with buffered presses, lunges, damage, hit stop that always restores time scale
- [x] Dash ~2.6 m with i-frames and cooldown; passes through the monster; cancels an attack's recovery
- [x] Plain block: front only, chip damage, no slow motion; holding block stops the monster's real swipe
- [x] Only attack, dash and block exist: no Q/E/R inputs, no mana, no stunned state
- [x] Top speed 3.0 m/s, the walk/run blend animates the legs, the chosen idle is used; Movement Lab opens, pauses the monster, copies values
- [x] Hitboxes: every slash hits a body just inside the blade's real reach and misses one just past it, behind, or on the side it never covers; the monster's swipe hits just inside its reach, misses 0.3 m past it, misses a dashing hero; its floor warning matches the real reach
- [x] Hurt i-frames prevent stun-lock
- [x] Monster chases, shows the telegraph during the wind-up, and its real attack hits an idle hero
- [x] Monster death, no hits while dead, respawn with full HP away from the hero, spawn immunity
- [x] Draw calls and triangles far under budget (about 55 draw calls and 50k triangles at most)
- [x] Low quality holds 60+ FPS at 1080p on Intel UHD integrated graphics (see Performance)

Check by hand (needs a person playing):

- [ ] 5-minute session with no crash or stuck state (play, die, restart with Enter, pause with Esc, alt-tab)
- [ ] Hits feel heavy: hit stop, shake, flash, sparks, numbers, sounds; the finisher feels stronger
- [ ] The jog and idle look right (F1 to adjust, then Copy values or Save)
- [ ] The wind-up telegraph is readable and the punish window after the swipe feels fair
- [ ] Mouse aim feels right at 1600x900, 1920x1080 and fullscreen (F2 shows the aim point)
- [ ] F4 Low/Medium, F6 live tuning reload, F7/F8/F9, F11, F12 all work
- [ ] The camera framing matches `references/arena_poc.jpeg` closely enough
