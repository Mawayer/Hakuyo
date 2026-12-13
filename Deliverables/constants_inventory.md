# Hard-Coded Constants Inventory (Task 4)

Audit of every gameplay, balance, AI, feel, UI, and input constant living in `scripts/` at **`HEAD 104a2b3` (Revision 4, 2026-12-13)** (read-only audit covering `hero.gd`, `monster.gd`, `fx.gd`, `sfx.gd`, `controls.gd`, `hud.gd`, `camera_rig.gd`, `game.gd`, `combat_math.gd`, `arena.gd`, plus `time_manager.gd` and `character_visual.gd`). Pure engine/maths constants (e.g. `PI`, `Vector3.UP`, `1e-9` epsilons) are excluded.

- **Destinations** match `Deliverables/data_schema.md` (updated for `03_wave1_review.md` §3c rulings, including `block_damage_mult` → `levels.hero_combat.block_chip_mult` and `monster_attack_duration/active_start` → `config/assets.cfg`). Any suggested new `tuning.tres` feel field not yet in `combat_tuning.gd` is marked *(new tuning field)*.

---

## Inventory Table (`HEAD 104a2b3`)

| File | Function | Line (`HEAD 104a2b3`) | Current Value | Meaning | Proposed Destination | Phase 1 Priority |
| --- | --- | --- | --- | --- | --- | --- |
| `scripts/actors/hero.gd` | class const | L26 | `RADIUS := 0.3` | Hero body collision & clamp radius (m) | `config/assets.cfg` `[hero] hurt_radius` or stays as code rule (must match `hero.tscn` capsule) | `later` |
| `scripts/actors/hero.gd` | class const | L27 | `CHEST_HEIGHT := 0.55` | Fallback contact/VFX height (m) | Stays as code fallback constant | `later` |
| `scripts/actors/hero.gd` | class const | L30 | `ATTACK_TURN_DEG := 2400.0` | Swing initial snap-turn speed (deg/s) | `config/tuning.tres`: `attack_turn_speed_deg` *(new tuning field)* | `later` |
| `scripts/actors/hero.gd` | class const | L32–33 | `GHOST_SEP_MAX := 2.5`, `GHOST_SEP_MIN := 0.6` | Post-roll enemy depenetration speed bounds (m/s) | Stays as code physics rule | `later` |
| `scripts/actors/hero.gd` | class var | L52–53 | `hp := 100.0`, `max_hp := 100.0` | Initial fallback HP before `_ready()` reads tuning | `data/levels.json`: `levels[0].max_hp` (`50` at L1) | `must` |
| `scripts/actors/hero.gd` | `_ready`, `_tick_attack`, `_land_hit`, `_spawn_slash` | L124, L467, L631, L651 | `for i in 3`, `i < 2`, `i == 2` | Hard-coded 3-hit combo length & finisher index | Derived from `data/levels.json`: `hero_combat.combo_damage_mults.size()` | `must` |
| `scripts/actors/hero.gd` | `_start_attack` | L400 | `- 0.03` | Lunge lead time before impact (s) | Stays as code rule (coupled to baked lunge timing) | `later` |
| `scripts/actors/hero.gd` | `_tick_attack` | L460 | `0.6` | Mid-swing aim-turn speed multiplier | `config/tuning.tres`: `attack_aim_turn_mult` *(new tuning field)* | `later` |
| `scripts/actors/hero.gd` | `_tick_dash` | L501, L505 | `0.35`, `0.5` | Post-roll recovery speed factor & exit carry speed factor | `config/tuning.tres`: `dash_recovery_speed_mult`, `dash_exit_speed_mult` *(new tuning fields)* | `later` |
| `scripts/actors/hero.gd` | `_tick_hurt` | L511 | `0.6` | Fraction of hurt duration before dash cancel opens | `config/tuning.tres`: `hurt_dash_cancel_frac` *(new tuning field)* | `later` |
| `scripts/actors/hero.gd` | `_blade_active` | L571 | `a0 - 0.03`, `a0 + 0.1` | Placeholder fallback active-hit window around impact (s) | Stays as code fallback rule tied to baked clips | `later` |
| `scripts/actors/hero.gd` | `_land_hit` | L627 | `_arr(&"damage", i)` | Reads fixed damage array from `tuning.tres` instead of weapon hit × multiplier | `data/levels.json`: `weapon_hit_low/high` × `hero_combat.combo_damage_mults[i]` | `must` |
| `scripts/actors/hero.gd` | `_land_hit` | L645 | `_combo_timer = 1.6` | Combo counter timeout window (s) | `config/tuning.tres`: `combo_reset_time` *(new tuning field)* | `later` |
| `scripts/actors/hero.gd` | `receive_hit` | L703 | `hit.damage * t.block_damage_mult` | Reads block chip damage from `tuning.tres` | `data/levels.json`: `hero_combat.block_chip_mult` (per Claude §3c ruling) | `must` |
| `scripts/actors/hero.gd` | `receive_hit` | L705 | `Fx.shake(0.15)` | Camera shake on blocked hit | `config/tuning.tres`: `block_shake` *(new tuning field)* | `later` |
| `scripts/actors/hero.gd` | `_die` | L753 | `0.3`, `1.2` | Hero death slow-motion scale & duration (s) | `config/tuning.tres`: `hero_death_slowmo_scale`, `hero_death_slowmo_time` *(new tuning fields)* | `later` |
| `scripts/actors/monster.gd` | class const | L23–24 | `RADIUS := 0.38`, `CHEST_HEIGHT := 0.5` | Monster body radius & fallback VFX height (m) | Per-archetype in `config/assets.cfg` / `data/monsters.json` (when bosses/variants differ) | `later` |
| `scripts/actors/monster.gd` | class var / `_ready` | L31–32, L67 | `hp := 160.0`, `Game.tuning.monster_max_hp` | Single global HP block shared by all monsters | `data/monsters.json`: `monsters[id].hp_min..hp_max` (rolled on spawn) | `must` |
| `scripts/actors/monster.gd` | `_tick_idle` | L248 | `200.0` | Idle facing turn speed toward hero (deg/s) | Stays as code rule (or `data/monsters.json`: `turn_speed_deg` scaled) | `later` |
| `scripts/actors/monster.gd` | `_tick_chase` | L262, L264 | `0.8`, `0.5` | Chase stop distance ratio (`attack_range * 0.8`) & chase accel factor (`acceleration * 0.5`) | Stays as AI code rule | `later` |
| `scripts/actors/monster.gd` | `_try_hit_hero` | L380 | `t.monster_damage` | Single global damage shared by all monsters | `data/monsters.json`: `monsters[id].damage_min..damage_max` (rolled per hit) | `must` |
| `scripts/actors/monster.gd` | `_try_hit_hero` | L395 | `-_attack_dir * 2.0` | Monster self-recoil knockback when hero blocks its swipe (m/s) | `config/tuning.tres`: `monster_blocked_recoil` *(new tuning field)* | `later` |
| `scripts/actors/monster.gd` | `_die` | L422 | `0.35`, `0.45` | Monster death slow-motion scale & duration (s) | `config/tuning.tres`: `monster_death_slowmo_scale`, `monster_death_slowmo_time` *(new tuning fields)* | `later` |
| `scripts/actors/monster.gd` | `_tick_dead` | L428, L430, L433 | `start := 0.45`, `/ 0.9`, `t.monster_respawn_delay` | Dissolve delay/duration (s) and single-monster 3 s respawn | Dissolve stays visual code rule; respawn moves to `data/monsters.json`: `pack_rules.respawn_delay_s` (`60.0`) | `must` (respawn) / `later` (dissolve) |
| `scripts/actors/monster.gd` | `respawn` | L451–455 | `arena_half_extent - 1.0`, 4 hard-coded corners | Flat square arena 4-corner respawn picker | Replaced by per-scene pack spawner nodes + `data/monsters.json:pack_rules` | `later` (Phase 3/5) |
| `scripts/actors/monster.gd` | `_apply_telegraph_shape` | L480, L481, L487 | `0.38`, `+ 0.25`, `300.0` | Rim radius pad (`hand 0.12 + hero 0.26`), quad margin, max arc clamp | Compute `hand_r + hero_r` dynamically from `assets.cfg` | `later` |
| `scripts/core/fx.gd` | class const | L12–17 | `SLASH_POOL := 10`, `RING_POOL := 8`, `SPARK_POOL := 6`, `SPARKS_PER_BURST := 24`, `NUMBER_POOL := 14` | Pre-allocated VFX pool sizes (starvation risk in 3–6 monster packs) | Stays as engine budget constants in `fx.gd` (review in Phase 3 pack benchmark) | `later` (Phase 3) |
| `scripts/core/fx.gd` | class const | L19–23 | `COLOR_RED`, `COLOR_VIOLET`, `COLOR_FINISHER`, `COLOR_GOLD`, `COLOR_WHITE` | Combat VFX palette (must also support high-contrast mode) | Stays in `fx.gd` / shader theme, overridden by `data/settings.json:high_contrast_telegraphs` | `later` (Phase 2/4) |
| `scripts/core/fx.gd` | `hit_feel` | L310, L313 | `0.03` timescale, `0.035` / `0.02` zoom punch | Hit-stop time scale & finisher/crit camera zoom punch | `config/tuning.tres`: `hitstop_time_scale`, `zoom_punch_finisher`, `zoom_punch_crit` *(new tuning fields)*; crowd cap → `data/monsters.json:pack_rules.crowd_hitstop_cap_s` | `later` (Phase 3 for cap) |
| `scripts/core/sfx.gd` | class const | L8–15, L30 | `POOL := 14`, `EVENTS` (12 names), `VOLUME` trims (`-6/-4/-3 dB`), bus `-4.0 dB` | Hard-coded sound event registry, per-event trims, default SFX bus dB | `EVENTS` / `VOLUME` → `config/assets.cfg` `[sfx]` section; bus dB → `data/settings.json:audio_bus_db` | `later` (Phase 3/4) |
| `scripts/core/controls.gd` | class const | L6–19, L26 | `KEYS` (7 actions), `MOUSE` (2 actions), deadzone `0.2` | Hard-coded physical keybindings; missing `skill_1..3`, `interact`, `potion` | `data/settings.json:default_keybinds` + user overrides in `user://settings.cfg` | `must` (Phase 1 command layer) |
| `scripts/ui/hud.gd` | `_ready` | L69 | `mname.text = "Hooded Cultist"` | Hard-coded enemy nameplate string | `data/monsters.json:monsters[id].name` / `data/bosses.json:bosses[id].name` | `must` |
| `scripts/ui/hud.gd` | `_bind` | L131 | `get_first_node_in_group("enemy")` | Single-monster HUD binding assumption | Replaced by targeted/damaged enemy signal from combat core | `later` (Phase 3) |
| `scripts/ui/hud.gd` | `_process` / `Bar` | L156–157, L196, L207 | Death fade `0.9 s / 0.5 s`, ghost hold `0.45 s`, drain `0.9/s` | HUD animation feel timings | Stays as UI code constants | `later` |
| `scripts/ui/hud.gd` | `_ready` | L33–118 | Fixed 1920×1080 pixel coordinates & font sizes (`24`, `26`, `56`, `64`) | Static layout & unscaled font sizes | Font sizes scaled by `data/settings.json:text_size_pct` (`100/125/150%`); layout stays in UI scene/code | `later` (Phase 4) |
| `scripts/core/camera_rig.gd` | class const / `_process` | L27, L112, L117 | `SETTINGS := "user://settings.cfg"`, punch decay `0.25`, zoom lerp `12.0` | Settings path & camera easing rates | `SETTINGS` centralized in `Settings` / `Game` using `data/settings.json`; easing stays as code rule | `later` |
| `scripts/core/camera_rig.gd` | `_unhandled_input` | L84–96 | Mouse wheel / `=` / `-` always active | Live gameplay zoom (conflicts with fixed camera design) | Gated by `data/settings.json:camera_zoom_enabled_in_gameplay` (`false` in gameplay, `Decided (04_decisions D1)`) | `later` |
| `scripts/core/game.gd` | class var | L20 | `var quality := Quality.MEDIUM` | Always boots in Medium regardless of GPU | `data/settings.json:quality_default_mode = "auto_gpu"` (`Proposal (Q20)`) | `later` (Phase 4) |
| `scripts/core/game.gd` | `_unhandled_input` | L184–190 | `KEY_Q` unarmed toggle; `[` / `]` `±0.1 m/s` clamped `1.0..6.0` | Quick-tune keys (committed at `104a2b3`) conflicting with `Q` skill slot | Move unarmed to Movement Lab (`F1`) only (`Proposal (Q2)`); keep `[` / `]` debug-only | `must` (Phase 1 command split) |
| `scripts/actors/combat_math.gd` | `in_arc` | L20 | `+ atan2(target_radius, dist)` | Angular fairness widening for fallback arc check | Stays as pure combat-geometry code rule | `later` |
| `scripts/core/arena.gd` | class const / `rebuild` | L5–6, L29 | `WALL_THICKNESS := 1.0`, `WALL_HEIGHT := 3.0`, `Game.tuning.arena_half_extent` | POC flat square arena bounds & invisible walls | Stays in POC arena script; real areas/dungeons use authored scene collision | `later` (Phase 5) |
| `scripts/core/time_manager.gd` | class const | L7–9 | `PRIO_SLOWMO := 10`, `PRIO_HITSTOP := 20`, `PRIO_DEATH := 30` | Time-scale arbitration priority tiers | Stays as core engine rule | `later` |
| `scripts/actors/character_visual.gd` | class const / var | L54–59 | `UPPER_BODY_BONES`, `idle_fade_time := 0.25` | Combat jog upper-body bone filter & calm↔combat blend duration | Stays as animation rig constants (`assets.cfg` if per-rig later) | `later` |

---

## Summary of Schema Cross-Check

- **Matched cleanly to `Deliverables/data_schema.md`:** Hero HP, damage multipliers, crit, and **block chip (`hero_combat.block_chip_mult`)** (`data/levels.json`); monster HP/damage/AI/respawn/name (`data/monsters.json`); monster clip timings `monster_attack_duration/active_start` (`config/assets.cfg`); crowd hitstop cap (`data/monsters.json:pack_rules`); keybindings/GPU quality/text scale/zoom gate/audio bus (`data/settings.json`).
- **Optional new `tuning.tres` feel fields (`later` priority):** `attack_turn_speed_deg`, `attack_aim_turn_mult`, `dash_recovery_speed_mult`, `dash_exit_speed_mult`, `hurt_dash_cancel_frac`, `combo_reset_time`, `block_shake`, `hero_death_slowmo_scale/time`, `monster_blocked_recoil`, `monster_death_slowmo_scale/time`, `hitstop_time_scale`, `zoom_punch_finisher/crit`.
- All 87 exported fields of `scripts/core/combat_tuning.gd` (`HEAD 104a2b3`) are mapped individually in `Deliverables/data_schema.md` §4.

---

## Changelog

- **2026-12-13 (R4 relabel from `05_wave1_fixes_review.md`):** Updated `camera_rig.gd` gameplay zoom gate label to `Decided (04_decisions D1)`.
- **2026-12-13 (Wave 1 review fixes):** Re-verified and updated every `hero.gd` line number against `HEAD 104a2b3` (dropping stale `1bb491d` approximations); added missing `hero.gd:571` (`_blade_active` fallback window) and `hero.gd:703` (`block_damage_mult` → `levels.hero_combat.block_chip_mult` per §3c); fixed `combat_math.gd` path (`scripts/actors/combat_math.gd`).
