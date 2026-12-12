class_name CombatTuning
extends Resource
## Every feel value lives here. Edit config/tuning.tres (Inspector or text editor).
## Press F6 in game to reload it live. All times are in SECONDS, distances in METRES.
## Arrays with 3 entries are per combo hit: [hit 1, hit 2, hit 3 (finisher)].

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

@export_group("Input")
## A press is remembered this long, so it fires as soon as the current action allows.
@export var input_buffer_time := 0.25

@export_group("Combo (per hit: 1, 2, 3)")
## Total length of each attack.
@export var combo_duration := PackedFloat32Array([0.40, 0.42, 0.62])
## When the hitbox turns on / off (seconds into the attack).
@export var combo_active_start := PackedFloat32Array([0.09, 0.09, 0.16])
@export var combo_active_end := PackedFloat32Array([0.19, 0.19, 0.28])
## From this time a buffered attack chains into the next hit.
@export var combo_chain_start := PackedFloat32Array([0.20, 0.20, 0.40])
## From this time moving cancels the recovery.
@export var combo_move_cancel := PackedFloat32Array([0.30, 0.30, 0.50])
## Forward lunge distance and how long it takes.
@export var combo_lunge_distance := PackedFloat32Array([0.45, 0.5, 0.85])
@export var combo_lunge_time := PackedFloat32Array([0.10, 0.10, 0.14])
@export var combo_damage := PackedFloat32Array([10.0, 12.0, 24.0])
## Reach from the hero's centre, and the swing arc width in degrees.
@export var combo_range := PackedFloat32Array([1.55, 1.55, 1.8])
@export var combo_arc_deg := PackedFloat32Array([130.0, 130.0, 170.0])
## Knockback speed given to the target (m/s, decays with knockback_friction).
@export var combo_knockback := PackedFloat32Array([2.5, 3.0, 7.5])
## How long the target is staggered.
@export var combo_stagger := PackedFloat32Array([0.28, 0.28, 0.6])
## Freeze-frame on hit (real seconds).
@export var combo_hitstop := PackedFloat32Array([0.05, 0.06, 0.09])
## Camera shake strength on hit (0..1).
@export var combo_shake := PackedFloat32Array([0.22, 0.26, 0.55])
## Aim assist: snap up to this many degrees toward the nearest enemy in front.
@export var aim_assist_deg := 25.0
@export var aim_assist_range := 3.0
@export var crit_chance := 0.15
@export var crit_multiplier := 1.6

@export_group("Block")
## Damage taken while blocking (0.2 = 20%).
@export var block_damage_mult := 0.2
## Blocks hits coming from within this frontal arc.
@export var block_arc_deg := 150.0
@export var block_move_speed_mult := 0.35
## Push-back when blocking a hit (m/s).
@export var block_knockback := 2.0
## Pressing block this long (or less) before the hit lands = PERFECT block.
@export var perfect_block_window := 0.18
## Slow motion after a perfect block.
@export var perfect_slowmo_scale := 0.25
@export var perfect_slowmo_duration := 0.4
## After a perfect block, LMB within this time = counter attack.
@export var counter_window := 1.0
@export var counter_damage_mult := 2.0
## How long the monster is stunned after being perfect-blocked.
@export var perfect_block_stun := 1.1

@export_group("Dodge")
@export var dodge_distance := 3.0
@export var dodge_duration := 0.36
## Invulnerable between these times (seconds into the roll).
@export var dodge_iframe_start := 0.0
@export var dodge_iframe_end := 0.3
@export var dodge_cooldown := 0.55
## From this time an attack can cancel the end of the roll.
@export var dodge_attack_cancel := 0.26

@export_group("Hero")
@export var hero_max_hp := 100.0
@export var hero_hurt_duration := 0.32
## Invulnerability after being hit (prevents stun-lock).
@export var hero_hurt_iframes := 0.8

@export_group("Monster")
@export var monster_max_hp := 160.0
@export var monster_respawn_delay := 3.0
## Brief invulnerability after respawning.
@export var monster_spawn_immunity := 1.0
## After a stagger ends, the monster cannot be staggered again for this long (it still takes damage).
@export var monster_stagger_immunity := 0.6

@export_group("Feel")
## Global multipliers for quick experiments.
@export var shake_scale := 1.0
@export var flash_scale := 1.0
## Max camera offset at full shake (metres).
@export var shake_max_offset := 0.32
## How fast shake fades (per real second).
@export var shake_decay := 2.6
@export var flash_duration := 0.12
## Knockback slows down at this rate (m/s^2).
@export var knockback_friction := 30.0

@export_group("Quality")
## 3D render scale on Low.
@export var low_render_scale := 0.75
## 3D is never rendered taller than this many pixels (protects 4K screens).
@export var max_render_height := 1080
