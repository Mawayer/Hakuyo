extends RefCounted
## Optional read-only adapter for Mawayer/Hakuyo 718d64d. Call from HUD._process.
## This file has no autoload or class_name dependencies.
const ACTIONS := [&"attack",&"block",&"step_back",&"class_skill",&"crescent",&"counter",&"skill_r",&"attack",&"roll",&"class_skill",&"crescent",&"counter",&"skill_r",&"",&"attack",&"dash"]
var bindings := {}
var old_role := 0
var last_r := 0.0
var r_duration := 0.0
var old_hp := {}
var _last := 0

func refresh_bindings() -> void:
	bindings.clear()
	for i in ACTIONS.size():
		var action: StringName = ACTIONS[i]
		if action==&"" or not InputMap.has_action(action):
			continue
		for ev in InputMap.action_get_events(action):
			if ev is InputEventMouseButton:
				var btn := (ev as InputEventMouseButton).button_index
				bindings[i] = {1:"LMB",2:"RMB",3:"MMB"}.get(btn,"M%d" % btn)
				break
			if ev is InputEventKey:
				var key := ev as InputEventKey
				var code := key.physical_keycode if key.physical_keycode else key.keycode
				bindings[i] = OS.get_keycode_string(code)
				break

func sample(hero: Variant, tuning: Variant, extra: Dictionary = {}) -> Dictionary:
	var role: int = hero.role
	var flow: Dictionary = hero.flow
	if old_role!=role:
		refresh_bindings()
		last_r = 0.0
		old_role = role
	var available: int = hero.rolls
	var period: float = maxf(.001,hero.roll_period())
	var remain: float = hero.roll_wait()
	var full_r: float = flow.roar_cd if role==2 else flow.spin_cd
	var fast_r: float = flow.roar_combo_cd if role==2 else flow.spin_combo_cd
	if hero.r_cd>last_r or hero.r_cd<=0:
		r_duration = fast_r if hero.r_cd>0 and hero.r_cd<=fast_r else full_r
	last_r = hero.r_cd
	var cd := {2:[remain,period],3:[hero.bash_cd,flow.bash_cd],
		4:[hero.counter_cd,flow.slam_cd],5:[hero.rush_cd,flow.rush_cd],
		6:[hero.r_cd,r_duration],8:[0.0 if available>0 else remain,period],
		9:[hero.leap_cd,flow.leap_cd],10:[hero.crescent_cd,flow.cross_cd],
		11:[hero.rush_cd,flow.twin_rush_cd],12:[hero.r_cd,r_duration],15:[remain,period]}
	var window := 0.0
	if hero.combo_q_ready():
		# This revision exposes the flag but only a private remaining time.
		window = clampf(float(hero.get("_q_window"))/maxf(.001,tuning.q_fast_entry_window),0,1)
	var shield: bool = hero.has_shield_equipped()
	var s := {"role":role,"hp":hero.hp,"max_hp":hero.max_hp,"shield":shield,
		"guard":hero.guard_meter,"guard_max":hero.guard_max,"broken":hero.guard_broken,
		"reblock":tuning.guard_reblock_frac,"spin_cost":flow.spin_cost,"cd":cd,
		"rolls":available,"roll_max":hero.max_rolls(),"recharge":1.0-remain/period,
		"block_window":hero.bash_window_frac() if shield else 0.0,"chain_window":window,
		"burn":hero.burn_time if hero.has_burn() else 0.0,"awakened":hero.weapon_awakened,
		"combo":hero.combo_count,"keys":bindings}
	if hero.reserve!=null:
		s.mp = hero.reserve.mp
		s.mp_max = 30.0 # Hero.MP_MAX on the pinned revision. Can be supplied by caller.
	s.merge(extra,true)
	return s

func update(ui: Variant, hero: Variant, tuning: Variant, extra: Dictionary = {}) -> void:
	if not is_instance_valid(hero):
		ui.visible = false
		return
	ui.visible = true
	var s := sample(hero,tuning,extra)
	var tree: SceneTree = ui.get_tree()
	var now := Time.get_ticks_msec()
	var dt := clampf((now-_last)*.001,0,.1)
	_last = now
	var boss: Variant = tree.get_first_node_in_group("boss")
	if is_instance_valid(boss) and boss.hp>0 and not s.has("boss"):
		s.boss = {"name":boss.boss_display_name(),"fraction":boss.hp/maxf(boss.max_hp,1),"phase_at":boss.phase2_hp_frac()}
	var ally: Variant = tree.get_first_node_in_group("shiori")
	if is_instance_valid(ally) and not s.has("ally"):
		s.ally = {"ready":ally.emergency_ready_frac(),"casting":ally.is_casting(),"progress":ally.cast_progress() if ally.is_casting() else 0.0}
	var camera: Camera3D = ui.get_viewport().get_camera_3d()
	if camera and not s.has("enemies"):
		var targets: Array = []
		var occupied: Array[Rect2] = []
		var next := {}
		var inv: Transform2D = ui.get_global_transform_with_canvas().affine_inverse()
		for enemy: Variant in tree.get_nodes_in_group("enemy"):
			if enemy==boss or not enemy is Node3D or not enemy.is_visible_in_tree() or enemy.hp<=0:
				continue
			var anchor: Vector3 = enemy.global_position+Vector3.UP*float(enemy.get_meta("hud_height",1.45))
			if camera.is_position_behind(anchor):
				continue
			var pos: Vector2 = inv*camera.unproject_position(anchor)
			var region := Rect2(pos-Vector2(95,35),Vector2(190,51))
			if not Rect2(20,176,1880,660).encloses(region):
				continue
			if (pos.x<560 and pos.y<350) or (pos.x>1570 and pos.y<310):
				continue
			var collides := false
			for r in occupied:
				if r.intersects(region):
					collides=true
					break
			if collides:
				continue
			occupied.append(region)
			var id: int = enemy.get_instance_id()
			var percent: float = enemy.hp/maxf(1,enemy.max_hp)
			next[id] = maxf(percent, float(old_hp.get(id,percent))-dt*.56)
			targets.append({"at":pos,"fraction":percent,"label":str(enemy.get_meta("kind_label","Tide Cultist")),"ghost":next[id]})
		old_hp = next
		s.enemies = targets
	ui.set_snapshot(s)
