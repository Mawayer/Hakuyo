extends Node
# Review-only stage. All actions use the arena's real animation tree and physics.
var h: Hero
var m: Monster
var rig: Node3D
var path := "res://build/astra06"
var dir := Vector3(0.985, 0, -0.172).normalized()
var cam: Camera3D
var anchor := Vector3.ZERO
var follow := false
var frame_id := 0
## --view=iso,tera,back: also film over the shoulder, or walking away from the camera (isometric)
var view := ""
var views := PackedStringArray([""])

func _ready() -> void:
	process_priority = 100
	set_process(false)
	_run.call_deferred()

func _process(_delta: float) -> void:
	rig.global_position = Vector3.UP * 0.56 + (h.global_position if follow else anchor)

func _step(count: int) -> void:
	for i in count:
		await RenderingServer.frame_post_draw

func _save(id: String, i: int) -> void:
	var image := get_viewport().get_texture().get_image()
	var size := image.get_size()
	var w := mini(size.x, int(size.y * 1.30))
	image = image.get_region(Rect2((size.x - w) / 2, 0, w, size.y))
	image.resize(624,480,Image.INTERPOLATE_LANCZOS)
	image.save_png(path.path_join("%s%s_%03d.png" % [id, view, i]))
	if i % 6 == 0:
		print("[film] %s %d %s %.3f" % [id, i, h.visual.current_clip(), h.visual.current_time()])


func _run() -> void:
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--view="): views = arg.trim_prefix("--view=").replace("iso", "").split(",")
	await _step(12)
	h = get_tree().get_first_node_in_group("hero")
	m = get_tree().get_first_node_in_group("enemy")
	m.set_physics_process(false)
	m.passive = true
	m._spawn_immune = 0.0
	h.god_mode = true
	h.crit_rate = 0.0
	rig = get_tree().get_first_node_in_group("camera_rig")
	rig.set_process(false)
	cam = get_viewport().get_camera_3d()
	get_window().size = Vector2i(856,480)
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(path))
	set_process(true)
	for role in [1,2,3]:
		h.switch_class(role)
		await _step(10)
		get_viewport().get_texture().get_image().save_png(path.path_join("hud%d.png"%role))
	var panel := get_tree().get_first_node_in_group("arena_stats_panel")
	panel.toggle()
	await _step(6)
	get_viewport().get_texture().get_image().save_png(path.path_join("stats.png"))
	panel.toggle()
	if "--hud" in OS.get_cmdline_user_args():
		# the H screen, at a big and a small window
		for size: Vector2i in [Vector2i(1920,1080), Vector2i(1280,720)]:
			get_window().size = size
			var help := get_tree().get_first_node_in_group("controls_panel")
			help.visible = true
			await _step(8)
			get_viewport().get_texture().get_image().save_png(path.path_join("help%d.png" % size.y))
			help.visible = false
		get_tree().quit()
		return
	for node in get_tree().current_scene.get_children():
		if node is CanvasLayer: node.visible = false
	for info in [[3,"idle",78],[3,"walk",70],[3,"run",65],[3,"combat-run",68],[3,"combat-side",66],[3,"roll",60],[3,"rush",63],[2,"return",82],[2,"aegis",104],[2,"backstep",50],[1,"dash",48],[3,"crosscut",150],[3,"combo-q",176],[3,"spin",63],[3,"twins",112],[3,"ready",88],[2,"thrusts",94],[1,"fists",96],[2,"guard",55],[2,"charge",62],[3,"draw",148],[3,"leap",92],[2,"bash",100]]:
		if "--only" in OS.get_cmdline_user_args() and not info[1] in OS.get_cmdline_user_args(): continue
		for v in views:
			view = v
			await _take(info[0],info[1],info[2])
	print("[06] capture complete")
	get_tree().quit()

func _take(role: int,id: String,n: int) -> void:
	TimeManager.clear_all()
	for a in ["block","attack","counter","crescent","skill_r","shield_bash","leaping_slash","move_down","move_right","move_up","move_left","dash","roll","step_back"]:
		Input.action_release(a)
	h.switch_class(role)
	dir = Vector3(0.97,0,0.22).normalized()
	if id in ["return","guard","thrusts","charge","backstep"]: dir = Vector3(-0.47,0,0.88).normalized()
	if id in ["idle","ready","crosscut"]: dir = Vector3(0.47,0,0.88).normalized()
	if id in ["idle","draw"]: dir = Vector3(-0.86,0,-0.51).normalized()
	if id=="block": dir = Vector3(0.68,0,0.735).normalized()
	if id in ["rush","return"]: dir = Vector3(0.75,0,-0.66).normalized()
	if view == "back": dir = -dir
	h.position = Vector3.ZERO
	h.aim_override_on = true
	h.aim_override = dir*8
	h.rotation.y = Hero.yaw_of(dir)
	h.facing_yaw = h.rotation.y
	h.reset_physics_interpolation()
	if id not in ["idle","walk","run","draw"]:
		h.enter_combat()
		h.combat_time = 60.0
		h.visual.set_combat_idle(true,true)
	m.hp = 800
	m.set_physics_process(id == "bash")  # so the shield's knock-back shows
	m._knock = Vector3.ZERO
	m.stunned = 0.0
	m.visible = id in ["rush","return","aegis","leap","bash"]
	m.position = dir * (2.95 if id in ["return","rush"] else 1.15 if id=="aegis" else (1.57 if m.visible else 6.0))
	m.rotation.y = Hero.yaw_of(-dir)
	m.reset_physics_interpolation()
	if id=="leap": m.position = dir * 0.95
	if id=="bash": m.position = dir * 1.3
	m.reset_physics_interpolation()
	anchor = Vector3.ZERO
	follow = id in ["twins","thrusts","walk","run","charge","combat-run","combat-side","fists","draw","combo-q"]
	set_process(view != "tera")
	rig.set_process(view == "tera")
	if rig.mode != 0:
		rig.set_mode(0, false)
	if view == "tera": rig.set_mode(1, false)
	if view != "tera": cam.size = 2.17
	match id:
		"spin": cam.size = 3.45
		"leap":
			anchor = dir*0.4 + Vector3.UP*0.3
			cam.size = 3.4
		"bash":
			anchor = dir*0.75
			cam.size = 2.9
		"return":
			anchor = dir*1.46
			cam.size = 3.73
			Input.action_press("block")
		"rush":
			anchor = dir*1.46
			cam.size = 3.73
		"crosscut":
			anchor = dir*0.46
			cam.size = 2.93
		"dash","backstep","roll":
			cam.size = 2.91
			anchor = dir.cross(Vector3.UP)*0.52
			if id=="dash": anchor = dir*0.91
			if id=="backstep": anchor = -dir*0.71
			if id=="roll": anchor = dir*0.75
		"walk","run","charge","combat-run","combat-side":
			var dead := InputMap.action_get_deadzone("move_right")
			var keys := ["move_up","move_right"] if id in ["walk","run"] else ["move_down","move_right"]
			if id=="combat-side": keys = ["move_right"]
			for key in keys: Input.action_press(key,lerpf(dead,1.0,0.48)/sqrt(2.0) if id=="walk" else 1.0)
	await _step(22)
	if id in ["walk","run","charge","combat-run","combat-side"]: print("[06] ",id," speed ",h._move_vel.length())
	for i in n:
		if id=="draw":
			if i==12: Input.action_press("move_up")
			if i==50: Input.action_press("attack")
			if i==52: Input.action_release("attack")
			if i==98: Input.action_press("move_right")
			if i==109: Input.action_release("move_up")
			if i==129: Input.action_release("move_right")
		if id in ["twins","combo-q","thrusts","fists"]:
			var taps := [6,20,44] if id in ["twins","combo-q"] else ([6,20,40] if id=="thrusts" else [6,22,42])
			if i in taps: Input.action_press("attack")
			if i-2 in taps: Input.action_release("attack")
		if i == 6:
			if id in ["dash","backstep","roll"]: Input.action_press(h.evade_action())
			if id=="crosscut": Input.action_press("crescent")
			if id=="spin": Input.action_press("skill_r")
			if id=="leap": Input.action_press("leaping_slash")
			if id=="bash": Input.action_press("block")
			if id=="aegis": Input.action_press("block")
			if id in ["return","rush"]: Input.action_press("counter")
			if id in ["guard","block"]: Input.action_press("block")
		if i==9:
			for a in ["dash","roll","step_back","crescent","counter","skill_r","shield_bash","leaping_slash"]: Input.action_release(a)
		if (id in ["aegis","bash"] and i==(12 if id=="aegis" else 20)) or (id=="guard" and i==29):
			var hit := HitInfo.new()
			hit.attacker = m
			hit.source_pos = m.position if id in ["aegis","bash"] else dir*1.2
			hit.kind = &"monster"
			hit.raw_damage = 10.0
			hit.knock_dir = -dir
			hit.on_shield = true
			print("[06] ",id," ",h.receive_hit(hit))
		if id=="combo-q" and i==82: Input.action_press("crescent") # held over from the last cut: the fast Flurry
		if id=="combo-q" and i==85: Input.action_release("crescent")
		if id=="bash" and i==26: Input.action_press("shield_bash")
		if id=="bash" and i==28: Input.action_release("shield_bash")
		if id=="aegis" and i==18: Input.action_press("crescent")
		if id=="aegis" and i==21:
			Input.action_release("crescent")
			Input.action_release("block")
		await _step(1)
		if id in ["return","rush"] and m.hp<800 and i%6==0: print("[impact] ",id," ",i," ",m.hp)
		if i % 2 == 0: _save(id,i)
