extends Node
## Headless automated checks for Shiori (AI follower healer), Guardian's Roar (R),
## and Tide Cave 7-room Tier A+ tuning (Deliverables/design/shiori-follower/design.md §6).
## Run with:
##   .\tools\godot.ps1 --headless --fixed-fps 60 --quit-after 18000 '--' --shiori-check
## Prints PASS/FAIL lines, simulated Tide Cave run times, and "[shiori] checks N failed M".

const ShioriScript := preload("res://scripts/actors/shiori_companion.gd")
const BossScript := preload("res://scripts/actors/boss_bell_warden.gd")
const TideCaveScript := preload("res://scripts/core/tide_cave_config.gd")
const MONSTER_SCENE := preload("res://scenes/monster.tscn")

var _checks := 0
var _fails := 0
var _extra_foes: Array[Monster] = []


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_run.call_deferred()


func _run() -> void:
	var t0 := Time.get_ticks_msec()
	await _ticks(12)
	var hero := get_tree().get_first_node_in_group("hero") as Hero
	var arena := get_tree().get_first_node_in_group("arena")
	var hud := get_tree().get_first_node_in_group("hud")
	if hero == null or arena == null:
		_check(false, "scene has hero and arena")
		_finish(t0)
		return
	# Disable real-time hit-stop so headless ticks stay deterministic at both 60 and 120 fps.
	for name in ["combo_hitstop", "sword_hitstop"]:
		Game.tuning.set(name, PackedFloat32Array([0.0, 0.0, 0.0]))
	Game.tuning.monster_hitstop = 0.0
	Game.mouse_facing = true
	hero.aim_override_on = true
	hero.god_mode = false

	# Freeze the default arena cultist away (far outside aggro range) while we run targeted tests.
	var base_cultist := get_tree().get_first_node_in_group("enemy") as Monster
	if base_cultist:
		base_cultist.passive = true
		base_cultist.state = Monster.State.IDLE
		base_cultist.threat.clear()
		base_cultist.global_position = Vector3(4.2, 0.0, -4.2)
		base_cultist.reset_physics_interpolation()

	var shiori: Variant = arena.set_shiori_enabled(true)
	await _ticks(6)
	await _spawn_and_hud_tests(arena, hero, shiori, hud)
	if shiori != null:
		await _movement_and_follow_tests(arena, hero, shiori)
		await _healing_and_cleanse_tests(hero, shiori)
		await _threat_and_boss_tests(arena, hero, shiori, base_cultist)
		await _blink_los_and_bark_tests(arena, hero, shiori)
		await _guardian_roar_tests(arena, hero, shiori, base_cultist)
		await _interrupt_and_reform_tests(arena, hero, shiori, base_cultist)
		await _tide_cave_tests(arena, hero, shiori, hud, base_cultist)
		await _summoner_shade_tests(arena, hero, shiori, base_cultist)
		await _bolt_and_skill_tag_tests(arena, hero)
		await _follow_fix_tests(arena, hero, shiori, base_cultist)
		await _leaf_tests(arena, hero, shiori, base_cultist)
		await _exit_and_reform_fx_tests(arena, hero, shiori, base_cultist)
		await _speech_line_tests(arena, hero, shiori, hud)
		await _launch_flag_tests(arena)
	await _cleanup_tests(arena, hud)
	_finish(t0)


# ================================================================ 1. spawn, clips & HUD
func _spawn_and_hud_tests(arena: Node, hero: Hero, shiori: Variant, hud: Node) -> void:
	_check(shiori != null and is_instance_valid(shiori) and shiori.is_in_group("shiori"),
			"arena.set_shiori_enabled(true) spawns Shiori in 'shiori' group")
	if shiori == null:
		return
	_check(shiori.visual != null and not shiori.visual.is_placeholder,
			"Shiori loads shrine_maiden.glb (not a placeholder capsule)")
	var ap: AnimationPlayer = shiori.visual.anim_player
	var clips_ok := ap != null
	var missing: Array[String] = []
	for cname: String in ["idle_float", "glide_follow", "cast_heal", "cast_cleanse"]:
		if ap == null or not ap.has_animation(cname):
			clips_ok = false
			missing.append(cname)
	_check(clips_ok, "Shiori has all 4 shrine_maiden clips (missing=%s)" % str(missing))
	_check(is_equal_approx(float(shiori.max_spirit), hero.max_hp) and is_equal_approx(float(shiori.spirit_hp), hero.max_hp),
			"Shiori Spirit bar equals hero.max_hp (%.1f / %.1f vs %.1f)" % [
				float(shiori.spirit_hp), float(shiori.max_spirit), hero.max_hp])
	if hud:
		hud._process(0.016)
		var frame: Control = hud._shiori_frame
		_check(frame != null and frame.visible, "HUD companion frame binds and shows when Shiori is active")
		var panel := get_tree().get_first_node_in_group("arena_stats_panel")
		if panel:
			panel.visible = true
			hud._process(0.016)
			_check(not frame.visible, "HUD companion frame hides while F3 stats panel is open")
			panel.visible = false
			hud._process(0.016)
			_check(frame.visible, "HUD companion frame returns when F3 stats panel closes")


# ================================================================ 2. follow, keep-out, catch-up, dash/switch
func _movement_and_follow_tests(arena: Node, hero: Hero, shiori: Variant) -> void:
	# Expand arena temporarily so keep-out and 15 m catch-up blink have clean room
	arena.half_extent_override = 10.0
	arena.rebuild()
	var bc := get_tree().get_first_node_in_group("enemy") as Monster
	if bc:
		bc.global_position = Vector3(9.0, 0.0, -9.0)
		bc.state = Monster.State.IDLE
		bc.threat.clear()
		bc.reset_physics_interpolation()
	hero.switch_class(Hero.Role.LANCER)
	hero.combat_time = 0.0
	hero.hp = hero.max_hp
	hero.global_position = Vector3(0.0, 0.0, 0.0)
	hero.reset_physics_interpolation()
	shiori.global_position = Vector3(0.0, 0.0, 5.5)
	shiori.reset_physics_interpolation()
	await _sec(4.5)  # she goes round him to the slot behind, wherever he faces
	var d_ooc := CombatMath.flat(shiori.global_position - hero.global_position).length()
	var hero_drift := CombatMath.flat(hero.global_position).length()
	_check(d_ooc >= 1.9 and d_ooc <= 3.2 and hero_drift < 0.05,
			"Shiori OOC follow settles in 2.0-3.0 m band without pushing hero (dist=%.2f m, hero_drift=%.3f m)" % [d_ooc, hero_drift])

	# Catch-up Spirit-blink beyond 12 m OOC
	hero.global_position = Vector3(-7.0, 0.0, -7.0)
	hero.reset_physics_interpolation()
	shiori.global_position = Vector3(7.0, 0.0, 7.0)
	shiori.reset_physics_interpolation()
	var d_before := CombatMath.flat(shiori.global_position - hero.global_position).length()
	await _ticks(6)
	var d_after := CombatMath.flat(shiori.global_position - hero.global_position).length()
	_check(d_before > 13.5 and d_after <= 3.6,
			"Shiori Spirit-blinks when >12 m behind (before=%.2f m -> after=%.2f m)" % [d_before, d_after])

	# Enemy keep-out (>= 3.4 m from active melee threat)
	hero.global_position = Vector3(0.0, 0.0, 0.0)
	hero.reset_physics_interpolation()
	shiori.global_position = Vector3(0.0, 0.0, 1.4)
	shiori.reset_physics_interpolation()
	var threat := _spawn_temp_foe(Vector3(0.0, 0.0, 0.2), false)
	threat.passive = true  # keeps monster in place while flagged in combat via threat
	threat.add_threat(hero, 20.0)
	await _sec(2.2)
	var d_enemy := CombatMath.flat(shiori.global_position - threat.global_position).length()
	_check(d_enemy >= 2.5, "Shiori kites outside enemy keep-out distance (dist=%.2f m, target 2.8 m)" % d_enemy)
	_clear_temp_foes()

	# Class switch 1/2/3 mid-cast: active heal completes without resetting cooldowns
	hero.global_position = Vector3(0.0, 0.0, 0.0)
	shiori.global_position = Vector3(0.0, 0.0, 2.8)
	shiori.reset_physics_interpolation()
	_reset_shiori_cds(shiori)
	hero.hp = hero.max_hp * 0.58
	await _sec(0.15)
	var started_cast: bool = bool(shiori.is_casting()) and shiori.cast_kind == &"tide"
	hero.switch_class(Hero.Role.FISTS)
	await _ticks(3)
	hero.switch_class(Hero.Role.SWORDSMAN)
	await _ticks(3)
	hero.switch_class(Hero.Role.LANCER)
	var still_casting: bool = bool(shiori.is_casting())
	await _sec(0.70)
	_check(started_cast and still_casting and hero.hp > hero.max_hp * 0.65,
			"Class switch 1/2/3 mid-cast preserves active Tide Mend and heals hero (hp=%.1f)" % hero.hp)

	arena.half_extent_override = 0.0
	arena.rebuild()


# ================================================================ 3. healing & cleanse priorities
func _healing_and_cleanse_tests(hero: Hero, shiori: Variant) -> void:
	var dt := 1.0 / float(Engine.physics_ticks_per_second)
	hero.switch_class(Hero.Role.LANCER)
	hero.global_position = Vector3(0.0, 0.0, 0.0)
	shiori.global_position = Vector3(0.0, 0.0, 2.8)
	shiori.reset_physics_interpolation()
	shiori.spirit_hp = shiori.max_spirit
	_reset_shiori_cds(shiori)
	hero.cleanse_burn()

	# >= 70% HP -> zero heals
	var c0: int = int(shiori.casts_tide) + int(shiori.casts_emergency)
	hero.hp = hero.max_hp * 0.72
	await _sec(1.5)
	var c1: int = int(shiori.casts_tide) + int(shiori.casts_emergency)
	_check(c1 == c0 and is_equal_approx(hero.hp, hero.max_hp * 0.72),
			"Shiori does not heal at >=70%% HP (hp=%.1f, casts=%d)" % [hero.hp, c1 - c0])

	# < 70% HP -> Tide Mend +12% max HP in 0.65 s, 3.0 s cadence from cast start
	hero.hp = hero.max_hp * 0.50
	var t_start_1 := -1
	var t_land_1 := -1
	var t_start_2 := -1
	var hp_after_1 := 0.0
	var max_ticks := roundi(4.2 / dt)
	var was_casting := false
	var landed := false
	for k in max_ticks:
		await _ticks(1)
		var casting: bool = bool(shiori.is_casting()) and shiori.cast_kind == &"tide"
		if casting and not was_casting:
			if t_start_1 < 0:
				t_start_1 = k
			elif t_start_2 < 0:
				t_start_2 = k
				break
		if not landed and hero.hp > hero.max_hp * 0.55:
			t_land_1 = k
			hp_after_1 = hero.hp
			landed = true
			hero.hp = hero.max_hp * 0.50  # keep below 70% to measure 3.0 s repeat
		was_casting = casting
	var cast_dur := float(t_land_1 - t_start_1) * dt
	var cadence := float(t_start_2 - t_start_1) * dt
	_check(absf(hp_after_1 - hero.max_hp * 0.62) < 0.05,
			"Tide Mend heals exact +12%% max HP (50.0 -> %.2f, expect 62.0)" % hp_after_1)
	_check(absf(cast_dur - 0.65) <= dt * 2.1,
			"Tide Mend cast completes in 0.65 s (got %.3f s)" % cast_dur)
	_check(absf(cadence - 3.0) <= 0.12,
			"Tide Mend repeats on 3.0 s cadence from cast start (got %.3f s)" % cadence)

	# Emergency Mend pre-empts Tide Mend when hero drops <= 35% HP (+40% in 0.45 s, 20 s CD)
	await _sec(0.8)
	_reset_shiori_cds(shiori)
	hero.hp = hero.max_hp * 0.60
	await _sec(0.15)
	var was_tide: bool = bool(shiori.is_casting()) and shiori.cast_kind == &"tide"
	hero.hp = hero.max_hp * 0.30
	await _ticks(2)
	var preempted: bool = bool(shiori.is_casting()) and shiori.cast_kind == &"emergency"
	var em_ticks := 0
	while bool(shiori.is_casting()) and em_ticks < roundi(1.0 / dt):
		await _ticks(1)
		em_ticks += 1
	var em_time := float(em_ticks + 2) * dt
	_check(was_tide and preempted, "Emergency Mend pre-empts active Tide Mend when hero <= 35%% HP")
	_check(absf(hero.hp - hero.max_hp * 0.70) < 0.05 and absf(em_time - 0.45) <= dt * 3.1,
			"Emergency Mend heals +40%% max HP in 0.45 s (30.0 -> %.2f in %.3f s)" % [hero.hp, em_time])
	_check(float(shiori.emergency_cd) > 19.0 and float(shiori.emergency_cd) <= 20.0,
			"Emergency Mend enters 20.0 s cooldown (got %.2f s)" % float(shiori.emergency_cd))
	var em_count_before: int = int(shiori.casts_emergency)
	hero.hp = hero.max_hp * 0.30
	await _sec(0.60)
	_check(int(shiori.casts_emergency) == em_count_before,
			"Emergency Mend does not double-fire while on 20 s cooldown")

	# Purify Cleanse priority: beats Tide Mend at 55% HP, loses to Emergency Mend at 30% HP
	await _sec(0.8)
	_reset_shiori_cds(shiori)
	hero.hp = hero.max_hp * 0.55
	hero.apply_burn(4.0, 0.03)
	await _ticks(2)
	var first_at_55: StringName = shiori.cast_kind
	await _sec(0.60)
	_check(first_at_55 == &"cleanse" and not hero.has_burn(),
			"Purify Cleanse beats Tide Mend when hero >35%% HP and Burning (cast=%s, burn=%s)" % [String(first_at_55), str(hero.has_burn())])

	_reset_shiori_cds(shiori)
	hero.hp = hero.max_hp * 0.30
	hero.apply_burn(4.0, 0.03)
	await _ticks(2)
	var first_at_30: StringName = shiori.cast_kind
	await _sec(1.15)
	_check(first_at_30 == &"emergency" and not hero.has_burn(),
			"Emergency Mend beats Purify Cleanse at <=35%% HP, then Purify cleanses Burn (first=%s, burn=%s)" % [String(first_at_30), str(hero.has_burn())])

	# Spirit Knit self-heal when Shiori < 60% Spirit and hero >= 70% HP
	_reset_shiori_cds(shiori)
	hero.hp = hero.max_hp
	shiori.spirit_hp = shiori.max_spirit * 0.50
	await _ticks(2)
	var self_cast: StringName = shiori.cast_kind
	await _sec(0.75)
	_check(self_cast == &"self" and absf(float(shiori.spirit_hp) - float(shiori.max_spirit) * 0.68) < 0.05,
			"Spirit Knit restores +18%% Spirit when <60%% and hero safe (cast=%s, spirit=%.2f)" % [String(self_cast), float(shiori.spirit_hp)])


# ================================================================ 4. threat, cap, Boss 1 targeting
func _threat_and_boss_tests(arena: Node, hero: Hero, shiori: Variant, base_cultist: Monster) -> void:
	hero.switch_class(Hero.Role.LANCER)
	hero.hp = hero.max_hp
	shiori.spirit_hp = shiori.max_spirit
	_reset_shiori_cds(shiori)
	if base_cultist:
		base_cultist.clear_threat_for(shiori)
		base_cultist.threat.clear()
	hero.global_position = Vector3(0.0, 0.0, 0.0)
	shiori.global_position = Vector3(0.0, 0.0, 2.8)
	shiori.reset_physics_interpolation()

	# Spawn 4 monsters in active CHASE with high Shiori heal threat -> at most 2 may target Shiori simultaneously
	var foes: Array[Monster] = []
	for i in 4:
		var ang := TAU * float(i) / 4.0
		var m := _spawn_temp_foe(Vector3(cos(ang) * 2.5, 0.0, sin(ang) * 2.5), false)
		m.passive = false
		m.move_speed_override = 0.0
		m._attack_cd = 99.0
		m._set_state(Monster.State.CHASE)
		m.add_threat(hero, 5.0)
		m.add_threat(shiori, 80.0)
		foes.append(m)
	await _ticks(4)
	var on_shiori := 0
	for m in foes:
		if m.is_targeting_shiori():
			on_shiori += 1
	_check(on_shiori == Monster.MAX_SHIORI_ATTACKERS,
			"MAX_SHIORI_ATTACKERS cap holds at 2 with 4 high-threat enemies (got %d)" % on_shiori)

	# Hero damage flips a Shiori-targeting monster cleanly back to the hero (>1.25x hysteresis)
	var peeled_m: Monster = null
	for m in foes:
		if m.is_targeting_shiori():
			peeled_m = m
			break
	if peeled_m:
		var info := HitInfo.new()
		info.raw_damage = 120.0
		info.attacker = hero
		info.source_pos = hero.global_position
		info.kind = &"basic"
		peeled_m.hp = 500.0
		peeled_m.take_hit(info)
		await _ticks(2)
		_check(not peeled_m.is_targeting_shiori() and peeled_m.active_target() == hero,
				"Hero hit exceeding 1.25x threat flips monster off Shiori back to hero")
	_clear_temp_foes()

	# Boss 1: stays on hero despite high heal threat & never targets Shiori with Crimson Bell Slam
	var boss: Variant = arena.set_boss_mode(true)
	await _ticks(6)
	if boss != null:
		# Shiori starts at Astra's BossShiori anchor (1.28, 5.22 in the cave frame = (1.28, 7.22) here)
		var s_anchor: Vector3 = boss.shiori_entry_pos()
		var d_anchor := CombatMath.flat(shiori.global_position - Vector3(1.28, 0.0, 7.22)).length()
		_check(d_anchor < 0.35 and CombatMath.flat(s_anchor - Vector3(1.28, 0.0, 7.22)).length() < 0.05,
				"Boss entry places Shiori at Astra's BossShiori anchor (%.2f, %.2f), %.2f m off" % [
					shiori.global_position.x, shiori.global_position.z, d_anchor])
		boss.passive = true
		boss.add_threat(shiori, 500.0)
		await _sec(6.5)  # well past any "hero dealt no damage" window
		_check(boss.active_target() == hero and not boss.is_targeting_shiori(),
				"Boss 1 Bell Warden stays on hero despite high Shiori heal threat and 6.5 s without a hero hit")
		# Check boss faces hero (not Shiori off to the side) & Crimson Bell Slam exposes hazard ring around boss
		hero.global_position = Vector3(0.0, 0.0, 1.5)
		shiori.global_position = Vector3(1.8, 0.0, -0.4)
		boss.global_position = Vector3(0.0, 0.0, -1.5)
		hero.reset_physics_interpolation()
		shiori.reset_physics_interpolation()
		boss.reset_physics_interpolation()
		boss.force_move(&"crimson_bell_slam")
		await _ticks(2)
		var rings: Array = boss.active_hazard_rings()
		var slam_center: Vector3 = rings[0][0] if not rings.is_empty() else Vector3(999, 0, 999)
		var to_h := CombatMath.flat(hero.global_position - boss.global_position).normalized()
		var faces_hero: bool = (boss.forward() as Vector3).dot(to_h) > 0.90
		_check(faces_hero and not rings.is_empty() and CombatMath.flat(slam_center - boss.global_position).length() < 0.25,
				"Boss 1 Crimson Bell Slam stays on hero (not Shiori) and exposes 4.0 m hazard ring")
		var d_center_0 := CombatMath.flat(shiori.global_position - slam_center).length()
		await _sec(0.55)
		var d_center_1 := CombatMath.flat(shiori.global_position - slam_center).length()
		_check(d_center_1 > d_center_0 + 0.6,
				"Shiori steers outward from Boss 1 hazard ring (%.2f m -> %.2f m)" % [d_center_0, d_center_1])
	arena.set_boss_mode(false)
	await _ticks(6)
	if base_cultist:
		base_cultist.passive = true
		base_cultist.global_position = Vector3(3.5, 0.0, -3.5)
		base_cultist.reset_physics_interpolation()


# ================================================================ 4b. blink needs a blocked line in combat; two bark lines
func _blink_los_and_bark_tests(arena: Node, hero: Hero, shiori: Variant) -> void:
	arena.half_extent_override = 10.0
	arena.rebuild()
	hero.switch_class(Hero.Role.LANCER)
	hero.hp = hero.max_hp
	_clear_temp_foes()
	var far_hero := Vector3(-7.0, 0.0, -7.0)
	var far_shiori := Vector3(7.0, 0.0, 7.0)

	# Combat, clear line, > 13.5 m: she runs to you, she does not blink.
	hero.combat_time = 6.0
	hero.global_position = far_hero
	hero.reset_physics_interpolation()
	shiori.global_position = far_shiori
	shiori.reset_physics_interpolation()
	var blinks_0: int = int(shiori.blinks_count)
	await _ticks(6)
	var d_clear := CombatMath.flat(shiori.global_position - hero.global_position).length()
	_check(int(shiori.blinks_count) == blinks_0 and d_clear > 13.5,
			"In combat past 13.5 m with a clear line Shiori does not blink (blinks +%d, dist=%.2f m)" % [
				int(shiori.blinks_count) - blinks_0, d_clear])

	# Same spot with a wall between them: she blinks to within 3.6 m.
	var wall := StaticBody3D.new()
	wall.collision_layer = 1
	wall.collision_mask = 0
	var cs := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(0.5, 3.0, 12.0)
	cs.shape = box
	wall.add_child(cs)
	arena.add_child(wall)
	wall.global_position = Vector3(0.0, 1.5, 0.0)
	hero.combat_time = 6.0
	hero.global_position = far_hero
	hero.reset_physics_interpolation()
	shiori.global_position = far_shiori
	shiori.reset_physics_interpolation()
	await _ticks(8)
	var d_blocked := CombatMath.flat(shiori.global_position - hero.global_position).length()
	_check(int(shiori.blinks_count) == blinks_0 + 1 and d_blocked <= 3.6,
			"In combat past 13.5 m with a wall in the way Shiori blinks (blinks +%d, dist=%.2f m)" % [
				int(shiori.blinks_count) - blinks_0, d_blocked])
	wall.queue_free()
	hero.combat_time = 0.0
	await _ticks(2)

	# Emergency Mend and being hit each have two lines; repeats alternate.
	for trig in [&"emergency", &"hit"]:
		var lines: Array = ShioriScript.bark_lines(trig)
		shiori._bark_cds.clear()
		shiori._bark_next.clear()
		var got: Array = []
		for i in 3:
			shiori._bark_cds.clear()
			shiori.say(trig)
			got.append(String(shiori.last_bark))
		_check(lines.size() == 2 and got[0] == lines[0] and got[1] == lines[1] and got[2] == lines[0] and got[0] != got[1],
				"Shiori has two '%s' bark lines and alternates them (%s)" % [String(trig), " | ".join(got)])
	shiori._bark_cds.clear()
	shiori.last_bark = ""


# ================================================================ 5. Guardian's Roar (R)
func _guardian_roar_tests(arena: Node, hero: Hero, shiori: Variant, base_cultist: Monster) -> void:
	var dt := 1.0 / float(Engine.physics_ticks_per_second)
	arena.half_extent_override = 8.5
	arena.rebuild()
	hero.switch_class(Hero.Role.LANCER)
	hero.hp = hero.max_hp
	hero.r_cd = 0.0
	hero.global_position = Vector3(0.0, 0.0, 0.0)
	hero.facing_yaw = 0.0
	hero.rotation.y = 0.0
	hero.aim_override = Vector3.FORWARD
	hero.reset_physics_interpolation()
	shiori.global_position = Vector3(0.0, 0.0, 3.0)
	shiori.reset_physics_interpolation()
	shiori._bark_cds.clear()
	shiori.last_bark = ""
	if base_cultist:
		base_cultist.global_position = Vector3(7.5, 0.0, -7.5)
		base_cultist.reset_physics_interpolation()

	# 2 enemies inside 6.0 m (one front 2.5 m, one BEHIND 5.2 m), both targeting Shiori; 1 outside at 6.8 m
	var f_front := _spawn_temp_foe(Vector3(0.0, 0.0, -2.5), false)
	var f_back := _spawn_temp_foe(Vector3(0.0, 0.0, 5.2), false)
	var f_out := _spawn_temp_foe(Vector3(0.0, 0.0, -6.8), false)
	for m in [f_front, f_back, f_out]:
		m.passive = false
		m.move_speed_override = 0.0
		m._attack_cd = 99.0
		m._set_state(Monster.State.CHASE)
		m.hp = 500.0
		m.max_hp = 500.0
		m.add_threat(shiori, 80.0)
	await _ticks(3)
	var both_on_shiori := f_front.is_targeting_shiori() and f_back.is_targeting_shiori()
	var mp_before := hero.reserve.mp
	var hit_rec := [-1, 0.0]  # [hit_tick, hit_dmg] boxed so lambda mutates by reference
	var on_front_hit := func(info: HitInfo) -> void:
		if int(hit_rec[0]) < 0:
			hit_rec[0] = 0
			hit_rec[1] = info.damage
	f_front.damaged.connect(on_front_hit)

	Input.action_press("skill_r")
	await _ticks(2)
	Input.action_release("skill_r")
	var entered_roar := hero.state == Hero.State.ROAR and hero.visual.current_clip() == &"knight_roar"
	var roar_cd_ok := hero.r_cd > 9.5 and hero.r_cd <= 10.05
	var mp_cost_zero := is_equal_approx(hero.reserve.mp, mp_before)
	var tick_idx := 2
	for k in roundi(0.65 / dt):
		await _ticks(1)
		tick_idx += 1
		if int(hit_rec[0]) == 0:
			hit_rec[0] = tick_idx
	f_front.damaged.disconnect(on_front_hit)

	var hit_tick: int = int(hit_rec[0])
	var hit_dmg: float = float(hit_rec[1])
	var hit_time := float(hit_tick) * dt
	var expect_f13 := 13.0 / 60.0
	var expect_net := maxf(1.0, hero.attack_damages()[0] * float(Hero.FLOW_DEFAULTS.roar_power) - f_front.defense)
	_check(both_on_shiori and entered_roar and roar_cd_ok and mp_cost_zero,
			"Guardian's Roar starts knight_roar, 10 s CD, 0 MP (state=%d, clip=%s, cd=%.2f)" % [
				hero.state, String(hero.visual.current_clip()), hero.r_cd])
	_check(hit_tick > 0 and absf(hit_time - expect_f13) <= dt * 2.5,
			"Guardian's Roar damage lands on F13 (0.217 s; got %.3f s)" % hit_time)
	_check(absf(hit_dmg - expect_net) < 0.25,
			"Guardian's Roar deals 1.2x Thrust 1 damage (got %.2f net vs %.2f expected)" % [hit_dmg, expect_net])
	_check(f_front.hp < 500.0 and f_back.hp < 500.0 and is_equal_approx(f_out.hp, 500.0),
			"Guardian's Roar hits 360 deg within 6.0 m and misses at 6.8 m (front=%.1f, back=%.1f, out=%.1f)" % [
				f_front.hp, f_back.hp, f_out.hp])
	_check(f_front.taunt_target == hero and f_back.taunt_target == hero
			and f_front.taunt_time > 5.0 and f_back.taunt_time > 5.0
			and not f_front.is_targeting_shiori() and not f_back.is_targeting_shiori()
			and f_front.active_target() == hero and f_back.active_target() == hero,
			"Guardian's Roar taunts all enemies in 6 m for 6 s and peels them off Shiori (taunt=%.2f s)" % f_front.taunt_time)
	_check(shiori.last_bark == String(ShioriScript.BARKS[&"roar_peel"]),
			"Guardian's Roar peel triggers Shiori's roar_peel bark (got '%s')" % String(shiori.last_bark))

	# Resists interrupt (takes damage during ROAR, shout still fires)
	hero.r_cd = 0.0
	hero.hp = hero.max_hp
	f_front.hp = 500.0
	Input.action_press("skill_r")
	await _ticks(2)
	Input.action_release("skill_r")
	var inc := HitInfo.new()
	inc.raw_damage = 12.0
	inc.attacker = f_front
	inc.source_pos = f_front.global_position
	inc.kind = &"monster"
	hero.receive_hit(inc)
	var kept_roar := hero.state == Hero.State.ROAR and hero.hp < hero.max_hp
	await _sec(0.55)
	_check(kept_roar and f_front.hp < 500.0,
			"Guardian's Roar resists interrupt: hero takes damage but shout still lands")

	# R never speeds up (after Thrust 3 or after E Breakthrough, clip still starts at 0.0 s)
	hero.r_cd = 0.0
	hero._q_window = Game.tuning.q_fast_entry_window
	Input.action_press("skill_r")
	await _ticks(2)
	Input.action_release("skill_r")
	var r_t0 := hero.visual.current_time()
	_check(r_t0 < 0.06, "Guardian's Roar never speeds up or skips prep even while fast-entry is armed (t0=%.3f s)" % r_t0)
	await _sec(0.55)

	# Pike clearance during knight_roar (step across full 0.55 s clip)
	hero.visual.set_weapon_drawn(true)
	hero.visual.play(&"knight_roar", 0.0, 1.0)
	var min_clear := 999.0
	var roar_ticks := roundi(0.55 / dt)
	for _fi in roar_ticks:
		await _ticks(1)
		var b := hero.visual.blade_world()
		if b.size() >= 2:
			var a := b[0]
			var c := b[1]
			var body_lo := hero.global_position + Vector3(0.0, 0.28, 0.0)
			var body_hi := hero.global_position + Vector3(0.0, 0.90, 0.0)
			var mid := a.lerp(c, 0.5)
			var closest_y := clampf(mid.y, body_lo.y, body_hi.y)
			var d_axis := CombatMath.flat(mid - Vector3(hero.global_position.x, closest_y, hero.global_position.z)).length()
			min_clear = minf(min_clear, d_axis)
	_check(min_clear >= 0.14, "Guardian's Roar pike blade clears body capsule (min_dist=%.3f m)" % min_clear)
	hero.visual.locomote(0.0, 1.0, 0.0)

	_clear_temp_foes()
	arena.half_extent_override = 0.0
	arena.rebuild()


# ================================================================ 6. hit interrupt, 12 s reform, room-clear refill
func _interrupt_and_reform_tests(arena: Node, hero: Hero, shiori: Variant, base_cultist: Monster) -> void:
	hero.switch_class(Hero.Role.LANCER)
	hero.global_position = Vector3(0.0, 0.0, 0.0)
	shiori.global_position = Vector3(0.0, 0.0, 2.8)
	shiori.reset_physics_interpolation()
	shiori.spirit_hp = shiori.max_spirit
	_reset_shiori_cds(shiori)

	# Hit mid-cast -> interrupts without consuming cooldown + 1.0 s i-frames
	hero.hp = hero.max_hp * 0.55
	await _sec(0.15)
	var was_casting: bool = bool(shiori.is_casting()) and shiori.cast_kind == &"tide"
	var int_before: int = int(shiori.interrupts_count)
	var hit := HitInfo.new()
	hit.raw_damage = 25.0
	hit.source_pos = Vector3(0.0, 0.0, 2.0)
	hit.knock_dir = Vector3(0.0, 0.0, 1.0)
	hit.kind = &"monster"
	var res1: StringName = shiori.receive_hit(hit)
	var cd_restored: bool = float(shiori.tide_cd) <= 0.05
	var flinching: bool = int(shiori.state) == ShioriScript.State.FLINCH
	var sp_after: float = float(shiori.spirit_hp)
	await _sec(0.15)
	var hit2 := HitInfo.new()
	hit2.raw_damage = 25.0
	hit2.source_pos = Vector3(0.0, 0.0, 2.0)
	hit2.kind = &"monster"
	var res2: StringName = shiori.receive_hit(hit2)
	_check(was_casting and res1 == &"hit" and flinching and int(shiori.interrupts_count) == int_before + 1
			and cd_restored and res2 == &"evaded" and absf(sp_after - (float(shiori.max_spirit) - 24.0)) < 0.2,
			"Hit interrupts Shiori cast without consuming CD, flinches, grants 1 s i-frames (res1=%s, res2=%s, cd=%.2f, sp=%.1f)" % [
				String(res1), String(res2), float(shiori.tide_cd), sp_after])

	# 0 Spirit -> 12.0 s Reforming lockout, enemies snap back to hero, 0 heals during lockout
	await _sec(1.0)
	var ag := _spawn_temp_foe(Vector3(0.0, 0.0, 1.8), false)
	ag.passive = false
	ag.move_speed_override = 0.0
	ag._attack_cd = 99.0
	ag._set_state(Monster.State.CHASE)
	ag.add_threat(shiori, 100.0)
	await _ticks(2)
	var was_aggro := ag.is_targeting_shiori()
	var lethal := HitInfo.new()
	lethal.raw_damage = 500.0
	lethal.source_pos = ag.global_position
	lethal.kind = &"monster"
	shiori.receive_hit(lethal)
	await _ticks(2)
	var dispersed: bool = int(shiori.state) == ShioriScript.State.DISPERSED
	var reform_ok: bool = float(shiori.reform_left) > 11.5 and float(shiori.reform_left) <= 12.0
	var snapped_to_hero := not ag.is_targeting_shiori() and ag.active_target() == hero
	_check(was_aggro and dispersed and reform_ok and snapped_to_hero,
			"0 Spirit triggers 12 s Reforming lockout and snaps aggro back to hero (reform=%.2f s)" % float(shiori.reform_left))

	var heals_before: int = int(shiori.casts_tide) + int(shiori.casts_emergency)
	hero.hp = hero.max_hp * 0.30
	await _sec(3.5)
	var heals_mid: int = int(shiori.casts_tide) + int(shiori.casts_emergency)
	_check(heals_mid == heals_before and int(shiori.state) == ShioriScript.State.DISPERSED,
			"Shiori casts 0 heals during 12 s Reforming lockout")
	await _sec(8.8)
	_check(int(shiori.state) != ShioriScript.State.DISPERSED and is_equal_approx(float(shiori.spirit_hp), float(shiori.max_spirit)),
			"Shiori reforms at 100%% Spirit after 12 s (state=%d, spirit=%.1f)" % [int(shiori.state), float(shiori.spirit_hp)])
	_clear_temp_foes()

	# Instant Spirit refill on room clear (LOCKED §7 Q2)
	# Hide base cultist from "enemy" group briefly so only our room enemy counts
	var had_base := base_cultist != null and base_cultist.is_in_group("enemy")
	if had_base:
		base_cultist.remove_from_group("enemy")
	var room_foe := _spawn_temp_foe(Vector3(0.0, 0.0, -2.0), false)
	room_foe.passive = true
	room_foe.respawn_enabled = false
	room_foe.hp = 10.0
	var lethal2 := HitInfo.new()
	lethal2.raw_damage = 500.0
	lethal2.source_pos = room_foe.global_position
	lethal2.kind = &"monster"
	shiori.receive_hit(lethal2)
	await _ticks(2)
	var dispersed_before_clear: bool = int(shiori.state) == ShioriScript.State.DISPERSED
	var kill_hit := HitInfo.new()
	kill_hit.raw_damage = 50.0
	kill_hit.attacker = hero
	kill_hit.source_pos = hero.global_position
	kill_hit.kind = &"basic"
	room_foe.take_hit(kill_hit)
	await _ticks(4)
	_check(dispersed_before_clear and int(shiori.state) != ShioriScript.State.DISPERSED
			and is_equal_approx(float(shiori.spirit_hp), float(shiori.max_spirit)),
			"Room clear instantly refills Shiori Spirit and ends Reforming lockout (spirit=%.1f)" % float(shiori.spirit_hp))
	_clear_temp_foes()
	if had_base:
		base_cultist.add_to_group("enemy")


# ================================================================ 7. Tide Cave 7 rooms, Burn, HUD badge & run-time sim
func _tide_cave_tests(arena: Node, hero: Hero, shiori: Variant, hud: Node, base_cultist: Monster) -> void:
	var tc: Variant = TideCaveScript.new()
	var rooms: Array = tc.rooms
	_check(rooms.size() == 7, "Tide Cave defines all 7 rooms (got %d)" % rooms.size())
	var packs_ok := true
	var burn_rooms_ok := true
	for r: Dictionary in rooms:
		var idx: int = int(r["index"])
		if idx <= 5:
			var packs: Array = r.get("packs", [])
			if packs.is_empty():
				packs_ok = false
			for p: Array in packs:
				var sum_n := 0
				for k in p:
					if String(k) == "summoner":
						sum_n += 1
				var peak := p.size() + sum_n * 2
				if p.size() < 3 or p.size() > 6 or peak > 7:
					packs_ok = false
			var burn_flag := bool(r.get("burn_casters", false))
			if (idx >= 3 and idx <= 5) != burn_flag:
				burn_rooms_ok = false
		elif idx == 6:
			if not bool(r.get("safe_checkpoint", false)) or bool(r.get("burn_casters", false)):
				packs_ok = false
		else:
			if not bool(r.get("is_boss_room", false)) or not is_equal_approx(float(r.get("boss_poc_hp", 0.0)), 2700.0) or not is_equal_approx(float(r.get("boss_l4_hp", 0.0)), 1800.0):
				packs_ok = false
			if bool(r.get("burn_casters", false)):
				burn_rooms_ok = false
	_check(packs_ok, "Tide Cave Rooms 1-5 use 3-6 packs (<=7 peak w/ live Shades), Room 6 safe checkpoint, Room 7 locked Boss 1 (1,800 L4 / 2,700 POC)")
	_check(burn_rooms_ok, "Tide Cave Burn applies on Room 3-5 Casters only (not Rooms 1-2, 6, or Boss 1)")

	# End-to-end Room 3 Caster Burn -> Hero HUD burn badge -> Shiori Purify Cleanse
	hero.switch_class(Hero.Role.LANCER)
	hero.hp = hero.max_hp
	hero.cleanse_burn()
	hero.global_position = Vector3(0.0, 0.0, 0.0)
	hero.reset_physics_interpolation()
	shiori.global_position = Vector3(0.0, 0.0, 2.8)
	shiori.reset_physics_interpolation()
	shiori.spirit_hp = shiori.max_spirit
	_reset_shiori_cds(shiori)
	if hud:
		hud._process(0.016)
	var badge: Control = hud._burn_badge if hud else null
	var hidden_before := badge != null and not badge.visible
	var spawned: Array[Monster] = tc.spawn_pack(arena.get_parent(), 3, 0, true, Vector3(0.0, 0.0, -3.5))
	for m in spawned:
		m.passive = true
		_extra_foes.append(m)
	var caster: Monster = null
	for m in spawned:
		if m.archetype == &"caster" and m.applies_burn:
			caster = m
			break
	_check(caster != null and spawned.size() == 4,
			"Tide Cave Room 3 spawns 4-enemy Tier A+ pack including a Burn Caster (count=%d)" % spawned.size())
	if caster != null:
		caster.target = hero
		caster._fire_caster_bolt()
		await _ticks(2)
		var burned := hero.has_burn()
		if hud:
			hud._process(0.016)
		var shown_during := badge != null and badge.visible and float(badge.get("remaining")) > 3.0 and String(badge.get("badge_text")).ends_with("s")
		var badge_text_during := String(badge.get("badge_text")) if badge else ""
		await _sec(0.70)
		if hud:
			hud._process(0.016)
		var cleared_after := badge != null and not badge.visible and String(badge.get("badge_text")) == ""
		_check(burned and not hero.has_burn(),
				"Room 3 Caster bolt applies Burn (3%%/s x 4 s) and Shiori Purify cleanses it")
		_check(hidden_before and shown_during and cleared_after,
				"Hero HUD burn badge shows remaining time during Burn ('%s') and clears on Shiori cleanse" % badge_text_during)
	_clear_temp_foes()
	if base_cultist:
		base_cultist.passive = true

	# Simulated Tide Cave run times (Guardian & Duelist, campaign L4 scale)
	for pair: Array in [["guardian", Hero.Role.LANCER], ["duelist", Hero.Role.SWORDSMAN]]:
		var cls: String = pair[0]
		var role: Hero.Role = pair[1]
		var sim: Dictionary = tc.simulate_run(role, false)
		var clean_min: float = float(sim["total_clean_min"])
		var first_min: float = float(sim["total_first_min"])
		print("[shiori] Tide Cave sim (%s): combat=%.1f s, clean=%.2f min, first_time=%.2f min, tide=%d, emerg=%d, cleanses=%d" % [
			cls, float(sim["combat_s"]), clean_min, first_min,
			int(sim["tide_heals"]), int(sim["emergency_heals"]), int(sim["cleanses"])])
		for row: Dictionary in sim["per_room"]:
			print("  R%d %-20s combat=%.1fs" % [int(row["room"]), String(row["name"]), float(row["combat_s"])])
		_check(first_min >= 18.0 and first_min <= 21.0 and clean_min >= 15.0 and clean_min <= 18.5,
				"Tide Cave simulated run (%s) matches 18-21 min first-time / ~17 min clean target (clean=%.2f, first=%.2f)" % [
					cls, clean_min, first_min])


# ================================================================ 8. Live Summoner Shades (pooled, caps, Roar)
func _summoner_shade_tests(arena: Node, hero: Hero, shiori: Variant, base_cultist: Monster) -> void:
	var tc: Variant = TideCaveScript.new()
	arena.half_extent_override = 8.0
	arena.rebuild()
	hero.switch_class(Hero.Role.LANCER)
	hero.hp = hero.max_hp
	hero.r_cd = 0.0
	hero.global_position = Vector3(0.0, 0.0, 0.0)
	hero.facing_yaw = 0.0
	hero.rotation.y = 0.0
	hero.reset_physics_interpolation()
	shiori.global_position = Vector3(0.0, 0.0, 3.0)
	shiori.reset_physics_interpolation()
	shiori.spirit_hp = shiori.max_spirit
	_reset_shiori_cds(shiori)
	if base_cultist:
		base_cultist.passive = true
		base_cultist.state = Monster.State.IDLE
		base_cultist.threat.clear()
		base_cultist.global_position = Vector3(7.2, 0.0, -7.2)
		base_cultist.reset_physics_interpolation()

	# Spawn Room 4 Wave 2 (2 melee + 1 summoner + 1 caster; Shades are pooled dormant until combat)
	var pack: Array[Monster] = tc.spawn_pack(arena.get_parent(), 4, 1, true, Vector3(0.0, 0.0, -2.6))
	var summoner: Monster = null
	var extras: Array[Monster] = []
	for m in pack:
		_extra_foes.append(m)
		if m.archetype == &"summoner":
			summoner = m
		else:
			m.passive = false
			m.move_speed_override = 0.0
			m._attack_cd = 99.0
			m._set_state(Monster.State.CHASE)
			extras.append(m)
	_check(summoner != null and pack.size() == 4
			and summoner.pooled_shade_count() == 2 and summoner.alive_shade_count() == 0,
			"Room 4 W2 Summoner pre-pools 2 dormant Bound Shades (pack=%d, pool=%d, alive=%d)" % [
				pack.size(), summoner.pooled_shade_count() if summoner else -1,
				summoner.alive_shade_count() if summoner else -1])
	if summoner == null:
		_clear_temp_foes()
		arena.half_extent_override = 0.0
		arena.rebuild()
		return

	# Engage Summoner in CHASE (hold position & bolt CD so schedule is deterministic)
	summoner.passive = false
	summoner.move_speed_override = 0.0
	summoner._attack_cd = 99.0
	summoner._set_state(Monster.State.CHASE)
	# Before first_delay (1.5 s) + cast_time (1.0 s) = 2.5 s -> still 0 alive
	await _sec(1.4)
	_check(summoner.alive_shade_count() == 0 and summoner.shades_summoned_total() == 0,
			"Summoner does not spawn Shades before first_delay + cast_time (alive=%d)" % summoner.alive_shade_count())
	# Past 2.5 s -> Wave 1 spawns 2 Shades with 0 hero threat
	await _sec(1.4)
	var wave1: Array[Monster] = summoner.active_shades()
	var wave1_ids: Array[int] = []
	var zero_hero_threat := true
	for s in wave1:
		wave1_ids.append(s.get_instance_id())
		s.move_speed_override = 0.0
		s._attack_cd = 99.0
		if s.threat_of(hero) > 0.0:
			zero_hero_threat = false
	wave1_ids.sort()
	_check(wave1.size() == 2 and summoner.shades_summoned_total() == 2
			and summoner.pooled_shade_count() == 2 and zero_hero_threat,
			"Summoner spawns 2 pooled Bound Shades on schedule with 0 hero threat (alive=%d, total=%d, pool=%d)" % [
				wave1.size(), summoner.shades_summoned_total(), summoner.pooled_shade_count()])

	# Shades fill MAX_SHIORI_ATTACKERS = 2 cap so additional high-threat enemies cannot also target Shiori
	for s in wave1:
		s.add_threat(shiori, 60.0)
	await _ticks(3)
	for m in extras:
		m.add_threat(hero, 5.0)
		m.add_threat(shiori, 60.0)
	await _ticks(4)
	var shiori_attackers := 0
	var shades_on_shiori := 0
	for s in wave1:
		if s.is_targeting_shiori():
			shiori_attackers += 1
			shades_on_shiori += 1
	for m in extras:
		if m.is_targeting_shiori():
			shiori_attackers += 1
	_check(shiori_attackers == Monster.MAX_SHIORI_ATTACKERS and shades_on_shiori == 2,
			"Bound Shades count toward MAX_SHIORI_ATTACKERS=2 cap (total_on_shiori=%d, shades_on_shiori=%d)" % [
				shiori_attackers, shades_on_shiori])

	hero.r_cd = 0.0
	Input.action_press("skill_r")
	await _ticks(2)
	Input.action_release("skill_r")
	await _sec(0.45)
	var all_taunted := wave1.size() == 2
	for s in wave1:
		if s.taunt_target != hero or s.taunt_time <= 4.5 or s.is_targeting_shiori() or s.hp >= s.max_hp:
			all_taunted = false
	_check(all_taunted, "Guardian's Roar damages, taunts (6 s), and peels summoned Bound Shades off Shiori")

	# Alive cap (2): keep Wave 1 alive past full 8.0 s interval + 1.0 s cast -> still 2 alive, 2 total
	summoner._attack_cd = 99.0
	await _sec(9.2)
	_check(summoner.alive_shade_count() == 2 and summoner.shades_summoned_total() == 2,
			"Summoner respects max_shades_alive=2 cap while Shades remain alive (alive=%d, total=%d)" % [
				summoner.alive_shade_count(), summoner.shades_summoned_total()])

	# Kill 1 Shade -> replacement spawns on rite, then 8.0 s interval blocks early 4th Shade until interval elapses
	var kh1 := HitInfo.new()
	kh1.raw_damage = 500.0
	kh1.attacker = hero
	kh1.source_pos = hero.global_position
	kh1.kind = &"basic"
	wave1[0].take_hit(kh1)
	await _sec(1.25)
	var total_after_rep1 := summoner.shades_summoned_total()
	var alive_after_rep1 := summoner.alive_shade_count()
	# Kill 1 Shade immediately after the rite -> must wait full 8.0 s interval before summoning Shade #4
	var cur_alive := summoner.active_shades()
	if not cur_alive.is_empty():
		var kh2 := HitInfo.new()
		kh2.raw_damage = 500.0
		kh2.attacker = hero
		kh2.source_pos = hero.global_position
		kh2.kind = &"basic"
		cur_alive[0].take_hit(kh2)
	await _sec(6.5)
	var early_blocked := summoner.shades_summoned_total() == 3 and summoner.alive_shade_count() == 1
	await _sec(3.0)
	var wave2: Array[Monster] = summoner.active_shades()
	var wave2_ids: Array[int] = []
	for s in wave2:
		wave2_ids.append(s.get_instance_id())
		s.move_speed_override = 0.0
		s._attack_cd = 99.0
	wave2_ids.sort()
	_check(total_after_rep1 == 3 and alive_after_rep1 == 2 and early_blocked
			and wave2.size() == 2 and summoner.shades_summoned_total() == 4
			and summoner.pooled_shade_count() == 2 and wave2_ids == wave1_ids,
			"Summoner obeys 8.0 s interval and reuses pooled Shades up to 4 total (rep1=%d, early_blocked=%s, total=%d, same_pool=%s)" % [
				total_after_rep1, str(early_blocked), summoner.shades_summoned_total(), str(wave2_ids == wave1_ids)])

	# Total cap (4/life): kill both Shades and wait 9.5 s -> 0 more spawn
	for s in wave2:
		var kh := HitInfo.new()
		kh.raw_damage = 500.0
		kh.attacker = hero
		kh.source_pos = hero.global_position
		kh.kind = &"basic"
		s.take_hit(kh)
	await _sec(9.5)
	_check(summoner.alive_shade_count() == 0 and summoner.shades_summoned_total() == 4,
			"Summoner respects max_shades_total=4 per-life cap (alive=%d, total=%d)" % [
				summoner.alive_shade_count(), summoner.shades_summoned_total()])

	_clear_temp_foes()
	arena.half_extent_override = 0.0
	arena.rebuild()


# ================================================================ 8. cleanup
func _cleanup_tests(arena: Node, hud: Node) -> void:
	arena.set_shiori_enabled(false)
	await _ticks(6)
	var alive := get_tree().get_nodes_in_group("shiori")
	if hud:
		hud._process(0.016)
	_check(not arena.shiori_enabled and alive.is_empty() and (hud == null or not hud._shiori_frame.visible),
			"arena.set_shiori_enabled(false) removes Shiori and hides HUD companion frame")


# ================================================================ 9. one bolt per attack, skill tags (D58)
func _bolt_and_skill_tag_tests(arena: Node, hero: Hero) -> void:
	_clear_temp_foes()
	arena.half_extent_override = 8.0
	arena.rebuild()
	hero.switch_class(Hero.Role.SWORDSMAN)
	hero.hp = hero.max_hp
	hero.cleanse_burn()
	hero.global_position = Vector3(0.0, 0.0, 0.0)
	hero.facing_yaw = 0.0
	hero.rotation.y = 0.0
	hero.reset_physics_interpolation()

	# A caster's bolt that is evaded is spent: it must not fire again once the i-frames end.
	var caster := _spawn_temp_foe(Vector3(0.0, 0.0, -3.0))
	caster.passive = true
	caster.archetype = &"caster"
	var results: Array = []
	caster.attack_landed.connect(func(r: StringName) -> void: results.append(r))
	caster._hit_done = false
	caster._set_state(Monster.State.ATTACK)
	caster.state_time = Game.tuning.monster_attack_active_start
	var hp_0 := hero.hp
	hero._iframes = 0.05
	await _sec(Game.tuning.monster_attack_duration + 0.1)
	_check(results == [&"evaded"] and hero.hp >= hp_0,
			"An evaded caster bolt fires once per attack (results=%s, hp %.1f -> %.1f)" % [str(results), hp_0, hero.hp])

	# A melee swipe that is evaded is still live.
	var melee := _spawn_temp_foe(Vector3(0.0, 0.0, -1.2))
	melee.passive = true
	hero._iframes = 0.05
	melee._deliver_target_hit(hero, hero.global_position)
	_check(not melee._hit_done, "An evaded melee swipe is not used up")
	hero._iframes = 0.0
	_clear_temp_foes()

	# Passing Cut and the rapid Crystal Flurry cuts are skills: 1.5x threat, stagger elites.
	var elite := _spawn_temp_foe(Vector3(0.0, 0.0, -0.8))
	elite.passive = true
	elite.is_elite = true
	elite.max_hp = 5000.0
	elite.hp = 5000.0
	elite._spawn_immune = 0.0
	hero._cast_direction = hero.forward()

	elite.threat.clear()
	elite._stagger_immune = 0.0
	hero._rush_slash()
	_check(elite.state == Monster.State.HURT and is_equal_approx(elite.threat_of(hero), 1.5 * float(elite.last_hit_taken.get("raw", 0.0))),
			"Passing Cut staggers the Tide Elite and gives 1.5x threat (threat=%.1f, raw=%.1f)" % [
				elite.threat_of(hero), float(elite.last_hit_taken.get("raw", 0.0))])

	elite._set_state(Monster.State.IDLE)
	elite.threat.clear()
	elite.last_hit_taken = {}
	hero._struck.clear()
	hero._skill_stage = 1
	hero._flurry_strike(0)
	var raw := float(elite.last_hit_taken.get("raw", 0.0))
	_check(raw > 0.0 and is_equal_approx(elite.threat_of(hero), 1.5 * raw),
			"A rapid Crystal Flurry cut gives 1.5x threat (threat=%.1f, raw=%.1f)" % [elite.threat_of(hero), raw])
	_clear_temp_foes()


# ================================================================ follow fix, default 9 x 9 m arena
func _place(hero: Hero, shiori: Variant, hero_at: Vector3, facing: Vector3, at: Vector3) -> void:
	hero.switch_class(Hero.Role.LANCER)
	hero.hp = hero.max_hp
	hero.combat_time = 0.0
	hero.facing_yaw = Hero.yaw_of(facing)
	hero.rotation.y = hero.facing_yaw
	hero.aim_override = facing.normalized()
	hero.global_position = hero_at
	hero.reset_physics_interpolation()
	shiori.global_position = at
	shiori.reset_physics_interpolation()
	shiori.spirit_hp = shiori.max_spirit
	shiori._move_vel = Vector3.ZERO
	shiori._evade_vel = Vector3.ZERO
	shiori._stuck_t = 0.0
	shiori._hero_prev = Vector3.INF  # the hero was moved: forget his old trail
	_reset_shiori_cds(shiori)


## Walks the hero at `vel` for `seconds`; returns her position on every tick.
func _walk_hero(hero: Hero, shiori: Variant, vel: Vector3, seconds: float) -> Array[Vector3]:
	var path: Array[Vector3] = []
	var dt := 1.0 / float(Engine.physics_ticks_per_second)
	var arena := get_tree().get_first_node_in_group("arena")
	for i in roundi(seconds / dt):
		hero.global_position = arena.clamp_to_floor(hero.global_position + vel * dt, Hero.RADIUS)
		await _ticks(1)
		path.append(shiori.global_position)
	return path


func _passive_foe(at: Vector3, hero: Hero) -> Monster:
	var m := _spawn_temp_foe(at)
	m.passive = true
	m.add_threat(hero, 20.0)
	return m


func _follow_fix_tests(arena: Node, hero: Hero, shiori: Variant, base_cultist: Monster) -> void:
	_clear_temp_foes()
	arena.half_extent_override = 0.0
	arena.rebuild()
	if base_cultist:
		base_cultist.remove_from_group("enemy")
	var south := Vector3(0, 0, 1)

	for fighting in [false, true]:
		_clear_temp_foes()
		if fighting:
			_passive_foe(Vector3(3.5, 0, -2.5), hero)
		_place(hero, shiori, Vector3(0, 0, -2.5), south, Vector3.ZERO)
		await _ticks(2)
		var path := await _walk_hero(hero, shiori, south * 2.1, 1.5)
		var retreat := 0.0
		for p in path:
			retreat = maxf(retreat, p.z)  # she starts at z = 0; away from him is +z
		await _sec(2.0)
		var d := CombatMath.flat(shiori.global_position - hero.global_position).length()
		var behind: float = shiori.global_position.z - hero.global_position.z
		_check(retreat <= 0.35 and d >= 1.8 and d <= 3.2 and behind < 0.0,
				"Walking at her (%s) she does not back away and settles behind (retreat=%.2f m, dist=%.2f m)" % [
					"combat" if fighting else "out of combat", retreat, d])

	_clear_temp_foes()
	_place(hero, shiori, Vector3(0, 0, 1.8), south, Vector3(0, 0, 4.0))
	await _ticks(2)
	var wall_path := await _walk_hero(hero, shiori, south * 2.1, 2.0)
	var side := 0.0
	for p in wall_path:
		side = maxf(side, absf(p.x))
	await _sec(2.0)
	var wd := CombatMath.flat(shiori.global_position - hero.global_position).length()
	_check(side >= 0.8 and wd >= 1.8 and wd <= 3.4,
			"Backed against a wall she passes beside him, never pinned (lateral=%.2f m, dist=%.2f m)" % [side, wd])

	_place(hero, shiori, Vector3(2.4, 0, 2.4), Vector3(1, 0, 1), Vector3(4.0, 0, 4.0))
	_passive_foe(Vector3(1.5, 0, 3.2), hero)
	var corner := Vector3(4.2, 0, 4.2)
	var stuck_ticks := 0
	for i in roundi(2.5 * Engine.physics_ticks_per_second):
		await _ticks(1)
		var p: Vector3 = shiori.global_position
		if i > 60 and absf(p.x) >= 4.15 and absf(p.z) >= 4.15:
			stuck_ticks += 1
	var cp: Vector3 = shiori.global_position
	_check(CombatMath.flat(cp - corner).length() >= 1.2 and stuck_ticks == 0 and absf(cp.x) <= 4.2 and absf(cp.z) <= 4.2,
			"She gets out of a corner under pressure (%.2f, %.2f)" % [cp.x, cp.z])

	_clear_temp_foes()
	_place(hero, shiori, Vector3.ZERO, Vector3(0, 0, -1), Vector3(0, 0, 2.5))
	await _sec(1.0)
	var start: Vector3 = shiori.global_position
	hero.facing_yaw += PI
	hero.rotation.y = hero.facing_yaw
	hero.aim_override = south
	await _sec(1.5)
	var moved := CombatMath.flat(shiori.global_position - start).length()
	_check(moved < 0.6, "Turning in place does not swing her around him (moved %.2f m)" % moved)

	_place(hero, shiori, Vector3.ZERO, Vector3(0, 0, -1), Vector3(0.3, 0, 2.6))
	_passive_foe(Vector3(0, 0, -2.0), hero)
	await _sec(2.5)
	var cd := CombatMath.flat(shiori.global_position).length()
	var edge: float = 4.2 - maxf(absf(shiori.global_position.x), absf(shiori.global_position.z))
	_check(cd >= 2.0 and cd <= 3.4 and edge >= 0.25,
			"Default 9 x 9 m combat: she settles %.2f m from the hero, %.2f m off the wall" % [cd, edge])

	_clear_temp_foes()
	_place(hero, shiori, Vector3(0, 0, 3.8), Vector3(0, 0, -1), Vector3(-3.5, 0, -3.5))
	await _ticks(1)
	shiori._spirit_blink()
	var b: Vector3 = shiori.global_position
	_check(absf(b.z) <= 3.71 and absf(b.x) >= 1.5 and absf(b.x) <= 3.71,
			"With his back to a wall she blinks to an open flank, not behind him into the edge (%.2f, %.2f)" % [b.x, b.z])

	_place(hero, shiori, Vector3(0, 0, -3.5), south, Vector3(0.4, 0, -4.0))
	await _ticks(2)
	await _walk_hero(hero, shiori, south * 2.1, 5.0 / 2.1)
	var rest := await _walk_hero(hero, shiori, Vector3.ZERO, 2.0)
	var flips := 0
	var last_step := Vector3.ZERO
	var from := rest.size() - int(Engine.physics_ticks_per_second)
	for i in range(from, rest.size()):
		var step := rest[i] - rest[i - 1]
		if step.length() > 0.001:
			if last_step != Vector3.ZERO and step.dot(last_step) < 0.0:
				flips += 1
			last_step = step
	var rd := CombatMath.flat(shiori.global_position - hero.global_position).length()
	var speed: float = shiori._move_vel.length()
	_check(rd >= 2.0 and rd <= 3.0 and speed < 0.1 and flips == 0,
			"After a 5 m walk she comes to rest (dist=%.2f m, speed=%.2f, reversals=%d)" % [rd, speed, flips])

	if base_cultist:
		base_cultist.add_to_group("enemy")


# ================================================================ Astra 33: leaf motes
func _quiet_field(arena: Node, hero: Hero, shiori: Variant, base_cultist: Monster, half: float) -> void:
	_clear_temp_foes()
	arena.half_extent_override = half
	arena.rebuild()
	hero.switch_class(Hero.Role.LANCER)
	hero.cleanse_burn()
	hero.hp = hero.max_hp
	hero.combat_time = 0.0
	hero.global_position = Vector3.ZERO
	hero.facing_yaw = 0.0
	hero.rotation.y = 0.0
	hero.reset_physics_interpolation()
	if base_cultist:
		base_cultist.passive = true
		base_cultist.state = Monster.State.IDLE
		base_cultist.threat.clear()
		base_cultist.global_position = Vector3(half - 0.8, 0.0, -(half - 0.8))
		base_cultist.reset_physics_interpolation()
	shiori.on_room_cleared()
	shiori._iframes = 0.0
	shiori.global_position = Vector3(0.0, 0.0, 2.8)
	shiori.reset_physics_interpolation()
	shiori.spirit_hp = shiori.max_spirit
	_reset_shiori_cds(shiori)
	await _sec(1.0)  # let any earlier burst and cast finish
	_reset_shiori_cds(shiori)


## Runs until the cast in progress lands, then returns the leaf bursts it added.
func _land_cast(shiori: Variant) -> Array:
	var fired: int = Fx.leaves_fired
	await _ticks(2)
	var guard := 0
	while bool(shiori.is_casting()) and guard < 120:
		await _ticks(1)
		guard += 1
	await _ticks(1)
	return Fx.active_leaves().filter(func(b: Dictionary) -> bool: return int(b["id"]) > fired)


func _leaf_tests(arena: Node, hero: Hero, shiori: Variant, base_cultist: Monster) -> void:
	await _quiet_field(arena, hero, shiori, base_cultist, 8.0)
	hero.hp = hero.max_hp * 0.55
	var tide := await _land_cast(shiori)
	_check(tide.size() == 1 and int(tide[0]["count"]) == 5 and not bool(tide[0]["inward"])
			and CombatMath.flat(tide[0]["position"] - hero.global_position).length() < 0.1,
			"A landed Tide Mend raises one burst of 5 leaves at the hero (%s)" % str(tide))
	await _sec(1.0)
	_check(Fx.active_leaves().is_empty(), "The leaf burst is gone after 0.78 s")

	_reset_shiori_cds(shiori)
	hero.hp = hero.max_hp * 0.25
	var emergency := await _land_cast(shiori)
	_check(emergency.size() == 1 and int(emergency[0]["count"]) == 8,
			"A landed Emergency Mend raises one burst of 8 leaves (%s)" % str(emergency))

	await _sec(1.0)
	_reset_shiori_cds(shiori)
	hero.hp = hero.max_hp
	shiori.spirit_hp = shiori.max_spirit * 0.5
	var own := await _land_cast(shiori)
	_check(own.size() == 1 and int(own[0]["count"]) == 5
			and CombatMath.flat(own[0]["position"] - shiori.global_position).length() < 0.4,
			"Spirit Knit raises one burst of 5 leaves at Shiori (%s)" % str(own))

	await _sec(1.0)
	_reset_shiori_cds(shiori)
	hero.apply_burn(4.0, 0.0)
	var cleanse := await _land_cast(shiori)
	_check(cleanse.is_empty() and not hero.has_burn(), "Purify (no heal) raises no leaves")

	await _sec(0.5)
	_reset_shiori_cds(shiori)
	hero.hp = hero.max_hp * 0.55
	await _sec(0.2)
	var fired: int = Fx.leaves_fired
	var was_casting: bool = shiori.is_casting()
	var poke := HitInfo.new()
	poke.raw_damage = 5.0
	poke.source_pos = Vector3(0.0, 0.0, 1.0)
	poke.kind = &"monster"
	shiori.receive_hit(poke)
	await _sec(0.2)
	_check(was_casting and Fx.leaves_fired == fired, "An interrupted heal raises no leaves")

	# two bursts at once keep their own count and direction
	var a: int = Fx.leaves(Vector3(-2, 0, 0), 5)
	var b: int = Fx.leaves(Vector3(2, 0, 0), 8, true)
	var both: Array = Fx.active_leaves().filter(func(x: Dictionary) -> bool: return int(x["id"]) in [a, b])
	_check(both.size() == 2 and int(both[0]["count"]) + int(both[1]["count"]) == 13
			and bool(both[0]["inward"]) != bool(both[1]["inward"]), "Two leaf bursts play independently")
	Fx.stop_leaves(a)
	Fx.stop_leaves(b)


# ================================================================ Astra 33: 0-Spirit drift and return
func _kill_shiori(shiori: Variant) -> void:
	shiori._iframes = 0.0
	var lethal := HitInfo.new()
	lethal.raw_damage = 500.0
	lethal.source_pos = shiori.global_position + Vector3(0, 0, -1)
	lethal.kind = &"monster"
	shiori.receive_hit(lethal)


func _add_wall(arena: Node, at: Vector3, size: Vector3) -> StaticBody3D:
	var wall := StaticBody3D.new()
	wall.collision_layer = 1
	wall.collision_mask = 0
	var cs := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = size
	cs.shape = box
	wall.add_child(cs)
	arena.add_child(wall)
	wall.global_position = at
	return wall


func _exit_and_reform_fx_tests(arena: Node, hero: Hero, shiori: Variant, base_cultist: Monster) -> void:
	await _quiet_field(arena, hero, shiori, base_cultist, 8.0)
	if base_cultist:
		base_cultist.remove_from_group("enemy")
	var skel: Skeleton3D = shiori.visual.skeleton
	var lib: AnimationLibrary = shiori.visual.anim_player.get_animation_library("spirit")
	var root: Node = shiori.visual.anim_player.get_node(shiori.visual.anim_player.root_node)
	var bad_tracks := 0
	for anim_name in lib.get_animation_list():
		var a := lib.get_animation(anim_name)
		for t in a.get_track_count():
			var path := a.track_get_path(t)
			if root.get_node_or_null(NodePath(String(path.get_concatenated_names()))) != skel \
					or skel.find_bone(String(path.get_subname(0))) < 0:
				bad_tracks += 1
	_check(lib.get_animation_list().size() == 2 and bad_tracks == 0,
			"Astra's spirit_exit / spirit_reform tracks all bind to her skeleton (%d unbound)" % bad_tracks)

	var body: Vector3 = shiori.global_position
	var fired: int = Fx.leaves_fired
	_kill_shiori(shiori)
	await _ticks(2)
	_check(shiori.visual.current_clip() == &"spirit_exit" and shiori.visual.visible and not shiori.can_be_targeted(),
			"At 0 Spirit she plays spirit_exit, untargetable (clip=%s)" % String(shiori.visual.current_clip()))
	await _sec(1.0)
	var drift := CombatMath.flat(shiori.visual.global_position - body)
	var outward := CombatMath.flat(body - hero.global_position).normalized()
	_check(drift.length() > 1.8 and drift.normalized().dot(outward) > 0.9
			and CombatMath.flat(shiori.global_position - body).length() < 0.05,
			"The visual drifts outward toward the fight edge while the body stays put (drift=%.2f m)" % drift.length())
	var out_bursts: Array = Fx.active_leaves().filter(func(x: Dictionary) -> bool: return int(x["id"]) > fired)
	_check(out_bursts.size() == 1 and int(out_bursts[0]["count"]) == 6 and not bool(out_bursts[0]["inward"]),
			"Six leaves leave the retreating visual (%s)" % str(out_bursts))
	await _sec(0.4)
	_check(not shiori.visual.visible and not shiori.blob.visible, "After 1.2 s nothing of her is drawn")
	await _sec(11.0)
	var waited := 0
	while int(shiori.state) == ShioriScript.State.DISPERSED and waited < 120:
		await _ticks(1)
		waited += 1
	var back: Array = Fx.active_leaves().filter(func(x: Dictionary) -> bool: return bool(x["inward"]))
	_check(shiori.visual.visible and shiori.visual.current_clip() == &"spirit_reform" and back.size() == 1
			and int(back[0]["count"]) == 6 and CombatMath.flat(shiori.visual.position).length() < 0.01,
			"At 12 s she reforms: visual back on the body, spirit_reform, six inward leaves")
	var d_anchor := CombatMath.flat(shiori.global_position - hero.global_position).length()
	_check(d_anchor > 2.0 and d_anchor < 3.6, "She reforms at the follow anchor behind the hero (%.2f m)" % d_anchor)
	await _sec(0.7)
	_check(shiori.visual.current_clip() != &"spirit_reform" and shiori.blob.visible,
			"Locomotion takes over again after the 0.5 s return")

	# room cleared in the first half second: everything outgoing is cut at once
	await _quiet_field(arena, hero, shiori, null, 8.0)
	_kill_shiori(shiori)
	await _sec(0.7)  # past the leaf release
	var outgoing: int = shiori._exit_leaves
	shiori.on_room_cleared()
	await _ticks(2)
	var left: Array = Fx.active_leaves()
	_check(int(shiori.state) != ShioriScript.State.DISPERSED and shiori.visual.visible
			and CombatMath.flat(shiori.visual.position).length() < 0.01
			and left.filter(func(x: Dictionary) -> bool: return int(x["id"]) == outgoing).is_empty()
			and left.size() == 1 and bool(left[0]["inward"]),
			"Room clear mid-exit cancels the drift and its leaves and brings her straight back (%s)" % str(left))

	# a heal is not held up by the return fade
	_kill_shiori(shiori)
	await _sec(0.3)
	shiori.on_room_cleared()
	_reset_shiori_cds(shiori)
	hero.hp = hero.max_hp * 0.5
	await _ticks(3)
	_check(shiori.is_casting() and shiori.visual.current_clip() == &"cast_heal",
			"A new cast takes over from the return animation at once")
	await _sec(1.0)

	# a wall on the way out: the drift turns or stops short, never through it
	await _quiet_field(arena, hero, shiori, null, 8.0)
	var wall := _add_wall(arena, Vector3(0.0, 1.0, 3.9), Vector3(16.0, 2.0, 0.4))
	await _ticks(2)
	_kill_shiori(shiori)
	await _sec(1.1)
	var at: Vector3 = shiori.visual.global_position
	_check(at.z < 3.7 - ShioriScript.RADIUS + 0.01 and CombatMath.flat(at - shiori.global_position).length() > 1.0,
			"With a wall behind her the drift goes another way, short of the wall (z=%.2f)" % at.z)
	wall.queue_free()
	shiori.on_room_cleared()

	# at the arena's edge it stays on the floor
	await _quiet_field(arena, hero, shiori, null, 8.0)
	shiori.global_position = Vector3(0.0, 0.0, 7.5)
	shiori.reset_physics_interpolation()
	_kill_shiori(shiori)
	await _sec(1.1)
	at = shiori.visual.global_position
	_check(absf(at.x) <= 8.0 - ShioriScript.RADIUS + 0.01 and absf(at.z) <= 8.0 - ShioriScript.RADIUS + 0.01,
			"At the arena edge the drift stays inside the floor (%.2f, %.2f)" % [at.x, at.z])
	shiori.on_room_cleared()
	await _sec(0.8)
	if base_cultist:
		base_cultist.add_to_group("enemy")


# ================================================================ Astra 33: off-screen speech line
func _speech_line_tests(arena: Node, hero: Hero, shiori: Variant, hud: Node) -> void:
	if hud == null:
		return
	await _quiet_field(arena, hero, shiori, null, 30.0)
	var panel: Panel = hud._shiori_line_panel
	var label: Label3D = shiori._bark_label
	shiori._bark_cds.clear()
	shiori.say(&"boss_entry")
	await _ticks(2)
	hud._process(0.016)
	_check(label.visible and not panel.visible, "On screen her line hangs over her head only")

	var cam := get_viewport().get_camera_3d()
	var away: Vector3 = cam.global_basis.x * 25.0
	away.y = 0.0
	# she is frozen off screen so following the hero cannot bring her back mid-test
	shiori.process_mode = Node.PROCESS_MODE_DISABLED
	var home: Vector3 = shiori.global_position
	shiori.global_position = home + away
	shiori.reset_physics_interpolation()
	await get_tree().process_frame
	var left: float = shiori.bark_time_left()
	hud._process(0.016)
	var text: Label = hud._shiori_line
	_check(panel.visible and not label.visible and text.text == String(ShioriScript.BARKS[&"boss_entry"])
			and is_equal_approx(shiori.bark_time_left(), left),
			"Off screen the same line moves to the HUD, one slot, no timer restart")
	var rect := panel.get_global_rect()
	var view := get_viewport().get_visible_rect()
	var others: Array[Control] = [hud._shiori_frame, hud._hp_bar, hud._dash_pip, hud._skills, hud._mon_panel]
	var hits: Array[String] = []
	for c in others:
		if c.visible and rect.intersects(c.get_global_rect()):
			hits.append(c.get_class())
	var passes := panel.mouse_filter == Control.MOUSE_FILTER_IGNORE
	for c in panel.get_children():
		passes = passes and (c as Control).mouse_filter == Control.MOUSE_FILTER_IGNORE
	_check(view.encloses(rect) and hits.is_empty() and passes and text.get_line_count() <= 2
			and text.position.y + text.get_line_count() * text.get_line_height() <= rect.size.y,
			"The HUD line fits on screen under the frame, overlaps nothing, passes the mouse (%s, %d lines)" % [
				str(rect), text.get_line_count()])

	var stats := get_tree().get_first_node_in_group("arena_stats_panel")
	if stats:
		stats.visible = true
		hud._process(0.016)
		_check(not panel.visible, "The HUD line hides while the F3 panel is open")
		stats.visible = false

	shiori.global_position = home
	shiori.reset_physics_interpolation()
	await get_tree().process_frame
	hud._process(0.016)
	_check(not panel.visible and label.visible, "Back on screen the rest of the line returns over her head")

	shiori.global_position = home + away
	shiori.reset_physics_interpolation()
	shiori.process_mode = Node.PROCESS_MODE_INHERIT
	shiori.set_physics_process(false)  # hold her there; the bark timer is ticked by hand
	shiori._bark_timer = ShioriScript.BARK_FADE * 0.5
	await get_tree().process_frame
	hud._process(0.016)
	_check(panel.visible and absf(panel.modulate.a - 0.5) < 0.05, "The HUD line fades over its last 0.28 s")
	shiori._bark_timer = 0.0
	hud._process(0.016)
	_check(not panel.visible, "The HUD line leaves when the line expires")
	shiori._bark_cds.clear()
	shiori.say(&"cleanse")
	await get_tree().process_frame
	hud._process(0.016)
	var shown := panel.visible and text.text == String(ShioriScript.BARKS[&"cleanse"])
	arena.set_shiori_enabled(false)
	await _ticks(4)
	hud._process(0.016)
	_check(shown and not panel.visible, "A newer line replaces the old one; dismissing Shiori removes it")
	arena.half_extent_override = 0.0
	arena.rebuild()


# ================================================================ 10. --boss --shiori launch path
func _launch_flag_tests(arena: Node) -> void:
	arena.set_shiori_enabled(false)
	arena.set_boss_mode(false)
	await _ticks(4)
	var was_boss := Game.start_boss
	var was_shiori := Game.start_shiori
	Game.start_boss = true
	Game.start_shiori = true
	arena.apply_launch_flags()
	var s: Node3D = arena._shiori
	var off := 999.0 if s == null else CombatMath.flat(s.global_position - Vector3(1.28, 0.0, 7.22)).length()
	_check(arena.boss_mode and off < 0.05, "--boss --shiori spawns Shiori on the cave anchor (%.2f m off)" % off)
	Game.start_boss = was_boss
	Game.start_shiori = was_shiori
	arena.set_boss_mode(false)
	await _ticks(4)


# ================================================================ helpers
func _reset_shiori_cds(shiori: Variant) -> void:
	shiori.emergency_cd = 0.0
	shiori.cleanse_cd = 0.0
	shiori.tide_cd = 0.0
	shiori.self_cd = 0.0
	shiori.cast_kind = &""
	shiori.cast_time = 0.0
	shiori.cast_duration = 0.0
	shiori.state = ShioriScript.State.FOLLOW


func _spawn_temp_foe(pos: Vector3, allow_respawn := false) -> Monster:
	var m := MONSTER_SCENE.instantiate() as Monster
	var arena := get_tree().get_first_node_in_group("arena")
	arena.get_parent().add_child(m)
	m.respawn_enabled = allow_respawn
	m.global_position = pos
	m.reset_physics_interpolation()
	_extra_foes.append(m)
	return m


func _clear_temp_foes() -> void:
	for m in _extra_foes:
		if is_instance_valid(m):
			m.remove_from_group("enemy")
			m.queue_free()
	_extra_foes.clear()


func _ticks(n: int) -> void:
	for _i in n:
		await get_tree().physics_frame


func _sec(s: float) -> void:
	await _ticks(maxi(1, roundi(s * float(Engine.physics_ticks_per_second))))


func _check(cond: bool, msg: String) -> void:
	_checks += 1
	if cond:
		print("[shiori] PASS: ", msg)
	else:
		_fails += 1
		print("[shiori] FAIL: ", msg)


func _finish(t0: int) -> void:
	var secs := (Time.get_ticks_msec() - t0) / 1000.0
	print("[shiori] checks %d failed %d in %.2fs" % [_checks, _fails, secs])
	get_tree().quit(0 if _fails == 0 else 1)
