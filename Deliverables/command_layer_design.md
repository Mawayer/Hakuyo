# Command Layer Design (Task 5 — Project Plan Row 1)

Design for splitting input from simulation: keyboard/mouse, AI, `autotest.gd`, `benchmark.gd`, and `qa_run.gd` all emit the same per-tick command frame into one combat core (`Hero` / `CombatCore`), which never calls `Input.*` or reads the mouse directly. All code citations are against **`HEAD 104a2b3` (Revision 4)**.

Proposed code sketches live in `Deliverables/proposals/command.gd.txt` and `Deliverables/proposals/player_input.gd.txt`.

---

## 1. Current Input & State-Mutation Audit (`HEAD 104a2b3`)

Every place in `scripts/` that reads raw input or mutates gameplay state from input:

| File | Function | Line (`HEAD 104a2b3`) | What It Reads / Mutates | Target Layer |
| --- | --- | --- | --- | --- |
| `scripts/actors/hero.gd` | `_read_move_input` | L260 | `Input.get_vector("move_left", "move_right", "move_up", "move_down")` + projects onto camera ground axes | **Command (`move_dir`)** via `PlayerInput` |
| `scripts/actors/hero.gd` | `_update_aim` | L274 | `get_viewport().get_mouse_position()` projected via `_rig.screen_to_ground()` (bypassed by `aim_override_on`) | **Command (`aim_point`)** via `PlayerInput` (removes `aim_override` hack) |
| `scripts/actors/hero.gd` | `_poll_inputs` | L284, L287 | `Input.is_action_just_pressed("attack")` (gated by `mouse_locked`), `Input.is_action_just_pressed("dash")` | **Command (`attack_pressed`, `dodge_pressed`)** |
| `scripts/actors/hero.gd` | `_block_held` | L295 | `Input.is_action_pressed("block")` (gated by `mouse_locked`) | **Command (`block_held`)** |
| `scripts/core/game.gd` | `_unhandled_input` | L142 | `event.is_action_pressed("pause")` → `toggle_pause()` | **Meta / UI layer** (outside combat core) |
| `scripts/core/game.gd` | `_unhandled_input` | L146–150 | `event.is_action_pressed("restart")` when hero dead → `restart()` | **Meta / Shrine respawn flow** (replaced in Phase 4) |
| `scripts/core/game.gd` | `_unhandled_input` | L155–183 | `KEY_F1..F4`, `F6..F9`, `F11`, `F12` | **Debug layer** (outside combat core) |
| `scripts/core/game.gd` | `_unhandled_input`, `_switch_attack_set` | L184–185, L195–205 | **`KEY_Q`** toggles `tuning.attack_set` sword ↔ unarmed (`HEAD 104a2b3` Rev 4) | **Debug / Movement Lab (`F1`) only** (`Proposal (Q2)`) so `Q` frees for `skill_slot = 0` in Phase 3 |
| `scripts/core/game.gd` | `_unhandled_input` | L186–190 | **`KEY_BRACKETLEFT` / `KEY_BRACKETRIGHT`** mutates `tuning.move_speed ± 0.1` (`HEAD 104a2b3` Rev 4) | **Debug quick-tune layer** (outside combat core; never a combat command) |
| `scripts/core/camera_rig.gd` | `_unhandled_input` | L84–96 | Mouse wheel / `=` / `-` → `zoom_by()` + writes `user://settings.cfg` | **Camera / Dev tool layer** (gated by `data/settings.json:camera_zoom_enabled_in_gameplay`, `Decided (04_decisions D1)`) |
| `scripts/core/controls.gd` | `_enter_tree`, `release_all` | L22–45 | Registers physical `KEYS` & `MOUSE` actions; releases on pause/focus loss | **Input bindings layer** (adds `skill_1..3`, `interact`, `potion` from `data/settings.json`) |
| `scripts/ui/movement_lab.gd` | `toggle`, `_on_save` | L93–105 | Sets `hero.mouse_locked = visible`, pauses monsters, writes `config/tuning.tres` | **Dev tool layer** (sets `PlayerInput.mouse_locked`, not `Hero`) |
| `scripts/core/autotest.gd` | `_run`, `_combat_tests`, etc. | throughout | Calls `Input.action_press/release`, `Input.warp_mouse`, sets `hero.aim_override` | **Command producer** (submits `ActorCommand` directly; keeps one thin smoke test for `PlayerInput`) |
| `scripts/core/benchmark.gd` | `_drive`, `_tap`, `_hold`, `_steer` | L59–140 | Synthesizes `Input.action_press/release` + sets `hero.aim_override` | **Command producer** (submits `ActorCommand` directly) |
| `scripts/core/qa_run.gd` | `_scn_*` (extends `autotest.gd`) | throughout | Scripted moves/transitions/inputs/soak/monkey scenarios calling `Input.action_press/release` & `Input.warp_mouse` | **Command producer** (submits `ActorCommand` directly; monkey scenario generates randomized `ActorCommand` frames cleanly) |

---

## 2. Command Specification (`ActorCommand`)

One lightweight `RefCounted` (or pooled reusable) struct populated **once per 120 Hz physics tick** and handed to the actor's simulation tick (`hero.apply_command(cmd, delta)`).

| Field | Type | Semantics & Timing | Buffering Rule (inside Combat Core) |
| --- | --- | --- | --- |
| `move_dir` | `Vector3` | Desired XZ move vector (world space, length `0..1`, camera-projected by `PlayerInput`) | Continuous per tick (not buffered) |
| `aim_point` | `Vector3` | World XZ point the actor aims at (`y = 0`) | Continuous per tick (not buffered) |
| `attack_pressed` | `bool` | Rising edge: attack pressed this physics tick | Buffered for `tuning.input_buffer_time` (`0.25 s`) |
| `block_held` | `bool` | Level-sensitive: block held this tick (`true` = start/hold, `false` = release) | Evaluated continuously; if held when an uninterruptible roll ends, block starts on the first `MOVE` tick |
| `dodge_pressed` | `bool` | Rising edge: dodge/roll pressed this tick | Buffered for `0.25 s`; highest cancel priority (**Dodge > Block > Attack**) |
| `skill_slot` | `int` | `-1` = none, `0/1/2` = Q/E/R equipped skill pressed this tick (Phase 3) | Buffered for `0.25 s` |
| `potion_pressed` | `bool` | Rising edge: drink HP potion (`G`, Phase 3) | Buffered `0.25 s` or instant when not dead & off `10 s` cd |
| `interact_pressed` | `bool` | Rising edge: talk / pick up loot & coins / climb (`F`, Phase 4–5) | Consumed on tick if free (`State.MOVE`) |

**Uninterruptible Roll Buffering (Revision 4, `HEAD 104a2b3`):**
Because Revision 4 removed `dash_attack_cancel`, nothing cuts `State.DASH` short. Edge-triggered commands (`attack_pressed`, `skill_slot`, `dodge_pressed`) pressed during the roll enter the hero's `_buffer` with `_buffer_age = 0.0` (persisting up to `0.25 s`). Level-sensitive `block_held` is evaluated on the first tick after `_tick_dash` transitions back to `State.MOVE`. Because `PlayerInput` samples edges on physics ticks (or latches `_unhandled_input` edges until consumed by the next physics tick), a press during the final `0.25 s` of a roll fires on tick 1 after roll completion—matching the existing `autotest.gd` check (`attack pressed mid-roll: the roll finishes, then the swing (1 ticks after)`).

**Monster AI Commands:**
Monsters use the same `ActorCommand` shape (setting `move_dir` toward the hero, `aim_point = hero.global_position`, `attack_pressed = true` when holding a pack attack token in range, or `skill_slot` for caster bolt / summoner cast / boss red slam). That lets the combat core run identical movement, turning, status-effect locking (stun/slow), and hit resolution for heroes, companions, and enemies.

---

## 3. Producers, Consumers & Debug Isolation

```
Producers (never mutate actor HP/state)           Consumer (never reads Input.*)
---------------------------------------           ------------------------------
PlayerInput (keyboard/mouse -> ActorCommand)  \
AutotestDriver (autotest.gd)                   \
BenchmarkAutopilot (benchmark.gd)               +--> Hero.step_command(cmd, delta)
QAHarnessDriver (qa_run.gd)                    /       (owns state machine, buffer,
MonsterAI / CompanionAI (per actor)           /         cancels, cooldowns, block gauge)

Outside Combat Core (Debug & Meta):
  Game._unhandled_input -> F1 Lab, F2 hitboxes, F3 perf, F4 quality, F6 reload,
                           F7 passive, F8 god mode, F9 respawn, F11 full, F12 shot,
                           [ / ] speed quick-tune, Esc pause.
  MovementLab (F1)      -> toggles PlayerInput.mouse_locked, edits tuning.tres (incl. unarmed set).
```

- **Zero allocations per tick:** `PlayerInput` and AI controllers reuse one pre-allocated `ActorCommand` instance and call `cmd.clear_edges()` after each physics tick.
- **Pause & focus loss:** `Controls.release_all()` plus `PlayerInput.reset()` clears latched edges and sets `block_held = false`, `move_dir = Vector3.ZERO`.
- **Debug key separation:** Debug keys (`F1`–`F12`, `[` / `]`) stay in `Game._unhandled_input` and never pass through `ActorCommand`. `KEY_Q` moves out of `Game._unhandled_input` into Movement Lab (`F1`) once Phase 3 binds `Q` to `skill_slot = 0` (until Phase 3, `KEY_Q` can remain gated as a debug key so existing Rev 4 autotests stay green until Plan row 12).

---

## 4. Incremental Migration Order (Keeping Autotest Green Every Step)

| Step | Change | Autotest Coverage Keeping It Green |
| --- | --- | --- |
| **1. Introduce `ActorCommand`** | Add `scripts/core/command.gd` (`ActorCommand` class) with `clear_edges()` and zero wiring yet. | All 123 checks untouched (`PASS`). |
| **2. Add `PlayerInput` node + `Hero.set_command_source()`** | Move `Input.get_vector`, `Input.is_action_*`, and `screen_to_ground(mouse_pos)` out of `hero.gd` into `PlayerInput`. `Hero._physics_process` consumes `ActorCommand` from its active source (default `PlayerInput`). | All 123 checks still drive `Input.action_press` → `PlayerInput` → `ActorCommand` → `Hero`. Verifies 100% parity on movement, mouse aim, 109 input-timing trials, roll buffering, and block. |
| **3. Route `MovementLab.mouse_locked` to `PlayerInput`** | Remove `hero.mouse_locked` and `hero.aim_override_on`; `PlayerInput` ignores mouse buttons while Lab is open. | Movement Lab checks (`Movement Lab opens, pauses the monster, copies values`). |
| **4. Switch `benchmark.gd` & `qa_run.gd` to direct `ActorCommand` producer** | Replace `_tap`/`_hold`/`_steer` synthetic `Input.action_press` calls with a reusable `ActorCommand` controller attached to `Hero`. | `--qa` (`inputs`, `transitions`, `soak`, `monkey`) + `--benchmark` (must keep 0 bugs and same FPS). |
| **5. Switch `autotest.gd` combat/roll/block tests to direct `ActorCommand`** | Keep a dedicated 8-check `PlayerInput` smoke block (WASD + mouse warp + zoom) using real `Input`, and drive combat/hitbox/AI tests via `ActorCommand`. | All 123 existing checks + new command-injection checks (see Task 7). |
| **6. Route `Monster` AI through `ActorCommand` (Phase 1 / 3)** | Split `monster.gd` decision logic (`_think`) from execution (`_apply_command`), sharing status-lock and knockback rules. | Monster chase, telegraph, swipe, block matrix, death/respawn checks. |

---

## 5. Risks to Combat Feel (120 Hz Physics)

1. **Missed button taps between `_process` and `_physics_process`:** On 60 Hz or variable-FPS monitors running 120 Hz physics, `Input.is_action_just_pressed()` inside `_physics_process` is safe only if polled consistently; latching edges in `PlayerInput._unhandled_input` and clearing them after the next physics tick guarantees zero eaten presses at 20 / 30 / 60 / 144 fps (verified by `--qa --qa-only=fps`).
2. **Buffer decay timing:** Buffer age (`_buffer_age += delta`, `0.25 s`) must stay inside `Hero`'s physics tick (using physics `delta`, frozen during hit stop) so buffered chains and mid-roll attacks behave identically to `HEAD 104a2b3`.
3. **Cancel priority:** `Hero` must still evaluate **Dodge > Block > Attack** in the same order when both `dodge_pressed` and `attack_pressed` arrive on the same tick.
4. **Aim precision during mouse movement:** `PlayerInput` must compute `aim_point` via `_rig.screen_to_ground()` inside `_physics_process` (not cached from an older render frame) so rapid camera follow or zoom keeps the `< 0.15 m` aim accuracy verified by `autotest.gd`.

---

## Changelog

- **2026-12-13 (R4 relabel from `05_wave1_fixes_review.md`):** Updated `camera_rig.gd` gameplay zoom gate label to `Decided (04_decisions D1)`.
