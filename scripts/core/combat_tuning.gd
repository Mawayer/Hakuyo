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
## Orthographic view height in metres at the widest zoom (the wheel can't zoom out past it).
@export var camera_ortho_size := 9.4
## View height a game starts at (m), between camera_zoom_min_size and camera_ortho_size.
## 8.272 = "Balanced" from Astra's camera study (brief 02), Lior's pick: one wheel step
## in from the widest view. A zoom the player saved replaces it until this value changes.
@export var camera_start_size := 8.272
## Higher = camera catches up faster.
@export var camera_follow_smoothing := 6.0
## How far (m) the camera may drift from the arena centre while following the hero
## (at the widest zoom; zoomed in it follows further, up to the arena edge).
@export var camera_follow_max_offset := 1.1
## Zoom (mouse wheel, = / -): closest view height, and the size of one step (fraction).
@export var camera_zoom_min_size := 2.0
@export var camera_zoom_step := 0.12

@export_group("Camera - over the shoulder (V)")
## Vertical field of view.
@export var ots_fov_deg := 58.0
@export var ots_distance_default := 4.6
@export var ots_distance_min := 2.6
@export var ots_distance_max := 6.8
## Added to the distance in the bigger boss arena.
@export var ots_boss_distance_bonus := 1.2
@export var ots_zoom_step := 0.5
## Height above the hero's feet the camera looks over, and its step to the right.
@export var ots_pivot_height := 1.15
@export var ots_shoulder_x := 0.32
## In a fight the view eases to these (D197, Game.fight_camera), so the hero covers less of his enemy. Seconds in and out.
## A player who has zoomed out further, or scrolls in a fight, keeps their own distance.
@export var ots_fight_distance := 5.8
@export var ots_fight_pivot_height := 1.6
@export var ots_fight_shoulder_x := 0.8
@export var ots_fight_ease_in := 0.7
@export var ots_fight_ease_out := 1.4
@export var ots_pitch_default_deg := -18.0
@export var ots_pitch_min_deg := -52.0
@export var ots_pitch_max_deg := 18.0
## Degrees per mouse pixel.
@export var ots_mouse_sensitivity := 0.16
@export var ots_invert_y := false
@export var ots_follow_smoothing := 20.0
## Scenery pulls the camera in. It always passes the arena's own edge, which nobody can see.
@export var ots_wall_collision := true
@export var ots_collision_radius := 0.22
@export var ots_collision_pull_out_speed := 8.0
## Camera distance at which the hero starts to dither away, and where it is most see-through.
@export var ots_hero_fade_start := 1.5
@export var ots_hero_fade_end := 0.75
## Aim assist on basic attacks (0 = off).
@export var ots_aim_assist_deg := 15.0
@export var ots_convergence_max_dist := 25.0
@export var ots_convergence_min_dist := 1.8

@export_group("Arena")
## Half the floor side length (4.5 = 9x9 m floor).
@export var arena_half_extent := 4.5

@export_group("Movement (F1 Movement Lab edits these live)")
## Top speed (m/s). 2.1 = a jog (3.0 before the playtest).
@export var move_speed := 2.1
## m/s^2 when speeding up.
@export var acceleration := 32.0
## m/s^2 when stopping.
@export var deceleration := 45.0
@export var turn_speed_deg := 720.0
## Multiplies movement along the screen-vertical axis (the 30 degree view foreshortens it).
@export var vertical_speed_scale := 1.0
## Cursor closer than this to the hero = keep the current facing.
@export var aim_deadzone := 0.4
## Leg animation at top speed: 0 = the walk clip, 1 = the run clip, in between = a jog (a mix of both).
@export_range(0.0, 1.0) var jog_blend := 1.0
## Leg animation speed multiplier. 1.0 = feet matched to ground speed; raise for quicker steps.
@export var loco_anim_rate := 1.0
## Animation choices (names of clips in hero.glb).
@export var hero_dash_clip := "roll"
## The Wanderer's combat idle: "fist_guard" (baked, both fists up).
@export var hero_unarmed_idle_clip := "fist_guard"
## Seconds without attacking, blocking or being attacked before the hero relaxes and
## puts the sword back on its back.
@export var combat_stance_time := 5.0

@export_group("Input")
## A press is remembered this long, so it fires as soon as the current action allows.
@export var input_buffer_time := 0.25
## Seconds after the last combo hit or right after the rush skill (C) during which pressing Q
## skips preparation and starts at source frame F5 (25 ms blend). R never speeds up, but
## inside the same window Blade Spiral and Guardian's Roar get their short cooldown.
@export var q_fast_entry_window := 0.8
## Guardian and Duelist: a click up to this long after a swing ends still continues the
## combo with the next hit.
@export var combo_resume_window := 0.8

@export_group("Combo (per hit: 1, 2, 3)")
@export var attack_speed_sword := 1.0
@export var attack_speed_unarmed := 1.0
## The fists' combo is two punches (right, then left; assets.cfg attack_sets). After the
## second one a new combo can start only this long after it ends (s).
@export var unarmed_combo_pause := 0.3
## Sword hits (slower, so each one weighs more).
@export var sword_damage := PackedFloat32Array([14.0, 16.0, 30.0])
@export var sword_knockback := PackedFloat32Array([2.5, 3.0, 7.5])
@export var sword_stagger := PackedFloat32Array([0.32, 0.34, 0.7])
@export var sword_hitstop := PackedFloat32Array([0.05, 0.06, 0.075])
## Forward step during each swing, timed to arrive with the impact (hit 3 is the D2 wide
## finisher: a leap in, decision D35).
@export var sword_lunge_distance := PackedFloat32Array([0.25, 0.3, 0.85])
@export var sword_lunge_time := PackedFloat32Array([0.1, 0.1, 0.12])
## Unarmed (punch) hits.
@export var combo_lunge_distance := PackedFloat32Array([0.45, 0.5, 0.85])
@export var combo_lunge_time := PackedFloat32Array([0.10, 0.10, 0.14])
@export var combo_damage := PackedFloat32Array([10.0, 12.0, 24.0])
## Knockback speed given to the target (m/s, decays with knockback_friction).
@export var combo_knockback := PackedFloat32Array([2.5, 3.0, 7.5])
## How long the target is staggered.
@export var combo_stagger := PackedFloat32Array([0.28, 0.28, 0.6])
## Freeze-frame on hit (real seconds).
@export var combo_hitstop := PackedFloat32Array([0.05, 0.06, 0.075])
## Aim assist: snap up to this many degrees toward the nearest enemy in front.
@export var aim_assist_deg := 25.0
@export var aim_assist_range := 3.0

@export_group("Crit and defense")
## The hero's Crit Rate (0.03 = 3%) and Crit Damage.
@export var crit_chance := 0.03
@export var crit_multiplier := 1.25
@export var monster_crit_chance := 0.03
@export var monster_crit_multiplier := 1.25
## Physical Defense: taken off every incoming hit, after the crit.
@export var hero_base_defense := 1.0
## Added while the shield is equipped (the sword set), whether or not it is raised.
@export var hero_shield_defense_bonus := 3.0
@export var monster_base_defense := 1.0

@export_group("Block")
## Block stops hits coming from within this frontal arc (half on each side of the hero's facing).
@export var block_arc_deg := 120.0
## Push-back when blocking a hit (m/s). 0 = the feet stay planted; the shield recoil still plays.
@export var block_knockback := 0.0

@export_group("Guard meter")
## A blocked hit comes off this meter instead of HP. Its size is max HP times this
## (shield tiers can raise it).
@export var guard_meter_mult := 1.0
## The meter starts refilling this long after the hero stops blocking...
@export var guard_refill_delay := 2.0
## ...and takes this long to go from empty to full.
@export var guard_refill_time := 4.0
## Breaking the meter staggers the hero: no moving, attacking, rolling or blocking.
@export var guard_break_stagger := 0.5
## After a break the shield can be raised again once the meter is back to this fraction.
@export var guard_reblock_frac := 0.3

@export_group("Dash: the dodge")
@export var dash_distance := 1.5
## Time to cover dash_distance. Invulnerable for all of it, and nothing cuts it short:
## an attack or block pressed during the roll starts as it ends (if still buffered).
@export var dash_duration := 0.32
## Short slow-down after the dash before you can move freely.
@export var dash_recovery := 0.08

@export_group("Hero")
@export var hero_max_hp := 100.0
@export var hero_hurt_duration := 0.32
## Invulnerability after being hit (prevents stun-lock).
@export var hero_hurt_iframes := 0.8

@export_group("Monster")
@export var monster_max_hp := 160.0
## Notices the hero within this distance (m).
@export var monster_notice_range := 7.0
## Pause after noticing before it starts chasing.
@export var monster_notice_time := 0.45
@export var monster_move_speed := 2.1
@export var monster_turn_speed_deg := 320.0
## Starts its attack when the hero is this close (centre to centre). Capped at the swipe's
## real reach (measured hand path + lunge + hand and body radii), so it never swings short.
@export var monster_attack_range := 1.5
## Telegraph time: the floor marker fills up, then the attack lands. Turns slowly meanwhile.
@export var monster_windup := 0.8
@export var monster_windup_turn_deg := 80.0
@export var monster_attack_duration := 0.4
## When the swipe's impact frame lands (seconds into the attack, after the wind-up).
@export var monster_attack_active_start := 0.08
@export var monster_lunge_distance := 1.1
@export var monster_lunge_time := 0.14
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
## Camera offset at full shake, in pixels of a 1080-line screen: the same in both cameras.
@export var shake_max_px := 42.0
## How fast shake fades (per real second).
@export var shake_decay := 2.6
## Real seconds a hit lights the edge of whoever it struck.
@export var flash_duration := 0.05
## Knockback slows down at this rate (m/s^2).
@export var knockback_friction := 30.0
## The short ribbon that follows the sword's blade while a cut's hit window is open (off = the crescent arc only).
@export var blade_trail := true

@export_group("Quality")
## 3D render scale on Low.
@export var low_render_scale := 0.75
## 3D is never rendered taller than this many pixels (protects 4K screens).
@export var max_render_height := 1080
