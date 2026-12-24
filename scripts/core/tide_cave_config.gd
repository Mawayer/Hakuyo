class_name TideCaveConfig
extends RefCounted
## Loader, arena pack spawner, and run-time simulator for Tide Cave (Dungeon 1).
## Reads config/tide_cave.cfg (7 rooms, Dungeon Tier A+, Burn on Room 3-5 Casters).

const CFG_PATH := "res://config/tide_cave.cfg"
const MONSTER_SCENE := preload("res://scenes/monster.tscn")

var dungeon := {}
var archetypes := {}
var rooms: Array[Dictionary] = []


func _init() -> void:
	load_config()


func load_config() -> bool:
	var cf := ConfigFile.new()
	if cf.load(CFG_PATH) != OK:
		push_error("[TideCaveConfig] Could not load %s" % CFG_PATH)
		return false
	dungeon = _read_section(cf, "dungeon")
	archetypes.clear()
	for key in ["melee", "caster", "summoner", "shade", "elite"]:
		archetypes[key] = _read_section(cf, "archetype_" + key)
	rooms.clear()
	var n := int(dungeon.get("rooms", 7))
	for i in range(1, n + 1):
		var rd := _read_section(cf, "room_%d" % i)
		rd["index"] = i
		rooms.append(rd)
	return true


static func _read_section(cf: ConfigFile, sec: String) -> Dictionary:
	var d := {}
	if cf.has_section(sec):
		for k in cf.get_section_keys(sec):
			d[k] = cf.get_value(sec, k)
	return d


func room(index_1_based: int) -> Dictionary:
	if index_1_based < 1 or index_1_based > rooms.size():
		return {}
	return rooms[index_1_based - 1]


## Spawns one Tide Cave room pack into `parent` (arena testing / verification).
## Configures HP, damage, archetype, Burn (Rooms 3-5 Casters), D52 attack tokens, and no respawn.
## `spots`: where each one stands, in the pack's order; without them, in an arc round `center`.
func spawn_pack(parent: Node, room_index: int, pack_index := 0, arena_preset := true,
		center := Vector3(0.0, 0.0, -2.2), difficulty := "easy", spots: Array[Vector3] = []) -> Array[Monster]:
	var rd := room(room_index)
	var packs: Array = rd.get("packs", [])
	if pack_index < 0 or pack_index >= packs.size():
		return []
	var rules := difficulty_row(difficulty)
	var pack: Array = packs[pack_index]
	var tokens := int(rd.get("pack_tokens", 2))
	var burn_casters := bool(rd.get("burn_casters", false))
	var burn_dur := float(dungeon.get("burn_duration", 4.0))
	var burn_dps := float(dungeon.get("burn_dps_frac", 0.03))
	var out: Array[Monster] = []
	for i in pack.size():
		var kind_key := String(pack[i])
		var ad: Dictionary = archetypes.get(kind_key, archetypes.get("melee", {}))
		var m := MONSTER_SCENE.instantiate() as Monster
		var vis := m.get_node("Visual") as CharacterVisual
		vis.config_section = String(ad.get("config_section", "monster"))
		m.archetype = StringName(String(ad.get("archetype", "melee")))
		m.is_elite = bool(ad.get("is_elite", false))
		m.pack_attack_tokens = tokens
		set_rewards(m, difficulty)
		m.respawn_enabled = false
		m.applies_burn = burn_casters and m.archetype == &"caster"
		m.burn_duration = burn_dur
		m.burn_dps_frac = burn_dps
		m.set_meta("kind_label", String(ad.get("label", "Tide Cultist")))
		var ang := lerpf(-1.05, 1.05, float(i) / maxf(float(pack.size() - 1), 1.0))
		var rad := 1.8 if m.archetype in [&"caster", &"summoner"] else 1.15
		var pos := spots[i] if i < spots.size() else center + Vector3(sin(ang) * rad, 0.0, -cos(ang) * (rad * 0.6))
		m.position = Vector3(pos.x, 0.0, pos.z)  # before it joins, or it is felt for a tick at the parent's middle
		parent.add_child(m)
		var hp_val := float(ad.get("poc_hp", 140.0)) if arena_preset else float(ad.get("l4_hp", 95.0))
		var dmin := float(ad.get("poc_dmg_min", 13.0)) if arena_preset else float(ad.get("l4_dmg_min", 9.0))
		var dmax := float(ad.get("poc_dmg_max", 17.0)) if arena_preset else float(ad.get("l4_dmg_max", 12.0))
		m.max_hp = hp_val * rules.hp_mult
		m.hp = m.max_hp
		m.attack_damage_override = (dmin + dmax) * 0.5 * rules.damage_mult
		var sc := float(ad.get("scale", 1.0))
		if not is_equal_approx(sc, 1.0):
			m.visual.scale = Vector3.ONE * sc
		if ad.has("move_speed"):
			m.move_speed_override = float(ad.get("move_speed", 2.1))
		m.global_position = Vector3(pos.x, 0.0, pos.z)
		m.reset_physics_interpolation()
		if m.archetype == &"summoner":
			m.configure_summoner(
				parent,
				archetypes.get("shade", {}),
				arena_preset,
				int(ad.get("max_shades_alive", 2)),
				int(ad.get("max_shades_total", 4)),
				float(ad.get("summon_interval", 8.0)),
				int(ad.get("summon_batch", 2)),
				float(ad.get("summon_first_delay", 1.5)),
				float(ad.get("summon_cast_time", 1.0)),
				rules.hp_mult,
				rules.damage_mult
			)
		out.append(m)
	return out


## The cave's row of data/dungeons.json for "easy", "medium" or "hard".
static func difficulty_row(difficulty: String) -> Dictionary:
	return DataDB.table(&"dungeons").dungeons.tide_cave[difficulty]


## What this monster's death pays in the Tide Cave (data/dungeons.json): the difficulty's tier and
## EXP multiplier. spawn_pack gives the difficulty's HP and damage.
static func set_rewards(m: Monster, difficulty: String) -> void:
	var row := difficulty_row(difficulty)
	m.reward_tier = StringName(row.monster_tier)
	m.kill_exp_mult = float(row.kill_exp_mult)
	m.difficulty = difficulty


## Simulates a full 7-room Tide Cave clear from config/tide_cave.cfg + real class DPS & Shiori cadence.
## Returns combat_s, traversal_clean_s, traversal_first_s, total_clean_min, total_first_min,
## expected_tide_heals, expected_emergency_heals, expected_cleanses, and per_room details.
func simulate_run(role := Hero.Role.LANCER, arena_preset := false) -> Dictionary:
	# Effective pack DPS (45-50% uptime w/ AoE skills) and Boss 1 DPS (45% uptime w/ P2 +15% awakening)
	# with Q as it is since D192. In the story he comes at level 4 with his first weapon (D193).
	var scale_dmg := 1.0 if arena_preset else Game.growth_at(4)
	# the packs as the bot of tools/cave_run.gd fells them at a player's pace (D229)
	var pack_dps := (12.6 if role == Hero.Role.SWORDSMAN else 14.7) * scale_dmg
	var boss_dps := (20.9 if role == Hero.Role.SWORDSMAN else 20.2) * scale_dmg
	var combat_s := 0.0
	var traversal_s := 0.0
	var tide_heals := 0
	var emerg_heals := 0
	var cleanses := 0
	var per_room := []
	for rd in rooms:
		var r_combat := 0.0
		if bool(rd.get("is_boss_room", false)):
			var bhp := float(rd.get("boss_poc_hp", 2700.0)) if arena_preset else float(rd.get("boss_l4_hp", 4200.0))
			r_combat = bhp / maxf(boss_dps, 1.0)
			tide_heals += 8
			emerg_heals += 2
		elif not bool(rd.get("safe_checkpoint", false)):
			var packs: Array = rd.get("packs", [])
			var sum_cfg: Dictionary = archetypes.get("summoner", {})
			var sh_cfg: Dictionary = archetypes.get("shade", {})
			var sh_hp := float(sh_cfg.get("poc_hp", 60.0)) if arena_preset else float(sh_cfg.get("l4_hp", 40.0))
			var first_t := float(sum_cfg.get("summon_first_delay", 1.5)) + float(sum_cfg.get("summon_cast_time", 1.0))
			var step_t := float(sum_cfg.get("summon_interval", 8.0)) + float(sum_cfg.get("summon_cast_time", 1.0))
			var batch := int(sum_cfg.get("summon_batch", 2))
			var cap_total := int(sum_cfg.get("max_shades_total", 4))
			var cap_alive := int(sum_cfg.get("max_shades_alive", 2))
			for pack: Array in packs:
				var pack_hp := 0.0
				var summoners := 0
				for k in pack:
					var ks := String(k)
					var ad: Dictionary = archetypes.get(ks, {})
					pack_hp += float(ad.get("poc_hp", 140.0)) if arena_preset else float(ad.get("l4_hp", 95.0))
					if ks == "summoner":
						summoners += 1
				# Estimate Summoner lifetime (~65% of base pack duration) and add live-spawned Shades
				var base_cleave := 1.0 + 0.09 * float(maxi(pack.size() - 1, 0))
				var est_pack_t := pack_hp / maxf(pack_dps * base_cleave, 1.0)
				var live_shades := 0
				if summoners > 0:
					var sum_life := est_pack_t * 0.65
					var rites := 0
					if sum_life >= first_t:
						rites = 1 + int(floor((sum_life - first_t) / maxf(step_t, 0.5)))
					live_shades = summoners * mini(rites * batch, cap_total)
					pack_hp += float(live_shades) * sh_hp
				var peak_active := pack.size() + summoners * cap_alive
				var cleave := 1.0 + 0.09 * float(maxi(peak_active - 1, 0))
				r_combat += pack_hp / maxf(pack_dps * cleave, 1.0)
			var r_idx := int(rd.get("index", 1))
			if r_idx <= 2:
				tide_heals += 3
			else:
				tide_heals += maxi(7, int(round(r_combat / 6.0)))
				emerg_heals += 1
		var r_cleanses := int(rd.get("expected_cleanses", 0))
		cleanses += r_cleanses
		combat_s += r_combat
		traversal_s += float(rd.get("traversal_s", 0.0))
		per_room.append({"room": int(rd.get("index", 0)), "name": String(rd.get("name", "")), "combat_s": snappedf(r_combat, 0.1)})
	var trav_clean := float(dungeon.get("traversal_clean_s", traversal_s))
	var trav_first := float(dungeon.get("traversal_first_time_s", trav_clean + 120.0))
	return {
		"combat_s": snappedf(combat_s, 0.1),
		"traversal_clean_s": trav_clean,
		"traversal_first_s": trav_first,
		"total_clean_min": snappedf((combat_s + trav_clean) / 60.0, 0.2),
		"total_first_min": snappedf((combat_s + trav_first) / 60.0, 0.2),
		"tide_heals": tide_heals,
		"emergency_heals": emerg_heals,
		"cleanses": cleanses,
		"per_room": per_room,
	}
