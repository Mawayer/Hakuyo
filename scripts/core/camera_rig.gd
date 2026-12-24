extends Node3D
## The camera rig, with two modes. ISO (the default) is the fixed orthographic isometric camera
## described here. OTS (V) is the over-the-shoulder perspective camera: the mouse turns the view,
## WASD is relative to it (ground_right / ground_up) and attacks go where it looks
## (aim_direction_from). See the "over the shoulder" section at the end.
##
## Isometric:
## The rig sits on the ground at its look target; the Camera3D child is placed
## camera_distance back along the view direction. All values come from tuning.tres.
## Follows `target` with smoothing, but never drifts more than
## camera_follow_max_offset from the arena centre, so the whole floor stays in view.
## Zoom: mouse wheel or = / - (physical keys) from camera_ortho_size (widest) in to
## camera_zoom_min_size; zoomed in, the follow range grows so the hero stays near the
## centre. A game starts at camera_start_size; the zoom level is remembered in
## user://settings.cfg (with the start size it was saved against, see _ready).
##
## In both modes, holding free_look (Alt) turns the view round the hero with the mouse (D227). It is a look and no
## more: walking and aim keep the way they had, and the view swings back when the key is let go.

@export var target_path: NodePath

@onready var camera: Camera3D = $Camera3D
var target: Node3D

## Screen shake: trauma 0..1, offset = shake_max_px * trauma^2 * noise. Decays in real time.
var trauma := 0.0
## A blow's push (Impact): pixels of a 1080-line screen, right and up, and how far through it is.
var _push := Vector2.ZERO
var _push_t := 0.0
var _push_time := 0.0
var _push_at := Vector3.ZERO
var _noise := FastNoiseLite.new()
var _noise_t := 0.0
var _last_us := 0
## Zoom punch: briefly narrows the ortho view (fraction), recovers in real time.
var _punch := 0.0
var _zoom := 0.0  ## what this frame shows of it
## Current view height (m) and where it is easing to.
var zoom_size := 0.0
var zoom_target := 0.0
var _widest := 0.0
## Boss arena (set_arena_view): the floor half-extent to frame and follow (0 = the tuning arena).
var _arena_extent := 0.0
## Isometric, a boss fight (frame_fight): who the view keeps in it besides the hero.
var _foe: Variant  ## a BossBellWarden
var _snap := 0  # frames left in which that view is set at once: the fighters have just been put in their places
## Shares of the screen neither fighter may stand in: what the HUD covers above and below, and its two sides. The
## warnings may go under the HUD, but not off the screen.
const HUD_ABOVE := 0.13
const HUD_BELOW := 0.165
const SIDE := 0.06
const EDGE := 0.015
## How fast that view widens and narrows again (per second): it opens for a blow, and closes without anyone noticing.
const FRAME_WIDEN := 5.0
const FRAME_NARROW := 2.0
## On a map the camera stays on the hero, at his height; in the arena it keeps near the centre of the floor.
@export var roams := false
const SETTINGS := "user://settings.cfg"

enum Mode { ISO, OTS }
var mode := Mode.ISO
## Where the OTS camera looks (radians). Yaw 0 looks toward -Z; a negative pitch looks down.
var ots_yaw := 0.0
var ots_pitch := 0.0
## The player's own OTS zoom (m), before the boss arena's extra distance.
var ots_distance := 0.0
## The same for the fight view, once the player has scrolled in a fight (0 = not yet).
var ots_fight_distance := 0.0
## How far free_look has turned the view from where it belongs: yaw, pitch (radians).
var look_off := Vector2.ZERO
const LOOK_BACK := 9.0  ## how fast it swings back (per second)
const ISO_PITCH := Vector2(-80.0, -15.0)  ## how far it may tip the isometric view (degrees)
var _ots_dist := 0.0  ## eased toward the zoom, before walls
var _ots_cam_dist := 0.0  ## after walls
var _ots_shoulder := 0.0
var _ots_height := 0.0
## 0 = the quiet view over the shoulder, 1 = the fight view.
var fight := 0.0
var _ots_pivot := Vector3.ZERO
var _arriving := 0  ## frames left of an arrival: his drawn place is the old one until the next physics tick
var _skip_motion := false
var _probe := SphereShape3D.new()
var _probe_query := PhysicsShapeQueryParameters3D.new()
var _aim_query := PhysicsRayQueryParameters3D.new()
var _background: MeshInstance3D
var _background_size := Vector2.ZERO
## One mouse event turns at most this many pixels' worth (no whip after a focus change).
const MOUSE_SPIKE_PX := 250.0
const FLOOR_CLEARANCE := 0.35
const WALL_LAYER := 1
const ENEMY_LAYER := 4
## Isometric floor height on screen per metre of half-extent (2 x sqrt 2 x sin 30 deg = 1.41, plus the boss height).
const ARENA_VIEW_PER_EXTENT := 1.85
## A talk's shot (frame_talk), or null. Over the shoulder the view glides there and back in TALK_TIME; from the isometric
## view, or when it would swing round more than TALK_TURN, it cuts there and settles the last TALK_SETTLE metres.
var _talk: TalkShot
var _talk_k := 0.0
var _talk_glides := false
var _talk_over := false
var _talk_shown := false
const TALK_TIME := 0.55
const TALK_TURN := deg_to_rad(70.0)
const TALK_SETTLE := 0.22


func _ready() -> void:
	# Moved in _process on real time (follow, shake, zoom punch) and follows the
	# hero's interpolated transform, so the rig itself is not physics-interpolated.
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	_noise.frequency = 0.08
	_noise.fractal_octaves = 1
	if not target_path.is_empty():
		target = get_node_or_null(target_path) as Node3D
	var cfg := ConfigFile.new()
	cfg.load(SETTINGS)
	zoom_target = start_zoom(cfg)
	zoom_size = zoom_target
	var t := Game.tuning
	ots_distance = clampf(float(cfg.get_value("camera", "ots_distance", t.ots_distance_default)),
			t.ots_distance_min, t.ots_distance_max)
	ots_fight_distance = minf(float(cfg.get_value("camera", "ots_fight_distance", 0.0)), t.ots_distance_max)
	_background = camera.get_node_or_null("Background") as MeshInstance3D
	if _background and _background.mesh is QuadMesh:
		_background_size = (_background.mesh as QuadMesh).size
	_probe_query.shape = _probe
	_probe_query.collision_mask = WALL_LAYER
	apply_settings()
	Game.tuning_reloaded.connect(apply_settings)
	if target:
		global_position = _goal()
	reset_physics_interpolation()
	# --tera-cam, or the mode the player last used (tests and captures always start isometric)
	if Game.start_ots_camera or (not Game.automated and str(cfg.get_value("camera", "mode", "iso")) == "ots"):
		Game.start_ots_camera = false
		set_mode.call_deferred(Mode.OTS, false)


func apply_settings() -> void:
	var t := Game.tuning
	if is_ots():
		camera.projection = Camera3D.PROJECTION_PERSPECTIVE
		camera.keep_aspect = Camera3D.KEEP_HEIGHT
		camera.fov = t.ots_fov_deg
		camera.near = 0.1
		camera.far = 220.0  # past the background quad (150 m)
		return
	if _background:
		_background.scale = Vector3.ONE
	_aim_iso()
	camera.projection = Camera3D.PROJECTION_ORTHOGONAL
	camera.keep_aspect = Camera3D.KEEP_HEIGHT
	zoom_target = _clamp_zoom(zoom_target)
	camera.size = zoom_size
	camera.near = 0.1
	camera.far = t.camera_distance + 200.0


func _aim_iso() -> void:
	var t := Game.tuning
	var b := Basis.from_euler(Vector3(deg_to_rad(t.camera_pitch_deg) + look_off.y, deg_to_rad(t.camera_yaw_deg) + look_off.x, 0.0))
	camera.transform = Transform3D(b, b.z * t.camera_distance)


## The view a game starts at: camera_start_size, or the zoom saved in `cfg`. A saved zoom
## counts only while the start size it was saved against is still the same, so a new
## camera_start_size is seen once, then the player's own zoom is kept again.
func start_zoom(cfg: ConfigFile) -> float:
	var start := Game.tuning.camera_start_size
	if is_equal_approx(float(cfg.get_value("camera", "zoom_start", -1.0)), start):
		start = float(cfg.get_value("camera", "zoom_size", start))
	return _clamp_zoom(start)


func _clamp_zoom(size: float) -> float:
	var t := Game.tuning
	return clampf(size, minf(t.camera_zoom_min_size, widest_size()), widest_size())


## The widest view (m of height). A bigger arena than the tuning one (boss mode) widens it so
## the whole floor fits: the isometric floor is about 1.85 x half_extent (1.41 plus the boss height and the follow offset) tall on screen.
func widest_size() -> float:
	var t := Game.tuning
	return maxf(t.camera_ortho_size, _arena_extent * ARENA_VIEW_PER_EXTENT) if _arena_extent > 0.0 else t.camera_ortho_size


## How far from the arena centre the camera may follow the hero at full zoom-in.
func follow_extent() -> float:
	return _arena_extent if _arena_extent > 0.0 else Game.tuning.arena_half_extent


## Frames a bigger floor (half_extent > 0, zoomed out to see all of it) or goes back to the normal
## arena (0, back to the player's own zoom). Not saved to settings.
func set_arena_view(half_extent: float) -> void:
	_foe = null
	_arena_extent = maxf(half_extent, 0.0)
	if _arena_extent > 0.0:
		zoom_target = widest_size()
	else:
		zoom_target = start_zoom(_settings_cfg())
	zoom_target = _clamp_zoom(zoom_target)


## The isometric view of a boss fight (D205): the player's own zoom, which opens further only while the hero, `foe`
## and the reach of his warnings need it, and looks between the two. Call it after set_arena_view.
func frame_fight(foe: Monster) -> void:
	_foe = foe
	_widest = widest_size()
	zoom_target = start_zoom(_settings_cfg())
	_snap = 4


func _framing() -> bool:
	return is_instance_valid(_foe) and _foe.is_inside_tree() and target is Hero


## All that the view must hold, along the screen's x (0) or y (1) in metres: [from, to, share of the view to leave free
## before it, and after it].
func _fight_spans(axis: int) -> Array:
	var b := camera.global_basis
	var along := b.x if axis == 0 else b.y
	var tilt := 1.0 if axis == 0 else ground_up().dot(b.y)  # how tall a circle on the ground looks
	var out := []
	for row: Array in [[target, Hero.RADIUS, 1.2], [_foe, _foe.hit_radius(), _foe.HEIGHT]]:
		var at: float = (row[0] as Node3D).get_global_transform_interpolated().origin.dot(along)
		if axis == 0:
			out.append([at - row[1], at + row[1], SIDE, SIDE])
		else:
			out.append([at, at + row[2] * b.y.y, HUD_BELOW, HUD_ABOVE])
	for circle: Array in _foe.warning_circles():
		var at: float = circle[0].dot(along)
		out.append([at - circle[1] * tilt, at + circle[1] * tilt, EDGE, EDGE])
	return out


## The height of view (m) the fight needs, at most the whole floor.
func _fight_size() -> float:
	var vp := get_viewport().get_visible_rect().size
	var need := 0.0
	for axis: int in 2:
		var spans := _fight_spans(axis)
		var shape := vp.x / maxf(vp.y, 1.0) if axis == 0 else 1.0
		for low: Array in spans:
			for high: Array in spans:
				need = maxf(need, (high[1] - low[0]) / (1.0 - low[2] - high[3]) / shape)
	return minf(need, widest_size())


## Between the two, moved only as far as it takes to keep everything in the view.
func _fight_goal() -> Vector3:
	var vp := get_viewport().get_visible_rect().size
	var at := [0.0, 0.0]
	for axis: int in 2:
		var spans := _fight_spans(axis)
		var size := zoom_size * (vp.x / maxf(vp.y, 1.0) if axis == 0 else 1.0)
		var from := -INF
		var to := INF
		for s: Array in spans:
			from = maxf(from, s[1] - size * (0.5 - s[3]))
			to = minf(to, s[0] + size * (0.5 - s[2]))
		var middle: float = (minf(spans[0][0], spans[1][0]) + maxf(spans[0][1], spans[1][1])) * 0.5
		at[axis] = clampf(middle, from, to) if from <= to else (from + to) * 0.5
	return ground_right() * at[0] + ground_up() * (at[1] / ground_up().dot(camera.global_basis.y))


func _settings_cfg() -> ConfigFile:
	if Game.automated and _test_cfg:
		return _test_cfg
	var cfg := ConfigFile.new()
	cfg.load(SETTINGS)
	if Game.automated:
		_test_cfg = cfg
	return cfg


static var _test_cfg: ConfigFile  ## a test's zoom stays here, and the player's file as it is


## For a scene: the camera goes to look at a place on the map, `wide` metres of half-extent in view; null
## brings it back to the hero. Over the shoulder it swings round the place instead of the hero.
func look_at_place(place: Node3D, hero: Node3D, wide := 8.0) -> void:
	target = place if place else hero
	set_arena_view(wide if place else 0.0)


## steps > 0 zooms in, < 0 out (one step = camera_zoom_step of the view).
func zoom_by(steps: float) -> void:
	zoom_target = _clamp_zoom(zoom_target * pow(1.0 - Game.tuning.camera_zoom_step, steps))
	var cfg := _settings_cfg()
	cfg.set_value("camera", "zoom_size", zoom_target)
	cfg.set_value("camera", "zoom_start", Game.tuning.camera_start_size)
	if not Game.automated:
		cfg.save(SETTINGS)


## 0 = widest view, 1 = closest.
func zoom_frac() -> float:
	var t := Game.tuning
	var hi := widest_size()
	var lo := minf(t.camera_zoom_min_size, hi)
	return 0.0 if hi - lo < 0.001 else (hi - zoom_size) / (hi - lo)


func _unhandled_input(event: InputEvent) -> void:
	var mb := event as InputEventMouseButton
	if mb and mb.pressed:
		if mb.button_index == MOUSE_BUTTON_WHEEL_UP:
			_zoom_input(1.0)
		elif mb.button_index == MOUSE_BUTTON_WHEEL_DOWN:
			_zoom_input(-1.0)
	if event.is_action_pressed("zoom_in"):
		_zoom_input(1.0)
	elif event.is_action_pressed("zoom_out"):
		_zoom_input(-1.0)


func _zoom_input(steps: float) -> void:
	if talking():
		return
	if is_ots():
		ots_zoom_by(steps)
	else:
		zoom_by(steps)


## Mouse look. In _input, so no HUD control under the captured (centred) cursor can eat it.
func _input(event: InputEvent) -> void:
	var mm := event as InputEventMouseMotion
	if mm == null or Input.mouse_mode != Input.MOUSE_MODE_CAPTURED:
		return
	if _skip_motion:
		_skip_motion = false
		return
	look(mm.screen_relative)


func zoom_punch(amount: float) -> void:
	_punch = maxf(_punch, amount)


func add_trauma(amount: float) -> void:
	trauma = clampf(maxf(trauma, amount), 0.0, 1.0)


## Pushes the view `px` pixels the way a blow at `at` goes, for `seconds` in all. A weaker blow doesn't
## cut a stronger one short.
func push(dir: Vector3, px: float, seconds: float, at: Vector3) -> void:
	if px < _push_now().length():
		return
	var b := camera.global_basis
	var way := Vector2(dir.dot(b.x), dir.dot(b.y))
	if way.length() < 0.05:  # straight into the picture
		way = Vector2(0.0, -1.0)  # down, as for a slam
	_push = way.normalized() * px
	_push_t = 0.0
	_push_time = seconds
	_push_at = at


## All of it on the first frame, then back past the middle and home.
func _push_now() -> Vector2:
	if _push_t >= _push_time:
		return Vector2.ZERO
	var k := _push_t / _push_time
	return _push * (1.0 - k) * (1.0 - k) * cos(TAU * 1.25 * k)


## Metres that one pixel of a 1080-line screen covers at `at`.
func _pixel(at: Vector3) -> float:
	if camera.projection == Camera3D.PROJECTION_ORTHOGONAL:
		return camera.size / 1080.0
	var depth := maxf((at - camera.global_position).dot(-camera.global_basis.z), 0.5)
	return 2.0 * depth * tan(deg_to_rad(camera.fov) * 0.5) / 1080.0


func _process(delta: float) -> void:
	var now := Time.get_ticks_usec()
	var real_dt := 0.0 if _last_us == 0 else minf((now - _last_us) / 1_000_000.0, 0.1)
	_last_us = now
	_update_shake(real_dt)
	_zoom = _punch * Game.camera_shake
	_punch = move_toward(_punch, 0.0, real_dt * 0.25)
	if _arriving > 0 and not get_tree().paused:
		_arriving -= 1
		_take_place()
	_ease_look_back(real_dt)
	if is_ots():
		_process_ots(real_dt)
	else:
		_process_iso(delta, real_dt)
	_process_talk(real_dt)


func _process_iso(delta: float, real_dt: float) -> void:
	if widest_size() != _widest:  # widest view changed (tuning / tools): apply at once
		_widest = widest_size()
		zoom_target = _clamp_zoom(zoom_target)
		zoom_size = zoom_target
	var size := zoom_target
	var rate := 12.0
	if _framing():
		size = maxf(zoom_target, _fight_size())
		rate = FRAME_WIDEN if size > zoom_size else FRAME_NARROW
	_snap = maxi(_snap - 1, 0)
	zoom_size = lerpf(zoom_size, size, 1.0 if _snap > 0 else 1.0 - exp(-rate * real_dt))
	if absf(zoom_size - size) < 0.001:
		zoom_size = size
	camera.size = zoom_size * (1.0 - _zoom)
	if target == null:
		return
	var k := 1.0 if _snap > 0 else 1.0 - exp(-Game.tuning.camera_follow_smoothing * delta)
	global_position = global_position.lerp(_goal(), k)


func _update_shake(real_dt: float) -> void:
	var off := Vector2.ZERO
	if _push_t < _push_time:
		off = _push_now() * _pixel(_push_at)
		_push_t += real_dt
	if trauma > 0.0 and target != null:
		var t := Game.tuning
		_noise_t += real_dt * 60.0
		off += Vector2(_noise.get_noise_2d(_noise_t, 0.0), _noise.get_noise_2d(0.0, _noise_t + 100.0)) \
				* t.shake_max_px * trauma * trauma * _pixel(target.global_position)
		trauma = maxf(trauma - t.shake_decay * real_dt, 0.0)
	camera.h_offset = off.x * Game.camera_shake
	camera.v_offset = off.y * Game.camera_shake


func _goal() -> Vector3:
	if _framing() and look_off == Vector2.ZERO:
		return _fight_goal()
	var p := target.get_global_transform_interpolated().origin
	if roams or look_off != Vector2.ZERO:  # he is what the view turns round
		return p
	var t := Game.tuning
	var reach := lerpf(t.camera_follow_max_offset, maxf(follow_extent(), t.camera_follow_max_offset), zoom_frac())
	var flat := Vector2(p.x, p.z).limit_length(reach)
	return Vector3(flat.x, 0.0, flat.y)


## Screen-space right / up directions projected onto the ground plane.
func ground_right() -> Vector3:
	var x := camera.global_basis.x
	return Vector3(x.x, 0.0, x.z).normalized()


func ground_up() -> Vector3:
	var z := camera.global_basis.z
	return Vector3(-z.x, 0.0, -z.z).normalized()


## The same two ways without free_look's turn: what the walking keys go by.
func walk_right() -> Vector3:
	return ground_right().rotated(Vector3.UP, -look_off.x)


func walk_up() -> Vector3:
	return ground_up().rotated(Vector3.UP, -look_off.x)


func looking_around() -> bool:
	return look_off != Vector2.ZERO


## Lets go of the key: back the shorter way round.
func _ease_look_back(real_dt: float) -> void:
	if look_off == Vector2.ZERO or Game.free_look_wanted():
		return
	look_off *= exp(-LOOK_BACK * real_dt)
	if look_off.length() < 0.002 or real_dt <= 0.0 and get_tree().paused:
		look_off = Vector2.ZERO
	if not is_ots():
		_aim_iso()


## World point on the plane Y = height under a screen (viewport) position.
func screen_to_ground(screen_pos: Vector2, height := 0.0) -> Vector3:
	var origin := camera.project_ray_origin(screen_pos)
	var dir := camera.project_ray_normal(screen_pos)
	if absf(dir.y) < 0.0001:
		return Vector3(origin.x, height, origin.z)
	var t := (height - origin.y) / dir.y
	return origin + dir * t


# ================================================================ over the shoulder
func is_ots() -> bool:
	return mode == Mode.OTS


func toggle_mode() -> void:
	set_mode(Mode.ISO if is_ots() else Mode.OTS)


## `remember` keeps the choice for the next launch.
func set_mode(next: Mode, remember := true) -> void:
	if next == mode:
		return
	_drop_talk()
	mode = next
	look_off = Vector2.ZERO
	_take_place()
	if remember and not Game.automated:
		var cfg := _settings_cfg()
		cfg.set_value("camera", "mode", "ots" if is_ots() else "iso")
		cfg.save(SETTINGS)


## He was put somewhere else: the camera is there with him at once, instead of crossing the island to him.
func arrive() -> void:
	_drop_talk()
	_arriving = 3
	_take_place()


## Where this camera stands when nothing led up to it.
func _take_place() -> void:
	var hero := target as Hero
	if is_ots():
		# start straight behind the hero
		var f := hero.forward() if hero else ground_up()
		ots_yaw = atan2(-f.x, -f.z)
		ots_pitch = deg_to_rad(Game.tuning.ots_pitch_default_deg)
		apply_settings()
		fight = 1.0 if _fighting() else 0.0
		_ots_dist = _ots_zoom_distance()
		_ots_cam_dist = _ots_dist
		_ots_shoulder = _ots_shoulder_goal()
		if target:
			_ots_pivot = _ots_pivot_goal()
		_process_ots(0.0)
	else:
		apply_settings()
		camera.size = zoom_size
		if hero:
			hero.visual.set_screen_door(0.0)
		if target:
			global_position = _goal()
	camera.reset_physics_interpolation()
	reset_physics_interpolation()


# ================================================================ a talk
## Shows `shot` until end_talk, whichever mode is on. The mode goes on underneath, so it is there to come back to.
func frame_talk(shot: TalkShot) -> void:
	_talk = shot
	_talk_over = false
	_talk_k = 0.0
	_talk_glides = is_ots() and _turn_to_talk() < TALK_TURN


func end_talk() -> void:
	if _talk == null:
		return
	if is_ots() and _turn_to_talk() < TALK_TURN and _talk_shown:
		_talk_glides = true
		_talk_k = 1.0
	else:
		_talk_glides = false
	_talk_over = true


func talking() -> bool:
	return _talk != null and not _talk_over


## The angle between the view the mode would show and the talk's.
func _turn_to_talk() -> float:
	return Basis.from_euler(Vector3(ots_pitch, ots_yaw, 0.0)).z.angle_to(_talk.view.basis.z)


func _drop_talk() -> void:
	_talk = null
	_talk_over = false
	if _talk_shown:
		_talk_shown = false
		apply_settings()  # the isometric camera's own place and lens


## After the mode has put the camera in its place. A scene that shows somewhere else (look_at_place) goes first.
func _process_talk(real_dt: float) -> void:
	if _talk == null:
		return
	if _talk_over and (not _talk_glides or _talk_k <= 0.0) or not target is Hero:
		var over := _talk_over
		var shot := _talk
		_drop_talk()
		if not over:
			_talk = shot  # back to the talk once the scene is over
		return
	_talk_k = move_toward(_talk_k, 0.0 if _talk_over else 1.0, real_dt / TALK_TIME)
	var k := smoothstep(0.0, 1.0, _talk_k)
	var to := _talk.view
	var lens := TalkShot.LENS_DEG
	var near := _talk.near()
	if _talk_glides:
		to = camera.global_transform.interpolate_with(to, k)
		lens = lerpf(camera.fov, lens, k)
		near = lerpf(0.1, near, k * k * k)
	else:
		to.origin += to.basis.z * TALK_SETTLE * (1.0 - k)
	if not _talk_shown:
		_talk_shown = true
		camera.projection = Camera3D.PROJECTION_PERSPECTIVE
	camera.near = near
	camera.global_transform = to
	camera.fov = lens
	(target as Hero).visual.set_screen_door(0.0)
	_fit_background()


## The next mouse motion is the jump to the captured centre, not the player.
func ignore_next_motion() -> void:
	_skip_motion = true


## Turns the view by a mouse movement in screen pixels: over the shoulder for good, with free_look held for as long.
func look(pixels: Vector2) -> void:
	var t := Game.tuning
	var p := pixels.limit_length(MOUSE_SPIKE_PX)
	var sens := deg_to_rad(t.ots_mouse_sensitivity)
	if Game.free_look_wanted():
		var rest := ots_pitch if is_ots() else deg_to_rad(t.camera_pitch_deg)
		var low := t.ots_pitch_min_deg if is_ots() else ISO_PITCH.x
		var high := t.ots_pitch_max_deg if is_ots() else ISO_PITCH.y
		look_off.x = wrapf(look_off.x - p.x * sens, -PI, PI)
		look_off.y = clampf(rest + look_off.y - p.y * sens * (-1.0 if t.ots_invert_y else 1.0), deg_to_rad(low), deg_to_rad(high)) - rest
		if not is_ots():
			_aim_iso()
		return
	if not is_ots():
		return
	ots_yaw = wrapf(ots_yaw - p.x * sens, -PI, PI)
	ots_pitch = clampf(ots_pitch - p.y * sens * (-1.0 if t.ots_invert_y else 1.0),
			deg_to_rad(t.ots_pitch_min_deg), deg_to_rad(t.ots_pitch_max_deg))


func ots_zoom_by(steps: float) -> void:
	var t := Game.tuning
	var name := "ots_fight_distance" if _fighting() else "ots_distance"
	var now := _fight_distance() if _fighting() else ots_distance
	set(name, clampf(now - steps * t.ots_zoom_step, t.ots_distance_min, t.ots_distance_max))
	if not Game.automated:
		var cfg := _settings_cfg()
		cfg.set_value("camera", name, get(name))
		cfg.save(SETTINGS)


func _fight_distance() -> float:
	return ots_fight_distance if ots_fight_distance > 0.0 else maxf(ots_distance, Game.tuning.ots_fight_distance)


## The player's zoom, pulled back further in the boss arena. A fight never pulls it back twice.
func _ots_zoom_distance() -> float:
	var t := Game.tuning
	var quiet := ots_distance + (t.ots_boss_distance_bonus if _arena_extent > t.arena_half_extent else 0.0)
	return lerpf(quiet, _fight_distance() if ots_fight_distance > 0.0 else maxf(quiet, t.ots_fight_distance), smoothstep(0.0, 1.0, fight))


func _ots_shoulder_goal() -> float:
	return lerpf(Game.tuning.ots_shoulder_x, Game.tuning.ots_fight_shoulder_x, smoothstep(0.0, 1.0, fight))


## Above the hero's feet. A low ceiling keeps the fight view under it.
func _ots_pivot_goal() -> Vector3:
	var t := Game.tuning
	var at := target.get_global_transform_interpolated().origin + Vector3.UP * t.ots_pivot_height
	var up := Vector3.UP * (t.ots_fight_pivot_height - t.ots_pivot_height) * smoothstep(0.0, 1.0, fight)
	if up != Vector3.ZERO:
		_probe.radius = t.ots_collision_radius
		up = _probe_travel(at, up)
	_ots_height = t.ots_pivot_height + up.y
	return at + up


func _fighting() -> bool:
	var hero := target as Hero
	return Game.fight_camera and hero != null and hero.in_combat()


func _process_ots(real_dt: float) -> void:
	if target == null:
		return
	var t := Game.tuning
	var on := _fighting()
	fight = move_toward(fight, 1.0 if on else 0.0, real_dt / maxf(t.ots_fight_ease_in if on else t.ots_fight_ease_out, 0.01))
	_ots_pivot = _ots_pivot.lerp(_ots_pivot_goal(), 1.0 - exp(-t.ots_follow_smoothing * real_dt))
	global_position = _ots_pivot
	var b := Basis.from_euler(Vector3(ots_pitch + look_off.y, ots_yaw + look_off.x, 0.0))
	# the shoulder step, then back: walls stop both, so the camera stays inside them
	_probe.radius = t.ots_collision_radius
	var side := _probe_travel(_ots_pivot, b.x * _ots_shoulder_goal())
	_ots_shoulder = minf(side.length(), move_toward(_ots_shoulder, _ots_shoulder_goal(), 2.0 * real_dt))
	var anchor := _ots_pivot + b.x * _ots_shoulder
	_ots_dist = lerpf(_ots_dist, _ots_zoom_distance(), 1.0 - exp(-12.0 * real_dt))
	var free := _probe_travel(anchor, b.z * _ots_dist).length() if t.ots_wall_collision else _ots_dist
	if free < _ots_cam_dist:
		_ots_cam_dist = free
	else:
		_ots_cam_dist = move_toward(_ots_cam_dist, free, t.ots_collision_pull_out_speed * real_dt)
	var at := anchor + b.z * _ots_cam_dist
	at.y = maxf(at.y, (_ots_pivot.y - _ots_height if roams else 0.0) + FLOOR_CLEARANCE)
	camera.global_transform = Transform3D(b, at)
	# the lens that shows everything as much larger as the isometric view's smaller size does
	camera.fov = rad_to_deg(2.0 * atan(tan(deg_to_rad(t.ots_fov_deg) * 0.5) * (1.0 - _zoom)))
	var hero := target as Hero
	if hero:
		# dithered away when a wall pushes the camera into them
		var near := clampf(inverse_lerp(t.ots_hero_fade_start, t.ots_hero_fade_end, _ots_cam_dist), 0.0, 1.0)
		hero.visual.set_screen_door(0.72 * near)
	_fit_background()


## How much of `motion` a small sphere can travel from `from` before a wall.
func _probe_travel(from: Vector3, motion: Vector3) -> Vector3:
	if not is_inside_tree() or get_world_3d() == null:
		return motion
	_probe_query.exclude = _see_through()
	_probe_query.transform = Transform3D(Basis.IDENTITY, from)
	_probe_query.motion = motion
	var hit := get_world_3d().direct_space_state.cast_motion(_probe_query)
	return motion * (hit[0] if hit.size() > 0 else 1.0)


## Bodies the camera passes: the arena's edge is an invisible wall, and stopping there put the camera
## on the hero's neck whenever their back was to it. Scenery you can see still stops it.
func _see_through() -> Array[RID]:
	var out: Array[RID] = []
	for body: CollisionObject3D in get_tree().get_nodes_in_group(&"camera_passes"):
		out.append(body.get_rid())
	return out


## The background quad is sized for the ortho view; in perspective it must fill the frustum.
func _fit_background() -> void:
	if _background == null or _background_size.x <= 0.0:
		return
	var vp := get_viewport().get_visible_rect().size
	var h := 2.0 * absf(_background.position.z) * tan(deg_to_rad(Game.tuning.ots_fov_deg) * 0.5) * 1.15
	var w := h * maxf(vp.x / maxf(vp.y, 1.0), 1.0)
	_background.scale = Vector3(w / _background_size.x, h / _background_size.y, 1.0)


## OTS: the flat direction from `origin` to what is under the screen centre (an enemy, else the
## ground), so the right-shoulder offset doesn't make attacks miss to one side.
func aim_direction_from(origin: Vector3) -> Vector3:
	var flat_look := Vector3(-sin(ots_yaw), 0.0, -cos(ots_yaw))
	if not is_ots() or looking_around() or not is_inside_tree():
		return flat_look
	var t := Game.tuning
	var centre := get_viewport().get_visible_rect().size * 0.5
	var from := camera.project_ray_origin(centre)
	var dir := camera.project_ray_normal(centre)
	# start level with the hero: nothing between them and the camera counts
	from += dir * maxf((origin + Vector3.UP * 0.6 - from).dot(dir), 0.0)
	_aim_query.from = from
	_aim_query.to = from + dir * t.ots_convergence_max_dist
	_aim_query.collision_mask = ENEMY_LAYER
	var hit := get_world_3d().direct_space_state.intersect_ray(_aim_query)
	if not hit.is_empty():
		var body := hit.collider as Node3D
		var to_enemy := CombatMath.flat(body.global_position - origin)
		if to_enemy.dot(flat_look) > 0.0:
			return to_enemy.normalized()
	var point := _aim_query.to
	if dir.y < -0.001:
		var d := (origin.y + 0.5 - from.y) / dir.y
		point = from + dir * clampf(d, 0.0, t.ots_convergence_max_dist)
	var to := CombatMath.flat(point - origin)
	# too close (or behind): converging there would swing the aim wildly
	if to.dot(flat_look) < t.ots_convergence_min_dist:
		return flat_look
	return to.normalized()
