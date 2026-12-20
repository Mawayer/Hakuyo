extends Node3D
## Fixed orthographic isometric camera rig.
## The rig sits on the ground at its look target; the Camera3D child is placed
## camera_distance back along the view direction. All values come from tuning.tres.
## Follows `target` with smoothing, but never drifts more than
## camera_follow_max_offset from the arena centre, so the whole floor stays in view.
## Zoom: mouse wheel or = / - (physical keys) from camera_ortho_size (widest) in to
## camera_zoom_min_size; zoomed in, the follow range grows so the hero stays near the
## centre. A game starts at camera_start_size; the zoom level is remembered in
## user://settings.cfg (with the start size it was saved against, see _ready).

@export var target_path: NodePath

@onready var camera: Camera3D = $Camera3D
var target: Node3D

## Screen shake: trauma 0..1, offset = shake_max_offset * trauma^2 * noise. Decays in real time.
var trauma := 0.0
var _noise := FastNoiseLite.new()
var _noise_t := 0.0
var _last_us := 0
## Zoom punch: briefly narrows the ortho view (fraction), recovers in real time.
var _punch := 0.0
## Current view height (m) and where it is easing to.
var zoom_size := 0.0
var zoom_target := 0.0
var _widest := 0.0
## Boss arena (set_arena_view): the floor half-extent to frame and follow (0 = the tuning arena).
var _arena_extent := 0.0
const SETTINGS := "user://settings.cfg"
## Isometric floor height on screen per metre of half-extent (2 x sqrt 2 x sin 30 deg = 1.41, plus the boss height).
const ARENA_VIEW_PER_EXTENT := 1.85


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
	apply_settings()
	Game.tuning_reloaded.connect(apply_settings)
	if target:
		global_position = _goal()
	reset_physics_interpolation()


func apply_settings() -> void:
	var t := Game.tuning
	var b := Basis.from_euler(Vector3(deg_to_rad(t.camera_pitch_deg), deg_to_rad(t.camera_yaw_deg), 0.0))
	camera.transform = Transform3D(b, b.z * t.camera_distance)
	camera.projection = Camera3D.PROJECTION_ORTHOGONAL
	camera.keep_aspect = Camera3D.KEEP_HEIGHT
	zoom_target = _clamp_zoom(zoom_target)
	camera.size = zoom_size
	camera.near = 0.1
	camera.far = t.camera_distance + 200.0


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
	_arena_extent = maxf(half_extent, 0.0)
	if _arena_extent > 0.0:
		zoom_target = widest_size()
	else:
		zoom_target = start_zoom(_settings_cfg())
	zoom_target = _clamp_zoom(zoom_target)


func _settings_cfg() -> ConfigFile:
	var cfg := ConfigFile.new()
	cfg.load(SETTINGS)
	return cfg


## steps > 0 zooms in, < 0 out (one step = camera_zoom_step of the view).
func zoom_by(steps: float) -> void:
	zoom_target = _clamp_zoom(zoom_target * pow(1.0 - Game.tuning.camera_zoom_step, steps))
	var cfg := ConfigFile.new()
	cfg.load(SETTINGS)
	cfg.set_value("camera", "zoom_size", zoom_target)
	cfg.set_value("camera", "zoom_start", Game.tuning.camera_start_size)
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
			zoom_by(1.0)
		elif mb.button_index == MOUSE_BUTTON_WHEEL_DOWN:
			zoom_by(-1.0)
	var k := event as InputEventKey
	if k and k.pressed and not k.echo:
		if k.physical_keycode == KEY_EQUAL or k.physical_keycode == KEY_KP_ADD:
			zoom_by(1.0)
		elif k.physical_keycode == KEY_MINUS or k.physical_keycode == KEY_KP_SUBTRACT:
			zoom_by(-1.0)


func zoom_punch(amount: float) -> void:
	_punch = maxf(_punch, amount)


func add_trauma(amount: float) -> void:
	trauma = clampf(maxf(trauma, amount), 0.0, 1.0)


func _process(delta: float) -> void:
	var now := Time.get_ticks_usec()
	var real_dt := 0.0 if _last_us == 0 else minf((now - _last_us) / 1_000_000.0, 0.1)
	_last_us = now
	_update_shake(real_dt)
	_punch = move_toward(_punch, 0.0, real_dt * 0.25)
	if widest_size() != _widest:  # widest view changed (tuning / tools): apply at once
		_widest = widest_size()
		zoom_target = _clamp_zoom(zoom_target)
		zoom_size = zoom_target
	zoom_size = lerpf(zoom_size, zoom_target, 1.0 - exp(-12.0 * real_dt))
	if absf(zoom_size - zoom_target) < 0.001:
		zoom_size = zoom_target
	camera.size = zoom_size * (1.0 - _punch)
	if target == null:
		return
	var k := 1.0 - exp(-Game.tuning.camera_follow_smoothing * delta)
	global_position = global_position.lerp(_goal(), k)


func _update_shake(real_dt: float) -> void:
	if trauma <= 0.0:
		camera.h_offset = 0.0
		camera.v_offset = 0.0
		return
	var t := Game.tuning
	_noise_t += real_dt * 60.0
	var amt := t.shake_max_offset * trauma * trauma
	camera.h_offset = amt * _noise.get_noise_2d(_noise_t, 0.0)
	camera.v_offset = amt * _noise.get_noise_2d(0.0, _noise_t + 100.0)
	trauma = maxf(trauma - t.shake_decay * real_dt, 0.0)


func _goal() -> Vector3:
	var p := target.get_global_transform_interpolated().origin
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


## World point on the plane Y = height under a screen (viewport) position.
func screen_to_ground(screen_pos: Vector2, height := 0.0) -> Vector3:
	var origin := camera.project_ray_origin(screen_pos)
	var dir := camera.project_ray_normal(screen_pos)
	if absf(dir.y) < 0.0001:
		return Vector3(origin.x, height, origin.z)
	var t := (height - origin.y) / dir.y
	return origin + dir * t
