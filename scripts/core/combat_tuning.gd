class_name CombatTuning
extends Resource
## Every feel value lives here. Edit config/tuning.tres (Inspector or text editor).
## Press F6 in game to reload it live. All times are in SECONDS, distances in METRES.

@export_group("Camera")
@export var camera_pitch_deg := -30.0
@export var camera_yaw_deg := 45.0
## Distance of the camera from its ground target (does not change framing in ortho).
@export var camera_distance := 30.0
## Orthographic view height in metres. Smaller = closer.
@export var camera_ortho_size := 10.5
## Higher = camera catches up faster.
@export var camera_follow_smoothing := 6.0
## How far (m) the camera may drift from the arena centre while following the hero.
@export var camera_follow_max_offset := 1.5

@export_group("Arena")
## Half the floor side length (4.5 = 9x9 m floor).
@export var arena_half_extent := 4.5

@export_group("Movement")
@export var move_speed := 4.2
## m/s^2 when speeding up.
@export var acceleration := 32.0
## m/s^2 when stopping.
@export var deceleration := 45.0
@export var turn_speed_deg := 720.0
## Multiplies movement along the screen-vertical axis (the 30 degree view foreshortens it).
@export var vertical_speed_scale := 1.0
## Cursor closer than this to the hero = keep the current facing.
@export var aim_deadzone := 0.4

@export_group("Quality")
## 3D render scale on Low.
@export var low_render_scale := 0.75
## 3D is never rendered taller than this many pixels (protects 4K screens).
@export var max_render_height := 1080
