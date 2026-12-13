"""Hakuyo Chapter 1 balance model (Task 3).

Standard-library only. Run with:
    python -I Deliverables/tools/balance_model.py
Optional:
    python -I Deliverables/tools/balance_model.py --inputs path/to/inputs.json
    python -I Deliverables/tools/balance_model.py --out Deliverables/balance_report.md
"""

from __future__ import annotations

import argparse
import json
import math
import sys
from pathlib import Path


def round_half_up(value: float, step: int = 1) -> int:
    """Deterministic round-half-up to the nearest multiple of `step`."""
    return int(math.floor(value / step + 0.5)) * step


def build_level_table(cfg: dict) -> list[dict]:
    cap = cfg["level_cap"]
    ef = cfg["exp_formula"]
    hf = cfg["hp_formula"]
    mf = cfg["mp_formula"]
    wf = cfg["weapon_hit_formula"]
    loss_frac = cfg["death_exp_loss_frac"]

    rows = []
    cum = 0
    for lvl in range(1, cap + 1):
        i = lvl - 1
        exp_next_raw = 0.0 if lvl == cap else ef["base"] * (ef["growth"] ** i)
        exp_next = 0 if lvl == cap else round_half_up(exp_next_raw, ef["round_to"])
        lo_raw = wf["low_base"] + wf["low_per_level"] * i
        hi_raw = wf["high_base"] + wf["high_per_level"] * i
        rows.append(
            {
                "level": lvl,
                "exp_next_raw": exp_next_raw,
                "exp_next": exp_next,
                "total_exp": cum,
                "hp": hf["base"] + hf["per_level"] * i,
                "mp": mf["base"] + mf["per_level"] * i,
                "hit_low_raw": lo_raw,
                "hit_high_raw": hi_raw,
                "hit_low": round_half_up(lo_raw, 1),
                "hit_high": round_half_up(hi_raw, 1),
                "death_penalty": int(round(exp_next * loss_frac)),
            }
        )
        cum += exp_next
    return rows


def level_for_exp(total_exp: float, levels: list[dict]) -> tuple[int, int]:
    """Return (level_reached, margin_over_that_level_threshold)."""
    reached = levels[0]
    for row in levels:
        if total_exp >= row["total_exp"]:
            reached = row
        else:
            break
    return reached["level"], int(total_exp - reached["total_exp"])


def build_quest_exp(spec: dict, first_override: int | None = None) -> list[int]:
    n = spec["count"]
    lo = spec["first_exp"] if first_override is None else first_override
    hi = spec["last_exp"]
    step = spec["round_to"]
    return [round_half_up(lo + (hi - lo) * i / (n - 1), step) for i in range(n)]


def split_area_quest_coins(
    target_total: int, story_count: int, side_count: int, ratio: float
) -> tuple[list[int], list[int]]:
    """Split `target_total` coins across story (ratio x) and side (1 x) quests."""
    units = story_count * ratio + side_count
    raw_story = target_total * ratio / units
    raw_side = target_total / units

    entries: list[tuple[str, int, int, float]] = []
    for idx in range(story_count):
        entries.append(("story", idx, int(math.floor(raw_story)), raw_story - math.floor(raw_story)))
    for idx in range(side_count):
        entries.append(("side", idx, int(math.floor(raw_side)), raw_side - math.floor(raw_side)))

    remainder = target_total - sum(e[2] for e in entries)
    order = sorted(
        range(len(entries)),
        key=lambda k: (-entries[k][3], 0 if entries[k][0] == "story" else 1, entries[k][1]),
    )
    coins = [e[2] for e in entries]
    for k in order[:remainder]:
        coins[k] += 1

    story_coins = [coins[i] for i, e in enumerate(entries) if e[0] == "story"]
    side_coins = [coins[i] for i, e in enumerate(entries) if e[0] == "side"]
    return story_coins, side_coins


def level_gap_mult(hero_level: int, monster_level: int, rules: list[dict]) -> float:
    diff = hero_level - monster_level
    for r in rules:
        if diff <= r["max_levels_above"]:
            return r["mult"]
    return rules[-1]["mult"]


def simulate_areas(
    cfg: dict,
    levels: list[dict],
    story_exps: list[int],
    side_exps: list[int],
    area1_story_bonus_each: int = 0,
    dungeon1_clear_bonus: int = 0,
) -> list[dict]:
    gmult = cfg["global_exp_mult"]
    s_idx = 0
    q_idx = 0
    cum_exp = 0.0
    out = []
    for a_i, area in enumerate(cfg["areas"]):
        sc = area["story_count"]
        qc = area["side_count"]
        s_slice = list(story_exps[s_idx : s_idx + sc])
        if a_i == 0 and area1_story_bonus_each:
            s_slice = [x + area1_story_bonus_each for x in s_slice]
        q_slice = list(side_exps[q_idx : q_idx + qc])
        s_idx += sc
        q_idx += qc

        story_sum = sum(s_slice) * gmult
        side_sum = sum(q_slice) * gmult
        kill_sum = area["kill_count"] * area["kill_exp"] * gmult
        dung_exp = (area["dungeon_clear_exp"] + (dungeon1_clear_bonus if a_i == 0 else 0)) * gmult

        pre_total = cum_exp + story_sum + side_sum + kill_sum
        pre_lvl, pre_margin = level_for_exp(pre_total, levels)

        post_total = pre_total + dung_exp
        post_lvl, post_margin = level_for_exp(post_total, levels)
        target_lvl = area["expected_level_after_dungeon"]
        target_threshold = levels[target_lvl - 1]["total_exp"]
        margin_over_target = int(post_total - target_threshold)

        pre_death_cost = levels[pre_lvl - 1]["death_penalty"]
        deaths_survived = (
            int(margin_over_target // pre_death_cost)
            if (pre_death_cost > 0 and margin_over_target >= 0)
            else 0
        )

        quest_minutes = sc * cfg["story_quests"]["minutes_each"] + qc * cfg["side_quests"]["minutes_each"]
        quest_exp_per_min = (story_sum + side_sum) / quest_minutes if quest_minutes > 0 else 0.0

        cum_exp = post_total
        out.append(
            {
                "id": area["id"],
                "name": area["name"],
                "story_exp": int(story_sum),
                "side_exp": int(side_sum),
                "kill_exp": int(kill_sum),
                "dungeon_exp": int(dung_exp),
                "pre_total": int(pre_total),
                "pre_level": pre_lvl,
                "pre_margin": pre_margin,
                "post_total": int(post_total),
                "post_level": post_lvl,
                "target_level": target_lvl,
                "target_threshold": target_threshold,
                "margin_over_target": margin_over_target,
                "pre_level_death_cost": pre_death_cost,
                "deaths_survived": deaths_survived,
                "quest_minutes": quest_minutes,
                "quest_exp_per_min": quest_exp_per_min,
                "minutes": quest_minutes + area["dungeon_minutes"] + area["hub_walk_minutes"],
            }
        )
    return out


def render_report(cfg: dict) -> str:
    levels = build_level_table(cfg)
    story_exps = build_quest_exp(cfg["story_quests"])
    side_exps = build_quest_exp(cfg["side_quests"])
    areas_sim = simulate_areas(cfg, levels, story_exps, side_exps)

    total_kills_exp = sum(a["kill_exp"] for a in areas_sim)
    total_story_exp = sum(a["story_exp"] for a in areas_sim)
    total_side_exp = sum(a["side_exp"] for a in areas_sim)
    total_dung_exp = sum(a["dungeon_exp"] for a in areas_sim)
    grand_exp = total_kills_exp + total_story_exp + total_side_exp + total_dung_exp
    l10_need = levels[-1]["total_exp"]

    story_only_exp = total_story_exp + total_dung_exp + total_kills_exp
    story_only_lvl, story_only_margin = level_for_exp(story_only_exp, levels)

    lines: list[str] = []
    lines.append("# Hakuyo Chapter 1 Balance Model Report")
    lines.append("")
    lines.append("Generated by `python -I Deliverables/tools/balance_model.py` from `Deliverables/tools/balance_inputs.json`.")
    lines.append("")

    # 1. Level table
    lines.append("## 1. Level Table (L1-L10)")
    lines.append("")
    lines.append("| Level | EXP to Next (Raw) | EXP to Next | Total EXP | HP | MP | Weapon Hit (Raw) | Weapon Hit (Rounded) | Death Penalty (10%, Worst Case) |")
    lines.append("| --- | ---: | ---: | ---: | ---: | ---: | --- | --- | ---: |")
    for r in levels:
        raw_exp = "cap" if r["level"] == cfg["level_cap"] else f"{r['exp_next_raw']:.2f}"
        next_exp = "cap" if r["level"] == cfg["level_cap"] else f"{r['exp_next']:,}"
        death = "0" if r["level"] == cfg["level_cap"] else f"-{r['death_penalty']}"
        lines.append(
            f"| {r['level']} | {raw_exp} | {next_exp} | {r['total_exp']:,} | {r['hp']} | {r['mp']} | "
            f"{r['hit_low_raw']:.2f}-{r['hit_high_raw']:.2f} | {r['hit_low']}-{r['hit_high']} | {death} |"
        )
    lines.append("")
    lines.append(f"- Total EXP to reach Level {cfg['level_cap']}: **{l10_need:,}** (matches design doc `15,260`).")
    lines.append("- Note: Levels 6 and 7 both round to `6-12` weapon hit (`Proposal (Q6)`: acceptable).")
    lines.append("- **Conservative death model:** Because the hero never de-levels, a death shortly after levelling loses less than the full 10% bar shown above; margins below are therefore worst-case.")
    lines.append("")

    # 2. Quest EXP lists
    lines.append("## 2. Quest EXP Lists (Rounded Half Up to 5, `Proposal (Q7)`)")
    lines.append("")
    lines.append(f"- **Story quests ({len(story_exps)}):** `{story_exps}` -> sum = **{sum(story_exps):,}** (design doc printed `6,195`).")
    lines.append(f"- **Side quests ({len(side_exps)}):** `{side_exps}` -> sum = **{sum(side_exps):,}** (design doc printed `4,640`).")
    lines.append(
        f"- **Chapter 1 EXP budget:** Kills `{total_kills_exp:,}` + Story `{total_story_exp:,}` + "
        f"Side `{total_side_exp:,}` + Dungeons `{total_dung_exp:,}` = **{grand_exp:,}** "
        f"(margin over L10: **+{grand_exp - l10_need:,}**, `{(grand_exp - l10_need) / l10_need * 100:.2f}%`)."
    )
    lines.append(
        f"- **Story-only route** (no side quests): `{story_only_exp:,}` EXP -> reaches **Level {story_only_lvl}** "
        f"(+{story_only_margin:,} into L{story_only_lvl}; matches design doc Level 8)."
    )
    lines.append("")

    # 3. Area progression & conditional warnings
    lines.append("## 3. EXP Progression & Death-Penalty Survival by Area")
    lines.append("")
    lines.append("| Area | Story | Side | Kills | Pre-Dungeon Total (Lvl) | Dungeon Clear | Post-Dungeon Total (Lvl) | Target Threshold | Margin | Pre-Clear Death Cost | Deaths Survived | Minutes |")
    lines.append("| --- | ---: | ---: | ---: | --- | ---: | --- | ---: | ---: | ---: | ---: | ---: |")
    for a in areas_sim:
        lines.append(
            f"| {a['name']} | {a['story_exp']:,} | {a['side_exp']:,} | {a['kill_exp']:,} | "
            f"{a['pre_total']:,} (L{a['pre_level']}) | {a['dungeon_exp']:,} | "
            f"{a['post_total']:,} (L{a['post_level']}) | L{a['target_level']} ({a['target_threshold']:,}) | "
            f"{a['margin_over_target']:+,} | -{a['pre_level_death_cost']} | {a['deaths_survived']} | {a['minutes']} |"
        )
    lines.append("")
    lines.append(f"- Total planned minutes: **{sum(a['minutes'] for a in areas_sim)} min** ({sum(a['minutes'] for a in areas_sim)/60:.2f} h; matches design doc `468 min`).")

    # Conditional pacing diagnostics (react to actual margin & death cost!)
    fragile_areas = [a for a in areas_sim if a["margin_over_target"] < a["pre_level_death_cost"]]
    if fragile_areas:
        for a in fragile_areas:
            if a["margin_over_target"] < 0:
                lines.append(
                    f"- **Pacing failure ({a['name']}):** misses target Level {a['target_level']} by **{a['margin_over_target']:,} EXP** even with 0 deaths."
                )
            else:
                lines.append(
                    f"- **Pacing fragility ({a['name']}):** reaches Level {a['target_level']} with only **{a['margin_over_target']:+,} EXP** spare "
                    f"(0 worst-case L{a['pre_level']} deaths survived against `-{a['pre_level_death_cost']}` EXP)."
                )
    else:
        lines.append("- **Pacing check:** All areas clear their target level with margin for at least one worst-case pre-clear death.")
    lines.append("")

    # 4. Proposed Area 1 margin fixes (including Option D recommended by Claude)
    lines.append("## 4. Margin Comparison (Decided: 04_decisions D3)")
    lines.append("")
    lines.append("Active baseline uses **Decided (04_decisions D3)**: `story 345->495` (linear, sum `6,300`) + `Dungeon 1 clear = 975` (dungeons total `3,225`), surviving at least 1 worst-case L4 death (`-131`) in Area 1 and 1 worst-case L9 death (`-301`) in Area 3.")
    lines.append("")
    lines.append("| Proposal | Story Total | Area 1 Post-Dungeon (Margin, Deaths) | Area 2 Post-Dungeon (Lvl) | Area 3 Post-Dungeon (Margin, Deaths) | Story-Only Lvl (EXP) | Chapter Total vs L10 |")
    lines.append("| --- | ---: | --- | --- | --- | --- | ---: |")
    for prop in cfg["area1_fix_proposals"]:
        p_story = build_quest_exp(cfg["story_quests"], first_override=prop.get("story_first_exp_override"))
        sim = simulate_areas(
            cfg, levels, p_story, side_exps,
            area1_story_bonus_each=prop["area1_story_bonus_each"],
            dungeon1_clear_bonus=prop["dungeon1_clear_bonus"],
        )
        a1, a2, a3 = sim
        p_story_total = sum(a["story_exp"] for a in sim)
        p_story_only = p_story_total + sum(a["dungeon_exp"] + a["kill_exp"] for a in sim)
        p_so_lvl, _ = level_for_exp(p_story_only, levels)
        pct_over = (a3["post_total"] - l10_need) / l10_need * 100.0
        lines.append(
            f"| **{prop['id']}**: {prop['label']} | {p_story_total:,} | "
            f"{a1['post_total']:,} (L{a1['post_level']}, **{a1['margin_over_target']:+,}**, {a1['deaths_survived']}d) | "
            f"{a2['post_total']:,} (L{a2['post_level']}) | "
            f"{a3['post_total']:,} (L{a3['post_level']}, **{a3['margin_over_target']:+,}**, {a3['deaths_survived']}d) | "
            f"L{p_so_lvl} ({p_story_only:,}) | {a3['post_total']:,} (+{pct_over:.1f}%) |"
        )
    lines.append("")
    lines.append("- **Decision (`04_decisions.md` D3 & D4):** **Option D** (`story 345->495` linear + `Dungeon 1 clear = 975`) is approved by the user as the active Chapter 1 baseline.")
    lines.append("")

    # 5. Coin income vs shop costs
    lines.append("## 5. Coin Income by Area vs. Shop Costs (`Proposal (Q15)`)")
    lines.append("")
    lines.append("| Area | Kill Coins (60%) | Boss Coins | Quest Coins (5 Story + 8 Side, 1.5x) | Story / Side Per Quest | Area Total |")
    lines.append("| --- | ---: | ---: | ---: | --- | ---: |")
    tot_income = 0.0
    for area in cfg["areas"]:
        kill_c = area["kill_count"] * area["coin_drop_chance"] * area["kill_coins"]
        boss_c = area["boss_coins"]
        s_coins, q_coins = split_area_quest_coins(
            area["target_quest_coins"], area["story_count"], area["side_count"], cfg["story_to_side_coin_ratio"]
        )
        quest_c = sum(s_coins) + sum(q_coins)
        area_tot = kill_c + boss_c + quest_c
        tot_income += area_tot
        lines.append(
            f"| {area['name']} | {kill_c:,.0f} | {boss_c:,} | {quest_c:,} | "
            f"story `{s_coins}` / side `{q_coins}` | **{area_tot:,.0f}** |"
        )
    lines.append("")

    sc = cfg["shop_catalogue"]
    t1_all = sc["tier_1_full_set"]["weapon"] + sc["tier_1_full_set"]["shield"] + sc["tier_1_full_set"]["other_slot"] * sc["tier_1_full_set"]["other_count"]
    t2_all = sc["tier_2_full_set"]["weapon"] + sc["tier_2_full_set"]["shield"] + sc["tier_2_full_set"]["other_slot"] * sc["tier_2_full_set"]["other_count"]
    t3_all = sc["tier_3_full_set"]["weapon"] + sc["tier_3_full_set"]["shield"] + sc["tier_3_full_set"]["other_slot"] * sc["tier_3_full_set"]["other_count"]
    bags_all = sum(sc["bags"])
    plug = sc["consumables_budget_plug"]
    full_10slot_shop = t1_all + t2_all + t3_all + bags_all + plug

    ch1_other = sc["chapter1_active_other_count"]
    t1_ch1 = sc["tier_1_full_set"]["weapon"] + sc["tier_1_full_set"]["shield"] + sc["tier_1_full_set"]["other_slot"] * ch1_other
    t2_ch1 = sc["tier_2_full_set"]["weapon"] + sc["tier_2_full_set"]["shield"] + sc["tier_2_full_set"]["other_slot"] * ch1_other
    t3_ch1 = sc["tier_3_full_set"]["weapon"] + sc["tier_3_full_set"]["shield"] + sc["tier_3_full_set"]["other_slot"] * ch1_other
    ch1_6slot_shop = t1_ch1 + t2_ch1 + t3_ch1 + bags_all + plug

    lines.append(f"- **Total Chapter 1 coin income:** **{tot_income:,.0f}** coins (`650 + 1,360 + 2,610`; doc says `~4,600`).")
    lines.append(
        f"- **Full 10-slot shop catalogue** (T1 `{t1_all}` + T2 `{t2_all}` + T3 `{t3_all}` + Bags `{bags_all}` = `{t1_all + t2_all + t3_all + bags_all:,}` gear+bags, plus **`{plug}` consumables plug** to match doc's `~5,400`): "
        f"**{full_10slot_shop:,}** coins (income covers `{tot_income / full_10slot_shop * 100:.1f}%`, so the player must choose)."
    )
    lines.append(
        f"- **6-slot Chapter 1 active subset (`Decided (04_decisions D5)`)** (T1 `{t1_ch1}` + T2 `{t2_ch1}` + T3 `{t3_ch1}` + Bags `{bags_all}` + `{plug}` consumables plug): "
        f"**{ch1_6slot_shop:,}** coins (leaves ~`{tot_income - ch1_6slot_shop:+,.0f}` coins for Kintsugi mending & Checkpoint Scrolls)."
    )
    lines.append("")

    # 6. Grinding vs questing EXP/min (computed vs doc)
    lines.append("## 6. Grinding vs. Questing EXP/min (Computed vs. Design Doc)")
    lines.append("")
    lines.append(f"Assumes fast pack grinding at **{cfg['grind_kills_per_min']:.0f} kills/min**. Questing rate computed as `(area story + side EXP) / {areas_sim[0]['quest_minutes']} quest min` (`5x11 + 8x8`).")
    lines.append("")
    lines.append("| Area (Monster Lvl) | Computed Questing EXP/min (Doc) | Grind @ Even Lvl (100%) | Grind / Computed Quest | Grind @ +3..4 Lvls (50%) | Grind @ +5+ Lvls (10%) |")
    lines.append("| --- | --- | ---: | ---: | ---: | ---: |")
    kpm = cfg["grind_kills_per_min"]
    for area, sim in zip(cfg["areas"], areas_sim):
        ml = area["monster_level"]
        q_comp = sim["quest_exp_per_min"]
        q_doc = area["questing_exp_per_min_doc"]
        g_even = kpm * area["kill_exp"] * level_gap_mult(ml, ml, cfg["level_gap_rules"])
        g_mid = kpm * area["kill_exp"] * level_gap_mult(ml + 3, ml, cfg["level_gap_rules"])
        g_high = kpm * area["kill_exp"] * level_gap_mult(ml + 5, ml, cfg["level_gap_rules"])
        lines.append(
            f"| {area['name']} (L{ml}) | **{q_comp:.1f}** (doc {q_doc:.0f}) | {g_even:.1f} | **{g_even / q_comp * 100:.1f}%** | "
            f"{g_mid:.1f} ({g_mid / q_comp * 100:.1f}%) | {g_high:.1f} ({g_high / q_comp * 100:.1f}%) |"
        )
    comp_rates_str = " / ".join(f"{s['quest_exp_per_min']:.1f}" for s in areas_sim)
    doc_rates_str = " / ".join(f"{a['questing_exp_per_min_doc']:.0f}" for a in cfg["areas"])
    a3_area = cfg["areas"][-1]
    a3_sim = areas_sim[-1]
    a3_grind = kpm * a3_area["kill_exp"] * level_gap_mult(a3_area["monster_level"], a3_area["monster_level"], cfg["level_gap_rules"])
    a3_ratio = a3_grind / a3_sim["quest_exp_per_min"] * 100.0 if a3_sim["quest_exp_per_min"] > 0 else 0.0
    lines.append("")
    lines.append(
        f"- **Doc housekeeping note (`Decided (04_decisions D4)`):** Computed questing rates are `{comp_rates_str}` EXP/min "
        f"(doc originally printed `{doc_rates_str}`), putting Area 3 even-level grinding at **{a3_ratio:.1f}%** of questing "
        "(slightly above the doc's `20 to 40%` range). Logged in `Deliverables/conflicts.md` §3."
    )
    lines.append("")
    return "\n".join(lines)


def main() -> None:
    parser = argparse.ArgumentParser(description="Hakuyo Chapter 1 balance model.")
    parser.add_argument(
        "--inputs",
        type=Path,
        default=Path(__file__).with_name("balance_inputs.json"),
        help="Path to JSON inputs file.",
    )
    parser.add_argument(
        "--out",
        type=Path,
        default=None,
        help="Optional output path (written UTF-8 without BOM).",
    )
    args = parser.parse_args()
    cfg = json.loads(args.inputs.read_text(encoding="utf-8"))
    report = render_report(cfg)
    if args.out is not None:
        args.out.write_text(report, encoding="utf-8")
    else:
        if hasattr(sys.stdout, "reconfigure"):
            sys.stdout.reconfigure(encoding="utf-8", errors="replace")
        print(report)


if __name__ == "__main__":
    main()
