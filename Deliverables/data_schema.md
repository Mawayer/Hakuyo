# Data Layer Schema & Format Specification (Task 2)

Covers project plan rows 2–3 ("Move skills, monsters, EXP, drops, prices and levels into data tables; stable IDs and serializable state") for Phases 1–4. Code references are against **`HEAD 104a2b3`**.

- Values from `docs/Hakuyo-game-design.md` are authoritative.
- Claude's suggestions from `AntigravityInbox/01_feedback.md` and `03_wave1_review.md` are labelled **`Proposal (Q<n>)`**.
- Every non-doc value in every JSON file carries a top-level **`_provenance`** entry (`doc`, `Proposal (Q<n>)`, `TBD`, or `POC HEAD 104a2b3`).

---

## 1. File Format Decision — **`Decided (04_decisions D10)`**

**Decision (`04_decisions.md` D10 & `03_wave1_review.md` §3a):** Use **JSON (`res://data/*.json`)** for all 13 data tables. Keep **`config/tuning.tres`** strictly for **feel-only** values edited in Godot Inspector / Movement Lab (`F1`), and **`config/assets.cfg`** for model, clip, and measured hitbox bindings. The project plan's *"one format throughout"* applies to the `data/` tables; `tuning.tres` and `assets.cfg` are existing, separate concerns.

| Criterion | Typed `.tres` Custom Resources | JSON (`data/*.json`) — **Selected** |
| --- | --- | --- |
| **F6 live reload** | Native `ResourceLoader.load(..., CACHE_MODE_IGNORE)`. Requires custom `Resource` scripts per table. | Simple `FileAccess.get_file_as_string()` + `JSON.parse_string()`; reloads all tables in <2 ms with zero resource-cache traps. |
| **Diff-friendliness** | Noisy (`load_steps`, `ext_resource`, sub-resource hashes). | Clean, deterministic line diffs; Movement Lab (`F1`) can never overwrite `data/*.json`. |
| **MMO-readiness** | Godot-only format. | Engine-neutral; readable by future servers, `balance_model.py`, and `validate_data.py` directly. |
| **Validation** | Godot checks types only; no cross-file FK or arithmetic checks. | Validated externally via `python -I Deliverables/tools/validate_data.py` (types, ranges, FKs, design invariants, `_provenance`). |
| **Editing by hand** | Friendly in Inspector; fragile in text editor. | Clean in any editor for large quest/item catalogues. |

### JSON Implementation Requirements in Godot
1. **Integer casting:** Godot's `JSON.parse_string()` parses every JSON number as `float`. The `Data` autoload must explicitly cast `int` fields (IDs, levels, HP/MP, EXP, coins, counts) and **reject any non-integer float** (e.g., `absf(v - roundf(v)) > 1e-6`) where an `int` is expected.
2. **Export preset:** Godot does not export non-resource files by default. The Windows export preset must add `data/*.json` to its include filter, and an autotest check must verify all tables load cleanly in an exported build.
3. **Provenance (`_provenance`):** Because JSON has no comments, every `data/*.json` file includes a top-level `"_provenance"` object mapping field paths to `doc`, `Proposal (Q<n>)`, `TBD`, or `POC HEAD 104a2b3`. The `Data` autoload ignores `_provenance`; `validate_data.py` enforces that every non-doc field has an entry.
4. **F6 live reload:** Pressing `F6` calls `Game.reload_tuning()` → calls `Data.reload_all()` and emits `data_reloaded` alongside `tuning_reloaded`, refreshing live actor stats (`max_hp`, `max_mp`, `block_gauge_max`) without restarting.

---

## 2. Stable ID Rules

Every entity referenced across tables or stored in saves uses a globally unique, immutable string ID:

1. **Format:** Lowercase `snake_case` matching `^[a-z][a-z0-9_]*$`. No spaces, capitals, or hyphens.
2. **Typed prefixes:**
   - `area_` — combat areas & hub (`area_hub`, `area_1`, `area_2`, `area_3`)
   - `dungeon_` — dungeon scenes (`dungeon_1`, `dungeon_2`, `dungeon_3`)
   - `npc_` — NPCs (`npc_old_haru`, `npc_shrine_maiden`)
   - `shrine_` — shrines (`shrine_hub`, `shrine_area_1`, `shrine_dungeon_1`, …)
   - `mon_` — monster archetypes (`mon_cultist_melee_a`, `mon_cultist_caster_a`, …)
   - `boss_` — dungeon bosses (`boss_dungeon_1`, `boss_dungeon_2`, `boss_dungeon_3`)
   - `skill_` — hero skills (`skill_crescent`, …, `skill_burst`)
   - `status_` — status effects (`status_slow`, `status_stun`, `status_burn`)
   - `comp_` — companions (`comp_shrine_maiden`)
   - `item_` — all items: gear, fashion, potions, bags, scrolls, junk, Leaves (`item_potion_small`, …)
   - `affix_` — Kintsugi / rarity affixes (`affix_max_hp`, …)
   - `loot_` — drop tables (`loot_tier_a`, `loot_boss_dungeon_1`, …)
   - `quest_` — story & side quests (`quest_story_01`, `quest_side_a1_01`, …)
   - `dlg_` — dialogue conversations (`dlg_example_01`, …)
3. **Immutability:** IDs are **never reused** and **never renamed** once shipped. Display names live in `name` so Open lore names can change freely without breaking saves or foreign keys.
4. **Save references:** Save files store IDs and plain scalar values only—never node paths or Godot resource paths.

---

## 3. Table Schemas (13 Tables)

Every JSON file has top-level `"schema_version": 1` and `"_provenance": { ... }`. Every design number maps to **exactly one** authoritative field (zero duplicates across tables).

### 3.1 `data/world.json` *(Added per `03_wave1_review.md` §3e)*
Canonical registry for scene IDs (`scenes[]`) and NPC IDs (`npcs[]`) referenced by monsters, bosses, companions, shrines, quests, and dialogue.

| Section / Field | Type | Unit / Range | Role | Notes |
| --- | --- | --- | --- | --- |
| `scenes[].id` | `string` | `area_*\|dungeon_*` | PK | `area_hub`, `area_1..3`, `dungeon_1..3` (`Decided (04_decisions D8)`) |
| `scenes[].kind` | `enum` | `hub\|area\|dungeon` | Rule | Scene category |
| `scenes[].tier` | `enum\|null` | `A\|B\|C\|null` | Value | Monster tier (`null` for `area_hub`) |
| `scenes[].name` | `string` | — | Display | Placeholder until Areas 2–3 & Dungeons 1–3 are named (Open) |
| `npcs[].id` | `string` | `npc_*` | PK | `npc_old_haru`, `npc_shrine_maiden` |
| `npcs[].name` | `string` | — | Display | `"Old Haru"`, `"Shrine Maiden Spirit (Name Open)"` |
| `npcs[].home_scene_id` | `string` | `area_*\|dungeon_*` | FK → `world.scenes.id` | Where the NPC appears |
| `npcs[].roles` | `array<string>` | `quest_giver\|merchant\|companion` | Rules | NPC functions |

*Example rows:*
```json
{ "id": "area_hub", "kind": "hub", "tier": null, "name": "Hub Shrine (Placeholder)" }
{ "id": "npc_old_haru", "name": "Old Haru", "home_scene_id": "area_hub", "roles": ["quest_giver", "merchant"] }
```

---

### 3.2 `data/levels.json` (Levels + Progression + Hero Combat Balance)
Holds L1–10 stats, EXP/death rules (`progression`), and hero combat balance (`hero_combat`, including `block_chip_mult` moved from `tuning.tres`). Skill unlocks live ONLY in `skills.json`; gear tier unlocks live ONLY in `items.json:economy_rules.gear_tier_unlock_levels`.

**Top-level `progression` & `hero_combat` fields:**

| Section / Field | Type | Unit / Range | Value / Notes |
| --- | --- | --- | --- |
| `progression.level_cap` | `int` | `1..50` | `10` (Ch. 1; `50` long-term) |
| `progression.exp_precision` | `int` | `100` | `100` (EXP stored in hundredths) |
| `progression.global_exp_mult` | `float` | `> 0.0` | `1.0` (moved from `tuning.tres` per §3c) |
| `progression.death_exp_loss_frac` | `float` | `0.0..1.0` | `0.10` (`10%` of current bar; never de-levels) |
| `progression.delevel_allowed` | `bool` | — | `false` |
| `progression.level_gap_rules` | `array<obj>` | `{max_levels_above: int, exp_mult: float}` | `<=+2: 1.0`, `+3..4: 0.5`, `>=+5: 0.1` |
| `hero_combat.mp_regen_per_sec` | `float` | MP/s | `2.0` |
| `hero_combat.mp_gain_per_hit` | `float` | MP/hit | `1.0` |
| `hero_combat.block_gauge_hp_mult` | `float` | mult | `2.0` (`max block gauge = 2× max HP`) |
| `hero_combat.block_drain_raw_mult` | `float` | mult | `1.0` (`Proposal (Q4)`: drains 100% raw damage before chip) |
| `hero_combat.block_chip_mult` | `float` | `0.0..1.0` | `0.20` (moved from `tuning.tres` per §3c; doc notes "POC value to retune") |
| `hero_combat.combo_damage_mults` | `array<float>` | mult (len 3) | `[1.0, 1.2, 2.4]` (`Proposal (Q3)`) |
| `hero_combat.crit_chance` | `float` | `0.0..1.0` | `0.15` |
| `hero_combat.crit_multiplier` | `float` | `>= 1.0` | `1.6` |
| `hero_combat.damage_roll_min` | `int` | `>= 1` | `1` (`Proposal (Q6)`) |

**Per-level rows (`levels[]`):** *(Derived readability columns `exp_to_next_hundredths`, `total_exp`, `weapon_hit_low`, and `weapon_hit_high` are recomputed and enforced by `validate_data.py`.)*

| Field | Type | Unit / Range | Role | Notes |
| --- | --- | --- | --- | --- |
| `level` | `int` | `1..10` | PK | Unique level |
| `exp_to_next` | `int` | EXP (`>= 0`, `0` at cap) | Value | `round10(800 * 1.18^(L-1))` (`800..3010`) |
| `exp_to_next_hundredths` | `int` | `1/100` EXP | Derived | `exp_to_next * 100` (checked by validator) |
| `total_exp` | `int` | EXP (`>= 0`) | Derived | Cumulative EXP (`0..15260`, checked by validator) |
| `max_hp` | `int` | HP (`> 0`) | Value | `50 + 8*(L-1)` (`50..122`) |
| `max_mp` | `int` | MP (`> 0`) | Value | `30 + 3*(L-1)` (`30..57`) |
| `weapon_hit_low_raw` | `float` | damage | Value | `3.0 + 0.55*(L-1)` (`Proposal (Q6)`) |
| `weapon_hit_high_raw` | `float` | damage | Value | `7.0 + 0.90*(L-1)` (`Proposal (Q6)`) |
| `weapon_hit_low` | `int` | damage | Derived | `round_half_up(weapon_hit_low_raw)` (checked by validator) |
| `weapon_hit_high` | `int` | damage | Derived | `round_half_up(weapon_hit_high_raw)` (checked by validator) |

*Example row:*
```json
{
  "level": 1, "exp_to_next": 800, "exp_to_next_hundredths": 80000, "total_exp": 0,
  "max_hp": 50, "max_mp": 30, "weapon_hit_low_raw": 3.0, "weapon_hit_high_raw": 7.0,
  "weapon_hit_low": 3, "weapon_hit_high": 7
}
```

---

### 3.3 `data/skills.json`
7 Knight skills decoupled from Q/E/R key slots. Single source of truth for `unlock_level`.

| Field | Type | Unit / Range | Role | Notes |
| --- | --- | --- | --- | --- |
| `id` | `string` | `skill_*` | PK | Stable ID |
| `name` | `string` | — | Display | e.g. `"Crescent"` |
| `unlock_level` | `int` | `1..10` | FK → `levels.level` | Single source for skill unlock level (`1, 2, 3, 4, 6, 8, 9`) |
| `damage_mult` | `float` | `>= 0.0` | Value | Multiple of weapon hit (`0.0` for Aggro Call) |
| `mp_cost` | `int` | MP (`>= 0`) | Value | `0..18` |
| `cooldown_s` | `float` | seconds (`> 0`) | Value | `3.0..12.0` |
| `delivery` | `enum` | `projectile\|dash\|aoe_self\|cone\|taunt` | Rule | Delivery archetype |
| `range_m` | `float` | metres (`>= 0`) | Value | Travel/reach distance (`6.0`, `3.6`, `1.6`, `10.0`) |
| `radius_m` | `float` | metres (`>= 0`) | Value | AoE radius (`2.0`, `2.8`, `2.6`; `Decided (04_decisions D9)` for Whirlwind/Slam) |
| `width_m` | `float` | metres (`>= 0`) | Value | Projectile/dash width (`1.2`, `1.0`; `Decided (04_decisions D9)`) |
| `arc_deg` | `float` | degrees (`0..360`) | Value | Cone angle (`90.0` Shield Counter `Decided (04_decisions D9)`) |
| `projectile_speed_mps` | `float` | m/s (`>= 0`) | Value | `14.0` Crescent (`Decided (04_decisions D9)`), else `0.0` |
| `windup_s` | `float` | seconds (`>= 0`) | Value | `0.35` Burst (`Decided (04_decisions D9)`); others `TBD` |
| `duration_s` | `float` | seconds (`> 0`) | Value | `0.45` Shield Counter (`Decided (04_decisions D9)`); others `TBD` |
| `invulnerable_during` | `bool` | — | Rule | `true` for Dash only |
| `requires_recent_block_s` | `float` | seconds (`>= 0`) | Rule | `1.5` for Shield Counter, else `0.0` |
| `knockback_mps` | `float` | m/s (`>= 0`) | Value | `9.0` Burst (`Decided (04_decisions D9)`); others `TBD` |
| `status_id` | `string\|null` | `status_*` | FK → `status.id` | `status_stun`, `status_slow`, or `null` |
| `sfx_event` | `string` | — | Ref → SFX | Sound event name |

*Example row (Crescent; `width_m`/`projectile_speed_mps` = `Decided (04_decisions D9)`; `windup_s`/`duration_s`/`knockback_mps` = `TBD`):*
```json
{
  "id": "skill_crescent", "name": "Crescent", "unlock_level": 1,
  "damage_mult": 2.2, "mp_cost": 9, "cooldown_s": 3.0, "delivery": "projectile",
  "range_m": 6.0, "radius_m": 0.0, "width_m": 1.2, "arc_deg": 0.0,
  "projectile_speed_mps": 14.0, "windup_s": 0.1, "duration_s": 0.35,
  "invulnerable_during": false, "requires_recent_block_s": 0.0,
  "knockback_mps": 3.0, "status_id": null, "sfx_event": "skill_crescent"
}
```

---

### 3.4 `data/monsters.json`
Pack rules (`pack_rules`) plus per-archetype enemies (`monsters[]`).

**Top-level `pack_rules`:** `pack_size_min` (`3`), `pack_size_max` (`6`), `respawn_delay_s` (`60.0`), `attack_tokens_small_pack` (`1`, `Proposal (Q10)`), `attack_tokens_default` (`2`, `Proposal (Q10)`), `crowd_hitstop_cap_s` (`0.09`, `Proposal (Q10)`), `spawn_immunity_s` (`1.0`, `POC HEAD 104a2b3`).

**Per-archetype rows (`monsters[]`):**

| Field | Type | Unit / Range | Role | Notes |
| --- | --- | --- | --- | --- |
| `id` | `string` | `mon_*` | PK | e.g. `mon_cultist_melee_a` |
| `name` | `string` | — | Display | e.g. `"Hooded Cultist"` (placeholder names tagged `TBD`) |
| `enabled` | `bool` | — | Config | `false` for deferred Elite placeholders (`Proposal (Q8)`) |
| `tier` | `enum` | `A\|B\|C` | Value | Area tier |
| `area_id` | `string` | `area_*` | FK → `world.scenes.id` | Home area |
| `role` | `enum` | `melee\|caster\|summoner\|minion\|elite` | Rule | AI controller |
| `level` | `int` | `1..10` | Value | `2` (A), `5` (B), `8` (C) |
| `hp_min` / `hp_max` | `int` | HP (`> 0`) | Value | Uniform int rolled on spawn (`Proposal (Q9)`) |
| `damage_min` / `damage_max` | `int` | dmg (`>= 0`) | Value | Uniform int rolled per hit (`Proposal (Q9)`); minion damage `TBD` |
| `attack_blockable` | `bool` | — | Rule | `true` (violet; red stays boss-only in Ch. 1, `Proposal (Q8)`) |
| `kill_exp` / `coin_amount` / `coin_drop_chance` | `int / int / float` | EXP / coins / `0..1` | Value | `1/2/3` EXP, `2/4/7` coins (`0.60`); minions `0/0/0.0` (`Proposal (Q8)`) |
| `loot_table_id` | `string\|null` | `loot_*` | FK → `loot.id` | `null` for minions |
| `notice_range_m` / `notice_time_s` / `move_speed_mps` | `float` | m / s / m/s | AI | `7.0` / `0.45` / `2.1` (design doc) |
| `turn_speed_deg` / `attack_range_m` / `attack_cooldown_s` | `float` | deg/s / m / s | AI | `320.0 / 1.5 / 0.5` (`POC HEAD 104a2b3`); caster `7.0 / 2.5` (`Proposal (Q8)`) |
| `windup_s` / `recovery_s` / `lunge_distance_m` / `lunge_time_s` | `float` | s / s / m / s | AI | `0.7 / 0.75 / 1.1` (doc), `lunge_time_s = 0.14` (`POC HEAD 104a2b3`) |
| `projectile_speed_mps` | `float` | m/s (`>= 0`) | AI | Caster `8.0` (`Proposal (Q8)`), else `0.0` |
| `summon_monster_id` / `summon_cooldown_s` / `summon_max_alive` / `summon_max_per_life` | `string\|null / float / int / int` | FK → `monsters.id` / s / count | AI | Summoner `8.0 / 2 / 4` (`Proposal (Q8)`) |
| `knockback_mps` / `stagger_immunity_s` | `float` | m/s / s | Combat | `5.0` / `0.6` (`POC HEAD 104a2b3`) |
| `asset_section` | `string` | — | Ref → `assets.cfg` | e.g. `"monster"` |

*Example row (Tier A melee):*
```json
{
  "id": "mon_cultist_melee_a", "name": "Hooded Cultist", "enabled": true,
  "tier": "A", "area_id": "area_1", "role": "melee", "level": 2,
  "hp_min": 25, "hp_max": 35, "damage_min": 3, "damage_max": 5,
  "attack_blockable": true, "kill_exp": 1, "coin_amount": 2, "coin_drop_chance": 0.6,
  "loot_table_id": "loot_tier_a", "notice_range_m": 7.0, "notice_time_s": 0.45,
  "move_speed_mps": 2.1, "turn_speed_deg": 320.0, "attack_range_m": 1.5,
  "windup_s": 0.7, "recovery_s": 0.75, "attack_cooldown_s": 0.5,
  "lunge_distance_m": 1.1, "lunge_time_s": 0.14, "projectile_speed_mps": 0.0,
  "summon_monster_id": null, "summon_cooldown_s": 0.0, "summon_max_alive": 0, "summon_max_per_life": 0,
  "knockback_mps": 5.0, "stagger_immunity_s": 0.6, "asset_section": "monster"
}
```

---

### 3.5 `data/bosses.json`
The 3 dungeon bosses. **No duplicate `red_slam_iframe_window_s` field:** per §3b, boss AI computes the roll-evade timing dynamically from `config/tuning.tres` (`dash_duration + dash_recovery`), verified by an autotest.

| Field | Type | Unit / Range | Role | Notes |
| --- | --- | --- | --- | --- |
| `id` | `string` | `boss_*` | PK | `boss_dungeon_1..3` |
| `name` | `string` | — | Display | `"Dungeon 1 Boss (Name Open)"` (Open) |
| `dungeon_id` | `string` | `dungeon_*` | FK → `world.scenes.id` | `dungeon_1..3` |
| `recommended_level` | `int` | `1..10` | Value | `4`, `7`, `9` |
| `max_hp` | `int` | HP | Value | `1800`, `3000`, `4800` |
| `swipe_damage_min` / `swipe_damage_max` | `int` | dmg | Value | `8..12`, `11..16`, `13..19` (violet, blockable) |
| `swipe_windup_s` / `swipe_recovery_s` | `float` | seconds | AI | `0.8` / `0.9` (`Proposal (Q11)`) |
| `red_slam_damage` | `int` | dmg | Value | `22`, `30`, `34` (~30% hero HP at rec level; red, dodge-only) |
| `red_slam_windup_s` / `red_slam_radius_m` / `red_slam_cooldown_s` | `float` | s / m / s | AI | `1.2` / `3.5` / `10.0` (`Proposal (Q11)`) |
| `clear_exp` / `coin_reward` | `int` | EXP / coins | Value | `975/120` (`Decided (04_decisions D3)`), `1000/220`, `1250/400` |
| `loot_table_id` | `string` | `loot_*` | FK → `loot.id` | Guaranteed Amber+ gear & large potion (`Proposal (Q16)`) |
| `clear_story_item_id` | `string\|null` | `item_*` | FK → `items.id` | `item_leaf_01` for Boss 1 (`Decided (04_decisions D8)`), else `null` |
| `stun_immune` / `stun_fallback_stagger_s` / `slow_effectiveness` | `bool / float / float` | — / s / mult | Rule | `true` / `0.3` / `0.5` (`Proposal (Q12)`) |

*Example row (Dungeon 1 Boss):*
```json
{
  "id": "boss_dungeon_1", "name": "Dungeon 1 Boss (Name Open)", "dungeon_id": "dungeon_1",
  "recommended_level": 4, "max_hp": 1800, "swipe_damage_min": 8, "swipe_damage_max": 12,
  "swipe_windup_s": 0.8, "swipe_recovery_s": 0.9, "red_slam_damage": 22,
  "red_slam_windup_s": 1.2, "red_slam_radius_m": 3.5, "red_slam_cooldown_s": 10.0,
  "clear_exp": 975, "coin_reward": 120, "loot_table_id": "loot_boss_dungeon_1",
  "clear_story_item_id": "item_leaf_01", "stun_immune": true,
  "stun_fallback_stagger_s": 0.3, "slow_effectiveness": 0.5
}
```

---

### 3.6 `data/status.json`
The 3 status effects.

| Field | Type | Unit / Range | Role | Notes |
| --- | --- | --- | --- | --- |
| `id` | `string` | `status_*` | PK | `status_slow`, `status_stun`, `status_burn` |
| `name` | `string` | — | Display | `"Slow"`, `"Stun"`, `"Burn"` |
| `duration_s` | `float` | seconds (`> 0`) | Value | `3.0`, `1.5`, `4.0` |
| `move_speed_mult` | `float` | `0.0..1.0` | Effect | `0.60`, `0.0`, `1.0` |
| `locks_actions` | `bool` | — | Effect | `true` for stun |
| `dot_max_hp_pct_per_sec` | `float` | `0.0..1.0` | Effect | `0.03` for burn, else `0.0` |
| `cleansable_by_healer` | `bool` | — | Rule | `true` for burn |
| `reapply_rule` | `enum` | `refresh_no_stack` | Rule | Refreshes timer (`Proposal (Q12)`) |
| `boss_mult` | `float` | `0.0..1.0` | Rule | `0.5` slow, `0.0` stun, `1.0` burn (`Proposal (Q12)`) |
| `icon_id` | `string` | — | UI ref | HUD status icon key |

*Example row:*
```json
{
  "id": "status_burn", "name": "Burn", "duration_s": 4.0, "move_speed_mult": 1.0,
  "locks_actions": false, "dot_max_hp_pct_per_sec": 0.03, "cleansable_by_healer": true,
  "reapply_rule": "refresh_no_stack", "boss_mult": 1.0, "icon_id": "icon_status_burn"
}
```

---

### 3.7 `data/companions.json`
Data-driven companion roles.

| Field | Type | Unit / Range | Role | Notes |
| --- | --- | --- | --- | --- |
| `id` | `string` | `comp_*` | PK | `comp_shrine_maiden` |
| `npc_id` | `string` | `npc_*` | FK → `world.npcs.id` | `npc_shrine_maiden` |
| `name` | `string` | — | Display | `"Shrine Maiden Spirit (Name Open)"` |
| `role` | `enum` | `healer\|tank\|dps` | Rule | Data-driven role |
| `active_scenes` | `array<string>` | `dungeon_*` | FK → `world.scenes.id` | `["dungeon_1"]` |
| `immortal` / `targetable` / `accepts_commands` / `show_hp_bar` | `bool` | — | Rule | `true / false / false / false` |
| `small_heal_pct_max_hp` / `small_heal_interval_s` / `small_heal_trigger_below_pct` | `float` | frac / s / frac | AI | `0.12` / `3.0` / `0.70` |
| `big_heal_pct_max_hp` / `big_heal_cooldown_s` | `float` | frac / s | AI | `0.40` / `20.0` |
| `cleanse_status_ids` | `array<string>` | `status_*` | FK → `status.id` | `["status_burn"]` |

*Example row:*
```json
{
  "id": "comp_shrine_maiden", "npc_id": "npc_shrine_maiden", "name": "Shrine Maiden Spirit (Name Open)",
  "role": "healer", "active_scenes": ["dungeon_1"], "immortal": true, "targetable": false,
  "accepts_commands": false, "show_hp_bar": false,
  "small_heal_pct_max_hp": 0.12, "small_heal_interval_s": 3.0, "small_heal_trigger_below_pct": 0.70,
  "big_heal_pct_max_hp": 0.40, "big_heal_cooldown_s": 20.0, "cleanse_status_ids": ["status_burn"]
}
```

---

### 3.8 `data/items.json` (Items, Prices, Economy Rules & Kintsugi)
Single source of truth for gear tier unlocks (`economy_rules.gear_tier_unlock_levels: [1, 4, 7]`), item stats, prices, potions, bags, rarities, and Kintsugi mending.

**Top-level `economy_rules`:**
- `currency_name`: `"coins"` (`Decided (04_decisions D7)`)
- `base_inventory_slots`: `20`, `bag_upgrade_slots_each`: `3`, `bag_upgrade_max`: `3` (max `29`)
- `potion_shared_cooldown_s`: `10.0`, `potion_max_stack`: `100`
- `gear_tier_unlock_levels`: `[1, 4, 7]` *(single source of truth per §3b; items store `gear_tier` only)*
- `gear_sell_ratio`: `0.25` (`Proposal (Q15)`)
- `stat_slots_all`: `["weapon","shield","helmet","chest","gloves","boots","necklace","ring_1","ring_2","charm"]`
- `stat_slots_chapter1_active`: `["weapon","shield","helmet","chest","boots","ring_1"]` (`Decided (04_decisions D5)`)
- `slot_accepts`: `{"ring_1": "ring", "ring_2": "ring"}` *(ring items carry `slot: "ring"` per §3f)*
- `fashion_slots_all`: `["outfit","hat","cape","shoes","weapon_skin"]`
- `rarities`: `blank (affix_count: 0)`, `verdant (1)`, `amber (2)`, `crimson (3)`, `gilded` *(no `affix_count` on `gilded` per §3f; mends & `affix_ids` live per item instance; `Decided (04_decisions D6)`; `color_hex` values `TBD`)*
- `kintsugi`: `max_mends: 3`, `mend_cost_fracs: [0.25, 0.50, 1.00]`, `affix_pool` (5 affixes, `Decided (04_decisions D6)`)

**Per-item rows (`items[]`):**

| Field | Type | Unit / Range | Role | Notes |
| --- | --- | --- | --- | --- |
| `id` | `string` | `item_*` | PK | Stable ID |
| `name` | `string` | — | Display | Item name (flavour names `TBD`) |
| `category` | `enum` | `gear\|fashion\|potion\|bag\|scroll\|junk\|leaf\|quest` | Rule | Behaviour category |
| `slot` | `string\|null` | `weapon\|shield\|helmet\|chest\|gloves\|boots\|necklace\|ring\|charm` or fashion slot | Rule | Rings use `"ring"` (accepted by `ring_1` & `ring_2`, per §3f) |
| `is_fashion` | `bool` | — | Rule | `true` for cosmetic layer (zero stats) |
| `gear_tier` | `int\|null` | `1..3\|null` | Value | Unlock level derived from `economy_rules.gear_tier_unlock_levels[gear_tier - 1]` |
| `default_rarity` | `enum` | `blank\|verdant\|amber\|crimson\|gilded` | Value | Base shop/drop rarity |
| `buy_price` / `sell_price` | `int\|null` / `int` | coins | Value | Gear sell = `floor(buy_price * 0.25)`; potion/scroll sell prices `TBD`; junk fixed sell |
| `max_stack` / `takes_bag_slot` | `int` / `bool` | count / — | Rule | `100` potions, `1` gear, `20` scrolls (`TBD`); `false` for `leaf`, `quest`, `bag` |
| `weapon_hit_low_bonus` / `weapon_hit_high_bonus` | `int` | dmg | Stat | `+1/+2`, `+2/+4`, `+3/+6` (`Proposal (Q21)`) |
| `max_hp_bonus` / `heal_hp` / `bag_slots_added` | `int` | HP / HP / slots | Stat/Effect | Armour & shield `+1/+3/+5` HP (`Decided (04_decisions D5)`); potions `10/25/50`; bags `+3` |
| `changes_hero_model` | `bool` | — | Visual | `true` for `weapon`, `shield`, and `is_fashion = true` |

*Example row (Tier 1 Ring):*
```json
{
  "id": "item_t1_ring", "name": "Tier 1 Ring (Placeholder)", "category": "gear",
  "slot": "ring", "is_fashion": false, "gear_tier": 1, "default_rarity": "blank",
  "buy_price": 25, "sell_price": 6, "max_stack": 1, "takes_bag_slot": true,
  "weapon_hit_low_bonus": 0, "weapon_hit_high_bonus": 0, "max_hp_bonus": 1,
  "heal_hp": 0, "bag_slots_added": 0, "changes_hero_model": false
}
```

---

### 3.9 `data/loot.json`
Drop tables referenced by monsters, dungeon chests, and bosses (`Proposal (Q16)`).

| Field | Type | Unit / Range | Role | Notes |
| --- | --- | --- | --- | --- |
| `id` | `string` | `loot_*` | PK | e.g. `loot_tier_a`, `loot_boss_dungeon_1` |
| `source_type` | `enum` | `monster\|chest\|boss` | Info | Drop context |
| `entries[]` | `array<obj>` | `{chance, item_ids, qty_min, qty_max, rarity_weights}` | Rules | `item_ids` FK → `items.id`; `rarity_weights` keys ∈ `items.economy_rules.rarities`, sum = `1.0` |

*Example row:*
```json
{
  "id": "loot_tier_a", "source_type": "monster",
  "entries": [
    { "chance": 0.08, "item_ids": ["item_potion_small"], "qty_min": 1, "qty_max": 1, "rarity_weights": { "blank": 1.0 } },
    { "chance": 0.15, "item_ids": ["item_junk_torn_ribbon"], "qty_min": 1, "qty_max": 1, "rarity_weights": { "blank": 1.0 } },
    { "chance": 0.03, "item_ids": ["item_t1_weapon_sword", "item_t1_shield_buckler", "item_t1_helmet", "item_t1_chest", "item_t1_boots", "item_t1_ring"], "qty_min": 1, "qty_max": 1, "rarity_weights": { "blank": 0.70, "verdant": 0.25, "amber": 0.05 } }
  ]
}
```

---

### 3.10 `data/quests.json`
15 story steps + 24 side requests (5 story + 8 side per area; one-time payout).

| Field | Type | Unit / Range | Role | Notes |
| --- | --- | --- | --- | --- |
| `id` | `string` | `quest_*` | PK | e.g. `quest_story_01`, `quest_side_a1_01` |
| `kind` | `enum` | `story\|side` | Value | Story or side request |
| `area_id` | `string` | `area_*` | FK → `world.scenes.id` | `area_1..3` |
| `order_index` | `int` | `1..24` | Value | Sequence index for linear EXP formula |
| `title` | `string` | — | Display | Quest title |
| `giver_npc_id` | `string` | `npc_*` | FK → `world.npcs.id` | e.g. `npc_old_haru` |
| `prereq_quest_ids` | `array<string>` | `quest_*` | FK → `quests.id` | Unlock chain (also handles area gating in Phase 5) |
| `steps[]` | `array<obj>` | `{step_id, type, target_id, count, marker_id, text}` | Rules | `type`: `kill\|deliver\|explore\|puzzle\|talk\|clear_dungeon` |
| `exp_reward` / `coin_reward` | `int` / `int` | EXP / coins | Value | From balance model (`Proposal (Q7/Q15)`) |
| `item_rewards` | `array<string>` | `item_*` | FK → `items.id` | Optional items / fashion / Leaves |
| `dialogue_offer_id` / `dialogue_complete_id` | `string\|null` | `dlg_*` | FK → `dialogue.id` | Linked conversations |

*Example row (illustrative example text only, not final content):*
```json
{
  "id": "quest_story_01", "kind": "story", "area_id": "area_1", "order_index": 1,
  "title": "Example: Permit Fine", "giver_npc_id": "npc_old_haru", "prereq_quest_ids": [],
  "steps": [{ "step_id": "s1", "type": "kill", "target_id": "mon_cultist_melee_a", "count": 4, "marker_id": "marker_example_01", "text": "Example objective text" }],
  "exp_reward": 345, "coin_reward": 31, "item_rewards": [],
  "dialogue_offer_id": "dlg_example_offer", "dialogue_complete_id": "dlg_example_done"
}
```

---

### 3.11 `data/dialogue.json`
Text boxes with portraits, short blips, and Leaf script readability gates.

| Field | Type | Unit / Range | Role | Notes |
| --- | --- | --- | --- | --- |
| `id` | `string` | `dlg_*` | PK | Conversation ID |
| `lines[]` | `array<obj>` | `{speaker_id, portrait_id, blip_sfx, text, garbled_text, requires_leaves_count}` | Data | `speaker_id`: `"hero"` or FK → `world.npcs.id` |

*Example row (illustrative example text only, not final content):*
```json
{
  "id": "dlg_example_offer",
  "lines": [
    { "speaker_id": "npc_old_haru", "portrait_id": "portrait_old_haru_dry", "blip_sfx": "blip_haru", "text": "[Example dialogue line — not final content]", "garbled_text": null, "requires_leaves_count": 0 }
  ]
}
```

---

### 3.12 `data/shrines.json`
Checkpoints, save/resurrection points, and Kintsugi services (`Decided (04_decisions D8)`). *`unlocks_scene_id` removed per §3f: restoring a shrine is a pure reward; area gating belongs to quests in Phase 5.*

| Field | Type | Unit / Range | Role | Notes |
| --- | --- | --- | --- | --- |
| `id` | `string` | `shrine_*` | PK | `shrine_hub`, `shrine_area_1..3`, `shrine_dungeon_1..3` |
| `name` | `string` | — | Display | Placeholder until areas/dungeons are named (Open) |
| `scene_id` | `string` | `area_*\|dungeon_*` | FK → `world.scenes.id` | Containing scene |
| `spawn_pos` / `spawn_yaw_deg` | `array<float>` / `float` | metres / deg | World | Hero respawn transform (`[0,0,0]` / `-135.0` = `TBD` until Phase 5 scenes) |
| `safe_radius_m` | `float` | metres (`> 0`) | Rule | Enemy-free zone radius (`TBD`) |
| `starts_restored` | `bool` | — | Rule | `true` for `shrine_hub`, `false` for dark shrines |
| `services` | `array<string>` | `kintsugi\|scroll_shop\|merchant` | Rules | Available shrine interactions |

*Example row:*
```json
{
  "id": "shrine_hub", "name": "Hub Shrine (Placeholder)", "scene_id": "area_hub",
  "spawn_pos": [0.0, 0.0, 0.0], "spawn_yaw_deg": -135.0, "safe_radius_m": 12.0,
  "starts_restored": true, "services": ["kintsugi", "scroll_shop", "merchant"]
}
```

---

### 3.13 `data/settings.json`
Default user preferences (copied to `user://settings.cfg` on first launch).

| Field | Type | Unit / Range | Value / Notes |
| --- | --- | --- | --- |
| `quality_default_mode` | `enum` | `auto_gpu\|low\|medium` | `"auto_gpu"` (`Proposal (Q20)`) |
| `text_size_pct` / `text_size_presets` | `int` / `array<int>` | percent | `100` / `[100, 125, 150]` (`Proposal (Q20)`) |
| `high_contrast_telegraphs` | `bool` | — | `false` default; solid violet vs. dashed red when `true` (`Proposal (Q20)`) |
| `camera_zoom_enabled_in_gameplay` | `bool` | — | `false` (`Decided (04_decisions D1)`) |
| `audio_bus_db` | `map<bus, float>` | dB (`-80..6`) | `{"Master": 0.0, "SFX": -4.0, "Music": -6.0}` (`SFX -4.0` from `sfx.gd:30` `POC HEAD 104a2b3`; `Music` `TBD`) |
| `default_keybinds` | `map<action, array<string>>` | physical keys | `move_*`, `attack`, `block`, `dash (Space)`, `skill_1..3 (Q/E/R)`, `interact (F)`, `potion (G)`, `pause (Escape)` |

*Example row:*
```json
{
  "quality_default_mode": "auto_gpu", "text_size_pct": 100, "text_size_presets": [100, 125, 150],
  "high_contrast_telegraphs": false, "camera_zoom_enabled_in_gameplay": false,
  "audio_bus_db": { "Master": 0.0, "SFX": -4.0, "Music": -6.0 },
  "default_keybinds": { "attack": ["MouseLeft"], "block": ["MouseRight"], "dash": ["Space"], "skill_1": ["Q"], "skill_2": ["E"], "skill_3": ["R"], "interact": ["F"], "potion": ["G"], "pause": ["Escape"] }
}
```

---

## 4. Complete `CombatTuning` Split (`scripts/core/combat_tuning.gd` at `HEAD 104a2b3`)

All **87** `@export` fields in `scripts/core/combat_tuning.gd` at `HEAD 104a2b3` (plus historical note on `dash_attack_cancel`, removed between `1bb491d` and `104a2b3`). Zero balance fields remain in `config/tuning.tres`.

| Group | Field (`combat_tuning.gd` at `HEAD 104a2b3`) | Destination | Reason |
| --- | --- | --- | --- |
| **Camera** | `camera_pitch_deg`, `camera_yaw_deg`, `camera_distance`, `camera_ortho_size`, `camera_follow_smoothing`, `camera_follow_max_offset` | **Stays in `tuning.tres`** | Camera framing & follow feel |
| | `camera_zoom_min_size`, `camera_zoom_step` | **Stays in `tuning.tres` (dev tool)** | Dev/review zoom (`Decided (04_decisions D1)`) |
| **Arena** | `arena_half_extent` | **Moves to scene / arena metadata** | Per-scene geometry |
| **Movement** | `move_speed`, `acceleration`, `deceleration`, `turn_speed_deg`, `vertical_speed_scale`, `aim_deadzone`, `jog_blend`, `loco_anim_rate`, `combat_stance_time` | **Stays in `tuning.tres`** | Movement & stance feel |
| | `hero_idle_clip`, `hero_run_clip`, `hero_dash_clip`, `hero_combat_idle_clip`, `hero_block_clip` | **Stays in `tuning.tres` (or `assets.cfg`)** | Lab animation pickers |
| | `hero_unarmed_idle_clip` | **Removed / Lab-only** | Unarmed moves to Lab only (`Proposal (Q2)`) |
| **Input** | `input_buffer_time` | **Stays in `tuning.tres`** | Input feel (`0.25 s`) |
| **Combo** | `attack_set`, `attack_speed_unarmed`, `combo_lunge_distance`, `combo_lunge_time`, `combo_knockback`, `combo_stagger`, `combo_hitstop`, `combo_shake` | **Removed / Lab-only** | Unarmed is Lab-only (`Proposal (Q2)`) |
| | `combo_damage` | **Removed** | Legacy fixed unarmed damage (`10/12/24`) |
| | `sword_combo`, `attack_speed_sword`, `sword_knockback`, `sword_stagger`, `sword_hitstop`, `sword_shake`, `sword_lunge_distance`, `sword_lunge_time`, `aim_assist_deg`, `aim_assist_range` | **Stays in `tuning.tres`** | Sword combat feel (per Claude §3d ruling) |
| | `sword_damage` | **Moves to `data/levels.json` (`hero_combat.combo_damage_mults`)** | Replaced by `1×/1.2×/2.4×` weapon-hit multiples |
| | `crit_chance`, `crit_multiplier` | **Moves to `data/levels.json` (`hero_combat.*`)** | Balance (`0.15` / `1.6`), modified by Kintsugi affixes |
| **Block** | `block_damage_mult` | **Moves to `data/levels.json` (`hero_combat.block_chip_mult`)** | HP loss is balance (per Claude §3c ruling) |
| | `block_arc_deg`, `block_move_speed_mult`, `block_knockback` | **Stays in `tuning.tres`** | Block feel (`0.0`/`0.0` standing still at `104a2b3`, `Decided (04_decisions D1)`) |
| *(New feel)* | *`block_gauge_refill_delay_s` (`1.0`), `_interval_s` (`2.0`), `_pct` (`0.15`)* | **Add to `tuning.tres`** | Block gauge refill cadence (per Claude §3c ruling) |
| **Dash** | `dash_distance`, `dash_duration`, `dash_recovery`, `dash_cooldown` | **Stays in `tuning.tres`** | Roll feel (`1.5 m / 0.32 s / 0.08 s / 0.45 s`) |
| *(Removed)* | *`dash_attack_cancel` (`1bb491d` only)* | **Already removed at `104a2b3`** | Roll is uninterruptible |
| **Hero** | `hero_max_hp` | **Moves to `data/levels.json` (`levels[].max_hp`)** | Level-scaled balance (`50` at L1) |
| | `hero_hurt_duration`, `hero_hurt_iframes` | **Stays in `tuning.tres`** | Hurt recovery & anti-stunlock feel |
| **Monster** | `monster_max_hp`, `monster_notice_range`, `monster_notice_time`, `monster_move_speed`, `monster_turn_speed_deg`, `monster_attack_range`, `monster_windup`, `monster_lunge_distance`, `monster_lunge_time`, `monster_damage`, `monster_knockback`, `monster_recovery`, `monster_attack_cooldown`, `monster_stagger_immunity` | **Moves to `data/monsters.json` (`monsters[]`)** | Per-archetype stats & AI |
| | `monster_respawn_delay`, `monster_spawn_immunity` | **Moves to `data/monsters.json` (`pack_rules.*`)** | Pack respawn (`60 s`) & spawn immunity (`1.0 s`) |
| | `monster_attack_duration`, `monster_attack_active_start` | **Moves to `config/assets.cfg` (`[monster] clips.attack`)** | Clip timings belong with measured hit windows (per Claude §3c ruling) |
| | `monster_windup_turn_deg`, `monster_hitstop`, `monster_shake` | **Stays in `tuning.tres`** | Shared tracking & hit feel |
| **Feel** | `shake_scale`, `flash_scale`, `shake_max_offset`, `shake_decay`, `flash_duration`, `knockback_friction` | **Stays in `tuning.tres`** | Global feel parameters |
| **Quality** | `low_render_scale`, `max_render_height` | **Stays in `tuning.tres`** | Quality render presets (`0.75` / `1080`) |

---

## 5. Autosave State Sketch (`user://saves/autosave.json`)

Plain JSON values and stable IDs only. Written atomically (`autosave.tmp` → rename) on shrine restore, quest step, item/coin change, level up, and death respawn.

```json
{
  "save_version": 1,
  "saved_at_utc": "2026-12-13T17:30:00Z",
  "playtime_s": 1842,
  "hero": {
    "id": "hero_player",
    "name": "<player_chosen_name>",
    "level": 4,
    "exp_hundredths": 312000,
    "hp": 74,
    "mp": 39,
    "coins": 245,
    "bag_upgrades_bought": 1,
    "equipped_skills": { "Q": "skill_crescent", "E": "skill_dash", "R": "skill_shield_counter" },
    "unlocked_skills": ["skill_crescent", "skill_dash", "skill_whirlwind", "skill_shield_counter"],
    "equipped_gear": {
      "weapon": { "item_id": "item_t1_weapon_sword", "rarity": "gilded", "mends": 1, "affix_ids": ["affix_weapon_high"] },
      "shield": { "item_id": "item_t1_shield_buckler", "rarity": "blank", "mends": 0, "affix_ids": [] },
      "helmet": null, "chest": null, "gloves": null, "boots": null,
      "necklace": null, "ring_1": null, "ring_2": null, "charm": null
    },
    "equipped_fashion": { "outfit": null, "hat": null, "cape": null, "shoes": null, "weapon_skin": null }
  },
  "inventory": [
    { "item_id": "item_potion_small", "qty": 12, "rarity": "blank", "mends": 0, "affix_ids": [] },
    { "item_id": "item_scroll_checkpoint", "qty": 2, "rarity": "blank", "mends": 0, "affix_ids": [] }
  ],
  "world": {
    "current_scene_id": "area_1",
    "last_shrine_id": "shrine_area_1",
    "restored_shrines": ["shrine_hub", "shrine_area_1"],
    "cleared_dungeons": [],
    "collected_leaves": []
  },
  "quests": {
    "active": [
      { "quest_id": "quest_story_04", "step_index": 0, "progress": 2 }
    ],
    "completed": ["quest_story_01", "quest_story_02", "quest_story_03", "quest_side_a1_01"]
  }
}
```

---

## Changelog

- **2026-12-13 (R4 fixes from `05_wave1_fixes_review.md`):** Relabelled all remaining `Proposal (Q1/Q5/Q13/Q14/Q18)` and `pending Q1` entries to `Decided (04_decisions D1/D5/D6/D8/D9)`; updated Boss 1 example `"clear_exp": 975` and Quest 1 example `"exp_reward": 345` (`D3`).
- **2026-12-13 (`04_decisions.md` D1–D10 applied):** Marked JSON format as `Decided (04_decisions D10)` and updated `currency_name` to `"coins"` (`D7`).
- **2026-12-13 (Wave 1 review fixes):** Recorded Claude's JSON format decision (§3a) and added 4 JSON implementation rules (float→int casting, export preset filter, `_provenance`, format scope); eliminated all duplicate fields (§3b: dropped `levels[].unlock_skill_id`, `levels[].unlock_gear_tier`, `items[].unlock_level`, and `bosses[].red_slam_iframe_window_s`; added `economy_rules.gear_tier_unlock_levels`); applied §3c rulings (`block_damage_mult` → `levels.hero_combat.block_chip_mult`; `monster_attack_duration/active_start` → `assets.cfg`); added `data/world.json` (§3e); applied §3f fixes (`slot: "ring"`, dropped Gilded `affix_count`, removed `shrines[].unlocks_scene_id`, labelled POC/TBD values, removed `"Ren"` / `"Shrine Cult Warden"` / `"Landing Shrine"` and marked quest/dialogue lines as examples); updated `CombatTuning` split to `HEAD 104a2b3`.
