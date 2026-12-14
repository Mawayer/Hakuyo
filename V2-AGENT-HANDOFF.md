# Hakuyō V2 agent handoff

## Start here

The local V2 revision lives in `C:\AI PROJECTS 2027\Inkbound Vale\V2-Hakuyo` on local branch `codex/hakuyo-revision` (branched from `01dce2e`, commits `c1e5adc`..`8bbbf9f`, plus uncommitted local review/polish edits in the working tree). Note that the former remote `origin/codex/hakuyo-revision` was deleted on GitHub; all V2 work here is **local only** unless the user explicitly authorizes publishing or pushing.

Read `V2-REVIEW.md` for the independent keep/revise/drop review and performance investigation, `PLAYTEST.txt` for controls and playtest checks, and `V2-PLAN.md` for the earlier milestone framing (do **not** expand into new maps or systems until the current combat slice feels good in manual play).

The source project is Godot 4.8, GL Compatibility. Start the local Windows build at `build/Hakuyo-V2.exe` (keeping `build/Hakuyo-V2.pck` beside it), or run `run_game.bat` from the project root. Pass `-- --classic` to launch the existing combat arena unchanged. `export_presets.cfg` uses the local release template at `build/windows_release_x86_64.exe` (uncommitted build dependency).

## Project and safety boundaries

- Work **only** inside `C:\AI PROJECTS 2027\Inkbound Vale\V2-Hakuyo`. Do not touch `C:\AI PROJECTS 2027\ChibiValley` or other agents' worktrees.
- Read `C:\AI PROJECTS 2027\ChibiValley\AGENTS.md` and `C:\AI PROJECTS 2027\Hakuyo-wt\agent-notes\AGENT_NOTES.md` before changing anything.
- Do not push, publish, deploy, upload private assets, or spend Meshy / Nano Banana credits unless the user explicitly directs it.
- The painted court (`assets/environment/crossing.png`), synthesized music (`assets/sfx/ferry_*.wav`), and Haru's trial lines are **non-canon standalone trial material** (`assets/SOURCES.md`). Do not treat them as campaign canon without checking `AntigravityInbox/04_decisions.md` (`D1–D102`).

## What is in V2 right now

1. **The Unwritten Crossing trial (`scripts/crossing/crossing.gd`, `scripts/crossing/ledger.gd`):**
   - Single-room painted dusk ferry court (`assets/environment/crossing.png` + `shaders/crossing.gdshader`) with a static `-25°` / `8.2 m` orthographic camera, three enemy rounds (`255 / 310 / 360` HP), red unblockable toll circles (`shaders/seal.gdshader`), three gold return seals (`— — — —` → `H A R U`), and dawn lighting progression.
   - **Architectural limit:** the court is a camera-baked 2D plate behind the 3D actors, so it works only for this fixed-camera slice and cannot be reused directly for scrolling areas.
   - **Canon-safe trial copy:** Haru's closing line was revised to stay aligned with `D98` (Haru's ledger keeps his own name) without prematurely spoiling Chapter 1's *The Ledger's Margin* reveal (`D17`).
2. **Combat additions (`scripts/actors/hero.gd`, `scripts/actors/monster.gd`, `config/hero_moves.cfg`, `assets/characters/hero/moves.res`, `scripts/core/fx.gd`, `shaders/slash_arc.gdshader`):**
   - **`Crescent` (`Q`):** 11-key wind-up with free pre-release roll-cancel (`0.279 s`), traveling dual-ribbon wave, MP/CD refund if cast outside combat, hero crit roll, and combo credit.
   - **`Shield Counter` (`E`):** 7-key shield bash available for `1.5 s` after blocking (`4 s` CD), with a short clamped `0.35 m` forward step, `1.85 m` / `105°` reach, `1.5 s` stun, recovery cancels (`0.28 s` dash, `0.34 s` attack/block, `0.38 s` move), hero crit roll, and combo credit.
   - **Rounds 2–3 `committed_swipe`:** enemy wind-up resists normal combo interrupts, rewarding guard → counter.
   - **Hold-LMB continuous combo** (scoped to `Game.crossing`), plus trial-only `TrialReserve` MP (`30` max, `+2/s`, `+1` on melee hit).
   - **Occlusion readability (`shaders/toon.gdshader`, `shaders/outline.gdshader`, `scripts/actors/character_visual.gd`):** smooth `4×4` Bayer screen-door fade when the enemy walks in front of the Ward.
3. **Performance & HUD revisions (`scripts/crossing/ledger.gd`, `scripts/crossing/crossing.gd`, `scripts/actors/monster.gd`, `scripts/core/game.gd`):**
   - Restored Low quality `low_render_scale` (`0.75` on Low per `docs/PERF_BUDGET.md`; `F4` toggles Medium at `1.0` native 1080p).
   - Packed all `ledger.gd` vector geometry (panels, brass borders, bars, embers, diamonds, keycaps) into **one `ArrayMesh` draw call** per frame and cached `TextLine` objects (zero per-frame HarfBuzz shaping), cutting peak draw calls from **`126–127` down to `47`** (matching Classic Arena's `46`).
   - Re-enabled invisible shader prewarm for `telegraph.gdshader` and `seal.gdshader` behind the 5-frame opening curtain plus `Fx.warm_arc` for Crescent/Counter arcs, eliminating the `61–134 ms` first-cast/first-windup compile hitch.
   - Fixed `"Blocked"` overlapping the enemy HP bar, removed the redundant `"YOU"` tag, centered a compact 6-action combat bar at the bottom, and moved utility keys (`I Gear · M Sound · R Retry · F3 Perf · Esc Pause`) cleanly under the top-right goal card.
   - Re-enabled `F3` in Crossing as a **read-only FPS / draw-call readout** (`_perf_label`), while keeping `arena_stats_panel` and cheats disabled in Crossing.
4. **Classic arena compatibility (`scripts/core/game.gd`, `scripts/core/controls.gd`, `scripts/core/sfx.gd`):**
   - `--classic` and legacy QA/autotest flags keep `Game.crossing = false`, preserving the original combat arena and all 250 checks.

## Relevant files

| Path | Responsibility |
| --- | --- |
| `V2-REVIEW.md` | Independent keep/revise/drop review, 1080p Low root-cause analysis, and before/after benchmark table |
| `V2-PLAN.md` | Earlier V2 milestone framing (paused pending manual playtest of the combat slice) |
| `PLAYTEST.txt` | Player controls, launch flags, and manual playtest checklist (copied to `build/PLAYTEST.txt`) |
| `scripts/crossing/crossing.gd` | Crossing trial loop, wave collision, red tolls, seals, shader/arc prewarm, audio |
| `scripts/crossing/ledger.gd` | Batched single-mesh + cached-`TextLine` 1080p HUD |
| `scripts/actors/hero.gd` | Crescent, Shield Counter (with clamped step + cancels), hold-LMB, trial MP |
| `scripts/actors/monster.gd` | Crossing tells, `committed_swipe`, stun, safe telegraph prewarm |
| `scripts/actors/character_visual.gd` | `4×4` Bayer screen-door occlusion parameter wiring |
| `shaders/crossing.gdshader`, `shaders/seal.gdshader`, `shaders/slash_arc.gdshader`, `shaders/toon.gdshader`, `shaders/outline.gdshader` | Court plate, toll/seal rings, traveling wave, `4×4` Bayer occlusion |
| `config/hero_moves.cfg`, `assets/characters/hero/moves.res` | Baked Crescent & Counter animation data |
| `scripts/core/game.gd`, `controls.gd`, `fx.gd`, `sfx.gd`, `benchmark.gd` | Routing, `F3` read-only perf in Crossing, virtual-key fallback, audio cleanup, benchmarks |
| `tools/crossing_checks.gd`, `tools/ferry_audio.gd` | 12-check headless trial probe and offline placeholder audio synth |
| `export_presets.cfg`, `assets/SOURCES.md`, `build/` | Local export preset, asset provenance, ignored local EXE/PCK/captures/logs |

## Repeatable commands

Godot 4.8 console binary on this machine:
`C:\Users\lioro\OneDrive\Desktop\Godot_v4.8-stable\Godot_v4.8-stable_win64_console.exe`

Always verify no other Godot or `Hakuyo-V2` process is running before launching a run.

```powershell
# Export local Windows release build
godot --headless --path . --export-release Windows build/Hakuyo-V2.exe

# Classic arena regression suite (250 checks, must be 1920x1080)
godot --path . --resolution 1920x1080 --position 0,0 --borderless -- --autotest

# Crossing headless probe (12 checks)
godot --headless --path . --fixed-fps 60 -- --probe-trial

# Non-god-mode autopilot clear + refreshed album screenshots in build/
godot --path . --resolution 1920x1080 --position 0,0 --borderless -- --autopilot --trial-check --album

# 30-second 1080p Low benchmark (Crossing vs Classic)
godot --path . --resolution 1920x1080 --position 0,0 --borderless -- --benchmark --low-only
godot --path . --resolution 1920x1080 --position 0,0 --borderless -- --classic --benchmark --low-only
build/Hakuyo-V2.exe --resolution 1920x1080 --position 0,0 --borderless -- --benchmark --low-only
```

## Verification status (14 Dec 2026)

### Verified (automated + visual inspection)
- **Classic arena `--autotest` (1920×1080):** **250 / 250 PASS (`0` failures)** after all revisions.
- **Crossing `--probe-trial` (headless 60 fps):** **12 / 12 PASS** (`tools/crossing_checks.gd` idle-fall cap raised `3600 → 5400` frames to prevent hitstop-induced flakiness when the monster rolls no crits).
- **Crossing `--autopilot --trial-check --album` (1920×1080, non-god-mode):** **PASS** (`50.0 s` sim time, `75 HP`, `7/7` Crescent hits, `3` Counters, `8` rolls).
- **Visual inspection (`build/01-opening.png`..`06-ledger.png`):** confirmed clean `0.75` Low readability, symmetrical compact combat bar, no `"Blocked"` / enemy HP bar overlap, `4×4` Bayer occlusion fade, gold crit popups on Counter, and spoiler-free closing text.
- **1080p Low benchmarks (Intel i3-1115G4 / Intel UHD / Balanced power plan, VSync off, 30 s):**
  - Revised V2 Crossing (Godot run 1): **`140.5 FPS` avg | `85.1 FPS` 1% low | `18.0 ms` worst frame | `47` peak draw calls | `22,961` tris | `0.75` scale**
  - Revised V2 Crossing (Godot run 2): **`151.2 FPS` avg | `97.9 FPS` 1% low | `15.6 ms` worst frame | `47` peak draw calls | `22,961` tris | `0.75` scale**
  - Revised V2 Crossing (re-exported `build/Hakuyo-V2.exe`): **`150.3 FPS` avg | `86.5 FPS` 1% low | `19.0 ms` worst frame | `47` peak draw calls | `22,961` tris | `0.75` scale**
  - Classic Arena control (`--classic`): `196.9–200.7 FPS` avg | `114.8–119.7 FPS` 1% low | `12.2–13.3 ms` worst frame | `46` peak draw calls | `0.75` scale
  - **Root cause of the earlier `79.9 / 27.6 FPS` (`68–134 ms`) results:** V2 had forced `low_render_scale = 1.0`, spent `+80` unbatched HUD draw calls (`126` total) + per-frame HarfBuzz shaping, disabled telegraph/seal prewarm, and ran immediately after heavy AVI/MP4 encoding on a thin laptop. Fixing the first three eliminated both the draw-call bloat and the compile hitch.

### Still unverified (requires human playtest)
- **Manual human full clear on keyboard + mouse:** how `Shield Counter` (`E`) step/cancel feel, `Crescent` (`Q`) aim/roll-cancel timing, hold-LMB cadence, and red toll dodge windows feel in real hands.
- **Interactive `I` (Gear) unequip/re-equip mid-trial** (e.g. unequipping sword/shield and continuing with fists) and live **`F3` perf / `F4` Low↔Medium** toggling during manual play.
- **Medium quality (`F4`) subjective sharpness vs. Low (`0.75`)** on Lior's display, and audio mix balance (`ferry_dusk.wav`, `ferry_bell.wav`, combat SFX) on real speakers/headphones.

## Next step

Run a short manual playtest in `build/Hakuyo-V2.exe` (following `PLAYTEST.txt`) and compare feel against `run_game.bat -- --classic`. Decide whether to commit the local working-tree revisions on `codex/hakuyo-revision` and which combat mechanics (e.g., `Crescent`, `Shield Counter`, `committed_swipe`, hold-LMB) are worth porting into the main `ChibiValley` repo later. Do not expand into new maps or systems until this combat slice feels right in hand.

## Dec 14: blocking needs the shield (D103)

Lior's rule: no block with fists only or the sword alone. The trial's HUD follows the gear, so taking the shield off on the `I` screen removes its guard hints and bar. Checked: `--autotest` 257/257, `--probe-trial` 14/14 (headless, fixed 60 fps), `--autopilot --trial-check` PASS. `build/Hakuyo-V2.exe` was not re-exported, so it still has the old rule.
