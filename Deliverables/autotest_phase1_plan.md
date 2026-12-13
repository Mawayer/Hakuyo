# Phase 1 Autotest Plan (Task 7 — Project Plan Row 8)

Maps every existing check in `scripts/core/autotest.gd` at **`HEAD 104a2b3`** against Phase 1 changes (Project Plan rows 1–8), plus all new checks required for Commands (Task 5), Block Gauge (Task 6), Data Loading & Validation (Task 2/8), Stable IDs, Level 1 Hero stats, and Tier A Monster stats.

---

## 1. Existing Check Count & Methodology (`HEAD 104a2b3`)

- **Total existing checks:** **123** (matching `README.md:29` at `HEAD 104a2b3` and confirmed by Claude's review `AntigravityInbox/07_wave2_review.md` across the five game logs on this PC, each showing `123 PASS` and `0 FAIL`; up from 105 at `1bb491d`).
- **How counted:** Verified statically by tracing every `_check()` and `_check_once()` call and loop count in `scripts/core/autotest.gd` at `HEAD 104a2b3` (still valid at `origin/main 86bca35`; Antigravity does not launch Godot):
  - `_run` (movement `4×2` + mouse aim `5`) = **13**
  - `_zoom_tests` = **5**
  - `_combat_tests` (`1 + 2×4 + 3 + 1 + 6 + 9 + 9 + 3 + 5`) = **45**
  - `_move_tests` (`4` loco + `5` Lab) = **9**
  - `_hitbox_tests` (`6` swings × `4` placements = `24` + `8` monster swipe/telegraph/shield) = **32**
  - `_ai_tests` = **5**
  - `_gait_tests` = **2**
  - `_feel_tests` = **12**
  - **Sum:** `13 + 5 + 45 + 9 + 32 + 5 + 2 + 12` = **123**.

---

## 2. Fate of All 123 Existing Checks Under Phase 1

Fates: **`unchanged`**, **`new expected value`**, **`rewritten`**, **`removed`**.

| # | Count | Function & Line (`HEAD 104a2b3`) | Check Message / Group | What It Asserts & Dependencies | Phase 1 Fate | Reason / Plan Row |
| --- | ---: | --- | --- | --- | --- | --- |
| 1–8 | 8 | `_run` L43, L46 | `move_{up,down,left,right}` moves & faces on screen | Screen-relative WASD (`dot > 0.97`, facing `> 0.9`) via `Input.action_press` | **unchanged** | Keep as `PlayerInput` integration smoke (Row 1) |
| 9–13 | 5 | `_run` L59 | `mouse aim at <5 points>` | Cursor warp → `hero.aim_point` error `< 0.15 m` | **unchanged** | Keep as `PlayerInput` aim smoke (Row 1) |
| 14–18 | 5 | `_zoom_tests` L76–96 | Zoom limits (`9.40`→`4.00`), 12% step, corner visibility, zoomed aim | `camera_ortho_size`, `camera_zoom_min_size`, `camera_zoom_step` (+ L83 `t.arena_half_extent`) | **unchanged** | `Decided (04_decisions D1)`: zoom is a dev/review tool while gameplay uses fixed `9.4 m`; `_zoom_tests` exercises the dev zoom path (if `arena_half_extent` leaves `CombatTuning` in Phase 1, update L83 to `arena.half_extent`; see §2b) |
| 19 | 1 | `_combat_tests` L149 | `scene has a monster` | `enemy` group non-empty | **unchanged** | — |
| 20, 24 | 2 | `_combat_tests` L178 | `{sword, unarmed}: combo reached hits 1-2-3` | Buffered presses step `combo_index` `0, 1, 2` | **unchanged** (note: unarmed moves to Lab-only test helper per Q2) | Row 1 (drive via `ActorCommand` in step 5) |
| 21, 25 | 2 | `_combat_tests` L179 | `{sword, unarmed}: combo damaged monster` | `monster.hp < hp0` (currently `160 -> 114/117`) | **new expected value** | Row 6 & 7: Tier A monster has `25–35` HP; ensure hit 3 doesn't kill before combo index 2 is observed (e.g. high-HP dummy or check damage dealt) |
| 22, 26 | 2 | `_combat_tests` L180 | `{sword, unarmed}: sword in hand / on back` | `visual.weapon_drawn` matches set | **unchanged** | — |
| 23, 27 | 2 | `_combat_tests` L182 | `time scale restored after hit stop` | `Engine.time_scale == 1.0` | **unchanged** | — |
| 28–31 | 4 | `_combat_tests` L188, L192 | `sword hit 1..3` timing & `punches stay quick` | Impact `0.15–0.3 s`, total `>= 0.4 s` from `assets.cfg` | **unchanged** | Clip timings stay in `assets.cfg` (`Decided (04_decisions D1)` / `03_wave1_review.md` §3c) |
| 32–37 | 6 | `_combat_tests` L205–240 | Calm/combat stance, draw/sheath, monster windup draw, unarmed stance | `combat_stance_time`, `visual.weapon_drawn`, `idle_mix()` | **unchanged** | — |
| 38–44 | 7 | `_combat_tests` L254–292 | Roll start, i-frames, `~1.5 m` dist, cooldown, pass-through, attack cancel, last-tick i-frame | `dash_distance`, `dash_duration`, `dash_cooldown` | **unchanged** | `Decided (04_decisions D1)`: keeps the 1.5 m uninterruptible full-i-frame pass-through roll |
| 45 | 1 | `_combat_tests` L311 | `swing behind turns in 0.12 s without a snap` | `ATTACK_TURN_DEG` smooth turn | **unchanged** | — |
| 46 | 1 | `_combat_tests` L329 | `monster idle -> walk blends` | Hand step `<= 0.05 m/tick` | **unchanged** | — |
| 47–48 | 2 | `_combat_tests` L337, L344 | `RMB held = block`, `block raises shield and holds pose` | `State.BLOCK` & `shield_block` hold/sway | **unchanged** | Gauge starts full (`100`), so raise works identically |
| 49 | 1 | `_combat_tests` L351 | `hit on raised shield = blocked, chip damage` | Asserts `chip == 10.0 * t.block_damage_mult` | **rewritten** | Row 2 & 5 (§3c): read `Data.levels.hero_combat.block_chip_mult` instead of `t.block_damage_mult`; also verify gauge drained |
| 50 | 1 | `_combat_tests` L353 | `plain block: no slow motion` | `Engine.time_scale == 1.0` | **unchanged** | Row 4 (verifies no perfect block) |
| 51 | 1 | `_combat_tests` L355 | `block holds against a second hit` | Second shield hit returns `&"blocked"` | **unchanged** | Gauge `90 > 0`, still holds |
| 52–53 | 2 | `_combat_tests` L358, L367 | Misses shield / back hit hurts (`hero.hp <= hp_before - 9.0`) | Synthetic 10 dmg `_monster_hit` bypasses shield | **unchanged** (synthetic 10 dmg still works on 50 HP hero) | Row 5: verify gauge stayed unchanged |
| 54–55 | 2 | `_combat_tests` L368, L370 | `unblocked hit = hurt state`, `i-frames prevent stun-lock` | `State.HURT`, `hero_hurt_iframes` | **unchanged** | — |
| 56 | 1 | `_combat_tests` L375 | `no Q/E/R skill inputs` (`_check_once` × 3 actions = 1 line) | `not InputMap.has_action("skill_1..3")` | **unchanged in Phase 1** *(removed in Phase 3, Plan row 12)* | Phase 1 does not add skills yet; delete when Row 12 lands |
| 57 | 1 | `_combat_tests` L376 | `no mana or skills on the hero` | `not ("mp" in hero)` | **rewritten** | Row 6 adds Level 1 `mp = 30` (`+2/s`, `+1/hit`); replace with L1 MP assertions (keep `no skills` until Phase 3) |
| 58 | 1 | `_combat_tests` L377 | `monster has no stunned state (no perfect block)` | `not Monster.State.has("STUNNED")` | **unchanged in Phase 1** *(rewritten in Phase 3 for `status_stun`)* | Row 4 |
| 59 | 1 | `_combat_tests` L387 | `monster dies and cannot be hit while dead` | `State.DEAD`, `not can_be_hit()` | **unchanged** | — |
| 60–63 | 4 | `_combat_tests` L392–402 | Monster respawns full HP (10 s loop), spawn immunity, `> 3 m` away, stands at once | Waits max `10 s` for `monster_respawn_delay` (`3 s`) | **rewritten** | **Row 7 breaks #60–63:** Tier A respawn moves to `60 s` (`data/monsters.json:pack_rules.respawn_delay_s`). Test must assert default is `60 s`, then use a short test override or `monster.respawn()` to verify reset/immunity/stance |
| 64–67 | 4 | `_move_tests` L425–429 | Top speed `move_speed`, leg animation, walk/run blend, chosen idle clip | `tuning.move_speed`, `hero_idle_clip` | **unchanged** | — |
| 68, 70–71 | 3 | `_move_tests` L433, L438–439 | Movement Lab exists, copy text includes values | `lab`, `lab.values_text()` | **unchanged** | — |
| 69, 72 | 2 | `_move_tests` L436, L441 | Lab open (`hero.mouse_locked`) & Lab closed (`not hero.mouse_locked`) | `hero.mouse_locked` | **rewritten** | Row 1: `mouse_locked` moves from `Hero` to `PlayerInput` (updated at Task 5 Step 5) |
| 73–96 | 24 | `_hitbox_tests` L488–506 | 6 swings (`sw_cut1..3`, `punch1..3`) × 4 placements (in/out/back/side) | Swept blade/fist hitboxes vs `assets.cfg` | **unchanged** | Independent of damage numbers |
| 97–104 | 8 | `_hitbox_tests` L541–557 | Monster swipe hit/miss/dash, floor warning, attack range, shield matrix (`0°/100°/180°`) | Measured hand swipe + shield disc *(note: diagnostic `print` at L522 reads `t.monster_lunge_distance`; update per §2b so script compiles)* | **unchanged** | Independent of damage/HP (L522 print updated to read monster archetype lunge) |
| 105–107 | 3 | `_ai_tests` L743, L746–747 | Telegraph visible during wind-up, monster chases hero, monster telegraphs before attacking | `monster.telegraph.visible`, `saw.has(CHASE)`, `saw.has(WINDUP)` (boolean only; no numeric assertion) | **unchanged** | Assertions carry no numeric threshold |
| 108 | 1 | `_ai_tests` L748 | `monster attack hits the hero (hp %.0f -> %.0f)` | `hero.hp < hp_before` | **new expected value** (display only) | Row 6 & 7: HP drops `50 -> 45..47` instead of `100 -> 86`; assertion `hp < hp_before` stays green |
| 109 | 1 | `_ai_tests` L770 | `holding block stops the real attack` | `results.has(&"blocked")` | **new expected value** (display only) | Row 5 & 6: chip ~`0.6–1.0` HP on 50 HP hero, gauge drops by `3–5` |
| 110–111 | 2 | `_gait_tests` L946, L957 | Hero jog & monster chase foot skating (`< 0.8` / `< 0.5 m/s`) | `loco_anim_rate`, `ref_speed` | **unchanged** | — |
| 112–113 | 2 | `_feel_tests` L797–798 | Roll through standing monster doesn't push it; hero comes out on far side | `_ghost_separation` | **unchanged** | Row 1 migration verifies exact parity via `ActorCommand` |
| 114 | 1 | `_feel_tests` L823–824 | Roll through chasing monster doesn't shove it | `walk_step := t.monster_move_speed * tick` (`t` is typed `CombatTuning`) | **rewritten** | **Row 2 & 7 (script load breakage):** `monster_move_speed` leaves `CombatTuning` for `data/monsters.json`; rewrite L823 to read `monster.move_speed` (or `Data.monsters`) |
| 115–118 | 4 | `_feel_tests` L848–874 | Roll ending inside monster eases out without moving monster; mid-roll attack buffer | `_ghost_separation`, uninterruptible roll buffer | **unchanged** | Row 1 migration verifies exact parity via `ActorCommand` |
| 119–120 | 2 | `_feel_tests` L890–891 | Blocking doesn't move hero / doesn't slide hero | `block_move_speed_mult == 0.0` & `block_knockback == 0.0` | **unchanged** | `Decided (04_decisions D1)`: keeps standing-still blocking (`0.0` / `0.0`) |
| 121 | 1 | `_feel_tests` L899 | `Q switches sword -> unarmed -> sword` | `KEY_Q` in `game.gd:_unhandled_input` | **unchanged in Phase 1** *(removed/rewritten in Phase 3, Plan row 12)* | Keep as debug key in Phase 1 or switch to Lab picker once `Q` becomes `skill_1` (`Proposal (Q2)`) |
| 122 | 1 | `_feel_tests` L908 | `[ and ] change move speed` | Debug quick-tune keys in `game.gd` | **unchanged** | Remains debug-only outside combat core |
| 123 | 1 | `_feel_tests` L926 | `combat jog: sword hand stays in front` | Upper-body combat blend | **unchanged** | — |

**Summary of 123 existing checks:** `110 unchanged`, `4 new expected value` (#21, #25, #108, #109), `9 rewritten` (#49, #57, #60–63, #69, #72, #114), `0 removed` in Phase 1 (checks #56, #58, #121 transition in Phase 3). Sum: `110 + 4 + 9 = 123`.

---

## 2b. Script-Load Breakage Audit (Moved `CombatTuning` Fields Across `scripts/`)

Because scripts bind `var t := Game.tuning` (statically typed `CombatTuning`), removing any field from `scripts/core/combat_tuning.gd` causes a **script load/compile error** in every file that still accesses `t.<field>`, not just a runtime test failure. Full grep across `scripts/**/*.gd` for every field moved out of `CombatTuning` in `Deliverables/data_schema.md` §4:

| Script | Exact Lines (`HEAD 104a2b3`) | Moved `CombatTuning` Field(s) Read | Required Phase 1 Update |
| --- | --- | --- | --- |
| `scripts/core/autotest.gd` | L351 | `t.block_damage_mult` | Read `Data.levels.hero_combat.block_chip_mult` (Check #49) |
| `scripts/core/autotest.gd` | L522 | `t.monster_lunge_distance` | Diagnostic `print` in `_hitbox_tests`: read `monster.lunge_distance` / `Data.monsters` so `autotest.gd` loads |
| `scripts/core/autotest.gd` | L823 | `t.monster_move_speed` | Read `monster.move_speed` / `Data.monsters` (Check #114) |
| `scripts/core/autotest.gd` | L83 | `t.arena_half_extent` | Read `arena.half_extent` when `arena_half_extent` moves to scene/arena metadata |
| `scripts/core/benchmark.gd` | L93 | `t.monster_windup` | Read `_monster.windup_s` / `Data.monsters` |
| `scripts/core/qa_run.gd` | L394 | `t.monster_notice_time`, `t.monster_windup` | Read `mon.notice_time_s`, `mon.windup_s` / `Data.monsters` |
| `scripts/core/qa_run.gd` | L395 | `t.monster_attack_duration`, `t.monster_recovery` | Read attack duration from `AssetConfig` (`[monster] clips.attack`) and `mon.recovery_s` from `Data.monsters` |
| `scripts/core/qa_run.gd` | L396, L786 | `t.monster_respawn_delay` | Read `Data.monsters.pack_rules.respawn_delay_s` (and use a short test override at L786 so `--qa` doesn't stall 60 s) |
| `scripts/core/qa_run.gd` | L352, L1630, L1860 | `t.arena_half_extent` | Read `arena.half_extent` when `arena_half_extent` moves to scene/arena metadata |
| `scripts/core/measure_hits.gd` | L526 | `t.monster_attack_active_start` | Read active start from `AssetConfig` (`[monster] clips.attack`) so `--measure-hits` (needed for D2 finisher re-bake) still loads |
| `scripts/core/measure_hits.gd` | L533 | `t.monster_lunge_distance`, `t.monster_lunge_time` | Read from `Data.monsters` (`mon_cultist_melee_a`) |
| `scripts/actors/hero.gd` | L111, L628–629, L705 | `hero_max_hp`, `crit_chance`, `crit_multiplier`, `block_damage_mult` | Read from `Data.levels` (Plan Rows 2, 5, 6) |
| `scripts/actors/monster.gd` | L67–538 (26 lines) | `monster_*` (all 18 moved fields) + L451 `arena_half_extent` | Read from `Data.monsters`, `AssetConfig`, and `arena.half_extent` (Plan Rows 2, 7) |
| `scripts/core/arena.gd`, `scripts/core/camera_rig.gd` | `arena.gd` L29, L48; `camera_rig.gd` L143 | `arena_half_extent` | Read from scene/arena metadata when moved |
| Lab-only unarmed fields (`Proposal (Q2)`) | `autotest.gd` L156–241, 439, 456, 510, 895–899; `qa_run.gd` L587–743, 1210–1292, 1679–1739; `hero.gd` L137, 521, 546; `game.gd` L202, 205; `movement_lab.gd` L33, 39, 212, 309 | `attack_set`, `attack_speed_unarmed`, `hero_unarmed_idle_clip` | Keep in `CombatTuning` (marked Lab-only) through Phase 1 so existing unarmed checks pass, or move together with unarmed test removal in Phase 3 (`Proposal`) |

*(Note: `scripts/core/sfx.gd` L11 & L15 contain the string `"monster_windup"` as an SFX event name, not a `CombatTuning` property.)*

---

## 3. New Phase 1 Checks Required (Covering Plan Rows 1–8; 20 New Checks, 143 Total)

| # | Plan Row | Check Name | Setup & Action | Expected Result |
| ---: | --- | --- | --- | --- |
| 1 | **Row 1 (Commands)** | `command: Hero moves and attacks with no Input presses` | Attach a synthetic `ActorCommand` source; send `move_dir = (1,0,0)` for `0.2 s`, then `attack_pressed = true` (zero `Input.action_press`). | Hero moves `+X` and enters `State.ATTACK` (`combo_index == 0`). |
| 2 | **Row 1 (Commands)** | `command: cancel priority Dodge > Block > Attack on same tick` | Submit `ActorCommand` with `dodge_pressed = true`, `block_held = true`, `attack_pressed = true` in one tick. | Hero enters `State.DASH`. |
| 3 | **Row 1 (Commands)** | `command: buffered attack & held block execute after uninterruptible roll` | Submit `dodge_pressed = true`, then mid-roll submit `attack_pressed = true` (and in a second trial `block_held = true`). | Roll finishes full `dash_duration + dash_recovery`; attack/block starts within `<= 2` ticks after roll ends. |
| 4 | **Row 2 (Data tables)** | `data: all Phase 1 JSON tables load and parse` | Query `Data` autoload for `world`, `levels`, `monsters`, `status`, `items`, `shrines`. | All tables non-empty, `schema_version == 1`, `Data.levels.progression.global_exp_mult == 1.0`. |
| 5 | **Row 2 (Data tables)** | `data: strict int loader rejects non-integer floats` | Feed a scratch dict with `max_hp = 50.5` into `Data._parse_int()`. | Returns validation error (never silently truncates `50.5` to `50`). |
| 6 | **Row 2 (Data tables)** | `data: F6 live reload refreshes data and tuning` | Modify in-memory override or trigger `Game.reload_tuning()`. | Both `tuning_reloaded` and `data_reloaded` signals emit; actor `max_hp` & `block_gauge_max` re-sync. |
| 7 | **Row 2 (Validation)** | `data: cross-table foreign keys and missing fields validated` | Run `Data.validate_all()` on loaded tables + negative fixture with unknown `loot_table_id` and missing `area_id`. | Real tables return `0` errors; negative fixtures report clean error strings (no crash). |
| 8 | **Row 2 (Export)** | `data: export_presets.cfg include_filter covers data/*.json` *(active once `export_presets.cfg` exists; manual PCK release gate until then)* | An editor run always loads `res://data/`, and the repo has no `export_presets.cfg` yet. Once `export_presets.cfg` is created, parse its `include_filter` for `data/*.json` (automated check); additionally verify an exported PCK build boots with `Data.loaded_from_disk == true` as a **manual release gate**. | `export_presets.cfg` includes `data/*.json`; exported PCK smoke passes on release. |
| 9 | **Row 3 (Stable IDs)** | `ids: hero and monsters carry unique snake_case IDs and serialize` | Inspect `hero.actor_id`, `monster.archetype_id`, and `hero.to_save_dict()`. | IDs match `^[a-z][a-z0-9_]*$`, resolve in `Data`, globally unique across tables, `to_save_dict()` contains only plain JSON types (no `Object`/`NodePath`). |
| — | **Row 4 (No perf block)** | *(Covered by existing #50 & #58 — 0 new checks)* | Verify no slow-mo on block and no `STUNNED` state from blocking. | Both PASS. |
| 10–17 | **Row 5 (Block gauge)** | **All 8 checks from `Deliverables/block_gauge_spec.md` §5** | Gauge init `2× max HP` (`100`), raw drain + `20%` chip, empty exits to `MOVE` without stun, cannot raise at `0`, `1 s` delay + `15%/2 s` refill (`3.0 s` first tick, usable at `15%`, `Decided (Lior, Dec 13, 07_wave2_review Q1)`), hit resets delay, flank/unblockable bypass gauge (with `_iframes = 0` & `on_shield = true`), `max_hp` change scales gauge without cheating empty. | All 8 PASS. |
| 18 | **Row 6 (L1 Hero)** | `hero L1: 50 HP, 30 MP, MP regen +2/s and +1/hit` | Spawn Level 1 hero; spend 10 MP; wait `1.0 s`; land 1 hit. | `max_hp == 50`, `max_mp == 30`, MP rises by `+2` over `1 s` and `+1` on landed hit (clamped to `30`). |
| 19 | **Row 6 (L1 Hero)** | `hero L1: combo damage scales 1x / 1.2x / 2.4x of weapon hit (3-7)` | Land hits 1, 2, 3 (non-crit and crit) against a dummy target and record `hit.damage`. | Non-crit: hit 1 in `3..7`, hit 2 in `4..8`, hit 3 in `7..17`; crit multiplies by `1.6` (rounded, min `1`). |
| 20 | **Row 7 (Tier A Mon)** | `monster Tier A: HP 25-35, swipe 3-5, pack respawn 60 s` | Spawn 10 instances of `mon_cultist_melee_a`; record `max_hp`, 20 swipe damage rolls, and `pack_respawn_delay`. | Every `max_hp` in `[25, 35]`, every swipe in `[3, 5]`, `respawn_delay == 60.0`. |

- **Row 8 (Suite health — suite run gate, not a check):** Full `--autotest` run at `1280×720` and `1600×900` exits `0` with `0 failure(s)` — **123 existing + 20 new = 143 total checks** (`142` before `export_presets.cfg` exists, `143` once check #8 is active).

---

## Changelog

- **2026-12-13 (Wave 2 fixes A1–A5 from `07_wave2_review.md`):** Marked Check #114 (`t.monster_move_speed`) as `rewritten` and added §2b full grep audit of every moved `CombatTuning` field across `autotest.gd`, `benchmark.gd`, `qa_run.gd`, `measure_hits.gd`, and actor/core/UI scripts (A1); fixed new-check count to **20** (**143 total**, Row 8 noted as suite run gate rather than a check) (A2); split `#105–#107` (`unchanged`) from `#108` (`new expected value`) and `#68/#70–71` (`unchanged`) from `#69/#72` (`rewritten`) so table rows match summary (`110 unchanged`, `4 new expected value`, `9 rewritten` = `123`) (A3); replaced all three "pending Q1" branches (`#14–18`, `#38–44`, `#119–120`) with `Decided (04_decisions D1)` (A4); removed the unrun dynamic-count claim and turned the export check into an `export_presets.cfg` filter check + manual PCK release gate (A5).
