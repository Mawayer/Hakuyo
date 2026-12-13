# 01 — Project Understanding

Read order completed: `docs/Hakuyo-game-design.md`, `docs/Hakuyo-project-plan.md`, `docs/QA_REPORT.md` + `docs/qa/`, `README.md`, `config/tuning.tres`, `config/assets.cfg`, `config/hero_moves.cfg`, `assets/SOURCES.md`, `project.godot`, `scenes/`, and `scripts/` (all autoloads, `hero.gd`, `monster.gd`, `hit_info.gd`, `combat_math.gd`, `hud.gd`, `arena.gd`, `camera_rig.gd`, `asset_config.gd`, `movement_lab.gd`, `character_visual.gd`, `autotest.gd`, `qa_run.gd`, `benchmark.gd`).

State convention: all code/config facts below come from **`HEAD 104a2b3` (Revision 4, 2026-12-13)**. Previous commit `1bb491d` is cited only where a value changed in Revision 4 and the difference matters.

## 1. The Game in 10 Lines

1. **Hakuyō** (codename `ChibiValley`) is a single-player, MMO-ready 2.5D chibi action RPG in Godot 4.8 (Windows, mouse + keyboard, Compatibility renderer).
2. You play a Knight waking on a dusk-lit, Japan-inspired island—the last land standing after a cataclysm—fighting skull-masked cultists to restore protective shrines.
3. Restoring shrines pushes the cult back and uncovers **Leaves**, unreadable memory fragments from the erased "Blank Years" whose script gradually unlocks as you collect them.
4. Tone mixes eerie grief with dry NPC humour (starting with Old Haru fining you for landing without a permit) inside hand-painted toon-shaded chibi visuals.
5. Combat comes first: a 3-hit sword combo, gauge-based buckler block (violet attacks blockable, red corruption dodge-only), dodge roll, HP potions, and 7 level-unlocked skills slotted into Q, E, and R.
6. Numbers stay deliberately small (L1 hits of 3–7, Tier A monsters of 25–35 HP, 50 HP / 30 MP hero) with automatic level growth and no stat/skill trees in Chapter 1.
7. Chapter 1 spans 7 scenes—a Hub shrine, 3 combat areas, and 3 boss dungeons—lasting 8–9 hours up to level 10, with quests and dungeons driving levelling rather than grinding.
8. Dungeon 1 pairs you with an immortal shrine-maiden spirit healer (data-driven companion role), while the rest of Chapter 1 is solo.
9. Economy uses one coin currency, 5 leaf-season item rarities (Blank to Gilded), 10 gear slots plus a cosmetic fashion layer, expandable bags, Checkpoint Scrolls, and **Kintsugi mending** at shrines as the only crafting.
10. Architecture stays MMO-ready (no networking built): input emits commands into a headless combat core, all balance/content lives in data tables, and every entity uses stable string IDs for continuous autosave.

---

## 2. What Exists Today vs. What the Design Needs

**Autotest status (`HEAD 104a2b3`):** `docs/QA_REPORT.md` and `AGENT_NOTES.md` record **123 / 123 PASS** at `1280×720` and `1600×900` (and `122 / 123` at `1920×1080` due to one mouse-aim check when the window exceeds screen usable area), with full `--qa` reporting 0 bugs. Revision 4 (`104a2b3`) committed the 123 checks (up from 105 in `1bb491d`), rooted block (`block_move_speed_mult = 0.0`, `block_knockback = 0.0`; were `0.35` / `2.0` at `1bb491d`), uninterruptible roll with monster pass-through (`dash_attack_cancel` removed; `_ghost_separation` added), combat jog upper-body layering, `KEY_Q` sword/unarmed toggle, `[` / `]` speed keys, and the HUD quick-tune note label. Four autotest checks explicitly assert Revision 1–4 removals (`no Q/E/R skill inputs`, `no mana or skills on the hero`, `monster has no stunned state`, `Q switches sword -> unarmed -> sword`).

| Area | Exists Today (`HEAD 104a2b3`) | Design Doc Requirement | Gap |
| --- | --- | --- | --- |
| **Combat core** | 3-hit sword & unarmed combos (baked hand-made cuts, swept blade hitboxes, 120 Hz), physical shield-disc block (`block_move_speed_mult = 0.0`, `block_knockback = 0.0`, no gauge), `1.5 m` uninterruptible roll with pass-through & full i-frames, hurt i-frames, combat jog, `Q` unarmed toggle | `1×/1.2×/2.4×` weapon-hit scaling, gauge-only block (`2× max HP`), 7 skills on Q/E/R + MP, HP potions (`G`), status effects (slow/stun/burn), input split from simulation | High (Rev 1–4 diverged from design doc; see `conflicts.md`) |
| **Enemies & AI** | 1 melee Hooded Cultist (`160` HP, `14` dmg, `3 s` respawn, swept hand hitbox, accurate violet floor telegraph) | Tier A/B/C packs of 3–6, attack-token rule, `60 s` pack respawn, ranged caster, summoner (+ minions), 3 dungeon bosses (violet + red slam), optional elites | High (only 1 melee archetype on global tuning) |
| **Companion** | None | Immortal shrine-maiden spirit healer in Dungeon 1 (data-driven role) | Not built |
| **Progression & Shrines** | None (`Enter`/`F5` reloads arena on death) | L1–10 level table, EXP in hundredths, global EXP mult, level-gap anti-grind, shrine respawn, 10% EXP loss (no de-level), continuous autosave | Not built |
| **Items & Economy** | None | 10 gear slots, 5 fashion slots, 5 rarities, Tier 1–3 shop gear, potions (stack 100, `10 s` cd), bags (`20→29`), coins (`F` pickup), merchant, Checkpoint Scrolls, Kintsugi mending | Not built |
| **World & Quests** | One flat `9×9 m` sandstone/lavender arena | 7 scenes (Hub, 3 areas, 3 dungeons), dusk look + painted floor/backdrop, Old Haru, 15 story steps, 24 side requests, Leaves, dialogue boxes + portraits, minimap | Not built |
| **UI & Settings** | Code-drawn HUD (portrait, HP bar, dash pip, combo, single monster bar, quick-tune note), Movement Lab (`F1`), debug keys (`F2`–`F12`), zoom saved in `user://settings.cfg` | MP bar, block gauge, Q/E/R icons, potion cd, status icons, quest log, dialogue, inventory/compare, merchant, settings menu (key remap, text size, high-contrast telegraphs, GPU auto-quality) | High (most UI screens not built; MP/skill HUD removed in Rev 1) |
| **Assets & Audio** | Hero (~12k tris), Cultist (~8k), sword & buckler (~2k each), baked `moves.res`, 12 placeholder SFX WAVs (`301` Meshy credits logged in `assets/SOURCES.md`) | Dusk floor/backdrop, caster/summoner/boss/Haru/healer models, portraits, area/dungeon props, Japanese music tracks, real SFX replacing placeholders | High (see project plan asset checklist) |

---

## 3. Data Tables Implied by the Design

Every gameplay number below belongs in JSON data files (`res://data/*.json`, `Decided (04_decisions D10)`). **`config/tuning.tres` stays strictly feel-only** so Movement Lab (`F1 → Save`) never overwrites balance data, and **`config/assets.cfg`** stays for models, clips, and measured hit windows.

> **Doc wording note (`Decided (04_decisions D4)`):** `docs/Hakuyo-game-design.md` (line 33) stated *"one global EXP multiplier sits in the tuning table."* It lives in `data/levels.json` (`progression.global_exp_mult`) so `F1` Movement Lab saves cannot overwrite it.

| Table | Purpose | Design Doc Numbers Belonging Here |
| --- | --- | --- |
| **`tuning`** (`config/tuning.tres`) | **Feel only:** camera, movement, dodge, hit stop, shake, aim assist, block feel & gauge refill | Camera (`pitch -30°`, `yaw 45°`, `ortho_size 9.4 m`, follow smoothing), move speed (`4.2` design vs `3.0` POC m/s), accel/decel/turn, input buffer (`0.25 s`), aim assist (`25°`), combo feel (lunges, knockback, stagger, hitstop `0.05–0.09 s`, shake), dodge (`3.0 m / 0.36 s / 0.30 s i-frames / 0.55 s cd` design vs `1.5 m / 0.32 s + 0.08 s recovery / full i-frames / 0.45 s cd` `HEAD 104a2b3`), hurt i-frames (`0.8 s`), block feel (`block_arc_deg`, `block_move_speed_mult`, `block_knockback`, gauge refill `15%` every `2 s` after `1 s` delay), shake/flash/knockback friction, quality render-scale cap. *(Block chip damage moved to `levels.hero_combat.block_chip_mult` per Claude's §3c ruling.)* |
| **`world`** (`data/world.json`) | Canonical scene & NPC registry | 7 scenes (`area_hub`, `area_1..3`, `dungeon_1..3`) with kind, tier, and display name; NPCs (`npc_old_haru`, `npc_shrine_maiden`). |
| **`levels`** (`data/levels.json`, incl. **`progression`** & **`hero_combat`**) | Hero progression curve (L1–10), EXP/death rules & hero combat balance | `EXP_to_next = round10(800 × 1.18^(L-1))` (`800..3,010`, total `15,260`, stored in hundredths); `HP = 50 + 8(L-1)` (`50..122`); `MP = 30 + 3(L-1)` (`30..57`); `weapon_hit_low = 3 + 0.55(L-1)`, `high = 7 + 0.9(L-1)` (`3–7` to `8–15`). **`hero_combat`:** MP regen (`2/s + 1/hit`), combo damage multipliers (`1× / 1.2× / 2.4×`), crit (`15%`, `1.6×`), block gauge max (`2× max HP`), block drain (`1.0×` raw `Proposal (Q4)`), **`block_chip_mult` (`0.20`, moved from `tuning.tres`)**. **`progression`:** global EXP multiplier (`1.0`), level-gap EXP curve (`≤+2: 100%`, `+3..4: 50%`, `≥+5: 10%`), death EXP loss (`10%`, no de-level). |
| **`skills`** (`data/skills.json`) | 7 Knight skills (decoupled from Q/E/R slots; single source for `unlock_level`) | Crescent (L1, `2.2×`, `9` MP, `3 s`, `6 m`, `1.2 m` wide at `14 m/s`), Dash (L2, `2.6×`, `10` MP, `5 s`, `3.6 m`, `1.0 m` wide, invuln), Whirlwind spin (L3, `1.8×`, `10` MP, `6 s`, `2.0 m` radius), Shield Counter (L4, `2×`, `0` MP, `4 s`, `1.5 s` stun, `1.5 s` post-block, `0.45 s`, `90°` cone, `1.6 m` reach), Aggro Call (L6, `0×`, `7` MP, `12 s`, `10 m` taunt), Ground slam (L8, `3×`, `14` MP, `8 s`, `40%` slow `3 s`, `2.8 m` radius), Burst (L9, `4×`, `18` MP, `9 s`, `0.35 s` wind-up, `9 m/s` knockback, `2.6 m` blast) — skill shapes/radii `Decided (04_decisions D9)`. |
| **`monsters`** (`data/monsters.json`) | Per-archetype enemy stats, pack rules & AI | Tiers A/B/C: Area `1/2/3`, level `2/5/8`, HP `25–35 / 50–70 / 100–140`, swipe `3–5 / 6–9 / 10–14`, kill EXP `1/2/3`, coins `2/4/7` (`60%` drop). Melee AI: notice `7 m` / `0.45 s`, chase `2.1 m/s`, windup `0.7 s`, lunge `1.1 m`, recovery `0.75 s`. Roles: melee, caster (`~80%` swipe violet bolt `Proposal (Q8)`), summoner (`~40%` HP minions `Proposal (Q8)`), elite (deferred placeholder `Proposal (Q8)`). **Pack rules:** pack size `3–6`, pack respawn `60 s` after last member dies, attack tokens & crowd hitstop cap (`Proposal (Q10)`). |
| **`bosses`** (`data/bosses.json`) | 3 dungeon bosses | Boss 1 (rec L4, `1,800` HP, swipe `8–12`, red slam `22`, `975` EXP `Decided (04_decisions D3)`, `120` coins, clear reward `item_leaf_01` `Decided (04_decisions D8)`); Boss 2 (rec L7, `3,000` HP, swipe `11–16`, red slam `30`, `1,000` EXP, `220` coins); Boss 3 (rec L9, `4,800` HP, swipe `13–19`, red slam `34`, `1,250` EXP, `400` coins). Telegraph/attack timings & red-slam radius (`Proposal (Q11)`). |
| **`status`** (`data/status.json`) | Status effect definitions & boss resistance rules | Slow (`40%` move speed reduction, `3 s`), Stun (`1.5 s`, locks actions), Burn (`3%` of target max HP/s for `4 s`, cleansable by healer); refresh-no-stack & boss stun-immunity/half-slow (`Proposal (Q12)`). |
| **`companions`** (`data/companions.json`) | Data-driven party roles | Healer spirit (Dungeon 1 only; untargetable/immortal; `12%` max HP every `3 s` below `70%` HP; `40%` heal on `20 s` cd; cleanses burn). Role schema ready for tank / DPS later. |
| **`items`** (`data/items.json`) | Equippable, cosmetic, consumable, quest & shop/economy data | 10 stat slots (`weapon`, `shield`, `helmet`, `chest`, `gloves`, `boots`, `necklace`, `ring_1`, `ring_2`, `charm`; ring items use `slot: "ring"`; Ch. 1 active 6 slots `Decided (04_decisions D5)`), 5 fashion slots (quests/bosses only `Decided (04_decisions D7)`), 5 rarities (`Blank 0` / `Verdant 1` / `Amber 2` / `Crimson 3` / `Gilded` on mend `Decided (04_decisions D6)`), single `gear_tier_unlock_levels: [1, 4, 7]`, bonuses (weapon `+1..2 / +2..4 / +3..6` `Proposal (Q21)`, armour & shield `+1 / +3 / +5` max HP `Decided (04_decisions D5)`), buy prices (potions `4/10/20`, T1 `60/40/25`, T2 `200/130/80`, T3 `600/400/250`, bags `75/150/300`, Checkpoint Scroll `15` `Proposal (Q15)`), sell ratio (`25%` `Proposal (Q15)`), currency `"coins"` & shared `20→29` bag (`Decided (04_decisions D7)`), HP potions (`10/25/50` HP, stack `100`, **`10 s` shared cooldown**), Kintsugi max mends (`3`) + `25%/50%/100%` costs & 5-affix pool (`Decided (04_decisions D6)`), Leaves. |
| **`loot`** (`data/loot.json`) | Drop tables per monster tier, chest & boss | Coins `60%` (`2/4/7` by tier); Small HP potion `8%` any kill; Medium HP potion `4%` Tier B/C; Large HP potion dungeon chests & bosses only; gear/junk/chest/boss rates (`Proposal (Q16)`); no fashion drops (`Decided (04_decisions D7)`). |
| **`quests`** (`data/quests.json`) | 15 story steps + 24 side requests | 5 story + 8 side per area; story EXP `345→495` (`6,300` total, `Decided (04_decisions D3)`), side EXP `155→230` (`4,620` sum), one-time payout, giver NPC, objectives, marker target, per-quest coins (`Proposal (Q15)`), item/Leaf rewards. |
| **`dialogue`** (`data/dialogue.json`) | Text boxes, portraits & Leaf readability | Speaker ID (`world.npcs`), portrait asset ID, blip SFX ID, lines, optional Leaf-character unlock gates. |
| **`shrines`** (`data/shrines.json`) | Checkpoints, saves & Kintsugi services | Shrine ID (`shrine_hub`, `shrine_area_1..3`, `shrine_dungeon_1..3` `Decided (04_decisions D8)`), scene ID (`world.scenes`), spawn transform, Kintsugi/Checkpoint Scroll shop services. |
| **`settings`** (`data/settings.json`) | User preference defaults | Physical keybindings (incl. `F`, `G`, `Q/E/R`), text size presets (`100%/125%/150%` `Proposal (Q20)`), high-contrast telegraphs (`Proposal (Q20)`), GPU auto-detect quality (`Proposal (Q20)`), audio bus volumes. |

---

## 4. Unclear, Contradictory, or Missing in the Docs

Full categorized conflict log is in `Deliverables/conflicts.md`; all 21 questions (with Claude's proposals and `Proposal` vs. `Needs user decision` status) are in `Deliverables/questions.md`. Key highlights:

- **Resolved Revision 1–4 divergences (`Decided (04_decisions D1 & D2)`):** D1 settled the Revision 1–4 combat changes (keep the `1.5 m` full-i-frame uninterruptible roll, shield-disc hit test + block gauge, standing-still block `0/0`, clip-measured hitboxes in `assets.cfg`, dev-only camera zoom, and `3.0 m/s` move speed in the arena until Phase 5). D2 turned the `sw_cut3` finisher (`26.9° / 0.68 m`) into a **planned change** (re-bake as a wide sweep near `170° / 1.80 m` with `0.85 m` lunge before Phase 3 packs).
- **Pacing fragility resolved (`Decided (04_decisions D3 & D4)`):** Pre-D3 Area 1 (`+20` EXP) and Area 3 (`+210` EXP) survived 0 worst-case pre-clear deaths. D3 raised first story quest EXP to `345` (story total `6,300`) and Dungeon 1 clear to `975` (chapter total `15,655`), giving Area 1 `+160` (1 L4 death) and Area 3 `+395` (1 L9 death) while keeping Area 2 at L7 and story-only at L8 (`Deliverables/balance_report.md`).
- **Remaining Open items (`questions.md`):** Display names and lore (Areas 2–3, Dungeons 1–3, Shrine Maiden Spirit, Bosses 1–3 looks, aunt's death, impact cause) remain Open; Q1, Q5, Q13, Q14, Q16 fashion, Q17, Q18 IDs/D1 reward are now `Decided (04_decisions D1–D10)`. Q19 is closed (`Decided (04_decisions D4)`).

---

## 5. Code Issues That Will Make the Data Layer Hard

All references cite function name and exact line numbers at **`HEAD 104a2b3`**:

1. **Input is tightly coupled to simulation:**
   - `scripts/actors/hero.gd` (`_physics_process` L145–150, `_read_move_input` L260–270, `_update_aim` L272–281, `_poll_inputs` L283–292, `_block_held` L295–296): directly calls `Input.get_vector`, `Input.is_action_just_pressed`, `Input.is_action_pressed`, and `get_viewport().get_mouse_position()`.
   - `scripts/core/game.gd` (`_unhandled_input` L141–191, `_switch_attack_set` L195–205): directly mutates gameplay state (`KEY_Q` flips `tuning.attack_set`, `[`/`]` edits `tuning.move_speed`, `F7`–`F9` mutate actors, `restart` reloads scene).
   - `scripts/core/camera_rig.gd` (`zoom_by` L69–75, `_unhandled_input` L84–96): reads wheel/keys and writes `user://settings.cfg`.
2. **`config/tuning.tres` mixes four concerns and is overwritten by `F1`:** `scripts/core/combat_tuning.gd` mixes feel, base actor stats (`hero_max_hp`, `monster_max_hp`, `monster_damage`), arena size (`arena_half_extent`), and animation clip picks (`sword_combo`, `hero_idle_clip`). Because `scripts/ui/movement_lab.gd` saves straight into `config/tuning.tres`, balance tables live in `data/*.json`.
3. **Hard-coded gameplay constants scattered across scripts** (full inventory with exact `HEAD 104a2b3` lines in `Deliverables/constants_inventory.md`):
   - `scripts/actors/hero.gd`: `RADIUS` (L26), `CHEST_HEIGHT` (L27), `ATTACK_TURN_DEG` (L30), `GHOST_SEP_MAX/MIN` (L32–33), 3-hit combo indices (`_ready` L124, `_tick_attack` L467, `_land_hit` L631, `_spawn_slash` L651), lunge lead `-0.03` (`_start_attack` L400), aim-turn `0.6` (`_tick_attack` L460), dash recovery/exit `0.35 / 0.5` (`_tick_dash` L501, L505), hurt dash cancel `0.6` (`_tick_hurt` L511), fallback hit window `a0 - 0.03 .. a0 + 0.1` (`_blade_active` L571), combo reset `1.6 s` (`_land_hit` L645), block shake `0.15` (`receive_hit` L705), death slow-mo `0.3 / 1.2 s` (`_die` L753).
   - `scripts/actors/monster.gd`: `RADIUS` (L23), `CHEST_HEIGHT` (L24), idle turn `200°/s` (`_tick_idle` L248), chase stop `0.8×` & accel `0.5` (`_tick_chase` L262, L264), blocked self-knockback `2.0` (`_try_hit_hero` L395), death slow-mo `0.35 / 0.45 s` (`_die` L422), dissolve `0.45 / 0.9 s` (`_tick_dead` L428–430), hardcoded 4-corner respawn (`respawn` L455).
   - `scripts/core/fx.gd`: palette constants (L19–23), `hit_feel` timescale `0.03` & zoom punch `0.035 / 0.02` (L310, L313), small fixed pools (`SLASH_POOL=10`, `SPARK_POOL=6`, `NUMBER_POOL=14` — risk starving in 3–6 enemy packs).
   - `scripts/core/sfx.gd`: hard-coded `EVENTS` (12 names) and `VOLUME` trims (L9–15).
   - `scripts/core/controls.gd`: hard-coded 9-action `KEYS`/`MOUSE` tables (L6–19), no remap persistence.
   - `scripts/ui/hud.gd`: hard-coded `"Hooded Cultist"` label (`_ready` L69), binds only `get_first_node_in_group("enemy")` (`_bind` L131), fixed 1920×1080 coordinates.
4. **Single-monster, single-arena, no-ID architecture:** Neither `Hero` nor `Monster` has a stable string ID or archetype ID; `Monster` reads global `Game.tuning.monster_*` fields directly; `Hero._enemies` caches persistent nodes assuming in-place respawn; `HitInfo` (`scripts/actors/hit_info.gd`) lacks `is_blockable` (violet vs. red), `skill_id`, and `status_effect`.
5. **Incomplete F6 live reload & GPU quality default:** `Game.reload_tuning()` (`scripts/core/game.gd` L87) only reloads `tuning.tres` (not `AssetConfig`, future `data/*.json` tables, or live actor `max_hp`), and `Game.quality` defaults unconditionally to `Quality.MEDIUM` (`game.gd` L20) instead of auto-detecting integrated GPUs.

---

## Changelog

- **2026-12-13 (R1 fixes from `05_wave1_fixes_review.md`):** Updated §3 (`skills`, `bosses`, `items`, `loot`, `quests`, `shrines`, JSON format & global EXP note) and §4 to reflect `Decided (04_decisions D1–D10)` values and labels.
- **2026-12-13 (Wave 1 review fixes):** Relabelled all code/config facts to `HEAD 104a2b3` (Revision 4); moved `20%` block chip damage out of `tuning` to `levels.hero_combat.block_chip_mult` (§3c); added `data/world.json` table (§3e); updated `hero.gd` line numbers to exact `HEAD 104a2b3` values (§5); updated Area 1 & Area 3 pacing note and Q1/Q16/Q21 summary.
- **2026-12-13 (Task 1 revision):** Applied `AntigravityInbox/01_feedback.md`. Separated `HEAD 1bb491d` vs. working tree; moved balance values out of `tuning`; added Area 1 margin note and doc wording flags.
