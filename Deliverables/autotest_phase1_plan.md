# Phase 1 Autotest Plan (Task 7 — Project Plan Row 8)

Maps every existing check in `scripts/core/autotest.gd` at **`HEAD 104a2b3`** against Phase 1 changes (Project Plan rows 1–8), plus all new checks required for Commands (Task 5), Block Gauge (Task 6), Data Loading & Validation (Task 2/8), Stable IDs, Level 1 Hero stats, and Tier A Monster stats.

---

## 1. Existing Check Count & Methodology (`HEAD 104a2b3`)

- **Total existing checks:** **123** (matching `README.md:29` and `docs/QA_REPORT.md` at `HEAD 104a2b3`; up from 105 at `1bb491d`).
- **How counted:** Verified both statically (tracing every `_check()` and `_check_once()` call and loop count in `scripts/core/autotest.gd` at `HEAD 104a2b3`) and dynamically (counting all `[autotest] PASS  ` lines emitted during a full `1600×900` run on the identical `104a2b3` code):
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
| 14–18 | 5 | `_zoom_tests` L76–96 | Zoom limits (`9.40`→`4.00`), 12% step, corner visibility, zoomed aim | `camera_ortho_size`, `camera_zoom_min_size`, `camera_zoom_step` | **unchanged** (or dev-gated if Q1 demotes zoom) | Pending Q1 ruling on gameplay zoom |
| 19 | 1 | `_combat_tests` L149 | `scene has a monster` | `enemy` group non-empty | **unchanged** | — |
| 20, 24 | 2 | `_combat_tests` L178 | `{sword, unarmed}: combo reached hits 1-2-3` | Buffered presses step `combo_index` `0, 1, 2` | **unchanged** (note: unarmed moves to Lab-only test helper per Q2) | Row 1 (drive via `ActorCommand` in step 5) |
| 21, 25 | 2 | `_combat_tests` L179 | `{sword, unarmed}: combo damaged monster` | `monster.hp < hp0` (currently `160 -> 114/117`) | **new expected value** | Row 6 & 7: Tier A monster has `25–35` HP; ensure hit 3 doesn't kill before combo index 2 is observed (e.g. high-HP dummy or check damage dealt) |
| 22, 26 | 2 | `_combat_tests` L180 | `{sword, unarmed}: sword in hand / on back` | `visual.weapon_drawn` matches set | **unchanged** | — |
| 23, 27 | 2 | `_combat_tests` L182 | `time scale restored after hit stop` | `Engine.time_scale == 1.0` | **unchanged** | — |
| 28–31 | 4 | `_combat_tests` L188, L192 | `sword hit 1..3` timing & `punches stay quick` | Impact `0.15–0.3 s`, total `>= 0.4 s` from `assets.cfg` | **unchanged** | Clip timings stay in `assets.cfg` (Q3) |
| 32–37 | 6 | `_combat_tests` L205–240 | Calm/combat stance, draw/sheath, monster windup draw, unarmed stance | `combat_stance_time`, `visual.weapon_drawn`, `idle_mix()` | **unchanged** | — |
| 38–44 | 7 | `_combat_tests` L254–292 | Roll start, i-frames, `~1.5 m` dist, cooldown, pass-through, attack cancel, last-tick i-frame | `dash_distance`, `dash_duration`, `dash_cooldown` | **unchanged** (pending Q1 roll ruling) | If Q1 reverted to `3.0 m`, check #40 reads `t.dash_distance` dynamically |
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
| 68–72 | 5 | `_move_tests` L433–441 | Movement Lab exists, open (`hero.mouse_locked`), copy text, closed | `hero.mouse_locked`, `lab.values_text()` | **rewritten** (#69, #72) | Row 1: `mouse_locked` moves from `Hero` to `PlayerInput` |
| 73–96 | 24 | `_hitbox_tests` L488–506 | 6 swings (`sw_cut1..3`, `punch1..3`) × 4 placements (in/out/back/side) | Swept blade/fist hitboxes vs `assets.cfg` | **unchanged** | Independent of damage numbers |
| 97–104 | 8 | `_hitbox_tests` L541–557 | Monster swipe hit/miss/dash, floor warning, attack range, shield matrix (`0°/100°/180°`) | Measured hand swipe + shield disc | **unchanged** | Independent of damage/HP |
| 105–108 | 4 | `_ai_tests` L746–748 (+ windup telegraph) | Telegraph visible, chase, wind-up, real attack hits hero (`hp < hp_before`) | `monster_notice_range`, `monster_windup`, `damage` | **new expected value** (display only) | Row 6 & 7: HP drops `50 -> 45..47` instead of `100 -> 86`; assertion `hp < hp_before` stays green |
| 109 | 1 | `_ai_tests` L770 | `holding block stops the real attack` | `results.has(&"blocked")` | **new expected value** (display only) | Row 5 & 6: chip ~`0.6–1.0` HP on 50 HP hero, gauge drops by `3–5` |
| 110–111 | 2 | `_gait_tests` L946, L957 | Hero jog & monster chase foot skating (`< 0.8` / `< 0.5 m/s`) | `loco_anim_rate`, `ref_speed` | **unchanged** | — |
| 112–118 | 7 | `_feel_tests` L797–874 | Roll pass-through standing/chasing, overlap ease-out, mid-roll attack buffer | `_ghost_separation`, uninterruptible roll buffer | **unchanged** | Row 1 migration verifies exact parity via `ActorCommand` |
| 119–120 | 2 | `_feel_tests` L890–891 | Blocking doesn't move hero / doesn't slide hero | Depends on `block_move_speed_mult == 0.0` & `block_knockback == 0.0` | **unchanged** *(pending Q1)* | If user rules `35%` block speed (Q1), rewrite #119 to assert `speed <= move_speed * 0.35` |
| 121 | 1 | `_feel_tests` L899 | `Q switches sword -> unarmed -> sword` | `KEY_Q` in `game.gd:_unhandled_input` | **unchanged in Phase 1** *(removed/rewritten in Phase 3, Plan row 12)* | Keep as debug key in Phase 1 or switch to Lab picker once `Q` becomes `skill_1` |
| 122 | 1 | `_feel_tests` L908 | `[ and ] change move speed` | Debug quick-tune keys in `game.gd` | **unchanged** | Remains debug-only outside combat core |
| 123 | 1 | `_feel_tests` L926 | `combat jog: sword hand stays in front` | Upper-body combat blend | **unchanged** | — |

**Summary of 123 existing checks:** `111 unchanged`, `4 new expected value` (#21, #25, #108, #109), `8 rewritten` (#49, #57, #60–63, #69, #72), `0 removed` in Phase 1 (checks #56, #58, #121 transition in Phase 3).

---

## 3. New Phase 1 Checks Required (Covering Plan Rows 1–8)

| Plan Row | Check Name | Setup & Action | Expected Result |
| --- | --- | --- | --- |
| **Row 1 (Commands)** | `command: Hero moves and attacks with no Input presses` | Attach a synthetic `ActorCommand` source; send `move_dir = (1,0,0)` for `0.2 s`, then `attack_pressed = true` (zero `Input.action_press`). | Hero moves `+X` and enters `State.ATTACK` (`combo_index == 0`). |
| **Row 1 (Commands)** | `command: cancel priority Dodge > Block > Attack on same tick` | Submit `ActorCommand` with `dodge_pressed = true`, `block_held = true`, `attack_pressed = true` in one tick. | Hero enters `State.DASH`. |
| **Row 1 (Commands)** | `command: buffered attack & held block execute after uninterruptible roll` | Submit `dodge_pressed = true`, then mid-roll submit `attack_pressed = true` (and in a second trial `block_held = true`). | Roll finishes full `dash_duration + dash_recovery`; attack/block starts within `<= 2` ticks after roll ends. |
| **Row 2 (Data tables)** | `data: all Phase 1 JSON tables load and parse` | Query `Data` autoload for `world`, `levels`, `monsters`, `status`, `items`, `shrines`. | All tables non-empty, `schema_version == 1`, `Data.levels.progression.global_exp_mult == 1.0`. |
| **Row 2 (Data tables)** | `data: strict int loader rejects non-integer floats` | Feed a scratch dict with `max_hp = 50.5` into `Data._parse_int()`. | Returns validation error (never silently truncates `50.5` to `50`). |
| **Row 2 (Data tables)** | `data: F6 live reload refreshes data and tuning` | Modify in-memory override or trigger `Game.reload_tuning()`. | Both `tuning_reloaded` and `data_reloaded` signals emit; actor `max_hp` & `block_gauge_max` re-sync. |
| **Row 2 (Validation)** | `data: cross-table foreign keys and missing fields validated` | Run `Data.validate_all()` on loaded tables + negative fixture with unknown `loot_table_id` and missing `area_id`. | Real tables return `0` errors; negative fixtures report clean error strings (no crash). |
| **Row 2 (Export)** | `data: exported build filter includes data/*.json` | Assert `Data` loaded from `res://data/*.json` (not fallback defaults) when running from PCK / exported build. | `Data.loaded_from_disk == true` for every table. |
| **Row 3 (Stable IDs)** | `ids: hero and monsters carry unique snake_case IDs and serialize` | Inspect `hero.actor_id`, `monster.archetype_id`, and `hero.to_save_dict()`. | IDs match `^[a-z][a-z0-9_]*$`, resolve in `Data`, globally unique across tables, `to_save_dict()` contains only plain JSON types (no `Object`/`NodePath`). |
| **Row 4 (No perf block)** | *(Covered by existing #50 & #58)* | Verify no slow-mo on block and no `STUNNED` state from blocking. | Both PASS. |
| **Row 5 (Block gauge)** | **All 8 checks from `Deliverables/block_gauge_spec.md` §5** | Gauge init `2× max HP` (`100`), raw drain + `20%` chip, empty exits to `MOVE` without stun, cannot raise at `0`, `1 s` delay + `15%/2 s` refill, hit resets delay, flank/unblockable bypass gauge, `max_hp` change scales gauge without cheating empty. | All 8 PASS. |
| **Row 6 (L1 Hero)** | `hero L1: 50 HP, 30 MP, MP regen +2/s and +1/hit` | Spawn Level 1 hero; spend 10 MP; wait `1.0 s`; land 1 hit. | `max_hp == 50`, `max_mp == 30`, MP rises by `+2` over `1 s` and `+1` on landed hit (clamped to `30`). |
| **Row 6 (L1 Hero)** | `hero L1: combo damage scales 1x / 1.2x / 2.4x of weapon hit (3-7)` | Land hits 1, 2, 3 (non-crit and crit) against a dummy target and record `hit.damage`. | Non-crit: hit 1 in `3..7`, hit 2 in `4..8`, hit 3 in `7..17`; crit multiplies by `1.6` (rounded, min `1`). |
| **Row 7 (Tier A Mon)** | `monster Tier A: HP 25-35, swipe 3-5, pack respawn 60 s` | Spawn 10 instances of `mon_cultist_melee_a`; record `max_hp`, 20 swipe damage rolls, and `pack_respawn_delay`. | Every `max_hp` in `[25, 35]`, every swipe in `[3, 5]`, `respawn_delay == 60.0`. |
| **Row 8 (Suite health)** | `autotest: total check count updated and 0 failures` | Full `--autotest` run at `1280×720` and `1600×900`. | Exit code `0`, `0 failure(s)` (123 updated + 22 new = **145 checks**). |
