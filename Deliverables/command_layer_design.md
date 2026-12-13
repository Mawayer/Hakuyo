# Command Layer Design (Task 5 — Project Plan Row 1)

Design for splitting input from simulation: keyboard/mouse, AI, `autotest.gd`, `benchmark.gd`, `qa_run.gd`, and `measure_hits.gd` all emit the same per-tick command frame into one combat core (`Hero` / `CombatCore`), which never calls `Input.*` or reads the mouse directly. All code citations are against **`HEAD 104a2b3` (Revision 4)** (still valid at `origin/main 86bca35`).

Proposed code sketches live in `Deliverables/proposals/command.gd.txt` (destination: `res://scripts/core/actor_command.gd`) and `Deliverables/proposals/player_input.gd.txt` (destination: `res://scripts/core/player_input.gd`). All new command/source API choices below are `Proposal` unless tied to a user decision (`Decided`).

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
| `scripts/ui/movement_lab.gd` | `toggle`, `_process`, `_mouse_on_panel`, `_save` | L93–105, L266–269, L282–286, L321–329 | `toggle` sets `hero.mouse_locked = visible` and pauses monsters; `_process` updates `hero.mouse_locked = _mouse_on_panel()` every frame so clicks over the panel/open dropdown belong to UI while clicks outside still attack/block; `_save` writes `config/tuning.tres` | **Dev tool layer** (routes `mouse_locked` to `PlayerInput.mouse_locked` with the exact same `_mouse_on_panel()` rule so outside-panel clicks still reach the hero) |
| `scripts/core/autotest.gd` | `_run`, `_combat_tests`, etc. | throughout (incl. L299–313, L361, L436/441, L593–690) | Calls `Input.action_press/release`, `Input.warp_mouse`, sets `hero.aim_override`, calls `hero._enter_block()`, checks `hero.mouse_locked` | **Command producer** (submits `ActorCommand` directly; keeps the existing 18-check `#1–#18` smoke block via real `Input` → `PlayerInput`) |
| `scripts/core/benchmark.gd` | `_drive`, `_tap`, `_hold`, `_steer` | L59–140 (incl. L79, L87) | Synthesizes `Input.action_press/release` + sets `hero.aim_override` | **Command producer** (submits `ActorCommand` directly) |
| `scripts/core/qa_run.gd` | `_scn_*` (extends `autotest.gd`) | throughout (incl. L133–2091, L1519, L2020) | Scripted moves/transitions/inputs/soak/monkey scenarios calling `Input.action_press/release`, `Input.warp_mouse`, `hero.aim_override`, `hero._enter_block()` | **Command producer** (submits `ActorCommand` directly; monkey scenario generates randomized `ActorCommand` frames cleanly) |
| `scripts/core/measure_hits.gd` | `_block_shots` | L307–315, L330 | Sets `hero.aim_override_on = true`, `hero.aim_override = ...`, presses/releases `Input.action_press(&"block")` and calls `hero._enter_block()` (needed for `--measure-hits` & `--block-shots`, incl. D2 finisher re-bake verification) | **Command producer** (attaches a one-shot `ActorCommand` source with `aim_point` and `block_held = true` instead of `aim_override` + synthetic `Input`) |

---

## 2. Command Specification (`ActorCommand`, `Proposal`)

One lightweight `RefCounted` struct (`scripts/core/actor_command.gd`) populated **once per 120 Hz physics tick**. At the start of `Hero._physics_process(delta)`, `Hero` pulls `var cmd := _command_source.sample_command()` from its active command source (default `PlayerInput`, or a test/harness producer) and passes it straight into **`Hero.apply_command(cmd, delta)`**.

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
Producers (never mutate actor HP/state;            Consumer (never reads Input.*)
expose sample_command() -> ActorCommand)
----------------------------------------           ------------------------------
PlayerInput (keyboard/mouse -> ActorCommand)  \
AutotestDriver (autotest.gd)                   \   Hero._physics_process(delta)
BenchmarkAutopilot (benchmark.gd)               +--> pulls sample_command()
QAHarnessDriver (qa_run.gd)                    /     --> Hero.apply_command(cmd, delta)
MeasureHitsDriver (measure_hits.gd)           /          (owns state machine, buffer,
MonsterAI / CompanionAI (per actor)          /            cancels, cooldowns, block gauge)

Outside Combat Core (Debug & Meta):
  Game._unhandled_input -> F1 Lab, F2 hitboxes, F3 perf, F4 quality, F6 reload,
                           F7 passive, F8 god mode, F9 respawn, F11 full, F12 shot,
                           [ / ] speed quick-tune, Esc pause.
  MovementLab (F1)      -> updates PlayerInput.mouse_locked = _mouse_on_panel() each frame
                           (outside-panel clicks still attack/block), edits tuning.tres.
```

- **Zero allocations per tick:** `PlayerInput` and AI controllers reuse one pre-allocated `ActorCommand` instance and call `cmd.clear_edges()` after each physics tick.
- **Pause & focus loss:** `Controls.release_all()` plus `PlayerInput.reset()` clears latched edges and sets `block_held = false`, `move_dir = Vector3.ZERO`.
- **Debug key separation:** Debug keys (`F1`–`F12`, `[` / `]`) stay in `Game._unhandled_input` and never pass through `ActorCommand`. `KEY_Q` moves out of `Game._unhandled_input` into Movement Lab (`F1`) once Phase 3 binds `Q` to `skill_slot = 0` (until Phase 3, `KEY_Q` can remain gated as a debug key so existing Rev 4 autotests stay green until Plan row 12).

---

## 4. Incremental Migration Order (Keeping Autotest, Benchmark, QA & `--measure-hits` Green Every Step)

| Step | Change | Verification Keeping Every Driver Green |
| --- | --- | --- |
| **1. Introduce `ActorCommand`** | Add `scripts/core/actor_command.gd` (`ActorCommand` class) with `clear_edges()` / `reset_all()` and zero wiring yet. | All 123 autotest checks untouched (`PASS`). |
| **2. Add `PlayerInput` + `Hero.set_command_source()` + `Hero.apply_command()` (with temporary compatibility bridge)** | Add `scripts/core/player_input.gd` and move `Input.get_vector`, `Input.is_action_*`, and `screen_to_ground(mouse_pos)` out of `hero.gd` into `PlayerInput.sample_command()`. **Keep `hero.aim_override_on`, `hero.aim_override`, and `hero.mouse_locked` intact as a temporary bridge:** `PlayerInput.bind_hero(hero)` lets `PlayerInput.sample_command()` honor `hero.aim_override_on` (emitting `hero.aim_override` instead of mouse projection) and `mouse_locked or hero.mouse_locked`. `Hero._physics_process` calls `apply_command(_command_source.sample_command(), delta)`. | All 123 autotest checks, `--benchmark`, `--qa`, and `--measure-hits` / `--block-shots` keep driving `Input.action_press` + `hero.aim_override` through `PlayerInput` with zero breakage. Verifies 100% parity on movement, mouse aim, 109 input-timing trials, roll buffering, and block. |
| **3. Route `MovementLab` mouse-lock to `PlayerInput` (preserving outside-panel clicks)** | Update `movement_lab.gd` (`toggle` L97 and `_process` L269) to write `player_input.mouse_locked = visible` / `player_input.mouse_locked = _mouse_on_panel()`. Keep exact current behaviour: mouse buttons are ignored only while the cursor is over the panel or an open dropdown, while clicks outside the panel still reach the hero for combat testing. Keep `hero.mouse_locked` as a read-through getter (`return _player_input.mouse_locked`) until Step 6 so `autotest.gd` L436 & L441 stay green without premature edits. | All 123 autotest checks (incl. Movement Lab checks #90–#93) + manual outside-panel click check (`PASS`). |
| **4. Switch `benchmark.gd`, `qa_run.gd`, and `measure_hits.gd` to direct `ActorCommand` producers** | Replace `_tap`/`_hold`/`_steer` synthetic `Input` + `aim_override` in `benchmark.gd` and `qa_run.gd`, and replace `aim_override` + `Input.action_press(&"block")` + `hero._enter_block()` in `measure_hits.gd:_block_shots` (L307–330), with a reusable `ActorCommand` driver attached via `hero.set_command_source(...)`. | `--qa` (`inputs`, `transitions`, `soak`, `monkey`), `--benchmark`, and `--measure-hits` / `--block-shots` (required for D2 finisher re-bake) all pass with 0 bugs. |
| **5. Switch `autotest.gd` combat/roll/block tests to direct `ActorCommand`** | Keep the existing **18-check `PlayerInput` smoke block (`#1–#18`: WASD + mouse warp + aim + zoom)** driving real `Input` → `PlayerInput`, update Movement Lab checks (`L436, L441`) to assert `player_input.mouse_locked`, and drive combat/hitbox/roll/block/AI tests via `ActorCommand` (removing `autotest.gd`'s remaining `aim_override` and `hero._enter_block()` calls). | All 123 existing checks + new command-injection checks (see Task 7) pass (`PASS`). |
| **6. Remove legacy `aim_override` and `mouse_locked` bridges** | Now that zero callers remain across `autotest.gd`, `benchmark.gd`, `qa_run.gd`, `measure_hits.gd`, and `movement_lab.gd`, delete `hero.aim_override_on`, `hero.aim_override`, `hero.mouse_locked` from `hero.gd` and remove the compatibility bridge from `PlayerInput.sample_command()`. | Full sweep: `--autotest`, `--benchmark`, `--qa`, and `--measure-hits` / `--block-shots` (`PASS`). |
| **7. Route `Monster` AI through `ActorCommand` (Phase 1 / 3)** | Split `monster.gd` decision logic (`_think` → `ActorCommand`) from execution (`apply_command`), sharing status-lock and knockback rules. | Monster chase, telegraph, swipe, block matrix, death/respawn checks (`PASS`). |

---

## 5. Risks to Combat Feel (120 Hz Physics)

1. **Missed button taps between `_process` and `_physics_process`:** On 60 Hz or variable-FPS monitors running 120 Hz physics, `Input.is_action_just_pressed()` inside `_physics_process` is safe only if polled consistently; latching edges in `PlayerInput._unhandled_input` and clearing them after the next physics tick guarantees zero eaten presses at 20 / 30 / 60 / 144 fps (verified by `--qa --qa-only=fps`).
2. **Buffer decay timing:** Buffer age (`_buffer_age += delta`, `0.25 s`) must stay inside `Hero`'s physics tick (using physics `delta`, frozen during hit stop) so buffered chains and mid-roll attacks behave identically to `HEAD 104a2b3`.
3. **Cancel priority:** `Hero` must still evaluate **Dodge > Block > Attack** in the same order when both `dodge_pressed` and `attack_pressed` arrive on the same tick.
4. **Aim precision during mouse movement:** `PlayerInput` must compute `aim_point` via `_rig.screen_to_ground()` inside `_physics_process` (not cached from an older render frame) so rapid camera follow or zoom keeps the `< 0.15 m` aim accuracy verified by `autotest.gd`.

---

## Changelog

- **2026-12-13 (Wave 2 fixes C1–C4 from `07_wave2_review.md`):** Kept `hero.aim_override_on`/`aim_override`/`mouse_locked` compatibility bridge through Steps 2–5 and moved removal to dedicated Step 6 so autotest, benchmark, QA, and `--measure-hits` stay green at every step (C1); added `scripts/core/measure_hits.gd` (`_block_shots` L307–330) to audit, producer list, and Step 4 migration (C2); added `movement_lab.gd` `_process` L266–269 and preserved `_mouse_on_panel()` outside-panel click behaviour (C3); unified filename (`actor_command.gd`), consumer API (`Hero._physics_process` pulls `sample_command()` → `Hero.apply_command(cmd, delta)`), and `#1–#18` 18-check smoke block count (C4).
- **2026-12-13 (R4 relabel from `05_wave1_fixes_review.md`):** Updated `camera_rig.gd` gameplay zoom gate label to `Decided (04_decisions D1)`.
