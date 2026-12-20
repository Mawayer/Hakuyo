# Hakuyō V2: what is in `main` and how to work on it

> Historical record. The Crossing and `--autotest` / `--qa` described here were removed in December 2026 (DECISIONS.md D108).

V2 was built in a separate checkout (`Inkbound Vale\V2-Hakuyo`, branch `codex/hakuyo-revision`, commits `c1e5adc` to `50ee11e`, based on `01dce2e`) and merged into `main` as one PR (`claude/v2-merge`). There is now a single version of the game. `docs/V2-REVIEW.md` is the review that shaped the performance and feel fixes; `docs/V2-PLAN.md` is the old plan. Both are records. Rules for agents are in `AGENTS.md`; the design source is `docs/Hakuyo-game-design.md`; canon is `AntigravityInbox/04_decisions.md` (D1 to D103).

## Two ways to launch

| Command | What you get |
|---|---|
| `run_game.bat` | The classic combat arena. The default, and what `--autotest`, `--qa` and the other tooling run. |
| `run_game.bat -- --crossing` | The Unwritten Crossing: the standalone dusk-ferry trial. Starts on Low. (`run_crossing.bat` was removed after the Dec 15 playtest: the Crossing is set aside.) |

`Game.crossing` (`scripts/core/game.gd`) is the switch. `--crossing`, `--probe-trial` and `--trial-check` turn it on; `--classic`, `--lab`, `--autotest`, `--qa`, `--bake-moves`, `--measure-hits`, `--gait-check` and `--arena-stats` force it off. Crescent, Shield Counter, hold-LMB and the trial HUD are gated on it, so the arena plays as before.

## What came over

- **Performance:** Low renders 3D at 0.75 in the Crossing too (V2 had forced 1.0); the trial HUD (`scripts/crossing/ledger.gd`) is one batched `ArrayMesh` with cached `TextLine`s (peak draw calls 126 to 47); telegraph, seal and arc shaders are prewarmed behind the 5-frame opening curtain (`Fx.warm_arc`).
- **Combat feel (Crossing only):** Shield Counter `E` has a 0.35 m clamped step, 1.85 m / 105° reach, recovery cancels (0.28 s roll, 0.34 s attack or block, 0.38 s move), a crit roll and combo credit; Crescent `Q` rolls crits and counts toward the combo; rounds 2 and 3 use `committed_swipe`; hold-LMB chains the combo.
- **Readability:** a 4x4 Bayer screen-door fade for the Ward behind an enemy (`toon.gdshader`, `outline.gdshader`); "Blocked" no longer overlaps the enemy HP bar.
- **Playtest tools (arena and Crossing):** F3 editable stats panel including attack speed; H grouped controls panel (`scripts/ui/controls_panel.gd`); T monster spawner in the arena only (`scripts/ui/monster_spawner.gd`).
- **The Crossing scene:** `scripts/crossing/crossing.gd`, `ledger.gd`, `shaders/crossing.gdshader`, `seal.gdshader`, `assets/environment/crossing.png`, `assets/sfx/ferry_*.wav`, the baked Crescent and Counter in `assets/characters/hero/moves.res` (from `config/hero_moves/*.cfg`), and `tools/crossing_checks.gd` (`--probe-trial`), `tools/ferry_audio.gd`.
- **Tests:** new autotest checks for the T spawner, the controls panel, Counter and Crescent; `--probe-trial` for the Crossing.

## What did not come over

- **D103 (fists can't block):** `main` already has it (PR 28). V2's own copy (`7e3ed52`) was identical and is not duplicated; the one hero.gd conflict was resolved by keeping `main`'s rule and V2's block-into-counter/dash line.
- **`project.godot` rename ("Hakuyo First Light"):** it was there to isolate V2's save folder. The project name stays `ChibiValley`.
- **`export_presets.cfg`:** it needs a local release template (`build/windows_release_x86_64.exe`) that is not in the repo, and `build/` is not committed. Add an export preset when there is a shared way to build.
- **Making the Crossing the default launch:** V2 started the trial unless `--classic` was passed. `main` keeps the arena as the default so a single `run_game.bat` still behaves as everyone expects; the trial is `--crossing`.
- **V2's story/dialogue:** none adopted as canon. Haru's trial lines, the nameboard and the painted court are non-canon placeholder material (`assets/SOURCES.md`); the closing line follows D98 and does not give away D17. No D numbers were added.
- **New maps and systems from `V2-PLAN.md`** (Haru's Landing, Pine Shore, other skills): not implemented, still proposals.
- **Screenshots, the movie, benchmark logs, `build/`:** local artefacts, not committed.

## Limits

- The court is a camera-baked 2D plate for the fixed -25° / 8.2 m camera. It can't be reused for scrolling areas.
- Crescent, Counter and the trial MP reserve exist only in the Crossing. Moving them into the arena or the campaign is a design decision for Lior.
- Not yet checked by a human on keyboard and mouse: Counter step and cancel feel, Crescent aim and roll-cancel timing, red-toll dodge timing, `I` unequip mid-trial, Low vs Medium sharpness, audio balance.

## Commands

Godot 4.8 console: `C:\Users\lioro\OneDrive\Desktop\Godot_v4.8-stable\Godot_v4.8-stable_win64_console.exe`. Run Godot one process at a time; check nothing else is open first.

```powershell
tools\run_autotest.ps1                                     # arena regression suite (must pass before a PR)
godot --headless --path . --fixed-fps 60 -- --probe-trial  # Crossing probe
godot --path . --resolution 1920x1080 --position 0,0 --borderless -- --crossing --autopilot --trial-check --album
godot --path . --resolution 1920x1080 --position 0,0 --borderless -- --benchmark --low-only             # arena
godot --path . --resolution 1920x1080 --position 0,0 --borderless -- --crossing --benchmark --low-only  # Crossing
```

Re-bake `moves.res` only after editing `config/hero_moves/*.cfg`: `run_game.bat -- --bake-moves --verify`.

## Dec 15 playtest changes (made in the port PR, `main` only)

| What | Before | After |
|---|---|---|
| Hero `move_speed` (`config/tuning.tres`, `combat_tuning.gd`) | 3.0 m/s | 2.1 m/s |
| Leg animation: `jog_blend`; feet stay matched to the ground (no skating, planted foot 0.18 m/s) | 0.6; legs stepped at 2.62 x the clips' pace at top speed | 1.0 (the run clip, slowed with the hero); 1.46 x |
| Fist punches: `speed` of `punch1` / `punch2` / `punch3` in `config/assets.cfg` | 2.78 / 2.67 / 2.31: impact 0.09 / 0.09 / 0.16 s after the click | 1.10 / 1.05 / 0.95: impact 0.23 / 0.23 / 0.39 s, at attack speed 1 |

The autotest now checks all three (the old "punches stay quick" check became "punches are weighty"). `jog_blend`, `loco_anim_rate` and F3's attack speed are still live-tunable if the feel needs another step.
