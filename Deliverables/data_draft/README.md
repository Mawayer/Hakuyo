# Draft Data Tables (Task 8)

Ten draft JSON files matching `Deliverables/data_schema.md` (including `world.json`). Generated provenance index from each file's top-level `_provenance` map.

Validate with:
```
python -I Deliverables/tools/validate_data.py
```

## Provenance Index (`Decided`, `Proposal`, `TBD`, `POC HEAD 104a2b3`)

| File | Field / Scope | Provenance |
| --- | --- | --- |
| `world.json` | `scenes[].id` | Decided (04_decisions D8) |
| `world.json` | `scenes[].name` | TBD (Open in design doc for Areas 2-3 & Dungeons 1-3) |
| `world.json` | `npcs[npc_shrine_maiden].name` | TBD (Open in design doc) |
| `world.json` | `npcs[npc_old_haru].roles` | Proposal (Old Haru as first merchant) |
| `levels.json` | `progression.global_exp_mult` | doc (placed here per Claude 3c ruling instead of tuning.tres) |
| `levels.json` | `hero_combat.block_drain_raw_mult` | Proposal (Q4) |
| `levels.json` | `hero_combat.block_chip_mult` | doc (POC value to retune; moved from tuning.tres per Claude 3c) |
| `levels.json` | `hero_combat.combo_damage_mults` | doc (placement per Claude 3d) |
| `levels.json` | `hero_combat.damage_roll_min` | Proposal (Q6) |
| `levels.json` | `levels[].weapon_hit_low_raw` | doc formula (kept unrounded per Proposal Q6) |
| `levels.json` | `levels[].weapon_hit_high_raw` | doc formula (kept unrounded per Proposal Q6) |
| `skills.json` | `skills[skill_crescent].width_m` | Decided (04_decisions D9) |
| `skills.json` | `skills[skill_crescent].projectile_speed_mps` | Decided (04_decisions D9) |
| `skills.json` | `skills[skill_dash].width_m` | Decided (04_decisions D9) |
| `skills.json` | `skills[skill_whirlwind].radius_m` | Decided (04_decisions D9) |
| `skills.json` | `skills[skill_shield_counter].range_m` | Decided (04_decisions D9) |
| `skills.json` | `skills[skill_shield_counter].arc_deg` | Decided (04_decisions D9) |
| `skills.json` | `skills[skill_shield_counter].duration_s` | Decided (04_decisions D9) |
| `skills.json` | `skills[skill_ground_slam].radius_m` | Decided (04_decisions D9) |
| `skills.json` | `skills[skill_burst].windup_s` | Decided (04_decisions D9) |
| `skills.json` | `skills[skill_burst].knockback_mps` | Decided (04_decisions D9) |
| `skills.json` | `skills[].windup_s` | TBD (except Burst: Decided 04_decisions D9) |
| `skills.json` | `skills[].duration_s` | TBD (except Shield Counter: Decided 04_decisions D9) |
| `skills.json` | `skills[].knockback_mps` | TBD (except Burst: Decided 04_decisions D9) |
| `skills.json` | `skills[].sfx_event` | TBD (placeholder event IDs for Phase 3) |
| `monsters.json` | `pack_rules.attack_tokens_small_pack` | Proposal (Q10) |
| `monsters.json` | `pack_rules.attack_tokens_default` | Proposal (Q10) |
| `monsters.json` | `pack_rules.crowd_hitstop_cap_s` | Proposal (Q10) |
| `monsters.json` | `pack_rules.spawn_immunity_s` | POC HEAD 104a2b3 (tuning.tres monster_spawn_immunity) |
| `monsters.json` | `monsters[].turn_speed_deg` | POC HEAD 104a2b3 (tuning.tres monster_turn_speed_deg) |
| `monsters.json` | `monsters[].attack_range_m` | POC HEAD 104a2b3 (melee 1.5); Proposal (Q8, caster 7.0) |
| `monsters.json` | `monsters[].attack_cooldown_s` | POC HEAD 104a2b3 (melee 0.5); Proposal (Q8, caster 2.5) |
| `monsters.json` | `monsters[].lunge_time_s` | POC HEAD 104a2b3 (tuning.tres monster_lunge_time) |
| `monsters.json` | `monsters[].knockback_mps` | POC HEAD 104a2b3 (tuning.tres monster_knockback) |
| `monsters.json` | `monsters[].stagger_immunity_s` | POC HEAD 104a2b3 (tuning.tres monster_stagger_immunity) |
| `monsters.json` | `monsters[role=caster].hp_min/hp_max/damage/range/speed/windup/cooldown` | Proposal (Q8 & Q9) |
| `monsters.json` | `monsters[role=summoner].summon_cooldown_s/summon_max_alive/summon_max_per_life` | Proposal (Q8) |
| `monsters.json` | `monsters[role=minion].name` | TBD (placeholder name 'Bound Shade') |
| `monsters.json` | `monsters[role=minion].damage_min/damage_max` | TBD (doc specifies 40% HP only) |
| `monsters.json` | `monsters[role=minion].kill_exp/coin_amount/loot_table_id` | Proposal (Q8: 0 EXP, 0 coins, no drops) |
| `monsters.json` | `monsters[role=elite].enabled/hp/damage/exp/coins` | Proposal (Q8: deferred disabled placeholder, Open in design doc) |
| `bosses.json` | `bosses[].name` | TBD (Open in design doc) |
| `bosses.json` | `bosses[].swipe_windup_s` | Proposal (Q11) |
| `bosses.json` | `bosses[].swipe_recovery_s` | Proposal (Q11) |
| `bosses.json` | `bosses[].red_slam_windup_s` | Proposal (Q11) |
| `bosses.json` | `bosses[].red_slam_radius_m` | Proposal (Q11) |
| `bosses.json` | `bosses[].red_slam_cooldown_s` | Proposal (Q11) |
| `bosses.json` | `bosses[].stun_immune` | Proposal (Q12) |
| `bosses.json` | `bosses[].stun_fallback_stagger_s` | Proposal (Q12) |
| `bosses.json` | `bosses[].slow_effectiveness` | Proposal (Q12) |
| `bosses.json` | `bosses[boss_dungeon_1].clear_exp` | Decided (04_decisions D3: 975) |
| `bosses.json` | `bosses[boss_dungeon_1].clear_story_item_id` | Decided (04_decisions D8) |
| `status.json` | `statuses[].reapply_rule` | Proposal (Q12) |
| `status.json` | `statuses[].boss_mult` | Proposal (Q12) |
| `status.json` | `statuses[].icon_id` | TBD (UI asset key) |
| `companions.json` | `companions[comp_shrine_maiden].id` | Decided (04_decisions D8) |
| `companions.json` | `companions[comp_shrine_maiden].name` | TBD (Open in design doc) |
| `items.json` | `economy_rules.currency_name` | Decided (04_decisions D7: coins) |
| `items.json` | `economy_rules.stat_slots_chapter1_active` | Decided (04_decisions D5) |
| `items.json` | `economy_rules.gear_sell_ratio` | Proposal (Q15) |
| `items.json` | `economy_rules.rarities[].color_hex` | TBD (UI hex values not in doc) |
| `items.json` | `economy_rules.rarities[].affix_count` | Decided (04_decisions D6) |
| `items.json` | `economy_rules.kintsugi.mend_cost_fracs` | Decided (04_decisions D6) |
| `items.json` | `economy_rules.kintsugi.affix_pool` | Decided (04_decisions D6) |
| `items.json` | `items[category=gear,slot=weapon].weapon_hit_low_bonus/high_bonus` | Proposal (Q21) |
| `items.json` | `items[category=gear,slot=shield].max_hp_bonus` | Decided (04_decisions D5) |
| `items.json` | `items[category=gear].name` | TBD (placeholder display names) |
| `items.json` | `items[category=potion].sell_price` | TBD (floor(buy_price * 0.25) placeholder) |
| `items.json` | `items[item_scroll_checkpoint].buy_price` | Proposal (Q15) |
| `items.json` | `items[item_scroll_checkpoint].sell_price/max_stack` | TBD |
| `items.json` | `items[category=junk].name/sell_price` | Proposal (Q15/Q16) & TBD (fixed per-item values) |
| `items.json` | `items[item_leaf_01]` | Decided (04_decisions D8) |
| `loot.json` | `loot_tables[monster].gear_chance/rarity_weights` | Proposal (Q16) |
| `loot.json` | `loot_tables[monster].junk_chance` | Proposal (Q16: 15%) |
| `loot.json` | `loot_tables[chest].gear_chance` | Proposal (Q16: guaranteed 1 gear) |
| `loot.json` | `loot_tables[chest].large_potion_chance/rarity_weights` | TBD (starting placeholder) |
| `loot.json` | `loot_tables[boss].guaranteed_amber_plus_and_large_potion` | Proposal (Q16) |
| `loot.json` | `loot_tables[boss].amber_crimson_split` | TBD (75/25 & 60/40 starting placeholder) |
| `shrines.json` | `shrines[].id` | Decided (04_decisions D8) |
| `shrines.json` | `shrines[].name` | TBD (Open in design doc) |
| `shrines.json` | `shrines[].spawn_pos` | TBD (placeholder until Phase 5-6 scenes) |
| `shrines.json` | `shrines[].spawn_yaw_deg` | POC HEAD 104a2b3 (hero.gd spawn_yaw_deg = -135) |
| `shrines.json` | `shrines[].safe_radius_m` | TBD (starting placeholder) |
| `shrines.json` | `shrines[].services` | doc (Kintsugi & Checkpoint Scrolls at shrines; merchant at hub) |

---

## Changelog

- **2026-12-13 (R6-R7 fixes from `05_wave1_fixes_review.md`):** Hardened `validate_data.py` to verify `_provenance` coverage for every non-doc field (R6) and enforce all Decided D5-D9 values (skill shapes/timings, Kintsugi costs/affixes/rarities, Ch. 1 active slots & shield HP, currency `'coins'` & no fashion in loot, D1 clear reward `item_leaf_01` & 7 shrines/scenes; R7). Regenerated this README.
- **2026-12-13 (04_decisions D1-D10 applied):** Updated Boss 1 `clear_exp` to `975` (`D3`), `currency_name` to `"coins"` (`D7`), and provenance labels for `D3`, `D5`, `D6`, `D7`, `D8`, `D9`.
- **2026-12-13 (Wave 1 review fixes):** Added `world.json`; added top-level `_provenance` to every file and generated this README directly from `_provenance`; removed duplicate fields (`unlock_skill_id`, `unlock_gear_tier`, item `unlock_level`, `red_slam_iframe_window_s`, Gilded `affix_count`, shrine `unlocks_scene_id`); changed rings to `slot: "ring"`; added `hero_combat.block_chip_mult` and `economy_rules.gear_tier_unlock_levels`.
