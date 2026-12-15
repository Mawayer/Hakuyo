extends Node3D
## Optional memory trial in the original arena. The main story never receives gear or a Leaf.
const Ledger = preload("res://scripts/crossing/ledger.gd")
const PLATE = preload("res://assets/environment/crossing.png")
const GROUND = preload("res://shaders/crossing.gdshader")
const SEAL = preload("res://shaders/seal.gdshader")
const MAX_RANGE := 6.0
const SPEED := 14.0
const HALF_WIDTH := 0.6
const DANGER_RADIUS := 1.62
const INK_HP := [255.0, 310.0, 360.0]
const GOLD := Color("ffd178")
enum Stage { WAIT, DUEL, LETTER, HOME, FALLEN }
var stage := Stage.WAIT
var returned := 0
var elapsed := 0.0
var start_us := 0
var age := 0.0
var clock := 0.0
var wave_left := 0.0
var wave_pos := Vector3.ZERO
var direction := Vector3.ZERO
var seal := Vector3.ZERO
var seal_plane := MeshInstance3D.new()
var ground := ShaderMaterial.new()
var sigil := ShaderMaterial.new()
var warning := 0.0
var next_bell := 0.0
var note := ""
var note_left := 0.0
var casts := 0
var impacts := 0
var bells := 0
var dodges := 0
var interface
var muted := false
var autopilot := false
var _pictures := {}
var _album := "--album" in OS.get_cmdline_user_args()
var _seal_prewarm := 0
@onready var hero: Hero = $Hero
@onready var foe: Monster = $Monster
@onready var rig = $CameraRig
@onready var cam: Camera3D = $CameraRig/Camera3D

func _ready() -> void:
	if not Game.crossing:
		seal_plane.free()
		set_process(false)
		set_physics_process(false)
		set_process_input(false)
		return
	set_process(true)
	$HUD.visible = false
	$HUD.set_process(false)
	$UI.visible = false
	$Arena/Floor.visible = false
	$CameraRig/Camera3D/Background.visible = false
	# A static, true orthographic camera. Register the court to the XZ square.
	# Honor tuning.low_render_scale (0.75 on Low, 1.0 on Medium via F4) so Low stays inside budget.
	rig.target = null
	Game.set_quality(Game.quality)
	rig.global_position = Vector3.ZERO
	rig.set_process_unhandled_input(false)
	rig.zoom_size = 8.2
	rig.zoom_target = 8.2
	var basis_dusk := Basis.from_euler(Vector3(-asin(0.423),PI/4.0,0))
	cam.transform = Transform3D(basis_dusk, basis_dusk.z*30.0)
	cam.size = 8.2
	# Prevent the original camera focus interpolation from drifting on restart.
	rig.reset_physics_interpolation()
	for actor in [hero,foe]:
		var blob: MeshInstance3D = actor.get_node("BlobShadow")
		var mat: ShaderMaterial = blob.mesh.material.duplicate()
		mat.set_shader_parameter("shadow_color",Color(0.05,0.035,0.12,0.79))
		blob.material_override = mat
		blob.scale = Vector3.ONE * 1.17
	var quad := QuadMesh.new()
	quad.size = Vector2(8.32*16.0/9.0,8.32)
	var plane := MeshInstance3D.new()
	plane.mesh = quad
	plane.transform = Transform3D(basis_dusk,-basis_dusk.z*10.0)
	ground.shader = GROUND
	ground.set_shader_parameter("plate", PLATE)
	plane.material_override = ground
	add_child(plane)
	seal_plane.mesh = PlaneMesh.new()
	sigil.shader = SEAL
	sigil.render_priority = -5
	seal_plane.material_override = sigil
	# Prewarm seal.gdshader invisibly behind the opening title curtain so first red toll never hitches.
	seal_plane.scale = Vector3.ONE * 0.001
	seal_plane.visible = true
	_seal_prewarm = 3
	add_child(seal_plane)
	# Pre-build Crescent and Shield Counter slash arcs so first casts do not allocate meshes mid-frame.
	Fx.warm_arc(0.87, 164.0, 0.32)
	Fx.warm_arc(0.81, 110.0, 0.24)
	Fx.warm_arc(0.67, 110.0, 0.17)
	Fx.warm_arc(1.45, 90.0, 0.35)
	hero.position = Vector3(-0.96,0,1.85)
	foe.position = Vector3(1.2,0,-1.48)
	hero.facing_yaw = Hero.yaw_of(Vector3(1,0,0.05).normalized())
	foe.facing_yaw = Hero.yaw_of(Vector3(-0.22,0,1).normalized())
	hero.rotation.y = hero.facing_yaw
	foe.rotation.y = foe.facing_yaw
	hero.reset_physics_interpolation()
	foe.reset_physics_interpolation()
	foe.set_physics_process(false)
	foe.max_hp = INK_HP[0]
	foe.hp = foe.max_hp
	hero.crescent_released.connect(_cast)
	hero.dashed.connect(func(): dodges += 1)
	foe.died.connect(_drop)
	hero.died.connect(_lose)
	Game.note_posted.connect(_post)
	autopilot = "--benchmark" in OS.get_cmdline_user_args() or "--autopilot" in OS.get_cmdline_user_args()
	interface = Ledger.new()
	interface.trial = self
	add_child(interface)
	muted = AudioServer.is_bus_mute(0)
	_soundtrack()

func _process(_delta: float) -> void:
	if _seal_prewarm > 0:
		_seal_prewarm -= 1
		if _seal_prewarm == 0 and warning <= 0.0 and stage != Stage.LETTER:
			seal_plane.visible = false
			seal_plane.scale = Vector3.ONE
	var apart := cam.global_basis.inverse() * (foe.global_position - hero.global_position)
	var occlusion := 0.0
	if apart.z > 0.03 and absf(apart.y) < 1.03 and stage == Stage.DUEL:
		occlusion = 0.67 * (1.0 - smoothstep(0.10,0.55,absf(apart.x)))
	foe.visual.set_screen_door(occlusion)
	if not _album: return
	if stage == Stage.WAIT and clock>0.55: _photo("01-opening")
	if stage == Stage.DUEL:
		if hero.state == Hero.State.CRESCENT and hero.state_time > 0.36: _photo("02-crescent")
		if warning > 0.15 and warning < 0.62 and absf(apart.x)>0.45: _photo("04-toll")
		if hero.state == Hero.State.COUNTER and hero.state_time > 0.285: _photo("03-counter")
	if stage == Stage.LETTER and age > 0.8: _photo("05-seal")
	if stage == Stage.HOME and age > 1.15: _photo("06-ledger")

func _photo(id: String) -> void:
	if _pictures.has(id): return
	_pictures[id] = true
	await RenderingServer.frame_post_draw
	var base := OS.get_executable_path().get_base_dir() if OS.has_feature("template") else ProjectSettings.globalize_path("res://build")
	Game.save_screenshot(base.path_join(id+".png"))

func _input(event: InputEvent) -> void:
	if not event is InputEventKey or not event.pressed or event.echo: return
	match event.physical_keycode:
		KEY_R:
			get_viewport().set_input_as_handled()
			Game.restart()
		KEY_M:
			muted = not muted
			AudioServer.set_bus_mute(0, muted)
			_post("Sound off" if muted else "Sound on")

func _post(message: String) -> void:
	note = message
	note_left = 1.7

func _change(s: Stage) -> void:
	stage = s
	age = 0.0
	print("[crossing] counters landed ",hero.counters_landed)
	print("[crossing] %s  %.1fs   HP %d   Crescent %d/%d   bells %d   rolls %d" % [Stage.keys()[s],elapsed,hero.hp,impacts,casts,bells,dodges])

func _physics_process(delta: float) -> void:
	if not Game.crossing: return
	age += delta
	clock += delta
	note_left -= delta
	if stage == Stage.WAIT:
		if (autopilot and (not _album or age > 1.0)) or Input.get_vector("move_left","move_right","move_up","move_down").length() > 0.0 or Input.is_action_pressed("attack") or Input.is_action_pressed("crescent") or Input.is_action_pressed("dash") or Input.is_action_pressed("block"):
			start_us = Time.get_ticks_usec()
			_begin_duel()
		return
	if stage in [Stage.HOME,Stage.FALLEN]: return
	elapsed += delta
	if stage == Stage.LETTER:
		sigil.set_shader_parameter("fill", fmod(age,1.0))
		if age > 1.45 and hero.position.distance_to(seal)<0.83:
			_restore()
		return
	if wave_left>0.0:
		_advance_wave(delta)
	if stage != Stage.DUEL: return
	next_bell -= delta
	if warning > 0.0:
		warning -= delta
		sigil.set_shader_parameter("fill",1.0-maxf(0,warning)/1.13)
		if warning<=0.0: _strike_bell()
	elif next_bell<=0.0:
		warning = 1.13
		bells += 1
		_mark(hero.position, DANGER_RADIUS, true)
		_chime(0.58)
	# Each echo can find the Ward even at opposite corners after the return.
	if foe.state == Monster.State.IDLE and foe.position.distance_to(hero.position)>Game.tuning.monster_notice_range:
		foe._set_state(Monster.State.NOTICE)

func _begin_duel() -> void:
	_change(Stage.DUEL)
	next_bell = 6.0 if returned==0 else 3.8
	foe.committed_swipe = returned > 0
	foe.set_physics_process(true)

func _mark(where: Vector3, radius: float, danger: bool) -> void:
	seal = where
	seal_plane.position = where + Vector3.UP*0.04
	seal_plane.scale = Vector3.ONE * radius / 0.96
	seal_plane.visible = true
	sigil.set_shader_parameter("danger", danger)
	sigil.set_shader_parameter("fill",0.0)

func _strike_bell() -> void:
	seal_plane.visible = false
	next_bell = [6.1,4.8,3.7][returned]
	Fx.ring(seal, DANGER_RADIUS*2.2, Fx.COLOR_RED,0.32)
	Fx.sparks(seal+Vector3.UP*0.15, Vector3.UP, Fx.COLOR_RED,1.1)
	Sfx.play(&"swing_heavy")
	if hero.position.distance_to(seal) > DANGER_RADIUS: return
	var hit := HitInfo.new()
	hit.kind = &"toll"
	hit.attacker = foe
	hit.source_pos = seal
	hit.unblockable = true
	hit.raw_damage = 22.0
	hit.knock_dir = seal.direction_to(hero.position)
	hit.knockback = 3.0
	hit.stagger = 0.21
	hit.hitstop = 0.045
	hit.shake = 0.38
	if hero.receive_hit(hit) == &"evaded":
		_post("Through the toll")

func _cast(origin: Vector3, dir: Vector3) -> void:
	if stage != Stage.DUEL:
		hero.reserve.mp = minf(Hero.MP_MAX, hero.reserve.mp + Hero.CRESCENT_COST)
		hero.crescent_cd = 0.0
		return
	casts += 1
	direction = dir
	wave_pos = origin
	wave_left = MAX_RANGE
	var at := origin + Vector3.UP*0.56
	Fx.slash(at,dir,0.87,164,0.32,GOLD,0.22,false,0.28)
	for i in 2:
		var rim := 0.81 - 0.14*i
		Fx.slash(at-dir*rim,dir,rim,110,0.24 if i==0 else 0.17,
			Color("ff4261") if i==0 else Color("bf81ff"), MAX_RANGE/SPEED,false,0.18,dir*SPEED)
	Sfx.play(&"swing_heavy")
	_chime(1.86)

func _advance_wave(delta: float) -> void:
	var old := wave_pos
	var step := minf(wave_left,delta*SPEED)
	wave_left -= step
	wave_pos += direction*step
	if not foe.can_be_hit(): return
	var contact := Geometry3D.get_closest_point_to_segment(foe.position,old,wave_pos)
	if contact.distance_to(foe.position)>HALF_WIDTH+foe.hit_radius(): return
	wave_left = 0.0
	Fx.finish_crescent()
	impacts += 1
	var hit := HitInfo.new()
	hit.attacker = hero
	hit.kind = &"crescent"
	hit.source_pos = old
	hit.raw_damage = hero.attack_damages()[0]*2.2
	hit.is_crit = randf() < hero.crit_rate
	hit.crit_multiplier = hero.crit_damage
	hit.knock_dir = direction
	hit.knockback = 5.5
	hit.stagger = 0.49
	hit.hitstop = 0.054
	hit.shake = 0.32
	hit.contact = contact + Vector3.UP*0.55
	foe.take_hit(hit)
	hero.record_skill_hit(hit)
	Fx.hit_feel(hit)
	Fx.enemy_hit(foe.position,hit)
	Fx.ring(foe.position,1.9,GOLD)
	Sfx.play(&"hit_crit")

func _drop() -> void:
	_change(Stage.LETTER)
	hero.counter_window = 0
	Fx.finish_crescent()
	wave_left = 0
	warning = 0
	var v := hero.position.normalized()
	if v.length()<0.5: v = Vector3.RIGHT
	_mark(-v*3.15,0.83,false)
	_chime(1.35)
	_post(["A ferry token","A passenger list","A familiar hand"][returned])

func _restore() -> void:
	returned += 1
	seal_plane.visible = false
	Fx.ring(seal,3.3,GOLD,0.62)
	Fx.sparks(seal+Vector3.UP*0.45,Vector3.UP,GOLD,1.8)
	_chime([1.0,1.25,1.5][returned-1])
	var t := create_tween()
	t.tween_method(func(x: float): ground.set_shader_parameter("dawn",x), (returned-1)/3.0,returned/3.0,1.15)
	hero.hp = minf(hero.hp+30,hero.max_hp)
	hero.hp_changed.emit(hero.hp,hero.max_hp)
	hero.reserve.mp = Hero.MP_MAX
	if returned == 3:
		_change(Stage.HOME)
		foe.visible = false
		print("[crossing] wall seconds ",(Time.get_ticks_usec()-start_us)/1e6)
		return
	foe.max_hp = INK_HP[returned]
	foe.respawn()
	_begin_duel()

func _lose() -> void:
	_change(Stage.FALLEN)
	seal_plane.visible = false
	warning = 0.0
	foe.passive = true

var music: AudioStreamPlayer
var bell: AudioStreamPlayer
func _exit_tree() -> void:
	if Game.crossing: Fx.finish_crescent()
	if music: music.stop()
	if bell: bell.stop()

func _soundtrack() -> void:
	bell = AudioStreamPlayer.new()
	bell.stream = preload("res://assets/sfx/ferry_bell.wav")
	bell.max_polyphony = 4
	bell.volume_db = -5
	add_child(bell)
	music = AudioStreamPlayer.new()
	music.stream = preload("res://assets/sfx/ferry_dusk.wav")
	music.volume_db = -7
	add_child(music)
	music.finished.connect(music.play)
	music.play()

func _chime(pitch: float) -> void:
	bell.pitch_scale = pitch
	bell.play()
