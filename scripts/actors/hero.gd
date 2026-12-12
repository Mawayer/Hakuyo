class_name Hero
extends CharacterBody3D
## Player character. Logic runs on the XZ plane; facing is stored as a yaw where
## the actor's -Z is "forward". The Visual child holds the model (see CharacterVisual).
## Step 2: movement, screen-relative WASD, mouse aim, smooth facing.

enum State { MOVE, ATTACK, BLOCK, DODGE, SKILL, HURT, DEAD }

const RADIUS := 0.3

var state := State.MOVE
var facing_yaw := 0.0
var aim_point := Vector3.ZERO
## Unit vector on XZ toward the cursor (or current facing inside the dead zone).
var aim_dir := Vector3.FORWARD
var move_input := Vector3.ZERO
## Initial facing. -135 = toward the camera (screen down).
@export var spawn_yaw_deg := -135.0

@onready var visual: CharacterVisual = $Visual
@onready var aim_marker: MeshInstance3D = $AimMarker

var _rig: Node
var _arena: Node


func _ready() -> void:
	add_to_group("hero")
	facing_yaw = deg_to_rad(spawn_yaw_deg)
	rotation.y = facing_yaw
	_rig = get_tree().get_first_node_in_group("camera_rig")
	_arena = get_tree().get_first_node_in_group("arena")
	aim_marker.top_level = true
	aim_marker.visible = Game.debug_draw
	Game.debug_draw_changed.connect(func(on: bool) -> void: aim_marker.visible = on)


func _physics_process(delta: float) -> void:
	_update_aim()
	move_input = _read_move_input()
	match state:
		State.MOVE:
			_tick_move(delta)
	move_and_slide()
	var p := global_position
	if _arena:
		p = _arena.clamp_to_floor(p, RADIUS)
	p.y = 0.0
	global_position = p
	rotation.y = facing_yaw


func _process(_delta: float) -> void:
	if aim_marker.visible:
		aim_marker.global_position = aim_point + Vector3(0, 0.03, 0)


# ---------------------------------------------------------------- helpers
func forward() -> Vector3:
	return Vector3(-sin(facing_yaw), 0.0, -cos(facing_yaw))


static func yaw_of(dir: Vector3) -> float:
	return atan2(-dir.x, -dir.z)


func _read_move_input() -> Vector3:
	var v := Input.get_vector("move_left", "move_right", "move_up", "move_down")
	if v == Vector2.ZERO or _rig == null:
		return Vector3.ZERO
	var right: Vector3 = _rig.ground_right()
	var up: Vector3 = _rig.ground_up()
	var mag := minf(v.length(), 1.0)
	var dir := (right * v.x + up * -v.y).normalized() * mag
	# Optional compensation for the foreshortened screen-vertical axis.
	return right * dir.dot(right) + up * dir.dot(up) * Game.tuning.vertical_speed_scale


func _update_aim() -> void:
	if _rig == null:
		return
	aim_point = _rig.screen_to_ground(get_viewport().get_mouse_position())
	var to := aim_point - global_position
	to.y = 0.0
	if to.length() < Game.tuning.aim_deadzone:
		aim_dir = forward()
	else:
		aim_dir = to.normalized()


# ---------------------------------------------------------------- states
func _tick_move(delta: float) -> void:
	var t := Game.tuning
	var target_v := move_input * t.move_speed
	var hv := Vector3(velocity.x, 0.0, velocity.z)
	var rate := t.acceleration if move_input != Vector3.ZERO else t.deceleration
	hv = hv.move_toward(target_v, rate * delta)
	velocity = hv
	if move_input.length_squared() > 0.0001:
		facing_yaw = rotate_toward(facing_yaw, yaw_of(move_input), deg_to_rad(t.turn_speed_deg) * delta)
