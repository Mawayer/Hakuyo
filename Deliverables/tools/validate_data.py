"""Hardened validator for Hakuyo draft JSON tables (Task 8 + R6/R7 fixes).

Standard-library only. Run with:
    python -I Deliverables/tools/validate_data.py
Optional:
    python -I Deliverables/tools/validate_data.py --data-dir path/to/dir
    python -I Deliverables/tools/validate_data.py --write-readme
"""

from __future__ import annotations

import argparse
import json
import math
import re
import sys
from pathlib import Path

ID_RE = re.compile(r"^[a-z][a-z0-9_]*$")

VALID_PROVENANCE_PREFIXES = (
    "doc",
    "Proposal",
    "Decided (04_decisions D",
    "TBD",
    "POC HEAD 104a2b3",
)

EXPECTED_FILES = [
    "world.json",
    "levels.json",
    "skills.json",
    "monsters.json",
    "bosses.json",
    "status.json",
    "companions.json",
    "items.json",
    "loot.json",
    "shrines.json",
]

# Design doc authoritative invariants + Decided (04_decisions D1-D10) values:
EXPECTED_SCENES = {"area_hub", "area_1", "area_2", "area_3", "dungeon_1", "dungeon_2", "dungeon_3"}
EXPECTED_NPCS = {"npc_old_haru", "npc_shrine_maiden"}
EXPECTED_SHRINES = {
    "shrine_hub",
    "shrine_area_1",
    "shrine_dungeon_1",
    "shrine_area_2",
    "shrine_dungeon_2",
    "shrine_area_3",
    "shrine_dungeon_3",
}

EXPECTED_SKILLS = {
    # id: (unlock_level, damage_mult, mp_cost, cooldown_s)
    "skill_crescent": (1, 2.2, 9, 3.0),
    "skill_dash": (2, 2.6, 10, 5.0),
    "skill_whirlwind": (3, 1.8, 10, 6.0),
    "skill_shield_counter": (4, 2.0, 0, 4.0),
    "skill_aggro_call": (6, 0.0, 7, 12.0),
    "skill_ground_slam": (8, 3.0, 14, 8.0),
    "skill_burst": (9, 4.0, 18, 9.0),
}

# Decided (04_decisions D9) skill geometry, speed, timing & knockback:
EXPECTED_SKILL_D9 = {
    "skill_crescent": {"range_m": 6.0, "width_m": 1.2, "projectile_speed_mps": 14.0},
    "skill_dash": {"range_m": 3.6, "width_m": 1.0, "invulnerable_during": True},
    "skill_whirlwind": {"radius_m": 2.0},
    "skill_shield_counter": {
        "duration_s": 0.45,
        "arc_deg": 90.0,
        "range_m": 1.6,
        "requires_recent_block_s": 1.5,
        "status_id": "status_stun",
    },
    "skill_aggro_call": {"range_m": 10.0, "radius_m": 10.0},
    "skill_ground_slam": {"radius_m": 2.8, "status_id": "status_slow"},
    "skill_burst": {"windup_s": 0.35, "knockback_mps": 9.0, "radius_m": 2.6},
}

EXPECTED_TIERS = {
    # tier: (level, hp_min, hp_max, dmg_min, dmg_max, exp, coins)
    "A": (2, 25, 35, 3, 5, 1, 2),
    "B": (5, 50, 70, 6, 9, 2, 4),
    "C": (8, 100, 140, 10, 14, 3, 7),
}

EXPECTED_BOSSES = {
    # id: (rec_lvl, hp, swipe_min, swipe_max, red_slam, clear_exp, coins) — D3 sets Boss 1 clear_exp = 975
    "boss_dungeon_1": (4, 1800, 8, 12, 22, 975, 120),
    "boss_dungeon_2": (7, 3000, 11, 16, 30, 1000, 220),
    "boss_dungeon_3": (9, 4800, 13, 19, 34, 1250, 400),
}

EXPECTED_STATUSES = {
    # id: (duration_s, move_speed_mult, locks_actions, dot_pct, cleansable)
    "status_slow": (3.0, 0.60, False, 0.0, False),
    "status_stun": (1.5, 0.0, True, 0.0, False),
    "status_burn": (4.0, 1.0, False, 0.03, True),
}

EXPECTED_ITEM_PRICES = {
    "item_potion_small": (4, 10),
    "item_potion_medium": (10, 25),
    "item_potion_large": (20, 50),
    "item_bag_upgrade_1": (75, 0),
    "item_bag_upgrade_2": (150, 0),
    "item_bag_upgrade_3": (300, 0),
    "item_t1_weapon_sword": (60, 0),
    "item_t1_shield_buckler": (40, 0),
    "item_t1_helmet": (25, 0),
    "item_t2_weapon_sword": (200, 0),
    "item_t2_shield_buckler": (130, 0),
    "item_t2_helmet": (80, 0),
    "item_t3_weapon_sword": (600, 0),
    "item_t3_shield_buckler": (400, 0),
    "item_t3_helmet": (250, 0),
}

# Decided (04_decisions D5, D6, D7):
EXPECTED_CH1_SLOTS_D5 = ["weapon", "shield", "helmet", "chest", "boots", "ring_1"]
EXPECTED_SHIELD_HP_BY_TIER_D5 = {1: 1, 2: 3, 3: 5}
EXPECTED_RARITY_AFFIX_COUNTS_D6 = {"blank": 0, "verdant": 1, "amber": 2, "crimson": 3}
EXPECTED_KINTSUGI_MAX_MENDS_D6 = 3
EXPECTED_KINTSUGI_COSTS_D6 = [0.25, 0.50, 1.00]
EXPECTED_AFFIX_POOL_D6 = {
    "affix_max_hp": ("max_hp", 2),
    "affix_weapon_high": ("weapon_hit_high", 1),
    "affix_crit_rate": ("crit_chance", 0.03),
    "affix_potion_heal": ("potion_heal_bonus", 2),
    "affix_block_refill": ("block_refill_mult", 0.10),
}

# R6: Every non-doc field in every draft file must be covered in that file's `_provenance`
# (either exact path or via `[]` / selector wildcard). Removing any required entry fails validation.
REQUIRED_NON_DOC_PROVENANCE: dict[str, list[str]] = {
    "world.json": [
        "scenes[].id",
        "scenes[].name",
        "npcs[npc_shrine_maiden].name",
        "npcs[npc_old_haru].roles",
    ],
    "levels.json": [
        "progression.global_exp_mult",
        "hero_combat.block_drain_raw_mult",
        "hero_combat.block_chip_mult",
        "hero_combat.combo_damage_mults",
        "hero_combat.damage_roll_min",
        "levels[].weapon_hit_low_raw",
        "levels[].weapon_hit_high_raw",
    ],
    "skills.json": [
        "skills[skill_crescent].width_m",
        "skills[skill_crescent].projectile_speed_mps",
        "skills[skill_dash].width_m",
        "skills[skill_whirlwind].radius_m",
        "skills[skill_shield_counter].range_m",
        "skills[skill_shield_counter].arc_deg",
        "skills[skill_shield_counter].duration_s",
        "skills[skill_ground_slam].radius_m",
        "skills[skill_burst].windup_s",
        "skills[skill_burst].knockback_mps",
        "skills[].windup_s",
        "skills[].duration_s",
        "skills[].knockback_mps",
        "skills[].sfx_event",
    ],
    "monsters.json": [
        "pack_rules.attack_tokens_small_pack",
        "pack_rules.attack_tokens_default",
        "pack_rules.crowd_hitstop_cap_s",
        "pack_rules.spawn_immunity_s",
        "monsters[].turn_speed_deg",
        "monsters[].attack_range_m",
        "monsters[].attack_cooldown_s",
        "monsters[].lunge_time_s",
        "monsters[].knockback_mps",
        "monsters[].stagger_immunity_s",
        "monsters[role=caster].hp_min",
        "monsters[role=caster].hp_max",
        "monsters[role=summoner].summon_cooldown_s",
        "monsters[role=summoner].summon_max_alive",
        "monsters[role=summoner].summon_max_per_life",
        "monsters[role=minion].name",
        "monsters[role=minion].damage_min",
        "monsters[role=minion].damage_max",
        "monsters[role=minion].kill_exp",
        "monsters[role=elite].enabled",
    ],
    "bosses.json": [
        "bosses[].name",
        "bosses[].swipe_windup_s",
        "bosses[].swipe_recovery_s",
        "bosses[].red_slam_windup_s",
        "bosses[].red_slam_radius_m",
        "bosses[].red_slam_cooldown_s",
        "bosses[].stun_immune",
        "bosses[].stun_fallback_stagger_s",
        "bosses[].slow_effectiveness",
        "bosses[boss_dungeon_1].clear_exp",
        "bosses[boss_dungeon_1].clear_story_item_id",
    ],
    "status.json": [
        "statuses[].reapply_rule",
        "statuses[].boss_mult",
        "statuses[].icon_id",
    ],
    "companions.json": [
        "companions[comp_shrine_maiden].id",
        "companions[comp_shrine_maiden].name",
    ],
    "items.json": [
        "economy_rules.currency_name",
        "economy_rules.stat_slots_chapter1_active",
        "economy_rules.gear_sell_ratio",
        "economy_rules.rarities[].color_hex",
        "economy_rules.rarities[].affix_count",
        "economy_rules.kintsugi.mend_cost_fracs",
        "economy_rules.kintsugi.affix_pool",
        "items[category=gear,slot=weapon].weapon_hit_low_bonus",
        "items[category=gear,slot=shield].max_hp_bonus",
        "items[category=gear].name",
        "items[category=potion].sell_price",
        "items[item_scroll_checkpoint].buy_price",
        "items[item_scroll_checkpoint].sell_price",
        "items[category=junk].sell_price",
        "items[item_leaf_01]",
    ],
    "loot.json": [
        "loot_tables[monster].gear_chance",
        "loot_tables[monster].junk_chance",
        "loot_tables[chest].gear_chance",
        "loot_tables[chest].large_potion_chance",
        "loot_tables[boss].guaranteed_amber_plus_and_large_potion",
        "loot_tables[boss].amber_crimson_split",
    ],
    "shrines.json": [
        "shrines[].id",
        "shrines[].name",
        "shrines[].spawn_pos",
        "shrines[].spawn_yaw_deg",
        "shrines[].safe_radius_m",
        "shrines[].services",
    ],
}


def round_half_up(value: float, step: int = 1) -> int:
    return int(math.floor(value / step + 0.5)) * step


def check_required(obj: dict, fields: list[str], context: str, errors: list[str]) -> bool:
    ok = True
    for f in fields:
        if f not in obj:
            errors.append(f"{context}: missing required field '{f}'")
            ok = False
    return ok


def _expand_provenance_keys(prov: dict[str, str]) -> set[str]:
    """Expand slash-grouped leaf keys like `a[x].f1/f2` into `a[x].f1` and `a[x].f2`."""
    expanded: set[str] = set()
    for raw_key in prov:
        if "." in raw_key:
            head, tail = raw_key.rsplit(".", 1)
            if "/" in tail:
                for part in tail.split("/"):
                    expanded.add(f"{head}.{part}")
                continue
        expanded.add(raw_key)
    return expanded


def _provenance_covers(expanded_keys: set[str], target: str) -> bool:
    """True if `target` is matched exactly, via `[]` wildcard, or by parent prefix."""
    if target in expanded_keys:
        return True
    # Replace `[selector]` with `[]` to allow wildcard coverage (e.g. `skills[].windup_s` covers `skills[skill_burst].windup_s`).
    wildcarded = re.sub(r"\[[^\]]+\]", "[]", target)
    if wildcarded in expanded_keys:
        return True
    # Parent object key (e.g. `items[item_leaf_01]` covers `items[item_leaf_01].name`).
    if "." in target:
        parent = target.rsplit(".", 1)[0]
        if parent in expanded_keys:
            return True
    return False


def check_provenance(fname: str, obj: dict, errors: list[str]) -> None:
    prov = obj.get("_provenance")
    if not isinstance(prov, dict) or not prov:
        errors.append(f"{fname}: missing or empty top-level '_provenance' map")
        return
    for key, val in prov.items():
        if not isinstance(val, str) or not val.startswith(VALID_PROVENANCE_PREFIXES):
            errors.append(
                f"{fname}: _provenance['{key}']='{val}' must start with one of {VALID_PROVENANCE_PREFIXES}"
            )
    expanded = _expand_provenance_keys(prov)
    for req_path in REQUIRED_NON_DOC_PROVENANCE.get(fname, []):
        if not _provenance_covers(expanded, req_path):
            errors.append(f"{fname}: missing '_provenance' entry covering non-doc field '{req_path}'")


def validate(data_dir: Path) -> tuple[list[str], dict[str, dict]]:
    errors: list[str] = []
    loaded: dict[str, dict] = {}

    # 1. Parse all JSON files & verify schema_version + _provenance coverage (R6)
    for fname in EXPECTED_FILES:
        fpath = data_dir / fname
        if not fpath.exists():
            errors.append(f"MISSING FILE: {fname}")
            continue
        try:
            obj = json.loads(fpath.read_text(encoding="utf-8"))
        except json.JSONDecodeError as exc:
            errors.append(f"JSON PARSE ERROR in {fname}: {exc}")
            continue
        if not isinstance(obj, dict):
            errors.append(f"{fname}: top-level JSON must be an object")
            continue
        if obj.get("schema_version") != 1:
            errors.append(f"{fname}: schema_version must be 1 (got {obj.get('schema_version')})")
        check_provenance(fname, obj, errors)
        loaded[fname] = obj

    if any(e.startswith(("MISSING FILE", "JSON PARSE ERROR")) for e in errors):
        return errors, loaded

    # 2. Global ID uniqueness & naming rules
    seen_ids: dict[str, str] = {}

    def register_id(id_val: object, prefixes: tuple[str, ...], source: str) -> str | None:
        if not isinstance(id_val, str) or not ID_RE.match(id_val):
            errors.append(f"{source}: invalid ID format '{id_val}'")
            return None
        if not any(id_val.startswith(p) for p in prefixes):
            errors.append(f"{source}: ID '{id_val}' must start with one of {prefixes}")
        if id_val in seen_ids:
            errors.append(f"{source}: duplicate global ID '{id_val}' (already in {seen_ids[id_val]})")
        else:
            seen_ids[id_val] = source
        return id_val

    scene_ids: set[str] = set()
    for idx, row in enumerate(loaded["world.json"].get("scenes", [])):
        if check_required(row, ["id", "kind", "tier", "name"], f"world.json:scenes[{idx}]", errors):
            rid = register_id(row["id"], ("area_", "dungeon_"), "world.json:scenes")
            if rid:
                scene_ids.add(rid)
    if scene_ids != EXPECTED_SCENES:
        errors.append(f"world.json: scenes {sorted(scene_ids)} != expected D8 {sorted(EXPECTED_SCENES)}")

    npc_ids: set[str] = set()
    for idx, row in enumerate(loaded["world.json"].get("npcs", [])):
        if check_required(row, ["id", "name", "home_scene_id", "roles"], f"world.json:npcs[{idx}]", errors):
            rid = register_id(row["id"], ("npc_",), "world.json:npcs")
            if rid:
                npc_ids.add(rid)
            if row["home_scene_id"] not in scene_ids:
                errors.append(f"world.json:npcs[{row['id']}]: unknown home_scene_id '{row['home_scene_id']}'")
    if not EXPECTED_NPCS.issubset(npc_ids):
        errors.append(f"world.json: missing required NPC IDs {sorted(EXPECTED_NPCS - npc_ids)}")

    skill_ids: set[str] = set()
    for idx, row in enumerate(loaded["skills.json"].get("skills", [])):
        if check_required(
            row,
            ["id", "name", "unlock_level", "damage_mult", "mp_cost", "cooldown_s", "delivery", "status_id"],
            f"skills.json:skills[{idx}]",
            errors,
        ):
            rid = register_id(row["id"], ("skill_",), "skills.json")
            if rid:
                skill_ids.add(rid)

    status_ids: set[str] = set()
    for idx, row in enumerate(loaded["status.json"].get("statuses", [])):
        if check_required(
            row,
            ["id", "name", "duration_s", "move_speed_mult", "locks_actions", "dot_max_hp_pct_per_sec", "cleansable_by_healer"],
            f"status.json:statuses[{idx}]",
            errors,
        ):
            rid = register_id(row["id"], ("status_",), "status.json")
            if rid:
                status_ids.add(rid)

    monster_ids: set[str] = set()
    for idx, row in enumerate(loaded["monsters.json"].get("monsters", [])):
        if check_required(
            row,
            ["id", "name", "enabled", "tier", "area_id", "role", "level", "hp_min", "hp_max", "damage_min", "damage_max", "kill_exp", "coin_amount", "coin_drop_chance", "loot_table_id", "summon_monster_id"],
            f"monsters.json:monsters[{idx}]",
            errors,
        ):
            rid = register_id(row["id"], ("mon_",), "monsters.json")
            if rid:
                monster_ids.add(rid)

    boss_ids: set[str] = set()
    for idx, row in enumerate(loaded["bosses.json"].get("bosses", [])):
        if check_required(
            row,
            ["id", "name", "dungeon_id", "recommended_level", "max_hp", "swipe_damage_min", "swipe_damage_max", "red_slam_damage", "clear_exp", "coin_reward", "loot_table_id", "clear_story_item_id"],
            f"bosses.json:bosses[{idx}]",
            errors,
        ):
            rid = register_id(row["id"], ("boss_",), "bosses.json")
            if rid:
                boss_ids.add(rid)

    comp_ids: set[str] = set()
    for idx, row in enumerate(loaded["companions.json"].get("companions", [])):
        if check_required(
            row,
            ["id", "npc_id", "role", "active_scenes", "small_heal_pct_max_hp", "small_heal_interval_s", "small_heal_trigger_below_pct", "big_heal_pct_max_hp", "big_heal_cooldown_s", "cleanse_status_ids"],
            f"companions.json:companions[{idx}]",
            errors,
        ):
            rid = register_id(row["id"], ("comp_",), "companions.json")
            if rid:
                comp_ids.add(rid)

    item_ids: set[str] = set()
    items_by_id: dict[str, dict] = {}
    for idx, row in enumerate(loaded["items.json"].get("items", [])):
        if check_required(
            row,
            ["id", "name", "category", "slot", "is_fashion", "gear_tier", "default_rarity", "buy_price", "sell_price", "max_stack", "takes_bag_slot", "max_hp_bonus", "heal_hp"],
            f"items.json:items[{idx}]",
            errors,
        ):
            rid = register_id(row["id"], ("item_",), "items.json")
            if rid:
                item_ids.add(rid)
                items_by_id[rid] = row
            if "unlock_level" in row:
                errors.append(f"items.json:{row.get('id')}: duplicate 'unlock_level' field (derive from economy_rules.gear_tier_unlock_levels)")

    affix_ids: set[str] = set()
    econ = loaded["items.json"].get("economy_rules", {})
    affix_actual: dict[str, tuple[str, float | int]] = {}
    for idx, affix in enumerate(econ.get("kintsugi", {}).get("affix_pool", [])):
        if check_required(affix, ["id", "stat", "value"], f"items.json:affix_pool[{idx}]", errors):
            rid = register_id(affix["id"], ("affix_",), "items.json:kintsugi.affix_pool")
            if rid:
                affix_ids.add(rid)
                affix_actual[rid] = (affix["stat"], affix["value"])

    loot_ids: set[str] = set()
    for idx, row in enumerate(loaded["loot.json"].get("loot_tables", [])):
        if check_required(row, ["id", "source_type", "entries"], f"loot.json:loot_tables[{idx}]", errors):
            rid = register_id(row["id"], ("loot_",), "loot.json")
            if rid:
                loot_ids.add(rid)

    shrine_ids: set[str] = set()
    for idx, row in enumerate(loaded["shrines.json"].get("shrines", [])):
        if check_required(row, ["id", "name", "scene_id", "spawn_pos", "services"], f"shrines.json:shrines[{idx}]", errors):
            rid = register_id(row["id"], ("shrine_",), "shrines.json")
            if rid:
                shrine_ids.add(rid)
            if "unlocks_scene_id" in row:
                errors.append(f"shrines.json:{row.get('id')}: remove 'unlocks_scene_id' (shrine restore is pure reward)")
    if shrine_ids != EXPECTED_SHRINES:
        errors.append(f"shrines.json: shrines {sorted(shrine_ids)} != expected D8 {sorted(EXPECTED_SHRINES)}")

    # 3. Validate levels.json arithmetic, derived columns, and hero_combat design values
    lv_doc = loaded["levels.json"]
    hc = lv_doc.get("hero_combat", {})
    if check_required(hc, ["mp_regen_per_sec", "mp_gain_per_hit", "block_gauge_hp_mult", "block_chip_mult", "combo_damage_mults", "crit_chance", "crit_multiplier"], "levels.json:hero_combat", errors):
        if hc["mp_regen_per_sec"] != 2.0 or hc["mp_gain_per_hit"] != 1.0:
            errors.append("levels.json: MP regen must be 2.0/s and +1.0/hit")
        if hc["block_gauge_hp_mult"] != 2.0 or hc["block_chip_mult"] != 0.20:
            errors.append("levels.json: block_gauge_hp_mult must be 2.0 and block_chip_mult 0.20")
        if hc["combo_damage_mults"] != [1.0, 1.2, 2.4]:
            errors.append(f"levels.json: combo_damage_mults={hc['combo_damage_mults']} != [1.0, 1.2, 2.4]")
        if hc["crit_chance"] != 0.15 or hc["crit_multiplier"] != 1.6:
            errors.append("levels.json: crit must be 0.15 / 1.6")

    levels = lv_doc.get("levels", [])
    hp_by_level: dict[int, int] = {}
    if len(levels) != 10:
        errors.append(f"levels.json: expected 10 levels, got {len(levels)}")
    cum = 0
    for idx, row in enumerate(levels, start=1):
        if not check_required(row, ["level", "exp_to_next", "exp_to_next_hundredths", "total_exp", "max_hp", "max_mp", "weapon_hit_low_raw", "weapon_hit_high_raw", "weapon_hit_low", "weapon_hit_high"], f"levels.json:L{idx}", errors):
            continue
        for forbidden in ("unlock_skill_id", "unlock_gear_tier"):
            if forbidden in row:
                errors.append(f"levels.json:L{idx}: duplicate field '{forbidden}' must be removed")
        if row["level"] != idx:
            errors.append(f"levels.json: row {idx} has level={row['level']}")
        expected_next = 0 if idx == 10 else round_half_up(800 * (1.18 ** (idx - 1)), 10)
        if row["exp_to_next"] != expected_next:
            errors.append(f"levels.json L{idx}: exp_to_next={row['exp_to_next']} != {expected_next}")
        if row["exp_to_next_hundredths"] != row["exp_to_next"] * 100:
            errors.append(f"levels.json L{idx}: exp_to_next_hundredths mismatch")
        if row["total_exp"] != cum:
            errors.append(f"levels.json L{idx}: total_exp={row['total_exp']} != {cum}")
        expected_hp = 50 + 8 * (idx - 1)
        expected_mp = 30 + 3 * (idx - 1)
        if row["max_hp"] != expected_hp or row["max_mp"] != expected_mp:
            errors.append(f"levels.json L{idx}: HP/MP mismatch (expected {expected_hp}/{expected_mp})")
        expected_lo_raw = round(3.0 + 0.55 * (idx - 1), 6)
        expected_hi_raw = round(7.0 + 0.90 * (idx - 1), 6)
        if abs(row["weapon_hit_low_raw"] - expected_lo_raw) > 1e-6 or abs(row["weapon_hit_high_raw"] - expected_hi_raw) > 1e-6:
            errors.append(f"levels.json L{idx}: raw weapon hit mismatch")
        if row["weapon_hit_low"] != round_half_up(row["weapon_hit_low_raw"], 1) or row["weapon_hit_high"] != round_half_up(row["weapon_hit_high_raw"], 1):
            errors.append(f"levels.json L{idx}: derived rounded weapon hit mismatch")
        hp_by_level[idx] = row["max_hp"]
        cum += row["exp_to_next"]
    if levels and levels[-1].get("total_exp") != 15260:
        errors.append(f"levels.json: L10 total_exp={levels[-1].get('total_exp')} != 15260")

    # 4. Validate skills.json references, design doc values & Decided D9 values (R7)
    skills = loaded["skills.json"].get("skills", [])
    if len(skills) != len(EXPECTED_SKILLS):
        errors.append(f"skills.json: expected {len(EXPECTED_SKILLS)} skills, got {len(skills)}")
    for s in skills:
        sid = s.get("id")
        if s.get("status_id") is not None and s["status_id"] not in status_ids:
            errors.append(f"skills.json {sid}: unknown status_id '{s['status_id']}'")
        if sid in EXPECTED_SKILLS:
            exp_lvl, exp_mult, exp_mp, exp_cd = EXPECTED_SKILLS[sid]
            if (s.get("unlock_level"), s.get("damage_mult"), s.get("mp_cost"), s.get("cooldown_s")) != (exp_lvl, exp_mult, exp_mp, exp_cd):
                errors.append(f"skills.json {sid}: design values mismatch (expected lvl={exp_lvl}, mult={exp_mult}, mp={exp_mp}, cd={exp_cd})")
        if sid in EXPECTED_SKILL_D9:
            for field, expected_val in EXPECTED_SKILL_D9[sid].items():
                if s.get(field) != expected_val:
                    errors.append(f"skills.json {sid}: Decided D9 '{field}'={s.get(field)} != {expected_val}")

    # 5. Validate status.json design values
    statuses = loaded["status.json"].get("statuses", [])
    if len(statuses) != len(EXPECTED_STATUSES):
        errors.append(f"status.json: expected {len(EXPECTED_STATUSES)} statuses, got {len(statuses)}")
    for st in statuses:
        sid = st.get("id")
        if sid in EXPECTED_STATUSES:
            actual = (st.get("duration_s"), st.get("move_speed_mult"), st.get("locks_actions"), st.get("dot_max_hp_pct_per_sec"), st.get("cleansable_by_healer"))
            if actual != EXPECTED_STATUSES[sid]:
                errors.append(f"status.json {sid}: design values {actual} != {EXPECTED_STATUSES[sid]}")

    # 6. Validate monsters.json references, tier design values & Q8 invariants
    for m in loaded["monsters.json"].get("monsters", []):
        mid = m.get("id")
        if "area_id" not in m or m["area_id"] not in scene_ids:
            errors.append(f"monsters.json {mid}: unknown or missing area_id '{m.get('area_id')}'")
        if "hp_min" in m and "hp_max" in m and (m["hp_min"] > m["hp_max"] or m["hp_min"] <= 0):
            errors.append(f"monsters.json {mid}: invalid HP range")
        if "damage_min" in m and "damage_max" in m and (m["damage_min"] > m["damage_max"] or m["damage_min"] < 0):
            errors.append(f"monsters.json {mid}: invalid damage range")
        if m.get("loot_table_id") is not None and m["loot_table_id"] not in loot_ids:
            errors.append(f"monsters.json {mid}: unknown loot_table_id '{m['loot_table_id']}'")
        if m.get("summon_monster_id") is not None and m["summon_monster_id"] not in monster_ids:
            errors.append(f"monsters.json {mid}: unknown summon_monster_id '{m['summon_monster_id']}'")
        tier = m.get("tier")
        role = m.get("role")
        if tier in EXPECTED_TIERS:
            t_lvl, t_hmin, t_hmax, t_dmin, t_dmax, t_exp, t_coins = EXPECTED_TIERS[tier]
            if m.get("level") != t_lvl:
                errors.append(f"monsters.json {mid}: level {m.get('level')} != tier {tier} level {t_lvl}")
            if role == "melee":
                if (m.get("hp_min"), m.get("hp_max"), m.get("damage_min"), m.get("damage_max"), m.get("kill_exp"), m.get("coin_amount")) != (t_hmin, t_hmax, t_dmin, t_dmax, t_exp, t_coins):
                    errors.append(f"monsters.json {mid}: Tier {tier} melee values do not match design doc")
            elif role == "caster":
                if m.get("hp_min") != round_half_up(t_hmin * 0.8) or m.get("hp_max") != round_half_up(t_hmax * 0.8):
                    errors.append(f"monsters.json {mid}: caster HP must be 80% of Tier {tier} melee")
                if not m.get("attack_blockable", False):
                    errors.append(f"monsters.json {mid}: caster bolt must be blockable (violet) in Chapter 1")
            elif role == "minion":
                if m.get("hp_min") != round_half_up(t_hmin * 0.4) or m.get("hp_max") != round_half_up(t_hmax * 0.4):
                    errors.append(f"monsters.json {mid}: minion HP must be 40% of Tier {tier} melee")
                if m.get("kill_exp") != 0 or m.get("coin_amount") != 0 or m.get("loot_table_id") is not None:
                    errors.append(f"monsters.json {mid}: minion must grant 0 EXP, 0 coins, null loot")

    # 7. Validate bosses.json design values, D3/D8 values, references & ~30% red slam invariant (R7)
    bosses = loaded["bosses.json"].get("bosses", [])
    if len(bosses) != len(EXPECTED_BOSSES):
        errors.append(f"bosses.json: expected {len(EXPECTED_BOSSES)} bosses, got {len(bosses)}")
    for b in bosses:
        bid = b.get("id")
        if "red_slam_iframe_window_s" in b:
            errors.append(f"bosses.json {bid}: duplicate 'red_slam_iframe_window_s' must be removed (compute from tuning)")
        if b.get("dungeon_id") not in scene_ids:
            errors.append(f"bosses.json {bid}: unknown dungeon_id '{b.get('dungeon_id')}'")
        if b.get("loot_table_id") not in loot_ids:
            errors.append(f"bosses.json {bid}: unknown loot_table_id '{b.get('loot_table_id')}'")
        if b.get("clear_story_item_id") is not None and b["clear_story_item_id"] not in item_ids:
            errors.append(f"bosses.json {bid}: unknown clear_story_item_id '{b['clear_story_item_id']}'")
        if bid == "boss_dungeon_1" and b.get("clear_story_item_id") != "item_leaf_01":
            errors.append(f"bosses.json {bid}: Decided D8 clear_story_item_id must be 'item_leaf_01' (got '{b.get('clear_story_item_id')}')")
        if bid in EXPECTED_BOSSES:
            actual = (b.get("recommended_level"), b.get("max_hp"), b.get("swipe_damage_min"), b.get("swipe_damage_max"), b.get("red_slam_damage"), b.get("clear_exp"), b.get("coin_reward"))
            if actual != EXPECTED_BOSSES[bid]:
                errors.append(f"bosses.json {bid}: design/D3 values {actual} != {EXPECTED_BOSSES[bid]}")
        rec_hp = hp_by_level.get(b.get("recommended_level"))
        if rec_hp and b.get("red_slam_damage"):
            ratio = b["red_slam_damage"] / rec_hp
            if not (0.27 <= ratio <= 0.33):
                errors.append(f"bosses.json {bid}: red slam {b['red_slam_damage']}/{rec_hp} ({ratio:.1%}) deviates from ~30% hero HP")

    # 8. Validate companions.json NPC, scene, status FKs & healer design values
    for c in loaded["companions.json"].get("companions", []):
        cid = c.get("id")
        if c.get("npc_id") not in npc_ids:
            errors.append(f"companions.json {cid}: unknown npc_id '{c.get('npc_id')}'")
        for sc in c.get("active_scenes", []):
            if sc not in scene_ids:
                errors.append(f"companions.json {cid}: unknown scene '{sc}'")
        for sid in c.get("cleanse_status_ids", []):
            if sid not in status_ids:
                errors.append(f"companions.json {cid}: unknown status '{sid}'")
        if cid == "comp_shrine_maiden":
            expected_healer = (0.12, 3.0, 0.70, 0.40, 20.0)
            actual_healer = (c.get("small_heal_pct_max_hp"), c.get("small_heal_interval_s"), c.get("small_heal_trigger_below_pct"), c.get("big_heal_pct_max_hp"), c.get("big_heal_cooldown_s"))
            if actual_healer != expected_healer:
                errors.append(f"companions.json {cid}: healer timings/percentages {actual_healer} != {expected_healer}")

    # 9. Validate items.json economy rules, D5/D6/D7 decided values, slots, rarities & design prices (R7)
    if econ.get("currency_name") != "coins":
        errors.append(f"items.json: Decided D7 currency_name must be 'coins' (got '{econ.get('currency_name')}')")
    if econ.get("stat_slots_chapter1_active") != EXPECTED_CH1_SLOTS_D5:
        errors.append(f"items.json: Decided D5 stat_slots_chapter1_active={econ.get('stat_slots_chapter1_active')} != {EXPECTED_CH1_SLOTS_D5}")
    if econ.get("gear_tier_unlock_levels") != [1, 4, 7]:
        errors.append("items.json: economy_rules.gear_tier_unlock_levels must be [1, 4, 7]")
    if econ.get("potion_shared_cooldown_s") != 10.0 or econ.get("potion_max_stack") != 100:
        errors.append("items.json: potion shared cooldown must be 10.0 s and stack 100")
    if econ.get("base_inventory_slots") != 20 or econ.get("bag_upgrade_slots_each") != 3 or econ.get("bag_upgrade_max") != 3:
        errors.append("items.json: inventory must start at 20 + 3x3 bags")

    kintsugi = econ.get("kintsugi", {})
    if kintsugi.get("max_mends") != EXPECTED_KINTSUGI_MAX_MENDS_D6:
        errors.append(f"items.json: Decided D6 kintsugi.max_mends={kintsugi.get('max_mends')} != {EXPECTED_KINTSUGI_MAX_MENDS_D6}")
    if kintsugi.get("mend_cost_fracs") != EXPECTED_KINTSUGI_COSTS_D6:
        errors.append(f"items.json: Decided D6 kintsugi.mend_cost_fracs={kintsugi.get('mend_cost_fracs')} != {EXPECTED_KINTSUGI_COSTS_D6}")
    if affix_actual != EXPECTED_AFFIX_POOL_D6:
        errors.append(f"items.json: Decided D6 kintsugi.affix_pool={affix_actual} != {EXPECTED_AFFIX_POOL_D6}")

    valid_item_slots = set(econ.get("slot_accepts", {}).values()) | set(econ.get("fashion_slots_all", []))
    valid_rarities: set[str] = set()
    for r in econ.get("rarities", []):
        rid = r.get("id")
        if rid:
            valid_rarities.add(rid)
        if rid == "gilded":
            if "affix_count" in r:
                errors.append("items.json: Decided D6 Gilded rarity must not carry fixed 'affix_count'")
        elif rid in EXPECTED_RARITY_AFFIX_COUNTS_D6:
            if r.get("affix_count") != EXPECTED_RARITY_AFFIX_COUNTS_D6[rid]:
                errors.append(f"items.json: Decided D6 rarity '{rid}' affix_count={r.get('affix_count')} != {EXPECTED_RARITY_AFFIX_COUNTS_D6[rid]}")

    for iid, it in items_by_id.items():
        if it.get("slot") is not None and it["slot"] not in valid_item_slots:
            errors.append(f"items.json {iid}: invalid item slot '{it['slot']}'")
        if it.get("default_rarity") not in valid_rarities:
            errors.append(f"items.json {iid}: invalid rarity '{it.get('default_rarity')}'")
        if it.get("max_stack", 0) < 1:
            errors.append(f"items.json {iid}: max_stack must be >= 1")
        if it.get("slot") == "shield" and it.get("gear_tier") in EXPECTED_SHIELD_HP_BY_TIER_D5:
            exp_hp = EXPECTED_SHIELD_HP_BY_TIER_D5[it["gear_tier"]]
            if it.get("max_hp_bonus") != exp_hp:
                errors.append(f"items.json {iid}: Decided D5 Tier {it['gear_tier']} shield max_hp_bonus={it.get('max_hp_bonus')} != {exp_hp}")
        if iid in EXPECTED_ITEM_PRICES:
            exp_price, exp_heal = EXPECTED_ITEM_PRICES[iid]
            if it.get("buy_price") != exp_price or it.get("heal_hp") != exp_heal:
                errors.append(f"items.json {iid}: price/heal ({it.get('buy_price')}, {it.get('heal_hp')}) != ({exp_price}, {exp_heal})")

    # 10. Validate loot.json references, probability sums & Decided D7 no-fashion rule (R7)
    for lt in loaded["loot.json"].get("loot_tables", []):
        lid = lt.get("id")
        for idx, entry in enumerate(lt.get("entries", [])):
            if not check_required(entry, ["chance", "item_ids", "qty_min", "qty_max", "rarity_weights"], f"loot.json:{lid}[{idx}]", errors):
                continue
            if not (0.0 <= entry["chance"] <= 1.0):
                errors.append(f"loot.json {lid}[{idx}]: chance out of range")
            for iid in entry["item_ids"]:
                if iid not in item_ids:
                    errors.append(f"loot.json {lid}[{idx}]: unknown item_id '{iid}'")
                else:
                    it = items_by_id[iid]
                    if it.get("is_fashion") or it.get("category") == "fashion":
                        errors.append(f"loot.json {lid}[{idx}]: Decided D7 forbids fashion item '{iid}' in loot tables")
            w_sum = sum(entry["rarity_weights"].values())
            if abs(w_sum - 1.0) > 1e-6:
                errors.append(f"loot.json {lid}[{idx}]: rarity_weights sum={w_sum} != 1.0")
            for rk in entry["rarity_weights"]:
                if rk not in valid_rarities:
                    errors.append(f"loot.json {lid}[{idx}]: unknown rarity '{rk}'")

    # 11. Validate shrines.json scene FKs
    for sh in loaded["shrines.json"].get("shrines", []):
        if sh.get("scene_id") not in scene_ids:
            errors.append(f"shrines.json {sh.get('id')}: unknown scene_id '{sh.get('scene_id')}'")

    return errors, loaded


def generate_readme(loaded: dict[str, dict]) -> str:
    lines = [
        "# Draft Data Tables (Task 8)",
        "",
        f"Ten draft JSON files matching `Deliverables/data_schema.md` (including `world.json`). Generated provenance index from each file's top-level `_provenance` map.",
        "",
        "Validate with:",
        "```",
        "python -I Deliverables/tools/validate_data.py",
        "```",
        "",
        "## Provenance Index (`Decided`, `Proposal`, `TBD`, `POC HEAD 104a2b3`)",
        "",
        "| File | Field / Scope | Provenance |",
        "| --- | --- | --- |",
    ]
    for fname in EXPECTED_FILES:
        prov = loaded[fname].get("_provenance", {})
        for key, source in prov.items():
            lines.append(f"| `{fname}` | `{key}` | {source} |")
    lines.append("")
    lines.append("---")
    lines.append("")
    lines.append("## Changelog")
    lines.append("")
    lines.append("- **2026-12-13 (R6-R7 fixes from `05_wave1_fixes_review.md`):** Hardened `validate_data.py` to verify `_provenance` coverage for every non-doc field (R6) and enforce all Decided D5-D9 values (skill shapes/timings, Kintsugi costs/affixes/rarities, Ch. 1 active slots & shield HP, currency `'coins'` & no fashion in loot, D1 clear reward `item_leaf_01` & 7 shrines/scenes; R7). Regenerated this README.")
    lines.append("- **2026-12-13 (04_decisions D1-D10 applied):** Updated Boss 1 `clear_exp` to `975` (`D3`), `currency_name` to `\"coins\"` (`D7`), and provenance labels for `D3`, `D5`, `D6`, `D7`, `D8`, `D9`.")
    lines.append("- **2026-12-13 (Wave 1 review fixes):** Added `world.json`; added top-level `_provenance` to every file and generated this README directly from `_provenance`; removed duplicate fields (`unlock_skill_id`, `unlock_gear_tier`, item `unlock_level`, `red_slam_iframe_window_s`, Gilded `affix_count`, shrine `unlocks_scene_id`); changed rings to `slot: \"ring\"`; added `hero_combat.block_chip_mult` and `economy_rules.gear_tier_unlock_levels`.")
    lines.append("")
    return "\n".join(lines)


def main() -> int:
    parser = argparse.ArgumentParser(description="Validate Hakuyo draft data JSON tables.")
    parser.add_argument(
        "--data-dir",
        type=Path,
        default=Path(__file__).resolve().parent.parent / "data_draft",
        help="Directory containing draft JSON files.",
    )
    parser.add_argument(
        "--write-readme",
        action="store_true",
        help="Regenerate data_draft/README.md from each file's _provenance map.",
    )
    args = parser.parse_args()
    errors, loaded = validate(args.data_dir)
    if errors:
        print(f"FAIL ({len(errors)} error(s)):")
        for err in errors:
            print(f"  - {err}")
        return 1
    if args.write_readme:
        readme_path = args.data_dir / "README.md"
        readme_path.write_text(generate_readme(loaded), encoding="utf-8")
    print(f"PASS: all {len(EXPECTED_FILES)} draft data files parsed, IDs unique, FKs, design/D3-D9 invariants, and _provenance coverage verified.")
    return 0


if __name__ == "__main__":
    sys.exit(main())
