# Combat gap audit: docs vs the game (Dec 13, 2026)

Read-only audit by Claude (branch `docs/combat-gap-audit`). It compares everything about combat in:

- `docs/Hakuyo-game-design.md` (sections Controls, Hero and combat, Skills, "Monsters, bosses and the healer companion", Feel), the design doc;
- `AntigravityInbox/04_decisions.md` (D1 to D13; D1, D2, D9 and D11 touch combat), which wins over the design doc until the doc is updated;
- D81 from PR #12 (not merged yet): the combat arena stays in the game as the permanent place for all combat tests, also after the first map and later areas exist. The audit's notes on arena-only values (respawn, packs, the performance check) follow it;
- the assumptions in `Deliverables/questions.md` (Q3, Q4, Q6, Q9, Q10, Q11, Q12, all still `Proposal`) and `Deliverables/conflicts.md`;
- the Deliverables specs: `block_gauge_spec.md`, `command_layer_design.md`, `balance_report.md`, `data_draft/levels.json` (`hero_combat`), `data_draft/monsters.json`, `data_draft/skills.json`;

against what the game does at `origin/main` `e6b0b66`: `scripts/actors/hero.gd`, `monster.gd`, `scripts/core/combat_tuning.gd`, `config/tuning.tres`, `config/assets.cfg`, `scripts/core/fx.gd`, `scenes/main.tscn`.

Nothing here was changed in code. "Which side looks right" and "What I'd change" are **proposals** by Claude; only Lior decides.

How to read the verdicts:

- **Planned**: a known gap with a project-plan row or a decision; the docs are right, the work is just not done.
- **Docs right**: the game should change and no plan row covers it yet.
- **Game right**: the docs should change to match the game.
- **Decide**: the two disagree and neither is clearly right; a decision is needed.
- **Decided (Lior)**: Lior has made the decision; the row says what was chosen.
- **Clarify**: both can be read as matching; the docs should say which one they mean.

---

## 1. Summary

| Verdict | Count | Most important |
| --- | --- | --- |
| Planned (plan row or decision) | 17 | Hero 50 HP and weapon-hit damage (row 6), tier A cultist (row 7), block gauge (row 5), finisher wide sweep (D2), packs (row 10), skills (row 12), healer companion (row 22) |
| Docs right, not planned | 3 | **G1** the sword's lunge, knockback and hit stop are not the doc's values (the doc's values sit in the punch set); **G2** hit 3's hit stop 0.11 s is over the 90 ms limit; G14 no violet motes on death |
| Game right (doc or data to update) | 7 | G6 hit 3 length 0.60 s, G8 combo counter reset, G15 dodge cooldown wording, G18 monster's extra 0.5 s attack cooldown, G19 stagger immunity, G20 spawn immunity, G22 a blocked swipe nudges the monster about 7 cm |
| Decided by Lior | 1 | **G23** the hero faces the movement direction, not the mouse, except when attacking or blocking: keep the game, change the design doc (Lior, Dec 13) |
| Decide | 3 | G4 sword can't be cancelled into movement before its end; G17 effective monster attack range 1.2 m vs data 1.5 m; G21 the unarmed set and the Q key |
| Clarify | 3 | G7 chain timing for hit 3, G12 attacking out of a block, G16 hurt cancel |

Matches (no gap): input buffer 0.25 s, chain from 0.30 s on hits 1 and 2, 25° aim assist with no lock-on, crit 15% for 1.6× with large gold numbers, measured reach and arc for hits 1 and 2 (0.82 m / 190°, 0.77 m / 173°), standing-still block with no knockback (D1), shield-disc hit test (D1), 20% chip, no perfect block / slow motion / counter, the whole dodge (1.5 m in 0.32 s + 0.08 s, invulnerable for the whole roll, uninterruptible, passes through monsters), hero 0.8 s i-frames after a hit, monster notice 7 m, pause 0.45 s, chase 2.1 m/s, 0.7 s wind-up with a filling violet sector, 1.1 m lunge, 0.75 s recovery, stagger, hit stop / shake / white flash / sparks / damage numbers, zoom punch only on finishers and crits, slow motion on death, move speed 3.0 m/s (D1).

---

## 2. Hero: basic attack

| # | Topic | Docs say | Game does | Which side looks right | What I'd change |
| --- | --- | --- | --- | --- | --- |
| G1 | **Sword feel values: lunge, knockback, hit stop, shake, stagger** | Design doc "Basic attack" table: lunge 0.45 / 0.50 / 0.85 m, knockback 2.5 / 3.0 / 7.5 m/s, hit stop 0.05 / 0.06 / 0.09 s. D2 repeats the 0.85 m lunge for hit 3. `questions.md` Q3 (Claude's ruling 3d): these stay in `tuning.tres`. | The sword uses the `sword_*` arrays, which are **not in `config/tuning.tres`** and so run on the code defaults in `combat_tuning.gd:70-77`: lunge **0.25 / 0.30 / 0.45**, knockback **3.0 / 3.5 / 8.0**, hit stop **0.06 / 0.07 / 0.11**, shake 0.25 / 0.30 / 0.60, stagger 0.32 / 0.34 / 0.70. The doc's exact numbers are in `tuning.tres` as `combo_*` (lines 26-32), and `combo_*` drives the **punches**, not the sword (`hero.gd:539-541`). History: the `sword_*` arrays were added, and `combo_*` became the punch set, in `5de7c24` ("weighted sword combo"), before Revision 3. Revision 3 (`8af4a21`) shortened the sword lunges from 0.35 / 0.40 / 0.60 to today's 0.25 / 0.30 / 0.45; the sword's knockback and hit stop are unchanged since `5de7c24`. | **Docs right** for hit stop (G2) and the 0.85 m finisher lunge (D2). For hits 1 and 2 the shorter sword lunge may be a deliberate Revision 3 feel choice nobody wrote into the doc: **Decide**. | Write `sword_damage` … `sword_lunge_time` into `config/tuning.tres` so the live values are visible and reloadable with F6 (today an F1 Lab save is the only thing that would write them). Then either set them to the doc's values, or, if the current sword values feel better, update the doc table. Proposal: doc values for hit stop and knockback, keep 0.25 / 0.30 m lunges for hits 1 and 2 (the measured swings already reach 0.82 / 0.77 m), and 0.85 m for hit 3 once D2's wide sweep exists. |
| G2 | Hit stop range | "Hits freeze the game for 50 to 90 ms" (Feel). `questions.md` Q10: crowd hit stop capped at 0.09 s. | Sword hit 3 freezes for **0.11 s** (`combat_tuning.gd:73`); hits 1 and 2 are 0.06 / 0.07 (in range). | **Docs right.** | `sword_hitstop = [0.05, 0.06, 0.09]` in `tuning.tres` (part of G1). |
| G3 | Damage | Damage = weapon hit × 1 / 1.2 / 2.4 (3 to 7 at level 1, so 3-7 / 4-8 / 7-17). `levels.json` `hero_combat.combo_damage_mults`, `damage_roll_min 1`; Q6 proposal: a uniform integer roll per hit, then the multiplier, then the crit. | Fixed damage **14 / 16 / 30** (sword, code defaults) and **10 / 12 / 24** (punches, `tuning.tres:28`). No roll, no weapon hit, no data table (`data/` does not exist yet). | **Planned** (plan row 6, row 2). | Build with row 6. Note for the builder: the punch set needs its own multipliers or must be removed (see G21), or it will keep the old fixed numbers. |
| G4 | **Cancel into movement** | "Attacks can be cancelled into movement." | Only the punches have a `move_cancel` time in `assets.cfg` (lines 51-53). The sword entries `sw_cut1..3` have none, so `attack_times()` uses the swing's end (`hero.gd:561`): a moving player waits the whole 0.45 / 0.45 / 0.60 s. Dash cancels the wind-up and the recovery (`hero.gd:464`), not the swing. | **Decide.** The doc promises a movement cancel; the game has one only through the dodge. | Proposal: add `"move_cancel"` to `sw_cut1..3` about 0.1 s after `chain`, the same margin the punches have: **0.40 / 0.40 / 0.54**. Not at `chain` itself: with a move key held, the swing would leave for MOVE right at `chain`, `_enter_move()` resets `combo_index`, and a click a moment later would restart at hit 1 (today it still chains until 0.45 s). Add an autotest check that the combo still chains 1-2-3 with a move key held, and one that a held move key leaves the swing at `move_cancel`. Skip all this if the full-length swing was meant to make the sword feel weighty; then reword the doc to "cancelled into a dodge". |
| G5 | Finisher (hit 3) shape | 170° arc, 1.80 m reach, 0.85 m lunge, 7.5 m/s knockback; D2: re-bake as a wide sweep before Phase 3 packs. | `sw_cut3` overhead chop: **26.9°**, **0.68 m**, lunge 0.45 m (`assets.cfg:43`, `combat_tuning.gd:76`). | **Planned** (D2). | Re-bake, re-run `--measure-hits`, then set the hit 3 lunge to 0.85 (G1). |
| G6 | Hit 3 length | 0.62 s. | 0.60 s (`sw_cut3` end 0.6). | **Game right**: clip-measured timings are decided (D1); 20 ms doesn't matter, and D2's re-bake will change it anyway. | Update the table after the D2 re-bake from the measured value. |
| G7 | Chain from 0.30 s | "the next hit can chain from 0.30 s". | Hits 1 and 2 chain at 0.30 s (match). Hit 3 has chain 0.44 s and then loops back to hit 1 (`hero.gd:469`). | **Clarify.** | Say in the doc that the 0.30 s is for hits 1 and 2, and whether a click after hit 3 restarts the combo (the game does). |
| G8 | Combo counter reset | Not in the docs. | The HUD counter resets 1.6 s after the last landed hit (`hero.gd:647`, hard-coded). | **Game right**, but it's a code constant. | Move 1.6 to `tuning.tres` (the doc's rule: every number is tuning). Low priority. |

## 3. Hero: block

| # | Topic | Docs say | Game does | Which side looks right | What I'd change |
| --- | --- | --- | --- | --- | --- |
| G9 | Block gauge | Gauge = 2 × max HP; drain = raw hit damage (Q4, proposal); refill 15% every 2 s after 1 s, the first refill 3 s after the last blocked hit, usable again at 15% (D11); empty ends the block with no stun; HUD bar beside HP; 8 autotest checks (`block_gauge_spec.md`). | No gauge: holding RMB blocks forever (`hero.gd:481-492`). No HUD bar. | **Planned** (plan row 5, spec ready). | Build from `block_gauge_spec.md`. |
| G10 | Blockable vs unblockable hits | Violet can be blocked, red must be dodged; spec adds `HitInfo.is_blockable`. | `HitInfo` has no `is_blockable` (`hit_info.gd`); every hit that touches the shield is blocked. Only violet attacks exist today, so no wrong result yet. | **Planned** (with row 5 / row 15). | Add the field with the gauge, default `true`. |
| G11 | Chip damage location | 20% chip; 3c ruling: `levels.hero_combat.block_chip_mult` in data. | 20% in `tuning.tres:block_damage_mult` (`hero.gd:705`). The value matches. | **Planned** (row 2). | Move with the data tables. |
| G12 | Block re-entry from a swing | Spec rule 1: block can be raised from MOVE, or from ATTACK after `chain`. | Same (`hero.gd:471`). An attack can also start from inside a block (`hero.gd:489`), which the docs don't mention. | **Clarify.** | One line in the design doc's Block section: "attacking from a raised block drops it". |
| G13 | Shield Counter window | Shield Counter is usable within 1.5 s after any successful block (skill). | No skills; no `last_block_time`. | **Planned** (row 12). | Spec already names the hook. |

## 4. Hero: dodge, hurt, death, feel

| # | Topic | Docs say | Game does | Which side looks right | What I'd change |
| --- | --- | --- | --- | --- | --- |
| G15 | Dodge cooldown start | "a 0.45 s cooldown". | The cooldown starts when the roll's 0.32 s of movement ends (`_dash_cd = cooldown + duration`, `hero.gd:425`): the next roll is ready 0.77 s after the last one began. The 0.08 s recovery overlaps the cooldown. | **Game right** (it's what was tuned and decided in D1). | Doc wording: "0.45 s cooldown after the roll's movement ends (a new roll at most every 0.77 s)". |
| G16 | Hurt | After any hit the hero is invulnerable for 0.8 s. | Match (`hero_hurt_iframes 0.8`). Extra, undocumented: the hurt state lasts 0.32 s (`hero_hurt_duration`) and can be cancelled into a dodge after 60% of it (`hero.gd:513`). | **Clarify.** | Add "hurt lasts 0.32 s and can be dodged out of after 0.19 s" to the Dodge or Feel section. |
| G14 | Death dissolve | "Death … dissolves the body into violet motes." | Dissolve shader with a pink-magenta edge (`toon.gdshader:23`, `Color(1.0, 0.3, 0.75)`); no mote particles (`fx.gd` has none). | **Docs right**, a polish gap. | Phase 2 (dark look, row 9): violet edge colour and a mote burst on death. |
| — | Hero HP and MP | 50 HP (+8 per level), 30 MP, +2 MP/s and +1 per landed hit. | 100 HP (`tuning.tres:45`), no MP. | **Planned** (row 6). | — |
| — | Status effects | Slow 40% / 3 s, stun 1.5 s, burn 3% / s for 4 s; refresh, no stacking; bosses immune to stun (Q12, proposal). | None. | **Planned** (row 13). | — |
| — | Potions | G, 10 s shared cooldown, 10 / 25 / 50 HP. | None. | **Planned** (row 14). | — |
| — | Command layer | Keys and AI send the same commands into one core (`command_layer_design.md`). | `hero.gd` still reads `Input` directly (`_read_move_input` L262, `_poll_inputs` L285, `_block_held` L297); the monster has its own logic. | **Planned** (row 1). | — |

## 5. Monsters

| # | Topic | Docs say | Game does | Which side looks right | What I'd change |
| --- | --- | --- | --- | --- | --- |
| — | Tier A stats | 25-35 HP, swipe 3-5; Q9 proposal: HP rolled per spawn, damage per hit. | 160 HP, 14 damage, fixed (`tuning.tres:48,60`). | **Planned** (row 7). | — |
| — | Respawn | About 60 s after the pack is cleared (`monsters.json` `respawn_delay_s 60`). | 3 s after this monster dies (`tuning.tres:66`). | **Planned** (row 7). Since the arena stays the permanent place for combat tests (D81, PR #12), keep 3 s there as an arena-only setting and use the 60 s pack rule in the world maps. | Make the respawn delay a per-scene (arena vs world) value rather than one global, so row 7 doesn't slow down arena testing. |
| G17 | **Attack range** | `monsters.json`: `attack_range_m 1.5` for the melee cultist. | `attack_range()` caps the tuning value at the swipe's real reach minus 0.1 m (`monster.gd:110-111`): 0.92 + 0.12 + 0.26 − 0.1 = **1.20 m**. The 1.5 never applies. | **Game right** (the cap stops whiffed swipes), but the data draft states a value that won't be used. | **Decide** for the data: either `attack_range_m 1.2` with a note "capped by the measured reach", or keep 1.5 as the "max" and document the cap in `data_schema.md`. |
| G18 | Time between swipes | Wind-up 0.7, recovery 0.75 ("the player's punish window"). | Plus a 0.5 s `monster_attack_cooldown` after recovery (`monster.gd:158`), during which it chases but can't swing: at least 1.25 s from the end of one swipe to the next wind-up. `monsters.json` already lists `attack_cooldown_s 0.5`. | **Game right**; the design doc doesn't mention it. | Add the 0.5 s cooldown to the Monster behaviour paragraph. |
| — | Packs and attack tokens | Packs of 3-6; 2 tokens per pack (1 for a pack of 3), crowd hit stop capped at 0.09 s (Q10, proposal). | One monster in `scenes/main.tscn`; no tokens, no crowd hit-stop rule. | **Planned** (row 10). | Per D81, build the pack and the 6-enemy performance check in the arena (an arena pack setup), not only in area 1. |
| — | Caster, summoner, elite | Caster bolt about 80% of swipe damage, blockable violet; summoner with spawn limit; elite open. | Only the melee swiper. | **Planned** (row 11). | — |
| — | Bosses and red slam | Violet blockable swipes plus a red ground-slam ring to dodge; Q11 timings (proposal). | No boss. | **Planned** (row 15). Note from `conflicts.md`: a 1.5 m roll can't leave a 3.5 m ring, so escaping it depends on the roll's i-frames; keep that in the boss build. | — |
| G19 | Stagger rules | "A monster can be staggered." | Stagger immunity 0.6 s after a stagger; finishers always stagger (`monster.gd:411`). Undocumented but in `monsters.json` (`stagger_immunity_s`). | **Game right.** | One line in the design doc. |
| G20 | Spawn immunity | Not in the design doc. | 1.0 s after a respawn (`tuning.tres:67`); in `monsters.json` pack rules. | **Game right.** | One line in the design doc. |
| — | Healer companion | A shrine-maiden spirit, only in dungeon 1: follows the hero, can't die, can't be targeted, takes no commands; heals 12% of max HP every 3 s while the hero is below 70%, plus a 40% heal on a 20 s cooldown; cleanses burn. Companion roles are data. | None. | **Planned** (row 22, Phase 5). It depends on burn (row 13) and the data tables (row 2). | Per D81, give the arena a way to spawn her (a debug key or an arena option) so her heals are tested in the arena like the rest of combat. |
| G22 | **Blocked swipe pushes the monster** | D1: the hero is not knocked back when blocking. Nothing about the monster. | A blocked swipe knocks the monster back at 2.0 m/s (`monster.gd:395`, hard-coded). | **Game right.** Against `knockback_friction` 30 m/s² it moves the monster only about 7 cm (v² / 2a = 4 / 60), so it reads as a small recoil and doesn't change Shield Counter's 1.6 m reach. | Keep it; move 2.0 to `tuning.tres` (`monster_blocked_knockback`) under the "every number is tuning" rule. Low priority. |

## 6. Controls, facing and the unarmed set

| # | Topic | Docs say | Game does | Which side looks right | What I'd change |
| --- | --- | --- | --- | --- | --- |
| G23 | **Facing** | Controls table: "Mouse: Aim; the hero faces the aim point on the floor", marked **Built**. | While moving, the hero turns toward the movement direction (`hero.gd:438`, `_turn_toward(move_input)`); standing still, he keeps his last facing and doesn't turn to the cursor. He faces the aim only when attacking (a fast turn to the aim, `hero.gd:397` and `:459`, then `:462` outside the hit window) and while blocking (`hero.gd:492`). README line 299 describes the game's behaviour ("the hero turns toward movement"). | **Decided (Lior, Dec 13): keep the game, change the design doc.** The hero has only forward walk and run clips, so always facing the mouse would need strafe and backpedal animations, and every attack and block already turns to the aim, so the mouse still decides where hits land. | No code change. In the next design-doc edit, change the Controls row to "Mouse: aim. The hero faces the way he moves; attacks and the block turn him to the aim point." (still marked Built). |
| G21 | **Unarmed set and Q** | The Knight fights with sword and buckler; Q, E, R are skill slots ("in the POC Q is a debug switch of the attack set"). Q2 proposal: move the unarmed switch to the F1 Lab so Q is free for skills. | Q toggles sword / punches (`game.gd:184`). The punch set has its own feel arrays (`combo_*`), which hold the doc's sword numbers (G1). At `e6b0b66` the buckler stays in the hand during a punch; PR #10 (merged as `9cb736e`) hides it. | **Decide** (Q2 is still a proposal). | Proposal: before row 12, move the switch to the F1 Lab, rename `combo_*` to `unarmed_*` so nobody mistakes them for the sword's values, and decide whether punches stay as a dev feature or ship (for example as a disarmed state). |
| — | Skills | 7 skills, unlock levels, MP, cooldowns, D9 shapes. | None (removed in Revision 1). | **Planned** (row 12). | — |

## 7. Doc-only notes found on the way

- The design doc's "Basic attack" table says "Hits 1 and 2 below show the measured values": their reach and arc match `assets.cfg`, but their lunge, knockback and hit stop don't match what the sword uses (G1). After G1 is decided, say which columns are measured and which are tuning.
- `conflicts.md` §2 "Combo timing & hitboxes" still quotes old doc values (0.40 / 0.42 s, 1.55 m, 130°); the design doc now shows the measured 0.45 s, 0.82 / 0.77 m and 190° / 173°. That row can be closed.
- `block_gauge_spec.md` section 4 (FX) cites the white shield sparks on a blocked hit as `hero.gd:707`; at `e6b0b66` they are on `hero.gd:709`. Re-check the spec's citations when building row 5.

## 8. Suggested order

1. G1 + G2 (one small `tuning.tres` change after Lior picks the values; no code).
2. Rows 6, 7 and 5 as planned (numbers, tier A, gauge), together with G3's note about the punch set.
3. G23 (facing) is decided (Lior, Dec 13: keep the game): a doc edit only, in step 5.
4. G4 and G21 before Phase 3, since skills take Q and the combo feel gets judged against packs.
5. Doc updates for G6, G7, G12, G15, G16, G18, G19, G20 and G23 in the next design-doc edit (Claude edits the doc, per D4).
6. G14 in the dark look pass (row 9); G8, G17 and G22 when the monster data loader and the tuning clean-up are built.

## Changelog

- 2026-12-13, after the review on PR #11: added G23 (facing) and the healer companion row; G4 now proposes `move_cancel` 0.1 s after `chain` (0.40 / 0.40 / 0.54) so a late click with a move key held still chains; G22 corrected (about 7 cm of push, no effect on Shield Counter) and moved to Game right; G1 history corrected (`sword_*` and the punch set date from `5de7c24`, the shorter lunges from Revision 3 `8af4a21`); the stale spec citation in section 7 is `hero.gd:707` in the spec's section 4, not rule 1; G21 no longer claims the buckler is hidden at `e6b0b66`; added D81 (the arena stays the place for combat tests) to the sources and to the respawn, packs and healer rows; summary counts updated.
- 2026-12-13: G23 (facing) decided by Lior: keep the game (the hero faces the way he moves; attacks and the block turn him to the aim) and change the design doc's Controls row. Moved from Decide to a new "Decided by Lior" row in the summary.
