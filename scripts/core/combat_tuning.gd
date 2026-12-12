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

@export_group("Mana")
@export var hero_max_mp := 100.0
## Mana per second.
@export var mp_regen := 7.0
## Mana gained per combo hit that lands.
@export var mp_per_hit := 4.0

@export_group("Skill Q: crescent slash (a travelling wave)")
@export var skill_q_cost := 25.0
@export var skill_q_cooldown := 3.0
@export var skill_q_damage := 22.0
## Time before the wave leaves, and total time the hero is busy.
@export var skill_q_windup := 0.12
@export var skill_q_duration := 0.4
@export var skill_q_speed := 10.0
@export var skill_q_range := 6.0
## Hit radius of the wave.
@export var skill_q_width := 0.95

@export_group("Skill E: dash strike")
@export var skill_e_cost := 30.0
@export var skill_e_cooldown := 5.0
@export var skill_e_damage := 26.0
@export var skill_e_distance := 3.6
@export var skill_e_dash_time := 0.18
@export var skill_e_duration := 0.42
## Hit radius along the dash path.
@export var skill_e_width := 0.85

@export_group("Skill R: area burst")
@export var skill_r_cost := 50.0
@export var skill_r_cooldown := 9.0
@export var skill_r_damage := 40.0
@export var skill_r_radius := 2.6
@export var skill_r_windup := 0.35
@export var skill_r_duration := 0.75
@export var skill_r_knockback := 9.0

@export_group("Monster")
@export var monster_max_hp := 160.0
## Notices the hero within this distance (m).
@export var monster_notice_range := 7.0
## Pause after noticing before it starts chasing.
@export var monster_notice_time := 0.45
@export var monster_move_speed := 2.1
@export var monster_turn_speed_deg := 320.0
## Starts its attack when the hero is this close.
@export var monster_attack_range := 1.5
## Telegraph time: the floor marker fills up, then the attack lands. Turns slowly meanwhile.
@export var monster_windup := 0.7
@export var monster_windup_turn_deg := 80.0
@export var monster_attack_duration := 0.4
@export var monster_attack_active_start := 0.08
@export var monster_attack_active_end := 0.2
@export var monster_lunge_distance := 1.1
@export var monster_lunge_time := 0.14
@export var monster_attack_reach := 1.35
@export var monster_attack_arc_deg := 110.0
@export var monster_damage := 14.0
@export var monster_knockback := 5.0
@export var monster_hitstop := 0.07
@export var monster_shake := 0.4
## Stands still after attacking (the punish window).
@export var monster_recovery := 0.75
## Minimum time between attacks.
@export var monster_attack_cooldown := 0.5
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
