class_name Hero
extends CharacterBody3D
## Player character. Logic runs on the XZ plane; facing is a yaw where the
## actor's -Z is "forward". The Visual child holds the model (CharacterVisual).
##
## Three classes (1 / 2 / 3): the Wanderer's fists and roll; the Guardian's pike, shield
## block, Step Back, Shieldquake, Breakthrough and Shield Bash; the Duelist's twin blades, dashes,
## Crystal Flurry, Passing Cut, Blade Spiral and Leaping Slash. Feel values come from Game.tuning and flow;
## attack timing comes from the clip entries in assets.cfg (start / impact / end) and CLASS_CLIPS.
##
## Guard meter: a blocked hit comes off the meter, not HP. It refills a while after the
## hero stops blocking. Emptying it staggers the hero, and the shield stays down until
## the meter is back to guard_reblock_frac.
##
## Combat stance: his own attack, block, Step Back or Quickening starts it, or a hit taken, and never a
## monster near him or winding up (D185). It lasts combat_stance_time.
## While it runs the sword is in the hand and the idle is the combat idle; when it runs
## out the hero relaxes and the sword goes back on the back.
##
## A basic attack is an area attack: everyone in the class's arc and reach is hit once,
## inside the clip's hit window (see _sweep_area).

signal hp_changed(hp: float, max_hp: float)
signal combo_changed(count: int)
signal dashed
signal died
signal weapon_awakened_changed(awakened: bool)
signal quickening_changed(active: bool)
signal status_changed
## A skill was cast that the combo prompt was offering (the HUD flashes the tile away).
signal chain_taken(id: StringName)

enum State { MOVE, ATTACK, BLOCK, DASH, HURT, DEAD, GUARD_BREAK, CRESCENT, COUNTER, CROSS, RUSH, ROAR, LEAP, BASH }
const SKILL_STATES := [State.CRESCENT, State.COUNTER, State.CROSS, State.RUSH, State.ROAR, State.LEAP, State.BASH]

const RADIUS := 0.3
const CHEST_HEIGHT := 0.55
const SWEEP_LOG := 48  ## debug: blade poses kept for the F2 view
## How fast a new swing turns the hero to its aim (deg/s): 180 deg in 0.075 s.
const ATTACK_TURN_DEG := 2400.0
## After a roll the sword comes back into the hand this long after the roll ends (s): the
## next pose (idle, block, a cut) blends in from the roll's low arm, and a sword in the hand
## at once pointed at the floor for a frame or two (sword QA recheck).
## An attack's step forward stops this far (m) short of touching a monster in its path.
const LUNGE_STOP_GAP := 0.06
## Easing a hero out of a monster after a roll ended inside it (m/s).
const GHOST_SEP_MAX := 2.5
const GHOST_SEP_MIN := 0.6

## Initial facing. -135 = toward the camera (screen down).
@export var spawn_yaw_deg := -135.0

var state := State.MOVE
## Seconds spent in the current state (actor time: freezes in hit stop).
var state_time := 0.0
var facing_yaw := 0.0
var aim_point := Vector3.ZERO
## Unit vector on XZ toward the cursor (or current facing inside the dead zone).
var aim_dir := Vector3.FORWARD
var move_input := Vector3.ZERO
## Who he talks to, or null: standing still, he turns to them.
var talks_to: Variant
## Autopilot/benchmark: aim at this point instead of the mouse.
var aim_override_on := false
var aim_override := Vector3.ZERO
## Movement Lab open: mouse buttons belong to the panel, not to the hero.
var mouse_locked := false

const FLOW_DEFAULTS := {
	"cross_cd": 8.0, "rush_cd": 5.0, "rush_range": 3.6, "twin_rush_cd": 3.0,
	"backstep_cd": 5.0, "fists_roll_cd": 4.5, "sword_roll_cd": 4.5, "sword_rolls": 2.0,
	"sword_roll_time": 0.60,
	"sword_roll_range": 1.9,
	"backstep_time": 0.68,
	"backstep_range": 1.7,
	"guardian_stagger": 0.60,
	"sword_rate": 1.33,
	"sword_pause": 0.25,
	"fist_pause": 0.25,
	"fist_hits": 3.00,
	"front_arc": 180.00,
	"spin_radius": 1.86,
	"spin_cd": 8.00,
	"spin_combo_cd": 4.00,
	"spin_power": 1.10,
	"slam_radius": 1.85,
	"slam_cd": 5.00,
	"slam_travel": 0.68,
	"slam_power": 4.36,
	"slam_stop": 0.095,
	"slam_slow": 0.70,
	"lancer_rate": 0.93,
	"rush_rate": 0.85,
	"roar_rate": 0.85,
	"roar_cd": 8.0,
	"roar_combo_cd": 4.0,
	"roar_radius": 6.0,
	"roar_taunt": 6.0,
	"mark_time": 8.0,
	"leap_cd": 10.0,
	"leap_rate": 0.75,
	"leap_iframes": 0.85,
	"leap_radius": 1.7,
	"leap_slash_damage": 12.0,
	"leap_damage": 18.0,
	"quickening_speed": 1.30,
	"quickening_time": 30.0,
	"quickening_cd": 60.0,
	"bash_window": 3.0,
	"bash_rate": 0.60,
	"bash_cd": 6.0,
	"bash_damage": 12.0,
	"bash_pike_damage": 28.0,
	"fist_reach": 0.15,
	"cross_cut_damage": 5.0,
	"cross_combo_cd": 0.50,
	"cross_slow": 0.60,
	"block_turn": 720.0,
	"fists_arc": 90.0,
	"lancer_arc": 70.0,
	"sword_arc": 150.0
}
var flow := FLOW_DEFAULTS.duplicate()
var _spin_quick := false ## cast inside the combo window: the short cooldown
var _spin_index := 0
var _struck := {}
var _felt := false
## This cast has had its hit-stop. A killing blow gives none, so a later one that survives still can.
var _stopped := false
## This swing or cast has already played the crit impact sound (so a crit on a 2nd target still chimes once).
var _crit_sfx := false
var crescent_cd := 0.0
var counter_cd := 0.0
## Recovery gate after the last hit of a sword or fist combo.
var _combo_rest := 0.0
var counters_landed := 0
var _cast_direction := Vector3.FORWARD
var _released := false

var hp := 100.0
var max_hp := 100.0
## Shieldquake breaks the ground (Astra's pack 20). An upgrade of the skill will turn it on; the base Q has its
## plain gold shockwave (D209).
var quake_breaks_ground := false
var potion_cd := 0.0  ## one wait for every potion
var potion_left := 0.0  ## HP the last potion still has to give
var _potion_rate := 0.0  ## and how much of it a second
var meal_cd := 0.0
var meal := &""  ## the food whose bonus he has now
var meal_left := 0.0
var _bonus := 0.0  ## the part of max HP that comes from gear and a meal
var _gear_now := {}  ## the totals load_combat_stats() last put on
## What taking gear off took with it, to give back exactly that: x the points he had, y those he was missing.
var _hp_off := Vector2.ZERO
## status_burn (Tide Cave Rooms 3-5 Casters: 3% max HP/s x 4 s; cleansed by Shiori Purify).
var burn_time := 0.0
var burn_dps_frac := 0.03
var _burn_tick_t := 0.0
var _roar_clicked := false
## Combat stats, loaded from tuning.
var defense := 1.0
var shield_defense_bonus := 3.0
var crit_rate := 0.03
var crit_damage := 1.25
## Guard meter size as a multiple of max HP.
var guard_mult := 1.0
var guard_max := 100.0
var guard_meter := 100.0
## The meter emptied and isn't back to guard_reblock_frac yet: no blocking.
var guard_broken := false
var _guard_rest := 0.0  ## seconds since the hero last blocked
## Session-only edits from the arena stats panel (F3); -1 = follow tuning. Never saved.
var attack_mult := 1.0
## Mid-fight weapon awakening from Boss 1 Phase 2 (locked decision #1 & #5: +15% flat in POC).
var weapon_awakened := false
var awakening_damage_mult := 1.0
const KINTSUGI_GOLD := Color("ffd65a")
const KINTSUGI_CORE := Color("fff5c2")
## Session-only attack speed multiplier from the arena panel (F3); 1 = as tuned.
var attack_speed_mult := 1.0
var block_arc_override := -1.0
var move_speed_override := -1.0
## HitInfo.snapshot() of the last hit this hero took and dealt ({} before the first).
var last_hit_taken := {}
var last_hit_dealt := {}
var god_mode := false
## Consecutive hits landed (resets after a short pause; shown by the HUD).
var combo_count := 0
var combo_index := 0
## Seconds of combat stance left (0 = relaxed, sword on the back).
var combat_time := 0.0

## F2 debug: blade [base, tip] pairs of the current/last swing, and contact points.
var debug_sweep := PackedVector3Array()
var debug_hits := PackedVector3Array()
## Tests only: false takes the body off the hero layer, so it can't bump a monster's lunge.
var solid_body := true

## What the class holds: a weapon, and the Guardian's shield.
var _has_sword := false
var _has_shield := false
## The equipped weapon's prop section (prop_sword, prop_pike), or &"" without one.
var _weapon := &""
var _hit_set := {}
var _slash_done := false
var _lunge_dir := Vector3.ZERO
var _lunge_speed := 0.0
var _lunge_left := 0.0
var _lunge_delay := 0.0
## Facing offset during a swing so its measured cut lines up with the aim (rad).
var _aim_off := 0.0
## Facing a new swing turns to (fast, see ATTACK_TURN_DEG), and whether it still is.
var _attack_yaw := 0.0
var _attack_turning := false
## Seconds into the shield's recoil after a blocked hit (-1 = none).
var _recoil_t := -1.0
## F2 view: where and when the shield last blocked.
var debug_block_at := Vector3.ZERO
var debug_block_ms := -100000
var _move_vel := Vector3.ZERO
var _knock := Vector3.ZERO
var _buffer := &""
var _buffer_age := 99.0
var _combo_press := 0.0  ## seconds a press of the combo button still waits for a suggestion
var _dash_dir := Vector3.FORWARD
var _iframes := 0.0
var _combo_timer := 0.0
## Guardian / Duelist: how long a click still continues the combo after a swing, and with which hit.
var _resume_left := 0.0
var _resume_hit := 0
var _hurt_time := 0.3
var _pending_sweep := []
## The sword's blade-following ribbon (BladeTrail), drawn while a cut's hit window is open.
var _blade_trail: BladeTrail
var _special := preload("res://scripts/actors/special_arcs.gd").new()
var _landing_volume := CylinderShape3D.new()
var _travel_probe := PhysicsShapeQueryParameters3D.new()
var _ghost_dir := Vector3.ZERO
## True only during and immediately after a roll/backstep until the hero clears overlapping enemies.
var _ghosting := false
var _blade_radius := 0.05


@onready var visual: CharacterVisual = $Visual
@onready var aim_marker: MeshInstance3D = $AimMarker
@onready var block_shield: MeshInstance3D = $BlockShield

var _rig: Node
var _arena: Node
var _world: WorldGround  ## set on a map, where the ground has heights


func _ready() -> void:
	add_to_group("hero")
	facing_yaw = deg_to_rad(spawn_yaw_deg)
	rotation.y = facing_yaw
	max_hp = full_hp()
	hp = max_hp
	load_combat_stats()
	Game.gear_changed.connect(refresh_gear)
	Game.hero_leveled.connect(_on_leveled)
	Game.tuning_reloaded.connect(load_combat_stats)
	_rig = get_tree().get_first_node_in_group("camera_rig")
	visual.twist_keep = 0.25  # his chest goes a little with his legs
	_arena = get_tree().get_first_node_in_group("arena")
	_world = _arena as WorldGround
	if _world:
		WorldGround.fit(self)
	aim_marker.top_level = true
	aim_marker.visible = Game.debug_draw
	Game.debug_draw_changed.connect(func(on: bool) -> void: aim_marker.visible = on)
	block_shield.material_override = Game.make_toon_material(null, Color(0.3, 0.28, 0.32))
	block_shield.visible = false
	apply_anim_choices()
	Game.tuning_reloaded.connect(apply_anim_choices)
	_dress()
	Game.gear_changed.connect(_dress)
	_fetch_gear()
	Game.gear_changed.connect(_fetch_gear)
	Game.bag().changed.connect(_fetch_gear)
	visual.set_weapon_drawn(false)
	get_parent().add_child.call_deferred(preload("res://scripts/actors/hitbox_debug.gd").new())
	Fx.prewarm.call_deferred(global_position)
	_blade_trail = BladeTrail.new()
	_blade_trail.name = "BladeTrail"
	add_child(_blade_trail)
	add_child(_special)
	add_child(_left_trail)
	_blade_trail.partner = _left_trail
	# Reserve space for the extended buckler as well as the 30 cm body.
	_landing_volume.radius = 0.48
	_landing_volume.height = 1.4
	_travel_probe.shape = _landing_volume
	_travel_probe.collision_mask = 1 | 4
	_travel_probe.margin = 0.002
	if _arena:
		switch_class(Game.first_role())


func load_combat_stats() -> void:
	var t := Game.tuning
	_gear_now = Game.gear_totals()
	defense = t.hero_base_defense + _gear_now.defense
	shield_defense_bonus = _gear_now.shield_defense
	crit_rate = t.crit_chance + _gear_now.crit_rate
	crit_damage = t.crit_multiplier + _gear_now.crit_damage
	guard_mult = t.guard_meter_mult * _gear_now.guard_mult
	refresh_guard_max()


## Puts what is worn, gear and looks, on the model.
func _dress() -> void:
	visual.dress(Game.gear().worn_set(), Game.wardrobe().worn_set(), Game.wardrobe().show_helmet)


## Whatever he carries or wears is read ahead, so that putting it on never stops the game.
func _fetch_gear() -> void:
	var ids := Game.gear().worn_set().values() + Game.wardrobe().worn_set().values()
	for cell in Game.bag().cells:
		if not cell.is_empty() and ItemDB.type(cell.id) == "gear":
			ids.append(cell.id)
	GearLook.fetch(ids)
	var models := []
	for id: StringName in ids:
		for hand: String in ["model", "left"]:
			var model: String = ItemDB.look(id).get(hand, "")
			if model != "":
				models.append_array([model, model + "_dual"])
	CharacterVisual.fetch_models(models)


## Max HP with what is worn and eaten; also settles that this is what they now include.
func full_hp() -> float:
	_bonus = _bonus_now()
	_hp_off = Vector2.ZERO
	return Game.hero_base_hp() + _bonus


func _bonus_now() -> float:
	if Game.in_arena() and Game.arena_gear_tier >= 0:
		return 0.0  # the F3 switch sets whole totals
	var food := float(ItemDB.row(meal).buff.hp) if meal != &"" else 0.0
	return float(Game.gear_totals().hp) + food


## A worn piece or a meal changed: its share goes on or off the stats he has. Never heals: a piece
## taken off and put back leaves him missing what he was missing, whatever he drank in between.
func refresh_gear() -> void:
	if Game.gear_totals() != _gear_now:
		load_combat_stats()
	var now := _bonus_now()
	var more := now - _bonus
	_bonus = now
	if more == 0.0:
		return
	var was := _resized(hp, max_hp, more, _hp_off)
	_hp_off = Vector2(was.y, was.z)
	_set_max_hp(max_hp + more)
	if state == State.DEAD:
		return
	hp = minf(was.x, max_hp)
	hp_changed.emit(hp, max_hp)


## (points, what is off: had, missing) after the maximum moves by `by`.
static func _resized(points: float, most: float, by: float, off: Vector2) -> Vector3:
	if by < 0.0:
		var cut := maxf(points - (most + by), 0.0)
		return Vector3(points - cut, off.x + cut, off.y - by - cut)
	var back := minf(off.x, by)
	var missing := minf(off.y, by - back)
	var new_part := by - back - missing  # more than he ever took off: filled only if he is full
	var full := points >= most and off.y <= 0.0
	return Vector3(points + back + (new_part if full else 0.0), off.x - back, off.y - missing)


# ---------------------------------------------------------------- potions and food
## Drinks this potion, or the one G would choose: part of its HP at once, the rest over the next seconds (D210).
## Returns why not, or "".
func use_potion(id := &"") -> String:
	var bag := Game.bag()
	if id == &"":
		id = bag.pick_potion(max_hp - hp, max_hp)
	if id == &"" or bag.count(id) == 0:
		return "No potions left"
	if state == State.DEAD:
		return "Not now"
	if potion_cd > 0.0:
		return "Next potion in %d s" % ceili(potion_cd)
	var row := ItemDB.row(id)
	var burning: bool = row.get("cleanse", false) and has_burn()
	if hp >= max_hp and not burning:
		return "HP is already full"
	bag.remove(id)
	var rules := DataDB.table(&"items")
	potion_cd = float(rules.potion_cooldown)
	if burning:
		cleanse_burn()
	var whole := ItemDB.potion_heal(id, max_hp)
	potion_left = whole * float(rules.potion_slow_part)
	_potion_rate = potion_left / float(rules.potion_slow_seconds)
	heal(whole - potion_left)
	return ""


## Food: a bonus for a while, only out of combat. Eating again starts the time over.
func eat(id: StringName) -> String:
	if state == State.DEAD or Game.bag().count(id) == 0:
		return "Not now"
	if in_combat():
		return "Not in combat"
	if meal_cd > 0.0:
		return "Next meal in %d s" % ceili(meal_cd)
	Game.bag().remove(id)
	meal = id
	meal_left = float(ItemDB.row(id).buff.seconds)
	meal_cd = float(ItemDB.row(id).cooldown)
	refresh_gear()
	Fx.ring(global_position, 1.1, KINTSUGI_GOLD, 0.34)
	return ""


## What a click on something in the bag does.
func use_item(id: StringName) -> String:
	match ItemDB.type(id):
		"potion": return use_potion(id)
		"food": return eat(id)
	return ItemDB.row(id).get("unusable", "Can't be used")


func _tick_supplies(delta: float) -> void:
	potion_cd = maxf(potion_cd - delta, 0.0)
	if potion_left > 0.0 and state != State.DEAD:
		var part := minf(_potion_rate * delta, potion_left)
		potion_left -= part
		if hp < max_hp:
			hp = minf(hp + part, max_hp)
			hp_changed.emit(hp, max_hp)
	meal_cd = maxf(meal_cd - delta, 0.0)
	if meal != &"":
		meal_left -= delta
		if meal_left <= 0.0:
			_end_meal()


func _end_meal() -> void:
	meal = &""
	meal_left = 0.0
	refresh_gear()


## Applies max HP x guard_mult to the meter's size, keeping how full it is (D43).
func refresh_guard_max() -> void:
	var frac := clampf(guard_meter / guard_max, 0.0, 1.0) if guard_max > 0.0 else 1.0
	guard_max = maxf(max_hp * guard_mult * SkillCatalog.growth(&"guard"), 0.0)
	guard_meter = guard_max * frac


func block_arc() -> float:
	return block_arc_override if block_arc_override >= 0.0 else Game.tuning.block_arc_deg


func move_speed() -> float:
	return move_speed_override if move_speed_override >= 0.0 else Game.tuning.move_speed


## What multiplies all of his damage: the arena's slider, his level and weapon (D193) and the awakening
## in the Warden's fight (the Wanderer has no weapon to wake).
func effective_attack_mult() -> float:
	return attack_mult * Game.damage_growth() * (awakening_damage_mult if weapon_awakened and role != Role.FISTS else 1.0)


## Awakens the Guardian's pike+shield or Duelist's twin blades (locked: +15% flat in POC).
## Wanderer (fists) skips the weapon buff. Triggers once until reset_weapon_awakening().
func awaken_weapon(mult := 1.15) -> bool:
	if role == Role.FISTS or weapon_awakened:
		return false
	weapon_awakened = true
	awakening_damage_mult = maxf(mult, 1.0)
	Fx.ring(global_position, 2.4, KINTSUGI_GOLD, 0.55)
	Fx.sparks(global_position + Vector3(0, CHEST_HEIGHT, 0), forward(), KINTSUGI_GOLD, 1.8)
	Sfx.play(&"weapon_awaken")
	weapon_awakened_changed.emit(true)
	return true


func reset_weapon_awakening() -> void:
	if not weapon_awakened and is_equal_approx(awakening_damage_mult, 1.0):
		return
	weapon_awakened = false
	awakening_damage_mult = 1.0
	weapon_awakened_changed.emit(false)


# ---------------------------------------------------------------- Quickening (Shift, D122)
const QUICK_BLUE := Color("3b8bff")
const QUICK_FADE := 0.2  ## seconds the glow takes to come and go
var quickening_left := 0.0
var quickening_cd := 0.0
## How fast the swing or cast under way goes. Set as it starts, so pressing Shift, or its end,
## never bends one that is already moving.
var _pace := 1.0
var _quick_glow := 0.0
var _quick_clock := 0.0


func quickening_active() -> bool:
	return quickening_left > 0.0


## The speed the next swing or cast will start with.
func quickening_factor() -> float:
	return clampf(float(flow.quickening_speed), 1.0, 3.0) if quickening_active() and role != Role.FISTS else 1.0


## Share of its time left, for the HUD.
func quickening_frac() -> float:
	return clampf(quickening_left / maxf(float(flow.quickening_time) * SkillCatalog.growth(&"quickening"), 0.01), 0.0, 1.0)


func can_use_quickening() -> bool:
	return role != Role.FISTS and quickening_cd <= 0.0 and not state in [State.DEAD, State.GUARD_BREAK] \
			and Game.is_skill_unlocked(&"quickening", role)


## Off the other skills' clocks: it interrupts nothing and can be pressed in any of them.
func try_quickening() -> bool:
	if not can_use_quickening():
		return false
	quickening_left = float(flow.quickening_time) * SkillCatalog.growth(&"quickening")
	quickening_cd = float(flow.quickening_cd)
	enter_combat()
	Fx.ring(global_position, 1.9, QUICK_BLUE, 0.42)
	Fx.sparks(global_position + Vector3(0, CHEST_HEIGHT, 0), Vector3.UP, QUICK_BLUE, 1.4)
	Sfx.play(&"weapon_awaken", global_position, -3.0, 0.04)  # until it has a sound of its own
	quickening_changed.emit(true)
	return true


## Ends it and makes it ready again: a dungeon's entrance, a shrine, another class, death.
func reset_quickening() -> void:
	var was := quickening_active()
	quickening_left = 0.0
	quickening_cd = 0.0
	if was:
		quickening_changed.emit(false)


func _tick_quickening(delta: float) -> void:
	quickening_cd = maxf(quickening_cd - delta, 0.0)
	if quickening_active():
		quickening_left = maxf(quickening_left - delta, 0.0)
		if not quickening_active():
			quickening_changed.emit(false)


func _update_quick_glow(delta: float) -> void:
	_quick_glow = move_toward(_quick_glow, 1.0 if quickening_active() else 0.0, delta / QUICK_FADE)
	_quick_clock = fmod(_quick_clock + delta, TAU) if _quick_glow > 0.0 else 0.0
	visual.set_quickening_glow(_quick_glow * (0.78 + 0.22 * sin(_quick_clock * 5.0)))


## The pace of what he does now, or of what he would start.
func _swing_pace() -> float:
	return _pace if state == State.ATTACK or state in SKILL_STATES else quickening_factor()


## Damage of the three hits of the current set, before crit and the target's defense.
func attack_damages() -> PackedFloat32Array:
	var mult := effective_attack_mult()
	if role == Role.SWORDSMAN:
		return PackedFloat32Array([11*mult,11*mult,23*mult])
	return PackedFloat32Array([_arr(&"damage", 0) * mult, _arr(&"damage", 1) * mult,
			_arr(&"damage", 2) * mult])


## The stats the arena panel can read and change.
func get_arena_stat(stat: String) -> float:
	if flow.has(stat): return float(flow[stat])
	match stat:
		"hp": return hp
		"max_hp": return max_hp
		"level": return Game.progress().level
		"attack": return attack_mult
		"attack_speed": return attack_speed_mult
		"defense": return defense
		"shield_defense": return shield_defense_bonus
		"crit_rate": return crit_rate
		"crit_damage": return crit_damage
		"guard_mult": return guard_mult
		"block_arc": return block_arc()
		"move_speed": return move_speed()
	push_error("[Hero] unknown stat %s" % stat)
	return 0.0


func set_arena_stat(stat: String, value: float) -> void:
	if flow.has(stat):
		flow[stat] = maxf(0.0, value)
		return
	match stat:
		"hp":
			if state != State.DEAD:
				hp = clampf(value, 1.0, max_hp)  # the panel never kills
				hp_changed.emit(hp, max_hp)
		"max_hp": _set_max_hp(value)
		"level": Game.progress().set_level(roundi(value))
		"attack": attack_mult = maxf(value, 0.0)
		"attack_speed": attack_speed_mult = clampf(value, 0.25, 4.0)
		"defense": defense = maxf(value, 0.0)
		"shield_defense": shield_defense_bonus = maxf(value, 0.0)
		"crit_rate": crit_rate = clampf(value, 0.0, 1.0)
		"crit_damage": crit_damage = maxf(value, 1.0)
		"guard_mult":
			guard_mult = maxf(value, 0.0)
			refresh_guard_max()
		"block_arc": block_arc_override = clampf(value, 0.0, 360.0)
		"move_speed": move_speed_override = maxf(value, 0.0)
		_: push_error("[Hero] unknown stat %s" % stat)


## A full hero stays full; otherwise HP is only capped.
func _set_max_hp(value: float) -> void:
	var full := hp >= max_hp
	max_hp = maxf(value, 1.0)
	if state != State.DEAD:
		hp = max_hp if full else minf(hp, max_hp)
	refresh_guard_max()
	hp_changed.emit(hp, max_hp)


## A new level: a flash of gold and, in the story, its HP with the added part filled.
func _on_leveled(_level: int) -> void:
	# from level to level, never from what he has now: gear is in that
	var was := PlayerProgress.row(Game.progress().level_before)
	var more_hp := 0.0 if Game.in_arena() else Game.hero_base_hp() - float(was.base_hp)
	max_hp += more_hp
	if state != State.DEAD:
		hp += more_hp
	refresh_guard_max()
	hp_changed.emit(hp, max_hp)
	Fx.ring(global_position, 2.0, KINTSUGI_GOLD, 0.6)
	Fx.sparks(global_position + Vector3(0, CHEST_HEIGHT, 0), Vector3.UP, KINTSUGI_GOLD, 1.5)
	Sfx.play(&"weapon_awaken")


## Back to tuning.tres, with full HP and guard.
func reset_arena_stats() -> void:
	flow = FLOW_DEFAULTS.duplicate()
	attack_mult = 1.0
	reset_weapon_awakening()
	attack_speed_mult = 1.0
	block_arc_override = -1.0
	move_speed_override = -1.0
	load_combat_stats()
	_set_max_hp(full_hp())
	if state != State.DEAD:
		hp = max_hp
		guard_meter = guard_max
		guard_broken = false
		hp_changed.emit(hp, max_hp)


## Shows what the class holds and applies its clips (again after a tuning reload).
func apply_anim_choices() -> void:
	visual.set_weapon_shown(_has_sword)  # without a sword it isn't even on the back
	_show_shield()
	if visual.has_anims():
		_class_clips()


# ================================================================ main loop
func _physics_process(delta: float) -> void:
	var t := Game.tuning
	counter_cd = maxf(counter_cd - delta, 0.0)
	rush_cd = maxf(0.0,rush_cd-delta)
	r_cd = maxf(0.0,r_cd-delta)
	leap_cd = maxf(0.0, leap_cd - delta)
	bash_cd = maxf(0.0, bash_cd - delta)
	_bash_window = maxf(0.0, _bash_window - delta)
	_tick_quickening(delta)
	_tick_supplies(delta)
	crescent_cd = maxf(0.0, crescent_cd - delta)
	_flurry_cd_halved = _flurry_cd_halved and crescent_cd > 0.0
	_combo_rest = maxf(_combo_rest - delta, 0.0)
	move_input = _read_move_input()
	_update_aim()
	_poll_inputs(delta)
	_tick_rolls(delta)
	_iframes = maxf(_iframes - delta, 0.0)
	_tick_burn(delta)
	_combo_timer -= delta
	_q_window = maxf(_q_window - delta, 0.0)
	if state != State.ATTACK:
		_resume_left = maxf(_resume_left - delta, 0.0)
	_tick_combat_stance(delta)
	if _combo_timer <= 0.0 and combo_count > 0:
		combo_count = 0
		combo_changed.emit(0)
	state_time += delta
	var extra := Vector3.ZERO
	# the evade cuts any skill short (D113); the dodge it starts ticks from the next frame
	var tick: int = state
	if state in SKILL_STATES and _try_dash():
		tick = -1
	match tick:
		State.MOVE:
			_tick_move(delta)
		State.ATTACK:
			extra = _tick_attack(delta)
		State.BLOCK:
			_tick_block(delta)
		State.DASH:
			_tick_dash(delta)
		State.HURT:
			_tick_hurt(delta)
		State.COUNTER:
			extra = _tick_counter(delta)
		State.CRESCENT:  # Spin Sweep (the state keeps its old name)
			_tick_spin(delta)
		State.CROSS, State.RUSH:
			extra = _skill_tick(delta)
		State.ROAR:
			_tick_roar(delta)
		State.LEAP:
			extra = _tick_leap(delta)
		State.BASH:
			extra = _tick_bash(delta)
		State.GUARD_BREAK:
			_tick_guard_break(delta)
		State.DEAD:
			_move_vel = _move_vel.move_toward(Vector3.ZERO, t.deceleration * delta)
	_tick_travel_twist(delta)
	_tick_guard(delta)
	# a punch is fists only: the shield is put away for it and back as soon as it ends
	# (a punch chained into a block raises the shield on that same tick)
	_show_shield()
	# Rolling passes through enemies both ways: the hero ignores them (mask 3) and they
	# don't feel the hero (layer 2), so a roll never shoves a monster. A roll that ends
	# inside one stays a "ghost" and eases only the hero out, then collides again.
	var sep := _ghost_separation()
	var ghost := passes_through() or sep != Vector3.ZERO
	set_collision_mask_value(3, not ghost)
	set_collision_layer_value(2, solid_body and not ghost)
	velocity = _move_vel + _knock + extra + sep
	_knock = _knock.move_toward(Vector3.ZERO, t.knockback_friction * delta)
	if _world:
		velocity.y -= WorldGround.PULL
	move_and_slide()
	if _world == null:
		var p := global_position
		if _arena:
			p = _arena.clamp_to_floor(p, RADIUS)
		p.y = 0.0
		global_position = p
	rotation.y = facing_yaw
	# the blade is swept here, after the lunge step, so it is tested exactly where it is
	# drawn this tick (before, it lagged one tick of lunge: 3-7 cm)
	if not _pending_sweep.is_empty():
		_sweep_blade(int(_pending_sweep[0]), bool(_pending_sweep[1]))
		_pending_sweep = []
	if _blade_trail:
		_blade_trail.tick(delta)


## His trails, skill effects and Quickening's light, drawn once at `at` with everything Fx draws: for a loading
## card, which hides it.
func warm_effects(at: Vector3) -> void:
	for i in 3:
		_blade_trail.add(at + Vector3(i * 0.1, 0, 0), at + Vector3(i * 0.1, 0.3, 0))
	_blade_trail.tick(0.0)
	_special.show_once(at)
	visual.lend_aura(true)
	await Fx.warm(at)
	_blade_trail.clear()
	_special.clear()
	visual.lend_aura(false)


func _process(delta: float) -> void:
	if aim_marker.visible:
		aim_marker.global_position = aim_point + Vector3(0, 0.03, 0)
	_update_pose()
	_update_quick_glow(delta)


## Puts the equipped weapon's prop in use (hand or back), with its blade's hit radius.
func _apply_weapon() -> void:
	if _weapon != &"" and visual.set_weapon(_weapon):
		_blade_radius = float(AssetConfig.get_value(_weapon, "blade_radius", 0.05))


# ================================================================ combat stance
## Attacking, blocking or being hit: sword in hand, combat idle, for combat_stance_time.
func enter_combat() -> void:
	combat_time = maxf(Game.tuning.combat_stance_time, 0.1)
	visual.set_combat_idle(true)
	visual.set_weapon_drawn(is_sword())


func in_combat() -> bool:
	return combat_time > 0.0


## Counts down only while free (not mid-attack / block / hurt). At 0 the idle fades back
## to calm and, halfway through that fade, the sword goes back on the back.
func _tick_combat_stance(delta: float) -> void:
	if combat_time > 0.0:
		if state == State.MOVE or state == State.DASH:
			combat_time = maxf(combat_time - delta, 0.0)
			if combat_time == 0.0:
				visual.set_combat_idle(false)
	elif role != Role.SWORDSMAN and visual.weapon_drawn and visual.idle_mix() < 0.5:
		visual.set_weapon_drawn(false)


# ================================================================ helpers
func forward() -> Vector3:
	return Vector3(-sin(facing_yaw), 0.0, -cos(facing_yaw))


static func yaw_of(dir: Vector3) -> float:
	return atan2(-dir.x, -dir.z)


func is_invulnerable() -> bool:
	if _iframes > 0.0:
		return true
	return _evading()


## A roll covers its whole length, recovery included, and so does the Guardian's backstep. The
## Duelist's leap covers the whole flight at any speed, and the moment after the landing
## (flow.leap_iframes, counted from the start).
func _evading() -> bool:
	return state == State.DASH or airborne() or (state == State.LEAP and state_time < float(flow.leap_iframes) / _pace)


## Rolling, stepping back or in the air: monsters and the hero don't block each other.
func passes_through() -> bool:
	return state == State.DASH or airborne()


## In the Duelist's leap, before the landing.
func airborne() -> bool:
	return state == State.LEAP and not _released


## 0 = dash ready, 1 = just used (for the HUD).
func dash_cooldown_frac() -> float:
	return 0.0 if rolls > 0 else clampf(1.0 - _roll_t / roll_period(), 0.0, 1.0)


## Body hurtbox: [bottom, top, radius] in world space, following the animation.
func hurt_capsule() -> Array:
	return visual.hurt_capsule(global_position, RADIUS)


## The raised shield as a disc [centre, face direction, radius] while blocking, else [].
func shield_disc() -> Array:
	return visual.shield_disc() if state == State.BLOCK else []


func _read_move_input() -> Vector3:
	var v := Input.get_vector("move_left", "move_right", "move_up", "move_down")
	if v == Vector2.ZERO or _rig == null or Game.hero_held:
		return Vector3.ZERO
	var right: Vector3 = _rig.walk_right()
	var up: Vector3 = _rig.walk_up()
	var mag := minf(v.length(), 1.0)
	var dir := (right * v.x + up * -v.y).normalized() * mag
	# Optional compensation for the foreshortened screen-vertical axis.
	var up_scale := 1.0 if _ots() else Game.tuning.vertical_speed_scale  # no foreshortening
	return right * dir.dot(right) + up * dir.dot(up) * up_scale


## The over-the-shoulder camera is on (a test's aim_override still wins over its aim).
func _ots() -> bool:
	return _rig != null and _rig.is_ots()


## The world point the player aims at: under the cursor, or (over the shoulder) ahead along
## the camera's centre.
func _cursor_point() -> Vector3:
	if aim_override_on:
		return aim_override
	if _ots():
		return global_position + _rig.aim_direction_from(global_position) * 4.0
	if _rig.looking_around():  # the mouse turns the view: he goes on facing as he did
		return global_position + forward() * 2.0
	return _rig.screen_to_ground(get_viewport().get_mouse_position(), global_position.y)


## Walking in the combat stance he watches the pointer, or over the shoulder the crosshair (D227, D197).
## Not with the F10 mode that aims by WASD alone.
func _strafes() -> bool:
	return Game.strafe_facing and in_combat() and move_input != Vector3.ZERO \
			and (_ots() or Game.mouse_facing or Game.cast_to_cursor)


## Where attacks and skills go. By default the way the hero faces, steered by WASD, or by the pointer while
## he strafes; with Game.mouse_facing (F10) toward the cursor, as before.
func _update_aim() -> void:
	if _ots() and not aim_override_on:
		aim_point = _cursor_point()
		aim_dir = CombatMath.flat(aim_point - global_position).normalized()
		return
	if not Game.mouse_facing and not (_strafes() and _rig != null):
		if move_input.length_squared() > 0.01:
			aim_dir = move_input.normalized()
		elif absf(angle_difference(facing_yaw, _attack_yaw)) < 0.01:
			# a swing may stand turned by its cut's measured offset: the next one doesn't add to it
			aim_dir = forward().rotated(Vector3.UP, _aim_off)
		else:
			aim_dir = forward()
		aim_point = global_position + aim_dir * 2.0
		return
	if _rig == null:
		return
	aim_point = _cursor_point()
	var to := CombatMath.flat(aim_point - global_position)
	if to.length() < Game.tuning.aim_deadzone:
		aim_dir = forward()
	else:
		aim_dir = to.normalized()


## A locked skill's key does nothing, not even to a press already waiting.
func _poll_inputs(delta: float) -> void:
	_buffer_age += delta
	if _pressed(&"attack") and _unlocked(&"attack"):
		_buffer = &"attack"
		_buffer_age = 0.0
	if _pressed(&"crescent") and _unlocked(&"crescent"):
		_buffer = &"crescent"
		_buffer_age = 0.0
	if _pressed(&"counter") and _unlocked(&"counter"):
		_buffer = &"counter"
		_buffer_age = 0.0
	if _pressed(&"speed_burst"):
		try_quickening()
	if _pressed(&"use_potion") and not _spawner_open():  # there G spawns a monster
		var problem := use_potion()
		if problem != "":
			Game.note_posted.emit(problem)
	if role in [Role.SWORDSMAN, Role.LANCER]:
		for action: StringName in [&"skill_r", &"shield_bash" if role == Role.LANCER else &"leaping_slash"]:
			if _pressed(action) and _unlocked(action):
				_buffer = action
				_buffer_age = 0.0
	# the combo button is a press of the suggested skill's own key. One made a moment too early waits
	# for the suggestion, and until then leaves the press already buffered alone
	_combo_press = maxf(_combo_press - delta, 0.0)
	if _pressed(&"combo"):
		_combo_press = Game.tuning.input_buffer_time
	if _combo_press > 0.0 and chain_skill() != &"":
		_combo_press = 0.0
		_buffer = SkillCatalog.action(chain_skill())
		_buffer_age = 0.0
	if _block_latched and not Input.is_action_pressed("block"):
		_block_latched = false
	if _evade_pressed() and _unlocked(evade_action()):
		_buffer = &"dash"
		_buffer_age = 0.0
	# a click in the combo pause after their combo is kept: it starts the next combo the
	# moment the pause ends
	if _buffer == &"attack" and _combo_rest > 0.0:
		_buffer_age = 0.0
	# an attack press made early in a swing is kept until that swing's first chain tick: the
	# 0.25 s buffer ran out before it on the early cuts (chain 0.33 s) and the right straight
	# (0.34 s), so a quick second tap was lost (Astra brief 03). Still one press, consumed once;
	# a swing that cannot chain (the final cut or punch) keeps the plain buffer, and leaving the
	# attack state (roll, hurt, block, death) lets it age out as before
	if _buffer == &"attack" and _chain_pending():
		_buffer_age = 0.0
	# a class roll or a leap can't be cut short: the one buffered press waits for its end (a leap's,
	# until a cut may follow the landing)
	var leaping := state == State.LEAP and state_time * 60.0 * _cast_rate < LEAP_CHAIN_FRAME + 1.0
	if _buffer != &"" and ((state == State.DASH and role in [Role.FISTS, Role.SWORDSMAN]) or leaping):
		_buffer_age = 0.0
	if _buffer_age > Game.tuning.input_buffer_time:
		_buffer = &""


func _spawner_open() -> bool:
	var spawner := get_tree().get_first_node_in_group("monster_spawner")
	return spawner != null and spawner.visible


## The class's skill on this input action is open to him.
func _unlocked(action: StringName) -> bool:
	return Game.is_skill_unlocked(SkillCatalog.skill_on(action, role), role)


## True from the start of a swing to its first chain tick, when another hit can follow it.
func _chain_pending() -> bool:
	if state != State.ATTACK:
		return false
	var last := combo_index >= combo_entries().size() - 1
	if last:
		return false  # the combo ends in a pause instead (_combo_rest)
	return state_time < attack_times(combo_index)[1]


## The input action of the class's evade: the right button rolls the Wanderer and the Duelist, the
## wheel's click steps the Guardian back. The buffer calls all three "dash".
func evade_action() -> StringName:
	match role:
		Role.LANCER: return &"step_back"
		Role.SWORDSMAN: return &"roll"
	return &"dash"


## An evade on a mouse button is the panel's click while the mouse is over one; on a key it never is.
func _evade_pressed() -> bool:
	var action := evade_action()
	if not Input.is_action_just_pressed(action) or Game.hero_held:
		return false
	return not _mouse_blocked() or not _on_mouse(action)


func _on_mouse(action: StringName) -> bool:
	return InputMap.action_get_events(action).any(func(e: InputEvent) -> bool: return e is InputEventMouseButton)


## A fresh press that is the hero's: nothing while a screen is open, and a mouse button's press
## belongs to the panel under the mouse. A key works wherever the cursor rests.
func _pressed(action: StringName) -> bool:
	return Input.is_action_just_pressed(action) and not Game.is_modal_open() and not Game.hero_held \
			and (not _mouse_blocked() or not _on_mouse(action))


func _block_held() -> bool:
	return Input.is_action_pressed("block") and not _block_latched and not Game.is_modal_open() \
			and (not _mouse_blocked() or not _on_mouse(&"block")) and _unlocked(&"block")


## The mouse is over a panel, or a screen is open.
func _mouse_blocked() -> bool:
	return mouse_locked or Game.is_mouse_locked()


func _consume() -> void:
	_buffer = &""
	_buffer_age = 99.0


func _turn_toward(dir: Vector3, delta: float, speed_mult := 1.0) -> void:
	if dir.length_squared() < 0.0001:
		return
	facing_yaw = rotate_toward(facing_yaw, yaw_of(dir), deg_to_rad(Game.tuning.turn_speed_deg * speed_mult) * delta)


## After a roll (not during it): if the hero overlaps a living enemy, a gentle push
## (only the hero moves) out along enemy -> hero; zero when clear. Eases from
## GHOST_SEP_MAX m/s with a deep overlap down to GHOST_SEP_MIN as they part.
func _ghost_separation() -> Vector3:
	if passes_through():
		_ghosting = true
		return Vector3.ZERO
	if not _ghosting:
		_ghost_dir = Vector3.ZERO
		return Vector3.ZERO
	for e: Node in _enemies():
		var m := e as Monster
		if m == null or m.state == Monster.State.DEAD:
			continue
		var d := CombatMath.flat(global_position - m.global_position)
		var overlap := (RADIUS + m.hit_radius()) - d.length()
		if overlap <= -0.002:  # 2 mm clear before collisions come back (no depenetration nudge)
			continue
		# chosen once per overlap: on through, the way the roll went, unless the roll
		# stopped well short of the monster's centre (then straight back out)
		if _ghost_dir == Vector3.ZERO:
			var roll := _dash_dir if _dash_dir != Vector3.ZERO else forward()
			_ghost_dir = roll if d.dot(roll) > -0.25 or d.length() < 0.01 else d.normalized()
		return _ghost_dir * clampf(overlap * 8.0, GHOST_SEP_MIN, GHOST_SEP_MAX)
	_ghost_dir = Vector3.ZERO
	_ghosting = false
	return Vector3.ZERO


func _accelerate(target_v: Vector3, delta: float) -> void:
	var t := Game.tuning
	var rate := t.acceleration if target_v != Vector3.ZERO else t.deceleration
	_move_vel = _move_vel.move_toward(target_v, rate * delta)


## How far (m) the attack's step forward may still go this tick before the hero would come
## closer than LUNGE_STOP_GAP to a living enemy in its path: the 0.85 m finisher step from
## point-blank range otherwise carried the hero into and past the monster (QA recheck).
func _lunge_room(delta: float) -> float:
	var room := _lunge_speed * delta
	for e: Node in _enemies():
		var m := e as Monster
		if m == null or m.state == Monster.State.DEAD:
			continue
		var stop := RADIUS + m.hit_radius() + LUNGE_STOP_GAP
		var d := CombatMath.flat(m.global_position - global_position)
		var along := d.dot(_lunge_dir)
		if along <= 0.0:
			continue
		var side_sq := d.length_squared() - along * along
		if side_sq >= stop * stop:
			continue
		var edge := maxf(along - sqrt(stop * stop - side_sq), 0.0)
		if state == State.RUSH and edge <= room:
			_rush_enemy = m
		room = minf(room,edge)
	return room


## The arena spawner can add or remove targets between two swings.
func _enemies() -> Array[Node]:
	return get_tree().get_nodes_in_group("enemy")


# ================================================================ transitions
func _enter_move() -> void:
	state = State.MOVE
	state_time = 0.0
	combo_index = 0


## Dash has top priority; returns true if a dash started. The Duelist's leap is an evade too: it
## comes out wherever the dash does. Nothing cuts a leap short in the air.
func _try_dash() -> bool:
	if airborne():
		return false
	if _buffer == &"leaping_slash" and role == Role.SWORDSMAN:
		return _try_leap()
	if _buffer != &"dash" or rolls <= 0:
		return false
	_consume()
	_start_dash()
	return true


func _try_block() -> bool:
	if _block_held() and has_shield_equipped() and not guard_broken:
		_enter_block()
		return true
	return false


func _try_counter() -> bool:
	match role:
		Role.LANCER:
			if _buffer == &"crescent": return _try_aegis_impact()
			if _buffer == &"counter": return _start_skill(true)
			if _buffer == &"skill_r": return _try_roar()
			if _buffer == &"shield_bash": return _try_bash()
		Role.SWORDSMAN:
			if _buffer == &"counter": return _start_skill(true)
	return false


## No skill of any class can be staggered or pushed, from its first tick to its last; damage still lands (D185).
## Basic attacks can.
func _resists_interrupt() -> bool:
	return state in SKILL_STATES


## Guardian R: Guardian's Roar (clip knight_roar at flow.roar_rate: plant to F17, breathe in, roar on
## F30 with the damage and taunt; 8 s CD, 4 s right after Breakthrough or the last thrust).
## Never speeds up or uses fast entry.
func _try_roar() -> bool:
	if role != Role.LANCER or r_cd > 0.0 or not has_shield_equipped():
		return false
	_finish_pause()
	r_cd = float(flow.roar_combo_cd if _q_window > 0.0 else flow.roar_cd)
	_q_window = 0.0
	_resume_left = 0.0
	_consume()
	enter_combat()
	_begin_cast(State.ROAR)
	_released = false
	_roar_clicked = false
	var dt := get_physics_process_delta_time()
	_cast_rate = _rate(&"roar_rate") * _pace
	visual.play(&"knight_roar", _cast_rate, dt * _cast_rate, 0.048)
	_special.start_roar(global_position, forward(), float(flow.roar_radius), _cast_rate)
	return true


const ROAR_PLANT_FRAME := 17.0
const ROAR_SHOUT_FRAME := 30.0
const ROAR_END_FRAME := 60.0


func _tick_roar(_delta: float) -> void:
	var frame := state_time * 60.0 * _cast_rate + 0.0001
	if not _roar_clicked and frame >= ROAR_PLANT_FRAME:
		_roar_clicked = true
		Sfx.play(&"block", global_position, -8.0, 0.06)
	if not _released and frame >= ROAR_SHOUT_FRAME:
		_released = true
		_fire_roar()
	if frame >= ROAR_END_FRAME:
		_enter_move()


## Its base tier only draws attention (D228): everyone in reach turns on him and stays on him; nobody is hurt.
func _fire_roar() -> void:
	Sfx.play(&"skill_guardians_roar", global_position, 0.0, 0.03, 0.14)  # from its horn blast
	_felt = false
	_stopped = false
	Fx.push(Vector3.DOWN, Impact.HEAVY, global_position)  # felt even with nobody in reach
	var rad := float(flow.roar_radius)
	var taunt_dur := float(flow.roar_taunt) * SkillCatalog.growth(&"guardians_roar")
	for e in _enemies():
		var target := e as Monster
		if target == null or not target.can_be_hit():
			continue
		var d := CombatMath.flat(target.global_position - global_position)
		if d.length() > rad + target.hit_radius():
			continue
		target.taunt(self, taunt_dur)
		target.add_threat(self, 120.0)
		target.face_actor(self)
		target.wake_camp()
		Fx.text(target.global_position + Vector3.UP * (1.4 + target.hit_radius() * 0.5), "!", Fx.COLOR_ENEMY_CRIT, 1.3)


# ---------------------------------------------------------------- Duelist wheel click: Leaping Slash
## Frames of twin_leap (60 Hz at 1.0x, played at flow.leap_rate): off the ground, blades out, the slash all round, both blades down and
## the feet back on it.
const LEAP_OFF_FRAME := 7.0
const LEAP_SLASH_FRAME := 14.0
const LEAP_CUT_FRAME := 24.0
const LEAP_LAND_FRAME := 33.0
const LEAP_CHAIN_FRAME := 44.0
const LEAP_MOVE_FRAME := 47.0
const LEAP_END_FRAME := 54.0
const LEAP_CUT_REACH := 0.78  # as the basic cuts
var leap_cd := 0.0


## An evade and an attack in one, on the spot: straight up, a full-circle slash in the air, and down
## where it began with a second hit. Untouchable for the whole flight and until flow.leap_iframes.
## It is a defence too, so Quickening leaves its timing alone (D173).
func _try_leap() -> bool:
	if leap_cd > 0.0 or not is_sword():
		return false
	_special.interrupt(state, _released)
	_finish_pause()
	_q_window = 0.0
	_resume_left = 0.0
	_consume()
	enter_combat()
	leap_cd = float(flow.leap_cd)
	_begin_cast(State.LEAP)
	_pace = 1.0
	_released = false
	_knock = Vector3.ZERO
	_skill_stage = 0
	_dash_dir = -_cast_direction  # which way it eases out of an enemy that stepped in under it
	set_collision_mask_value(3, false)
	_blade_trail.clear()
	_left_trail.clear()
	_cast_rate = _rate(&"leap_rate") * _pace
	visual.play(&"twin_leap", _cast_rate, get_physics_process_delta_time() * _cast_rate, 0.04)
	Sfx.play(&"dash")
	return true


func _tick_leap(delta: float) -> Vector3:
	var frame := state_time * 60.0 * _cast_rate + 0.0001
	facing_yaw = rotate_toward(facing_yaw, yaw_of(_cast_direction), deg_to_rad(1550.0) * delta)
	if frame >= LEAP_SLASH_FRAME and frame - delta * 60.0 * _cast_rate < LEAP_SLASH_FRAME:
		_special.start_leap()
		Sfx.play(&"swing")
	if _skill_stage == 0 and frame >= LEAP_CUT_FRAME:
		_skill_stage = 1
		_leap_strike(false)
	if not _released and frame >= LEAP_LAND_FRAME:
		_released = true
		_leap_strike(true)
	if frame >= LEAP_SLASH_FRAME and frame <= LEAP_LAND_FRAME + 2.0:
		_draw_twin_trails(true, true)
	if frame >= LEAP_CHAIN_FRAME and _try_attack():
		return Vector3.ZERO
	if frame >= LEAP_END_FRAME or (frame >= LEAP_MOVE_FRAME and move_input != Vector3.ZERO):
		_enter_move()
	return Vector3.ZERO


## The slash in the air reaches as far as the blades; the landing, flow.leap_radius. Both all around.
func _leap_strike(landing: bool) -> void:
	_felt = false
	_stopped = false
	_crit_sfx = false
	var radius := float(flow.leap_radius) if landing else LEAP_CUT_REACH
	if landing:
		_special.land(global_position, radius, true)
		Sfx.play(&"skill_leaping_slash", global_position, 0.0, 0.04, 0.235)  # from its landing
		Fx.push(Vector3.DOWN, Impact.LIGHT, global_position)  # the landing itself; a hit makes it heavy
	for e: Monster in _enemies():
		if not e.can_be_hit() or _covered(e):
			continue
		var d := CombatMath.flat(e.global_position - global_position)
		if d.length() > radius + e.hit_radius():
			continue
		var out := d.normalized() if d.length() > 0.001 else _cast_direction
		var hit := _skill_hit(e, float(flow.leap_damage if landing else flow.leap_slash_damage) * SkillCatalog.growth(&"leaping_slash"), out, 0.4 if landing else 0.8)
		hit.is_finisher = landing
		hit.knockback = 3.0 if landing else 0.0
		hit.stagger = 0.5 if landing else 0.3
		hit.land_as(Impact.HEAVY)
		if landing:
			hit.push_dir = Vector3.DOWN
		_strike_feel(e, hit)


## Lands a skill's area hit: damage, numbers, sparks, one hit sound and one hit-stop per strike.
func _strike_feel(e: Monster, hit: HitInfo) -> void:
	e.take_hit(hit)
	record_skill_hit(hit)
	_class_sparks(hit)
	if not _felt:
		_crit_sfx = hit.is_crit or hit.is_finisher
		Sfx.play(&"hit_crit" if _crit_sfx else &"hit", hit.contact)
	elif hit.is_crit and not _crit_sfx:
		_crit_sfx = true
		Sfx.play(&"hit_crit", hit.contact)
	_feel_cast(hit)


# ---------------------------------------------------------------- Guardian X: Shield Bash
## Frames of knight_bash (60 Hz at 1.0x, played at flow.bash_rate): the shield's face and then the pike's point at full reach.
const BASH_SHIELD_FRAME := 7.0
const BASH_PIKE_FRAME := 19.0
const BASH_CHAIN_FRAME := 25.0
const BASH_MOVE_FRAME := 28.0
const BASH_END_FRAME := 35.0
## The steps that go with them: [from frame, to frame, metres]. In to the body; back off the blow, for
## the pike's length; and in again as far as the point needs.
const BASH_STEPS := [[2.0, 7.0, 0.7], [8.0, 13.0, -0.22], [13.0, 19.0, 0.3]]
const BASH_BITE := 0.2  # how deep (m) the point goes in at full reach
const BASH_REACH := 0.65
const BASH_ARC := 100.0
var bash_cd := 0.0
## Seconds left to answer the last blocked hit, and who threw it.
var _bash_window := 0.0
var _bash_target: Node3D


## 1 = a hit was just blocked, 0 = too late to answer it.
func bash_window_frac() -> float:
	return clampf(_bash_window / maxf(float(flow.bash_window), 0.001), 0.0, 1.0)


func bash_ready() -> bool:
	return role == Role.LANCER and _bash_window > 0.0 and bash_cd <= 0.0 and has_shield_equipped()


## The counter: only within flow.bash_window of a hit stopped by the shield, and only as the first
## attack after it (_start_attack and _begin_cast close the window). It goes at whoever
## was blocked when they are roughly ahead, else where the skill aims.
func _try_bash() -> bool:
	if not bash_ready():
		return false
	_finish_pause()
	_q_window = 0.0
	_resume_left = 0.0
	_consume()
	enter_combat()
	bash_cd = float(flow.bash_cd)
	chain_taken.emit(&"shield_bash")
	_begin_cast(State.BASH)
	_skill_stage = 0
	_knock = Vector3.ZERO
	if is_instance_valid(_bash_target) and _bash_target is Monster and (_bash_target as Monster).can_be_hit():
		var to := CombatMath.flat(_bash_target.global_position - global_position)
		if to.length() > 0.01 and to.length() < 3.0 and to.angle_to(_cast_direction) <= deg_to_rad(60.0):
			_cast_direction = to.normalized()
	Fx.clear_blocked()  # the counter's own numbers take its place
	_cast_rate = _rate(&"bash_rate") * _pace
	visual.play(&"knight_bash", _cast_rate, get_physics_process_delta_time() * _cast_rate, 0.03)
	Sfx.play(&"swing")
	return true


func _tick_bash(delta: float) -> Vector3:
	var fps := 60.0 * _cast_rate
	var frame := state_time * fps + 0.0001
	facing_yaw = rotate_toward(facing_yaw, yaw_of(_cast_direction), deg_to_rad(1550.0) * delta)
	var step := Vector3.ZERO
	for s: Array in BASH_STEPS:
		if frame > float(s[0]) and frame - delta * fps < float(s[1]):
			var speed := float(s[2]) / ((float(s[1]) - float(s[0])) / fps)
			if speed < 0.0:
				step = _cast_direction * speed
				continue
			var wanted := speed * delta
			if _skill_stage == 1: wanted = minf(wanted, _pike_room())
			step = _cast_direction * _safe_stride(_cast_direction, wanted, delta) / maxf(delta, 0.00001)
	if _skill_stage == 0 and frame >= BASH_SHIELD_FRAME:
		_skill_stage = 1
		_bash_strike(false)
	elif _skill_stage == 1 and frame >= BASH_PIKE_FRAME:
		_skill_stage = 2
		_bash_strike(true)
		_arm_q_fast_entry()  # the counter runs on into a fast Shieldquake (D141)
	if frame >= BASH_CHAIN_FRAME and (_try_block() or _try_attack()):
		return step
	if frame >= BASH_END_FRAME or (frame >= BASH_MOVE_FRAME and move_input != Vector3.ZERO):
		_enter_move()
	return step


## How far (m) the pike's step may still go: the point stops just inside the first body ahead.
func _pike_room() -> float:
	var room := INF
	for e: Monster in _enemies():
		if e.can_be_hit() and CombatMath.in_arc(global_position, _cast_direction, e.global_position, e.hit_radius(), 2.0, float(flow.lancer_arc)):
			room = minf(room, CombatMath.flat(e.global_position - global_position).length() - (LANCER_REACH + e.hit_radius() - BASH_BITE))
	return maxf(room, 0.0)


## The shield stuns and knocks them back a step, to the pike's distance; the pike pushes.
func _bash_strike(pike: bool) -> void:
	_felt = false
	_stopped = false
	_crit_sfx = false
	if pike:
		_special.start_cut(&"thrust")
		Sfx.play(&"swing_heavy")
	else:
		Sfx.play(&"skill_shield_bash", global_position)
		_special.start_bash(_cast_direction)
	var reach := LANCER_REACH if pike else BASH_REACH
	var arc := float(flow.lancer_arc) if pike else BASH_ARC
	for e: Monster in _enemies():
		if not e.can_be_hit() or _covered(e):
			continue
		if not CombatMath.in_arc(global_position, _cast_direction, e.global_position, e.hit_radius(), reach, arc):
			continue
		var out := CombatMath.flat(e.global_position - global_position).normalized()
		var hit := _skill_hit(e, float(flow.bash_pike_damage if pike else flow.bash_damage) * SkillCatalog.growth(&"shield_bash"), out, 0.5)
		if not pike:
			hit.kind = &"counter"  # a full stun, as Shieldquake's
		hit.is_finisher = pike
		hit.knockback = 3.2 if pike else 4.2  # 4.2 = about 0.3 m
		hit.stagger = 0.44 if pike else 0.6
		hit.land_as(Impact.HEAVY)
		_strike_feel(e, hit)


# Keep the landing envelope clear even if an enemy enters it after takeoff.
func _aegis_step(request: float) -> float:
	var world := get_world_3d().direct_space_state
	_travel_probe.transform = Transform3D(Basis.IDENTITY, global_position + Vector3.UP * 0.72)
	_travel_probe.motion = Vector3.ZERO
	if not world.intersect_shape(_travel_probe, 1).is_empty():
		return 0.0
	_travel_probe.motion = _lunge_dir * request
	var safe := world.cast_motion(_travel_probe)
	return maxf(0.0, request * safe[0] - (0.003 if safe[0] < 1.0 else 0.0))


## Guardian Q: no block needed, from idle, run, combat stance or the raised shield.
## Fast entry after Thrust 3 or Breakthrough skips preparation: it starts at F5 and plays at 1.0x.
## On its own it plays at flow.slam_slow.
func _try_aegis_impact() -> bool:
	if counter_cd > 0 or not has_shield_equipped():
		return false
	_finish_pause()
	_resume_left = 0.0
	_consume()
	enter_combat()
	counter_cd = flow.slam_cd
	_begin_cast(State.COUNTER)
	_released = false
	q_entry_frame = _take_q_entry()
	if q_entry_frame > 0.0:
		chain_taken.emit(&"shieldquake")
	_q_rate = (1.0 if q_entry_frame > 0.0 else _rate(&"slam_slow")) * _pace
	_travel_left = flow.slam_travel
	var dt := get_physics_process_delta_time()
	var start_s := q_entry_frame / 60.0
	var blend_s := Q_FAST_ENTRY_BLEND if q_entry_frame > 0.0 else 0.06
	visual.play(&"knight_aegis", _q_rate, start_s + dt * _q_rate, blend_s)
	if quake_breaks_ground:
		_special.start_raise(q_entry_frame, _q_rate)
	return true


## Arms the universal Q fast-entry window (seconds from Game.tuning.q_fast_entry_window).
func _arm_q_fast_entry() -> void:
	_q_window = maxf(Game.tuning.q_fast_entry_window, 0.0)


## Fast entry right after the last combo hit or right after Passing Cut skips F0-F5 preparation
## and starts at F5 (full 1.0x speed). Consumes the window.
func _take_q_entry() -> float:
	var start := Q_FAST_ENTRY_FRAME if _q_window > 0.0 else 0.0
	_q_window = 0.0
	return start


func combo_q_ready() -> bool:
	return _q_window > 0.0


# ---------------------------------------------------------------- skill bar and combo prompts
## Skills are named as their icons are (HudKit.ICON_ORDER). These only read; the HUD draws them.

## Seconds until the skill comes back; 0 when it is off cooldown.
func skill_cd_left(id: StringName) -> float:
	match id:
		&"shield_bash": return bash_cd
		&"shieldquake": return counter_cd
		&"breakthrough", &"passing_cut": return rush_cd
		&"guardians_roar", &"blade_spiral": return r_cd
		&"leaping_slash": return leap_cd
		&"quickening": return quickening_cd
		&"crystal_flurry": return crescent_cd
		&"step_back", &"dash", &"wanderer_roll": return roll_wait() if rolls <= 0 else 0.0
	return 0.0


## False when something other than the cooldown stands in the way: no block to answer,
## a broken guard.
func skill_usable(id: StringName) -> bool:
	if not Game.is_skill_unlocked(id, role):
		return false
	match id:
		&"guard": return has_shield_equipped() and not guard_broken
		&"shield_bash": return _bash_window > 0.0 and has_shield_equipped()
		&"shieldquake", &"guardians_roar": return has_shield_equipped()
		&"quickening": return state != State.GUARD_BREAK
		&"blade_spiral": return is_sword()
	return true


## The skill the combo hint suggests and the combo button casts, or empty. A block to answer comes
## before a fast Q. The Duelist is offered Blade Spiral at its short cooldown: his Q comes out fast in
## the same window, but is not suggested (D171). It is named while on cooldown too: the hint shows how
## long is left.
func chain_skill() -> StringName:
	var id := _chain_skill()
	return id if id != &"" and Game.is_skill_unlocked(id, role) else &""


func _chain_skill() -> StringName:
	if role == Role.LANCER and _bash_window > 0.0 and has_shield_equipped():
		return &"shield_bash"
	if _q_window > 0.0:
		match role:
			Role.LANCER: return &"shieldquake" if has_shield_equipped() else &""
			Role.SWORDSMAN: return &"blade_spiral" if is_sword() else &""
	return &""


func chain_window_left() -> float:
	return _bash_window if chain_skill() == &"shield_bash" else _q_window


func chain_window_max() -> float:
	return float(flow.bash_window) if chain_skill() == &"shield_bash" else Game.tuning.q_fast_entry_window


## Hybrid controls: a skill turns the hero to the cursor at the moment it is cast. Walking
## and basic attacks never use it.
func _turn_to_cursor() -> void:
	if _rig == null or (not _ots() and (Game.mouse_facing or not Game.cast_to_cursor)):
		return
	var point := _cursor_point()
	var to := CombatMath.flat(point - global_position)
	if to.length() < Game.tuning.aim_deadzone:
		return
	aim_point = point
	aim_dir = to.normalized()
	_aim_off = 0.0
	facing_yaw = yaw_of(aim_dir)


## A session-editable playback rate (F3); never slow enough to hang a skill.
func _rate(key: StringName) -> float:
	return clampf(float(flow[key]), 0.2, 3.0)


func _begin_cast(next: State) -> void:
	_turn_to_cursor()
	_cast_direction = aim_dir.normalized() if aim_dir.length_squared() > 0.001 else forward()
	_aim_off = 0.0
	state = next
	state_time = 0.0
	combo_index = 0
	_pace = quickening_factor()
	_cast_rate = _pace
	_bash_window = 0.0
	_move_vel = Vector3.ZERO
	_lunge_dir = _cast_direction
	_travelled = 0.0
	_struck.clear()
	_felt = false
	_stopped = false
	_crit_sfx = false


## Shieldquake on one clock in source frames (60 Hz x _q_rate; fast entry starts at F5).
const AEGIS_LAND_FRAME := 31.0
const AEGIS_CHAIN_FRAME := 43.8
const AEGIS_MOVE_FRAME := 46.8
const AEGIS_END_FRAME := 53.0
const AEGIS_SOUND_LEAD := 0.075  # seconds the file's leap comes before its slam


func _tick_aegis(delta: float) -> Vector3:
	var fps := 60.0 * _q_rate
	var frame := q_entry_frame + state_time * fps
	var velocity_step := Vector3.ZERO
	facing_yaw = rotate_toward(facing_yaw, yaw_of(_cast_direction), deg_to_rad(1200.0) * delta)
	if frame >= 7.0 and _travel_left > 0.0:
		var total := _travel_left + _travelled
		var request := clampf(total * clampf((frame - 7.0) / 21.0, 0.0, 1.0) - _travelled, 0.0, _travel_left)
		if request > 0.0:
			_lunge_dir = _cast_direction
			_lunge_speed = request / maxf(delta, 0.00001)
			var advance := minf(_aegis_step(request), _lunge_room(delta))
			velocity_step = _cast_direction * advance / maxf(delta, 0.00001)
			_travelled += advance
			_travel_left = 0.0 if advance < request - 0.00001 else _travel_left - advance
	var sound_at := AEGIS_LAND_FRAME - AEGIS_SOUND_LEAD * fps
	if frame >= sound_at and frame - delta * fps < sound_at:
		Sfx.play(&"skill_shieldquake", global_position, 0.0, 0.04)
	if not _released and frame >= AEGIS_LAND_FRAME - 0.0001:
		_released = true
		if quake_breaks_ground:
			_special.land(global_position, flow.slam_radius)
		else:
			_special.slam(global_position, flow.slam_radius)
		_radial(true, TAU)
	if frame >= AEGIS_CHAIN_FRAME and (_try_block() or _try_attack()):
		return velocity_step
	if frame >= AEGIS_END_FRAME - 0.0001 or (frame >= AEGIS_MOVE_FRAME and move_input != Vector3.ZERO):
		_enter_move()
	return velocity_step


func _tick_counter(delta: float) -> Vector3:
	return _tick_aegis(delta)


# Distance to the body edge defines inclusion. Every actor can be struck once per cast.
func _radial(slam: bool, angle: float) -> void:
	var radius: float = flow.slam_radius if slam else flow.spin_radius
	for e in get_tree().get_nodes_in_group("enemy"):
		var target := e as Monster
		if not target or not target.can_be_hit() or _struck.has(target.get_instance_id()):
			continue
		var d := CombatMath.flat(target.global_position - global_position)
		if d.length() > radius + target.hit_radius():
			continue
		var out := d.normalized() if not d.is_zero_approx() else forward()
		if not slam and angle < PI:
			# the blades stand opposite each other, so half a turn passes one of them over everybody
			var swept := fposmod(yaw_of(out) - yaw_of(_cast_direction) + 1.83, PI)
			if swept > angle + atan2(target.hit_radius(), maxf(0.001, d.length())):
				continue
		# Only scenery blocks a radial hit. A covered target can emerge mid-spin.
		var height := Vector3.UP * (0.24 if slam else 0.51)
		var query := PhysicsRayQueryParameters3D.create(global_position + height, target.global_position + height, 1)
		query.hit_from_inside = true
		if not get_world_3d().direct_space_state.intersect_ray(query).is_empty():
			continue
		_struck[target.get_instance_id()] = true
		var hit := HitInfo.new()
		hit.kind = &"counter" if slam else &"spin"
		hit.attacker = self
		hit.source_pos = global_position
		hit.contact = target.global_position + Vector3.UP * (0.24 if slam else 0.51) - out * target.hit_radius()
		hit.raw_damage = attack_damages()[0] * float(flow.slam_power if slam else flow.spin_power) * SkillCatalog.growth(&"shieldquake" if slam else &"blade_spiral")
		hit.is_crit = randf() < crit_rate
		hit.crit_multiplier = crit_damage
		hit.knock_dir = out
		# Blade Spiral: the push comes with the last hit, so a target at the edge is still in reach for it
		var spin_last := _spin_index >= SPIN_HITS - 1
		hit.knockback = 3.25 if slam else (2.7 if spin_last else 0.0)
		if slam:
			hit.land_as(Impact.EXPLOSIVE, float(flow.slam_stop))
			hit.push_dir = Vector3.DOWN
		else:
			hit.land_as(Impact.LIGHT)
		hit.stagger = 1.5 if slam else 0.38
		target.take_hit(hit)
		if slam:
			counters_landed += 1
		record_skill_hit(hit)
		if slam and not quake_breaks_ground:
			_special.burst(hit.contact)
		else:
			Fx.impact(hit.contact, out, _spark_color(), hit.strength, hit.is_crit)
		Fx.number(target.global_position + Vector3.UP * 1.4, hit.damage, hit.is_crit)
		if not _felt:
			_crit_sfx = hit.is_crit
			Sfx.play(&"hit_crit" if hit.is_crit else &"hit", hit.contact)
		elif hit.is_crit and not _crit_sfx:
			_crit_sfx = true
			Sfx.play(&"hit_crit", hit.contact)
		_feel_cast(hit)


## Hit feel for an area strike: push and zoom once per strike (a cast, or each Crosscut
## cut), and one hit-stop, from the first target that survives it (see Impact for kills).
func _feel_cast(hit: HitInfo) -> void:
	if not _felt:
		_felt = true
		Fx.hit_feel(hit)
	else:
		if not _stopped:
			Fx.hit_stop(hit)
		if hit.is_crit and hit.kind in [&"combo", &"skill"]:
			Fx.zoom_punch(Impact.CRIT_ZOOM)
	if not hit.killed:
		_stopped = true


func record_skill_hit(hit: HitInfo) -> void:
	last_hit_dealt = hit.snapshot()
	combo_count += 1
	_combo_timer = 1.6
	combo_changed.emit(combo_count)


## The Duelist's Q (Crystal Flurry) and R (Blade Spiral). The "crescent" input ID and the CRESCENT
## state keep their old names. R never speeds up or uses fast entry.
func _try_spin() -> bool:
	if role == Role.SWORDSMAN:
		if _buffer == &"crescent": return _start_skill(false)
		if _buffer == &"skill_r": return _try_sweep()
	return false


func _try_sweep() -> bool:
	if r_cd > 0.0 or not is_sword():
		return false
	_finish_pause()
	_spin_quick = _q_window > 0.0
	if _spin_quick:
		chain_taken.emit(&"blade_spiral")
	_q_window = 0.0
	_resume_left = 0.0
	_spin_index = 0
	_consume()
	enter_combat()
	state = State.CRESCENT
	state_time = 0.0
	_pace = quickening_factor()
	_cast_rate = _pace
	_move_vel = Vector3.ZERO
	_released = false
	_felt = false
	_stopped = false
	_crit_sfx = false
	_struck.clear()
	_turn_to_cursor()
	_cast_direction = forward() if Game.mouse_facing else aim_dir
	if _blade_trail:
		_blade_trail.clear()
	_left_trail.clear()
	_special.wind_up()
	visual.play(&"spin", _cast_rate, 0.0, 0.055)
	return true


## Blade Spiral turns twice (clip twin_spin): the first turn from the clip's impact to SPIN_TURN_END,
## the second in the SPIN_TURN after it. Everyone in the circle is struck twice per turn, once by each
## blade: SPIN_HITS in all.
const SPIN_TURN_END := 0.536
const SPIN_TURN := 0.35
const SPIN_HITS := 4


## When hit i's half turn ends (s into the state); hit -1's end is the first one's start.
static func spin_hit_end(i: int, start: float) -> float:
	var turns := (i + 1) * 0.5
	return lerpf(start, SPIN_TURN_END, turns) if turns <= 1.0 else SPIN_TURN_END + SPIN_TURN * (turns - 1.0)


func _tick_spin(_delta: float) -> void:
	var pose := visual.clip(&"spin")
	var start := float(pose.impact)
	var st := state_time * _cast_rate  # the clip's own time
	if not _released and st >= start:
		_released = true
		r_cd = float(flow.spin_combo_cd if _spin_quick else flow.spin_cd)
		Sfx.play(&"skill_blade_spiral", global_position, 0.0, 0.04)
		_special.release(global_position, flow.spin_radius, _cast_rate)
	if _released and st < SPIN_TURN_END + SPIN_TURN + 0.055:
		while _spin_index < SPIN_HITS - 1 and st >= spin_hit_end(_spin_index, start):
			_radial(false, PI) # whoever this half turn still owes
			_spin_index += 1
			_struck.clear()
			_felt = false
			_stopped = false
			_crit_sfx = false
			Sfx.play(&"swing_heavy" if _spin_index == 2 else &"swing")
		var from := spin_hit_end(_spin_index - 1, start)
		var to := spin_hit_end(_spin_index, start)
		_radial(false, clampf((st - from) / (to - from), 0.0, 1.0) * PI)
		_draw_twin_trails(true, true)
	if st >= 0.67 + SPIN_TURN and (_try_block() or _try_attack()):
		return
	if st >= float(pose.end) or (st >= 0.71 + SPIN_TURN and move_input != Vector3.ZERO):
		_enter_move()


func _try_attack() -> bool:
	if _try_counter() or _try_spin():
		return true
	if _buffer != &"attack" or _combo_rest > 0.0:
		return false  # a click in the fists' short pause stays buffered and fires when it ends
	_consume()
	_start_attack(_resume_hit if _resume_left > 0.0 else 0)
	return true


func _start_attack(i: int) -> void:
	var t := Game.tuning
	enter_combat()
	if state != State.ATTACK: # the chain's later hits keep what its first one had
		_from_guard = role == Role.LANCER and state == State.BLOCK
	state = State.ATTACK
	state_time = 0.0
	combo_index = i
	_pace = quickening_factor()
	_resume_left = 0.0
	_bash_window = 0.0  # Shield Bash answers a block only as the first attack after it
	_left_trail.clear()
	_hit_set.clear()
	_slash_done = false
	debug_sweep.resize(0)
	if _blade_trail:
		_blade_trail.clear()  # a new swing never joins the old one's ribbon
	_felt = false # one shake and one hit-stop per swing, however many it hits
	_stopped = false
	_crit_sfx = false
	_q_window = 0.0
	_cd_reward = false  # a new swing: the last combo's half cooldown is gone, hit or miss
	if i == 0:
		_combo_rewarded = false
	var dir := aim_dir
	if _ots() or Game.mouse_facing:
		var assist := t.ots_aim_assist_deg if _ots() else t.aim_assist_deg
		dir = CombatMath.assisted_aim(global_position, aim_dir, _enemies(), assist, t.aim_assist_range)
	# turn so the middle of the swing's measured cut points at the target
	var c := visual.clip(_slash_clip(i))
	_aim_off = 0.0
	if visual.has_anims() and c.has("arc_center_deg") and float(c.get("arc_deg", 360.0)) < 220.0:
		_aim_off = deg_to_rad(clampf(float(c.arc_center_deg), -75.0, 75.0))
	# turn to the aim fast (ATTACK_TURN_DEG/s) rather than in one tick: a big turn reads as a pop
	_attack_yaw = yaw_of(dir) - _aim_off
	_attack_turning = true
	_lunge_dir = dir
	var lt: float = _arr(&"lunge_time", i) / _pace
	# the step forward arrives together with the blow
	_lunge_delay = maxf(attack_times(i)[0] - lt - 0.03, 0.0)
	_lunge_left = lt
	_lunge_speed = _arr(&"lunge_distance", i) / maxf(lt, 0.01)
	_move_vel = Vector3.ZERO
	visual.play(_slash_clip(i), _clip_speed(i), -1.0, 0.035 if role == Role.SWORDSMAN else (0.08 if is_sword() else 0.04))


func _enter_block() -> void:
	_finish_pause()
	_q_window = 0.0
	enter_combat()
	state = State.BLOCK
	state_time = 0.0
	combo_index = 0
	_recoil_t = -1.0
	visual.play(&"block", 1.0, -1.0, 0.08)


func _start_dash() -> void:
	if rolls >= max_rolls():
		_roll_t = 0.0  # the first charge spent starts the recharge; the next one keeps it running
	rolls -= 1
	_special.interrupt(state, _released)
	if role == Role.LANCER:
		_backstep()
		return
	_finish_pause()
	_q_window = 0.0
	_resume_left = 0.0
	var span := _roll_span()
	state = State.DASH
	state_time = 0.0
	combo_index = 0
	_dash_dir = move_input.normalized() if move_input.length_squared() > 0.01 else (forward() if Game.mouse_facing else aim_dir)
	facing_yaw = yaw_of(_dash_dir)
	_move_vel = Vector3.ZERO
	visual.play(&"dash", visual.speed_to_fit(&"dash", span[2]), -1.0, 0.03)
	Fx.dash(global_position, _dash_dir, span[0], span[1])
	Sfx.play(&"dash")
	dashed.emit()


## A roll's [metres, seconds it takes to cover them, whole length]: untouchable for all of it. The
## Duelist's is longer (D173); both slow down for the same share at the end.
func _roll_span() -> PackedFloat32Array:
	var t := Game.tuning
	var whole := t.dash_duration + t.dash_recovery
	if role != Role.SWORDSMAN:
		return PackedFloat32Array([t.dash_distance, maxf(t.dash_duration, 0.05), whole])
	var length := maxf(float(flow.sword_roll_time), 0.1)
	return PackedFloat32Array([float(flow.sword_roll_range), length * t.dash_duration / maxf(whole, 0.01), length])


## Charges of the class's evade: two rolls for the Swordsman, one roll or backstep otherwise.
func max_rolls() -> int:
	return maxi(1, roundi(flow.sword_rolls)) if role == Role.SWORDSMAN else 1


## Seconds to refill one charge (they refill one after another).
func roll_period() -> float:
	var key: String = ["", "fists_roll_cd", "backstep_cd", "sword_roll_cd"][role]
	return maxf(float(flow[key]) * SkillCatalog.growth(["", "", &"step_back", &"dash"][role]), 0.05) if key != "" else 1.0


## Seconds to the next charge; 0 when full.
func roll_wait() -> float:
	return 0.0 if rolls >= max_rolls() else maxf(roll_period() - _roll_t, 0.0)


func _tick_rolls(delta: float) -> void:
	var most := max_rolls()
	rolls = mini(rolls, most)
	if rolls >= most:
		_roll_t = 0.0
		return
	_roll_t += delta
	while rolls < most and _roll_t >= roll_period() - 0.000001:
		rolls += 1
		_roll_t -= roll_period()
	if rolls >= most:
		_roll_t = 0.0


# ================================================================ states
func _tick_move(delta: float) -> void:
	if _try_dash() or _try_counter() or _try_block() or _try_attack():
		return
	_accelerate(move_input * move_speed(), delta)
	if talks_to is Vector3:
		_turn_toward(CombatMath.flat(talks_to - global_position), delta, 0.6)
		return
	# he watches the pointer in a fight, and over the shoulder also when he stands; else he faces the way he runs
	_turn_toward(aim_dir if _strafes() or (_ots() and move_input == Vector3.ZERO) else move_input, delta)


func _tick_attack(delta: float) -> Vector3:
	var t := Game.tuning
	var i := combo_index
	var times := attack_times(i)
	_move_vel = _move_vel.move_toward(Vector3.ZERO, t.deceleration * delta)
	var lunge := Vector3.ZERO
	# a thrust from the Lancer's held guard stays planted and goes the cursor's way
	# (held RMB alone is not enough: with a broken guard, or pressed mid-swing, no shield is up)
	var guarding := _from_guard and _block_held()
	if guarding:
		_aim_at_cursor()
		_lunge_left = 0.0
	if _lunge_left > 0.0 and state_time >= _lunge_delay:
		var frac := minf(delta, _lunge_left) / maxf(delta, 0.0001)
		lunge = _lunge_dir * minf(_lunge_speed * frac, _lunge_room(delta) / maxf(delta, 0.0001))
		_lunge_left -= delta
	var active := _blade_active(i)
	if active and not _slash_done:
		_slash_done = true
		_spawn_slash(i)
	_pending_sweep = [i, active]  # tested after this tick's move (see _physics_process)
	# first the swing turns to its aim; then turning is free before and after the blade
	# is out, locked while it is
	if _attack_turning:
		facing_yaw = rotate_toward(facing_yaw, _attack_yaw, deg_to_rad(ATTACK_TURN_DEG) * delta)
		_attack_turning = absf(angle_difference(facing_yaw, _attack_yaw)) > 0.001
	elif not active:
		_turn_toward(aim_dir.rotated(Vector3.UP, -_aim_off), delta, 0.6)
	# dash cancels the wind-up or the recovery, never the swing itself
	if not active and _try_dash():
		return lunge
	var last := i >= combo_entries().size() - 1
	if last and state_time >= times[0]:
		_arm_q_fast_entry()
	if state_time >= times[1]:
		if _try_counter() or _try_spin():
			return lunge
		if _buffer == &"attack" and not last:
			_consume()
			_start_attack(i + 1)
			return lunge
		if _try_block():
			return lunge
	if state_time >= times[2] and move_input != Vector3.ZERO:
		_end_attack()
		return lunge
	if state_time >= times[3]:
		_end_attack()
	return lunge


func _end_attack() -> void:
	_finish_pause()
	_enter_move()


func _finish_pause() -> void:
	if state == State.ATTACK and role != Role.FISTS and combo_index < combo_entries().size() - 1:
		_resume_left = Game.tuning.combo_resume_window
		_resume_hit = combo_index + 1
	if state == State.ATTACK and combo_index == combo_entries().size() - 1 and state_time >= attack_times(combo_index)[0]:
		_combo_rest = float(flow.sword_pause if is_sword() else flow.fist_pause) / _pace
		_arm_q_fast_entry()


func _tick_block(delta: float) -> void:
	_guard_toward_cursor(delta) # first, so a skill or backstep from the guard uses it
	if _try_dash() or _try_counter():
		return
	if not _block_held() or not has_shield_equipped():
		_enter_move()
		return
	_hold_block_pose(delta)
	if _try_attack():
		return
	_move_vel = Vector3.ZERO
	_knock = Vector3.ZERO


## The Lancer's guard stands still and turns after the mouse cursor, whatever the aim mode;
## thrusts and skills thrown from it go the same way.
func _guard_toward_cursor(delta: float) -> void:
	_aim_at_cursor()
	facing_yaw = rotate_toward(facing_yaw, yaw_of(aim_dir), deg_to_rad(float(flow.block_turn)) * delta)
	_aim_off = 0.0
	_attack_yaw = facing_yaw


## Aims at the mouse cursor (the facing, inside the dead zone).
func _aim_at_cursor() -> void:
	if _rig == null:
		return
	aim_point = _cursor_point()
	var to := CombatMath.flat(aim_point - global_position)
	aim_dir = to.normalized() if to.length() >= Game.tuning.aim_deadzone else forward()


func _tick_dash(_delta: float) -> void:
	if role == Role.LANCER:
		_step_tick(_delta)
		return
	if role == Role.SWORDSMAN and _dash_hits_monster():
		enter_combat()
	var span := _roll_span()
	var dur := span[1]
	if state_time < dur:
		# ease-out burst that covers exactly the roll's distance over that time
		var u := clampf(state_time / dur, 0.0, 1.0)
		_move_vel = _dash_dir * (2.0 * span[0] / dur) * (1.0 - u)
	else:
		_move_vel = _dash_dir * move_speed() * 0.35
	# the roll can't be cut short: an attack (or block) pressed now waits in the input
	# buffer and starts the moment the roll ends, if it is still fresh
	if state_time >= span[2]:
		_move_vel = _dash_dir * move_speed() * 0.5 if move_input != Vector3.ZERO else Vector3.ZERO
		_enter_move()


## The Duelist's Dash is also his way to hurry: it starts the combat stance only when he runs into a
## living monster (D185). It deals no damage; one he rolls away from doesn't count.
func _dash_hits_monster() -> bool:
	for e: Node in _enemies():
		var m := e as Monster
		if m == null or m.state == Monster.State.DEAD:
			continue
		var to := CombatMath.flat(m.global_position - global_position)
		if to.length() < RADIUS + m.hit_radius() and to.dot(_dash_dir) > 0.0:
			return true
	return false


func _tick_hurt(delta: float) -> void:
	_move_vel = _move_vel.move_toward(Vector3.ZERO, Game.tuning.deceleration * delta)
	if state_time >= _hurt_time * 0.6 and _try_dash():
		return
	if state_time >= _hurt_time:
		_enter_move()


func _tick_guard_break(delta: float) -> void:
	_move_vel = _move_vel.move_toward(Vector3.ZERO, Game.tuning.deceleration * delta)
	if state_time >= Game.tuning.guard_break_stagger:
		_enter_move()


## The meter refills only while the shield is down, after guard_refill_delay.
func _tick_guard(delta: float) -> void:
	if role in [Role.FISTS,Role.SWORDSMAN]:
		guard_meter = 0.0
		return
	var t := Game.tuning
	if state == State.BLOCK:
		_guard_rest = 0.0
		return
	_guard_rest += delta
	if _guard_rest >= t.guard_refill_delay and guard_meter < guard_max:
		guard_meter = minf(guard_meter + guard_max / maxf(t.guard_refill_time, 0.01) * delta, guard_max)
	if guard_broken and guard_meter >= guard_max * t.guard_reblock_frac:
		guard_broken = false


func _break_guard(from_dir: Vector3) -> void:
	var t := Game.tuning
	guard_meter = 0.0
	guard_broken = true
	_resume_left = 0.0
	_bash_window = 0.0
	state = State.GUARD_BREAK
	state_time = 0.0
	combo_index = 0
	_q_window = 0.0
	_recoil_t = -1.0
	_move_vel = Vector3.ZERO
	visual.play(&"hurt", visual.speed_to_fit(&"hurt", maxf(t.guard_break_stagger, 0.15)), -1.0, 0.04)
	Fx.guard_break(global_position + Vector3(0, 1.5, 0))
	var spark_at := global_position + Vector3(0, CHEST_HEIGHT, 0) + from_dir * 0.35
	_special.start_break(spark_at, from_dir)
	Fx.shake(0.4)
	Sfx.play(&"guard_break")


# ================================================================ offence
## Fighting with a blade or pike rather than fists.
func is_sword() -> bool:
	return _has_sword


## The weapon in hand is the pike: the Lancer's (its thrusts are knight_jab1-3).
func is_pike() -> bool:
	return is_sword() and _weapon == &"prop_pike"


## True during an unarmed attack (a punch).
func is_punching() -> bool:
	return state == State.ATTACK and not is_sword()


## Only a shield can block: fists, or swords alone, can't (D103).
func has_shield_equipped() -> bool:
	return _has_shield


## The buckler is out of the way during a punch (fists only) and back as soon as it ends.
func _show_shield() -> void:
	visual.set_shield_shown(has_shield_equipped() and not is_punching())


func effective_defense() -> float:
	return defense + (shield_defense_bonus if has_shield_equipped() else 0.0)


## The clip entries of the class's combo (assets.cfg hero clips; the fists' punches are
## attack_sets "unarmed": right, left, rising right).
func combo_entries() -> PackedStringArray:
	if role == Role.LANCER: return PackedStringArray(["knight_jab1","knight_jab2","knight_jab3"])
	# right, left, then both blades (D135); the last clip keeps Astra's name for it
	if role == Role.SWORDSMAN: return PackedStringArray(["twin_cut1","twin_cut2","twin_cut4"])
	var sets: Dictionary = AssetConfig.get_value("hero", "attack_sets", {})
	var u: Array = sets.get("unarmed", [])
	if u.size() == 3 and flow.fist_hits < 2.5:
		return PackedStringArray(u.slice(0, 2))
	return PackedStringArray(u) if u.size() in [2, 3] else PackedStringArray(["punch1", "punch_left"])


func _slash_clip(i: int) -> StringName:
	return StringName(combo_entries()[i])


## Per-hit feel value of the current set: sword_<name> or combo_<name> (unarmed).
func _arr(name: StringName, i: int) -> float:
	if role == Role.SWORDSMAN:
		match name:
			&"damage": return [11.0,11.0,23.0][i]
			&"lunge_distance": return [0.16,0.13,0.32][i]
			&"lunge_time": return 0.135 / _rate(&"sword_rate") # the time the clips' stepping foot is off the floor
			&"knockback": return 2.7 if i == 2 else 0.5
			&"stagger": return 0.52 if i == 2 else 0.21
			&"hitstop": return 0.065 if i == 2 else 0.029
	var a: PackedFloat32Array = Game.tuning.get(("sword_" if is_sword() else "combo_") + String(name))
	return a[i]


func _clip_speed(i: int) -> float:
	var c := visual.clip(_slash_clip(i))
	var base := Game.tuning.attack_speed_sword if is_sword() else Game.tuning.attack_speed_unarmed
	if role == Role.LANCER:
		base *= _rate(&"lancer_rate")
	elif role == Role.SWORDSMAN:
		base *= _rate(&"sword_rate")
	return clampf(float(c.get("speed", 1.0)) * base * attack_speed_mult * _swing_pace(), 0.05, 8.0)


## Attack timing in seconds after the click: [impact, chain from, move-cancel from, end].
## All from the clip entry (clip seconds) at the set's playback speed.
func attack_times(i: int) -> PackedFloat32Array:
	var c := visual.clip(_slash_clip(i))
	if c.is_empty() or not visual.has_anims():
		return PackedFloat32Array([0.14, 0.28, 0.34, 0.5])  # primitive stand-in
	var sp := _clip_speed(i)
	var st: float = c.get("start", 0.0)
	var imp: float = c.get("impact", st + 0.3)
	var e: float = c.get("end", imp + 0.3)
	var ch: float = c.get("chain", c.get("hit_end", imp + 0.1))
	var mc: float = c.get("move_cancel", e)
	return PackedFloat32Array([(imp - st) / sp, (minf(ch, e) - st) / sp, (minf(mc, e) - st) / sp, (e - st) / sp])


## True while the blade (or fist) is inside the clip's measured hit window (clip time).
func _blade_active(i: int) -> bool:
	var c := visual.clip(_slash_clip(i))
	if visual.has_anims() and c.has("hit_start") and visual.current_clip() == _slash_clip(i):
		var ct := visual.current_time()
		return ct >= float(c.hit_start) and ct <= minf(float(c.hit_end), float(c.get("end", 99.0)))
	# no measured window (placeholder model): a short window from the impact time
	var a0 := attack_times(i)[0]
	return state_time >= a0 - 0.03 and state_time <= a0 + 0.1


## The hit shape of the current set in world space: [from, to, radius] (sword blade or fist).
func hit_shape() -> Array:
	if is_sword():
		var b := visual.left_blade() if role == Role.SWORDSMAN and combo_index == 1 else visual.blade_world()
		return [] if b.is_empty() else [b[0], b[1], _blade_radius]
	# a punch thrown with the left ("hand": "left" in its clip entry) hits with that fist
	var fist: Array = visual.hand_segment(String(visual.clip(_slash_clip(combo_index)).get("hand", "right")) == "left")
	if role == Role.FISTS and not fist.is_empty():
		fist[1] = (fist[1] as Vector3) + forward() * float(flow.fist_reach)
	return fist


## Sweeps the blade (or fist) from its last pose to this one against every enemy body.
func _front_targets(i: int, fallback := false) -> Array[Monster]:
	var ranked: Array[Monster] = []
	var c := visual.clip(_slash_clip(i))
	var reach := 1.5 if fallback else float(c.get("reach", 0.8)) + (0.05 if is_sword() else 0.09)
	if role == Role.FISTS:
		reach += float(flow.fist_reach)
	var arc := attack_arc()
	var aim := forward().rotated(Vector3.UP, _aim_off)
	for e in _enemies():
		var m := e as Monster
		if not m or not m.can_be_hit() or _hit_set.has(m.get_instance_id()) or _covered(m):
			continue
		var d := CombatMath.flat(m.global_position - global_position)
		if d.length_squared() > 0.00001 and d.angle_to(aim) > deg_to_rad(float(flow.front_arc) * 0.5) + 0.00001:
			continue
		if not CombatMath.in_arc(global_position, aim, m.global_position, m.hit_radius(), reach, arc):
			continue
		var slot := 0
		while slot < ranked.size() and global_position.distance_squared_to(ranked[slot].global_position) <= d.length_squared():
			slot += 1
		ranked.insert(slot, m)
	return ranked


## How wide a class's basic attack reaches (degrees).
func attack_arc() -> float:
	match role:
		Role.FISTS: return float(flow.fists_arc)
		Role.LANCER: return float(flow.lancer_arc)
	return float(flow.sword_arc)


## A class basic attack is an area attack: everyone in the arc and reach is hit once, whether
## or not the drawn blade crosses them.
func _sweep_area(i: int) -> void:
	for n in _front_targets(i):
		_hit_set[n.get_instance_id()] = true
		var out := CombatMath.flat(n.global_position - global_position).normalized()
		_land_hit(n, i, n.global_position + Vector3(0, CHEST_HEIGHT, 0) - out * n.hit_radius())


func _sweep_blade(i: int, active: bool) -> void:
	var shape := hit_shape()
	if shape.is_empty():
		if active:
			_arc_fallback(i)
		return
	var blade := PackedVector3Array([shape[0], shape[1]])
	if role == Role.SWORDSMAN and (active or _wake_open(i)):
		_draw_twin_trails(i != 1, i != 0) # right, left, both
	elif active and is_sword() and _blade_trail and Game.tuning.blade_trail:
		_blade_trail.color = KINTSUGI_GOLD if weapon_awakened else visual.trail_color(Fx.COLOR_GOLD if role == Role.LANCER else (Fx.COLOR_FINISHER if i == 2 else Fx.COLOR_RED))
		_blade_trail.add(blade[0], blade[1])
	if active and debug_sweep.size() < SWEEP_LOG * 2:
		debug_sweep.append(blade[0])
		debug_sweep.append(blade[1])
	if active:
		_sweep_area(i)


## The Duelist's wakes start with the swing, WAKE_LEAD before the blade can hit: the hit comes at its end.
const WAKE_LEAD := 0.07

func _wake_open(i: int) -> bool:
	var hit := attack_times(i)[0]
	return state == State.ATTACK and state_time >= hit - WAKE_LEAD and state_time <= hit + 0.05


## Placeholder model only (no sword): plain reach/arc check.
func _arc_fallback(i: int) -> void:
	for e in _front_targets(i, true):
		var n := e as Node3D
		var id := n.get_instance_id()
		if _hit_set.has(id) or not n.can_be_hit():
			continue
		if CombatMath.in_arc(global_position, forward(), n.global_position, n.hit_radius(), 1.5, 140.0):
			_hit_set[id] = true
			_land_hit(n, i, n.global_position + Vector3(0, CHEST_HEIGHT, 0))


func _land_hit(target: Node3D, i: int, contact: Vector3) -> void:
	var hit := HitInfo.new()
	hit.attacker = self
	hit.source_pos = global_position
	hit.kind = &"combo"
	hit.raw_damage = _arr(&"damage", i) * effective_attack_mult() * SkillCatalog.growth([&"", &"", &"thrust", &"blade_combo"][role])
	hit.is_crit = randf() < crit_rate
	hit.crit_multiplier = crit_damage
	hit.knock_dir = CombatMath.flat(target.global_position - global_position).normalized()
	if hit.knock_dir == Vector3.ZERO:
		hit.knock_dir = forward()
	hit.is_finisher = i == combo_entries().size()-1
	hit.knockback = _arr(&"knockback", i)
	hit.stagger = _arr(&"stagger", i)
	hit.land_as(Impact.HEAVY if hit.is_finisher else Impact.LIGHT, _arr(&"hitstop", i))
	hit.contact = contact
	target.take_hit(hit)  # resolves hit.damage against the target's defense
	if hit.is_finisher:
		_arm_q_fast_entry()
		if role == Role.SWORDSMAN and not _combo_rewarded:
			_combo_rewarded = true
			_reward_combo()
	last_hit_dealt = hit.snapshot()
	var first := not _felt
	_feel_cast(hit)
	if role == Role.FISTS: Fx.number(target.global_position + Vector3.UP*1.1,hit.damage,hit.is_crit)
	else: _class_sparks(hit)
	if not is_sword():
		Fx.fist_impact(contact if contact != Vector3.ZERO else target.global_position + Vector3(0, 0.55, 0),
				hit.knock_dir, hit.is_finisher)
	if first:
		var crit_sound := hit.is_crit or hit.is_finisher
		_crit_sfx = crit_sound
		Sfx.play(&"hit_crit" if crit_sound else &"hit")
	elif hit.is_crit and not _crit_sfx:
		_crit_sfx = true
		Sfx.play(&"hit_crit")
	debug_hits.append(contact)
	if debug_hits.size() > 8:
		debug_hits.remove_at(0)
	combo_count += 1
	_combo_timer = 1.6
	combo_changed.emit(combo_count)


## The Swordsman's finished combo halves Crosscut's cooldown: what is left of a running one,
## or the whole of one cast inside the combo window. Each cooldown is halved once at most (D224).
func _reward_combo() -> void:
	_cd_reward = crescent_cd <= 0.0
	if crescent_cd > 0.0 and not _flurry_cd_halved:
		crescent_cd *= float(flow.cross_combo_cd)
		_flurry_cd_halved = true


## The swing's sound, the pike's glint and the X that closes the Duelist's combo. Punches draw no trail: a
## fist hit gets its impact burst where it lands (_land_hit); the Duelist's trails follow the blades.
func _spawn_slash(i: int) -> void:
	var finisher := i == combo_entries().size() - 1
	if role == Role.LANCER:
		_special.start_cut(&"thrust")
	elif role == Role.SWORDSMAN and finisher:
		_special.start_cut(&"cross")
	Sfx.play(&"swing_heavy" if finisher and role != Role.FISTS else &"swing")


## Block plays up to its "hold" frame, then holds that pose with a slight breathing sway
## (between hold and hold + sway). A blocked hit plays the clip's "recoil" part once.
func _hold_block_pose(delta: float) -> void:
	var c := visual.clip(&"block")
	if not visual.has_anims() or not c.has("hold") or visual.current_clip() != &"block":
		return
	var hold: float = c.hold
	if _recoil_t >= 0.0 and c.has("recoil"):
		var r: Array = c.recoil
		_recoil_t += delta
		visual.set_speed(0.0)
		if float(r[0]) + _recoil_t < float(r[1]):
			visual.seek_action(float(r[0]) + _recoil_t)
			return
		_recoil_t = -1.0
	if visual.current_time() >= hold - 0.001:
		visual.set_speed(0.0)
		visual.seek_action(hold + float(c.get("sway", 0.025)) * (0.5 - 0.5 * cos(state_time * 2.4)))
	else:
		visual.set_speed(1.0)


# ================================================================ defence
## Called by enemies. Returns &"evaded", &"blocked" or &"hit".
func receive_hit(hit: HitInfo) -> StringName:
	var t := Game.tuning
	if state == State.DEAD:
		return &"evaded"
	# the red slam is stopped only by a raised shield or a dodge: the short invulnerability
	# after being hit doesn't save the hero from it. An unblockable hit goes through the shield too.
	var guard_up := state == State.BLOCK and guard_meter > 0.0
	if _evading() or (_iframes > 0.0 and not hit.unblockable and not hit.pierces_iframes):
		return &"evaded"
	enter_combat()  # a hit taken restarts the combat stance
	var from_dir := CombatMath.flat(hit.source_pos - global_position).normalized()
	# Block covers a fixed frontal arc. The shield disc only places the sparks.
	var in_block_arc := from_dir == Vector3.ZERO or forward().angle_to(from_dir) <= deg_to_rad(block_arc() * 0.5)
	var guarded := guard_up and in_block_arc and not hit.unblockable
	hit.resolve(effective_defense(), guarded)
	last_hit_taken = hit.snapshot()
	if guarded:
		_block_hit(hit, from_dir)
		return &"blocked"
	_apply_damage(hit.damage)
	if hit.applies_burn and state != State.DEAD:
		apply_burn(hit.burn_duration, hit.burn_dps_frac)
	var resists := _resists_interrupt()
	if not resists:
		_knock = hit.knock_dir * hit.knockback
		# his hurt clip bows forward: more against it for a blow from the front, less from behind
		_tipping = false
		visual.hit_lean(hit.knock_dir, 44.0 - 14.0 * forward().dot(CombatMath.flat(hit.knock_dir).normalized()))
	visual.light_edge()
	Fx.hit_feel(hit)
	var at: Vector3 = hit.contact if hit.contact != Vector3.ZERO else global_position + Vector3(0, CHEST_HEIGHT, 0)
	Fx.sparks(at, hit.knock_dir, Fx.COLOR_VIOLET.lerp(Fx.COLOR_WHITE, 0.3), 1.2)
	Fx.ring(global_position, 0.9, Fx.COLOR_VIOLET, 0.3)
	if not god_mode:
		Fx.number(global_position + Vector3(0, 1.3, 0), hit.damage, hit.is_crit,
				Fx.COLOR_ENEMY_CRIT if hit.is_crit else Fx.COLOR_HURT)
	Sfx.play(&"hurt")
	if hp <= 0.0:
		_die()
		return &"hit"
	_iframes = t.hero_hurt_iframes
	# a guard-break stagger runs its full length: a hit during it doesn't turn it into a
	# hurt, which could be rolled out of early
	if state != State.GUARD_BREAK and not resists:
		_hurt_time = maxf(t.hero_hurt_duration, hit.stagger)
		if role == Role.LANCER:  # no super armour: he is staggered as often, but for less long (D173)
			_hurt_time *= float(flow.guardian_stagger)
		_resume_left = 0.0
		state = State.HURT
		state_time = 0.0
		combo_index = 0
		_q_window = 0.0
		if _blade_trail: _blade_trail.clear()
		_left_trail.clear()
		# hurt keeps the combat idle's arms (config/hero_moves/*.cfg clip_hurt); a little more blend
		# than a clean cut for a hit taken mid-swing (the arm comes back from the cut)
		visual.play(&"hurt", visual.speed_to_fit(&"hurt", _hurt_time), -1.0, 0.1)
	return &"hit"


## A hit on the raised shield: all of it comes off the guard meter, none off HP (the hit
## that empties the meter included).
func _block_hit(hit: HitInfo, from_dir: Vector3) -> void:
	var t := Game.tuning
	if not god_mode:
		guard_meter = maxf(guard_meter - hit.guard_damage, 0.0)
	_guard_rest = 0.0
	_bash_window = float(flow.bash_window)
	_bash_target = hit.attacker
	_knock = -from_dir * t.block_knockback
	Fx.shake(0.15)
	var at: Vector3 = hit.contact if hit.contact != Vector3.ZERO else global_position + Vector3(0, CHEST_HEIGHT, 0) + from_dir * 0.35
	var disc := visual.shield_disc()
	if not hit.on_shield and not disc.is_empty():
		at = disc[0]  # the hand reached past the shield: spark on its face, not on the body
	Fx.shield_sparks(at, from_dir)
	Sfx.play(&"block")
	debug_block_at = at
	debug_block_ms = Time.get_ticks_msec()
	if guard_meter <= 0.001:
		_break_guard(from_dir)
		return
	Fx.blocked(global_position + Vector3(0, 1.38, 0))
	# the shield recoils, then settles back into the held pose
	var c := visual.clip(&"block")
	if c.has("recoil"):
		_recoil_t = 0.0
	elif c.has("hold"):
		visual.seek_action(maxf(float(c.hold) - 0.14, float(c.get("start", 0.0))))
		visual.set_speed(1.0)


func _apply_damage(amount: float) -> void:
	if god_mode:
		return
	hp = maxf(hp - amount, 0.0)
	hp_changed.emit(hp, max_hp)


## Restores HP (used by Shiori's Tide Mend & Emergency Mend) and plays non-clashing jade FX.
func heal(amount: float, emergency := false) -> float:
	if state == State.DEAD or amount <= 0.0:
		return 0.0
	var before := hp
	hp = minf(hp + amount, max_hp)
	var gained := hp - before
	hp_changed.emit(hp, max_hp)
	Fx.heal_number(global_position + Vector3(0, 1.35, 0), amount, emergency)
	Fx.ring(global_position, 1.35 if emergency else 1.1, Fx.COLOR_MINT if emergency else Fx.COLOR_JADE, 0.42 if emergency else 0.34)
	return gained


func has_burn() -> bool:
	return burn_time > 0.0


func apply_burn(duration := 4.0, dps_frac := 0.03) -> void:
	var was := burn_time > 0.0
	burn_time = maxf(burn_time, duration)
	burn_dps_frac = maxf(dps_frac, 0.0)
	if not was:
		_burn_tick_t = 1.0
		status_changed.emit()


func cleanse_burn() -> bool:
	if burn_time <= 0.0:
		return false
	burn_time = 0.0
	_burn_tick_t = 0.0
	Fx.cleansed(global_position + Vector3(0, 1.42, 0))
	Fx.ring(global_position, 1.1, Fx.COLOR_SEAFOAM, 0.32)
	status_changed.emit()
	return true


func _tick_burn(delta: float) -> void:
	if burn_time <= 0.0 or state == State.DEAD:
		return
	burn_time = maxf(burn_time - delta, 0.0)
	_burn_tick_t -= delta
	while _burn_tick_t <= 0.0:
		_burn_tick_t += 1.0
		var dmg := max_hp * burn_dps_frac
		_apply_damage(dmg)
		if not god_mode:
			Fx.number(global_position + Vector3(0, 1.25, 0), dmg, false, Fx.COLOR_ENEMY_CRIT)
		if hp <= 0.0:
			burn_time = 0.0
			_die()
			return
	if burn_time <= 0.0:
		status_changed.emit()


func _die() -> void:
	state = State.DEAD
	state_time = 0.0
	_q_window = 0.0
	reset_quickening()
	burn_time = 0.0
	_burn_tick_t = 0.0
	potion_left = 0.0
	TimeManager.request(&"hero_death", 0.3, 1.2, TimeManager.PRIO_DEATH)
	Sfx.play(&"hero_death")
	visual.play(&"death", 1.0, -1.0, 0.06)
	_end_meal()
	died.emit()
	Game.on_hero_died()


# ================================================================ animation
func _update_pose() -> void:
	if visual.has_anims():
		_update_anim()
		return
	_update_placeholder_pose()


## Locomotion blend: idle -> walk -> run by speed. At top speed the blend sits at
## 1 + jog_blend (0.6 = 40% walk + 60% run = a jog); legs are timed to the ground speed.
##
## Letting go of the keys, he settles from the stride into the stance (STOP_BLEND) while the body
## stops; turning back on himself, his speed passes through 0 but the stride goes on
## (GAIT_FALL), instead of standing up and setting off again. His chest tips with the momentum
## each time and settles. Never in an action: attacks are measured with the clips' own poses.
const STOP_BLEND := 0.2  ## seconds
const TWIST_SPEED := 540.0  ## degrees per second the legs turn while he walks
const TWIST_END := 1100.0  ## and back under him when he acts: before the first blow lands
const GAIT_FALL := 1.5  ## how fast the blend position may fall while a direction is held, per second
const GAIT_RISE := 20.0  ## and rise to the walk; the run's knees bend far more, so it comes in slower
const GAIT_RISE_RUN := 9.0
const GAIT_RATE_MAX := 1.8  ## fastest the legs may spin while the stride catches up
const TIP_START := 10.0  ## degrees into the run when he sets off
const TIP_STOP := 15.0  ## degrees onward when he stops or turns back
var _gait_pos := 0.0
var _tipping := false  # the running lean is this one, not a blow's
var _turned_back := false


## Walking one way while he watches another: hips and legs turn toward the way he goes, and past a quarter
## turn he steps backward. The clips are the forward ones (`_back`: played from their end).
func _tick_travel_twist(delta: float) -> void:
	var twist := 0.0
	if state == State.MOVE:
		var back := false
		if _strafes() and _move_vel.length_squared() > 0.04:
			var way := angle_difference(facing_yaw, yaw_of(_move_vel))
			back = absf(way) > deg_to_rad(85.0 if visual.walks_backward() else 115.0)
			twist = angle_difference(PI, way) if back else way
		visual.set_walk_backward(back)
	if twist != visual.travel_twist:
		visual.travel_twist = move_toward(visual.travel_twist, twist, deg_to_rad(TWIST_SPEED if state == State.MOVE else TWIST_END) * delta)
		visual.turns_hips = true


func _update_anim() -> void:
	if state != State.MOVE:
		_gait_pos = 0.0
		_stride_half = -1
		if _tipping:
			_tipping = false
			visual.end_lean()
		return
	var t := Game.tuning
	var sp := _move_vel.length()
	if role == Role.SWORDSMAN:
		var moving := sp > 0.15 or move_input.length_squared() > 0.01
		var running := sp >= move_speed()*(0.61 if _combat_stride else 0.72)
		var combat_run := in_combat() and running
		if _combat_stride != combat_run:
			_combat_stride = combat_run
			visual.set_loco_clip(2,"twin_run" if combat_run else "run")
		var drawn := in_combat() and (not moving or combat_run or move_input.length() > 0.76)
		if drawn != visual.weapon_drawn:
			visual.set_weapon_drawn(drawn)
		visual.set_combat_idle(drawn)
		visual.gait_arms(moving)
	elif role == Role.LANCER: visual.gait_arms(sp > move_speed()*0.66)
	var top := maxf(move_speed(), 0.1)
	var pos := (1.0 + t.jog_blend) * clampf(sp / top, 0.0, 1.0)
	var back := _move_vel.dot(move_input) < -0.3
	if back and not _turned_back or (move_input == Vector3.ZERO and _gait_pos > 0.8 and sp > 0.2):
		_tip(_move_vel, TIP_STOP)
	elif _gait_pos == 0.0 and move_input != Vector3.ZERO and sp < move_speed() * 0.5:
		_tip(move_input, TIP_START)
	_turned_back = back
	if move_input == Vector3.ZERO:
		_gait_pos = 0.0
		_stride_half = -1
		visual.locomote(0.0, 1.0, STOP_BLEND)
		return
	var dt := get_physics_process_delta_time()
	_gait_pos = clampf(pos, _gait_pos - GAIT_FALL * dt, _gait_pos + (GAIT_RISE if _gait_pos < 1.0 else GAIT_RISE_RUN) * dt)
	visual.locomote(_gait_pos, minf(loco_rate(sp, _gait_pos), GAIT_RATE_MAX), 0.15)
	_footsteps(sp)


## A step each time the stride passes a footfall.
func _footsteps(sp: float) -> void:
	visual.turns_hips = true  # keeps the stride's phase counted
	var half := visual.stride_half()
	if _stride_half >= 0 and half != _stride_half and sp > 0.2:
		Sfx.play(&"footstep", global_position)
	_stride_half = half


func _tip(dir: Vector3, deg: float) -> void:
	_tipping = true
	visual.hit_lean(dir, deg, 0.5)


## Leg animation playback rate at ground speed `sp`: the feet are timed to the ground, so a slower
## hero steps slower. At top speed this is the jog's step rate (1.0 = the clips' own pace).
## `shown` is the blend position on screen when it isn't the one of that speed.
func loco_rate(sp: float, shown := -1.0) -> float:
	var t := Game.tuning
	if sp <= 0.2:
		return 1.0
	var top := maxf(move_speed(), 0.1)
	var pos := shown if shown >= 0.0 else (1.0 + t.jog_blend) * clampf(sp / top, 0.0, 1.0)
	var ref := walk_ref_speed() if pos <= 1.0 else lerpf(walk_ref_speed(), run_ref_speed(), pos - 1.0)
	return clampf(t.loco_anim_rate * sp / ref, 0.4, 3.0)


## Ground speed the walk clip's feet match at loco speed 1 (it is stretched to the gait cycle).
func walk_ref_speed() -> float:
	return float(visual.clip(&"walk").get("ref_speed", 0.57)) * visual.gait_scale(1)


func run_ref_speed() -> float:
	var refs: Dictionary = AssetConfig.get_value("hero", "run_ref_speeds", {})
	return float(refs.get("run", 1.87)) * visual.gait_scale(2)


## Simple procedural poses so the primitive stand-in reads without animations.
func _update_placeholder_pose() -> void:
	var t := Game.tuning
	var rot := Vector3.ZERO
	var scl := Vector3.ONE
	var bob := 0.0
	block_shield.visible = state == State.BLOCK
	match state:
		State.MOVE:
			var speed := _move_vel.length() / maxf(t.move_speed, 0.01)
			bob = absf(sin(Time.get_ticks_msec() * 0.016)) * 0.06 * speed
			rot.x = -0.12 * speed
		State.ATTACK:
			var side := -1.0 if combo_index == 1 else 1.0
			var u := clampf(state_time / maxf(attack_times(combo_index)[3], 0.01), 0.0, 1.0)
			rot.y = side * lerpf(0.9, -1.0, ease(u, 0.4))
		State.BLOCK:
			scl = Vector3(1.05, 0.92, 1.05)
			rot.x = 0.08
		State.DASH:
			rot.x = -0.35
			scl = Vector3(1.0, 0.9, 1.0)
		State.HURT:
			rot.x = 0.35 * (1.0 - clampf(state_time / maxf(_hurt_time, 0.01), 0.0, 1.0))
		State.GUARD_BREAK:
			rot.x = 0.45 * (1.0 - clampf(state_time / maxf(t.guard_break_stagger, 0.01), 0.0, 1.0))
		State.DEAD:
			rot.x = lerpf(rot.x, PI * 0.5, clampf(state_time * 3.0, 0.0, 1.0))
	visual.rotation = rot
	visual.scale = scl
	visual.position.y = visual.pivot_height + bob


# Brief 06. The arena switches only the arena loadout. Story progression stays separate.
## The ids keep the older words: FISTS = Wanderer, LANCER = Guardian, SWORDSMAN = Duelist.
enum Role { FISTS = 1, LANCER, SWORDSMAN }
var role := Role.FISTS
## Evade charges left (class loadouts), and the time run towards the next one.
var rolls := 1
var _roll_t := 0.0
## Swordsman Spin Sweep (R); Crosscut (Q) uses crescent_cd.
var r_cd := 0.0
## RMB held through a class switch: no guard until it is pressed again.
var _block_latched := false
## The current combo began from the raised guard.
var _from_guard := false
var _left_trail := BladeTrail.new()
var rush_cd := 0.0
var _rush_enemy: Monster
var _impact_age := -1.0
var _combat_stride := false
var _stride_half := -1  # which foot is coming down next; -1 while not walking
var _skill_stage := 0
var _travel_left := 0.0
var _travelled := 0.0
var _step_total := 0.0
var _step_distance := 0.0
## Universal Q fast-entry: skips F0-F5 preparation (25 ms blend) after the last combo hit or the rush skill (C).
const Q_FAST_ENTRY_FRAME := 5.0
const Q_FAST_ENTRY_BLEND := 0.025
## Crystal Flurry (clip twin_cross): 10 rapid alternating hits + 1 wide crystal fan at F56.
const FLURRY_FRAMES := [7.0, 12.0, 17.0, 22.0, 27.0, 32.0, 37.0, 42.0, 47.0, 51.0, 56.0]
## The cuts deal flow.cross_cut_damage each. Defence comes off every one of them, so at 2 a foe with
## 1 defence took only 1 from each.
const FLURRY_FAN_DAMAGE := 28.0
## The fan's wind-up: from the last rapid cut the blades draw back this much slower, then snap.
const FLURRY_WIND_FROM := 51.0
const FLURRY_WIND_TO := 55.0
const FLURRY_WIND_RATE := 0.3
const FLURRY_RAPID_REACH := 1.42
const FLURRY_RAPID_ARC := 96.0
const FLURRY_FAN_REACH := 1.85
const FLURRY_FAN_ARC := 120.0
## Whether the current combo chain already granted the Crystal Flurry cooldown reward,
## how long Q fast-entry remains armed (s), which source frame the current Q started on, and how fast
## it plays: 1.0, or slower for a Q cast outside the fast-entry window (flow.cross_slow for Crystal
## Flurry, D135; flow.slam_slow for Shieldquake, D140).
var _combo_rewarded := false
var _q_window := 0.0
var _q_rate := 1.0
## How fast the other casts play (Roar, Breakthrough, Shield Bash, Leaping Slash).
var _cast_rate := 1.0
var q_entry_frame := 0.0
var _flurry_right_trail := false
var _flurry_left_trail := false
var _flurry_winding := false
## The Duelist's combo cooldown reward waiting for the next Crystal Flurry (see _reward_combo).
var _cd_reward := false
var _flurry_cd_halved := false  ## this cooldown of Crystal Flurry has had its half
## How far the Lancer's pike reaches in its thrusts (m from the hero's centre): --measure-hits
## prints 1.04 / 1.05 / 1.06 for knight_jab1-3 (0.87 when the Lancer held the sword).
const LANCER_REACH := 1.05
## Source frames (60 Hz) of the Rush and Aegis clips (Astra brief 07).
const LANCER_RUSH_DAMAGE := [9.0, 10.0, 13.0]
const LANCER_RUSH_HITS := [6.0, 14.0, 22.0]
## Passing Cut (twin_impact): left blade F5, right blade F13, counted from the stop. Damage 10 + 14 = the former 24.
const TWIN_RUSH_HITS := [5.0, 13.0]
const TWIN_RUSH_DAMAGE := [10.0, 14.0]
## Share of the Rush travel spent speeding up, and again braking.
const RUSH_RAMP := 0.12
const ICE := Color("74e9ff")
const SILVER := Color("dcfcff")
const CLASS_CLIPS := {
	"twin_cut1":[14,24,27,29],"twin_cut2":[13,23,26,28],"twin_cut4":[20,34,38,41],
	"knight_jab1":[12,20,24,26],"knight_jab2":[11,19,23,25],"knight_jab3":[18,33,35,38]
}

func _unhandled_input(event: InputEvent) -> void:
	if not event is InputEventKey or not event.pressed or event.echo: return
	var spawner := get_tree().get_first_node_in_group("monster_spawner")
	if spawner and spawner.visible: return
	var code: int = event.physical_keycode if event.physical_keycode != 0 else event.keycode
	if code in [KEY_1,KEY_2,KEY_3] and not Controls.is_taken(code) and state != State.DEAD and Game.in_arena():
		switch_class(code - KEY_1 + 1)
		get_viewport().set_input_as_handled()

func switch_class(next: int) -> void:
	if next < Role.FISTS or next > Role.SWORDSMAN: return
	role = next as Role
	rolls = max_rolls()
	_roll_t = 0.0
	r_cd = 0.0
	leap_cd = 0.0
	bash_cd = 0.0
	reset_quickening()
	_bash_window = 0.0
	_bash_target = null
	_block_latched = Input.is_action_pressed("block")
	_combo_timer = 0.0
	burn_time = 0.0
	_burn_tick_t = 0.0
	_combo_rewarded = false
	_q_window = 0.0
	_resume_left = 0.0
	q_entry_frame = 0.0
	_flurry_right_trail = false
	_flurry_left_trail = false
	_cd_reward = false
	_aim_off = 0.0
	combo_count = 0
	combo_changed.emit(0)
	_ghost_dir = Vector3.ZERO
	_ghosting = false
	_enter_move()
	_consume()
	_combo_press = 0.0
	_move_vel = Vector3.ZERO
	_knock = Vector3.ZERO
	_pending_sweep.clear()
	_hit_set.clear()
	_struck.clear()
	_special.clear()
	visual.position = Vector3.UP * visual.position.y
	_blade_trail.clear()
	_left_trail.clear()
	_lunge_left = 0.0
	_combo_rest = 0.0
	_iframes = 0.0
	counter_cd = 0.0
	crescent_cd = 0.0
	guard_broken = false
	guard_meter = guard_max if role == Role.LANCER else 0.0
	combat_time = 0.0
	_rush_enemy = null
	_impact_age = -1.0
	rush_cd = 0.0
	_combat_stride = false
	_has_sword = role != Role.FISTS
	_has_shield = role == Role.LANCER
	# each class wears its own set; bare fists none
	Game.gear().wear_class(Game.role_name(role))
	_weapon = Game.weapon_prop()
	_apply_weapon()
	Game.gear_changed.emit()
	apply_anim_choices()
	visual.set_combat_idle(false,true)
	visual.locomote(0.0,1.0,0.05)

func _class_clips() -> void:
	var twin := role == Role.SWORDSMAN
	visual.fit_twins(twin)
	visual.solo_arm(false)
	visual.set_weapon_drawn(in_combat() and is_sword())
	visual.set_loco_clip(0,"idle_calm")
	visual.set_loco_clip(1,"walk")
	_combat_stride = false
	visual.set_loco_clip(2,"knight_run" if role == Role.LANCER else "run")
	visual.set_combat_idle_clip("twin_ready" if twin else ("knight_ready" if role == Role.LANCER else Game.tuning.hero_unarmed_idle_clip))
	visual.gait_arms(false)
	for n in CLASS_CLIPS:
		var t: Array = CLASS_CLIPS[n]
		visual.override_clip(n,n,{"start":0.0,"impact":t[0]/60.0,"chain":t[1]/60.0,"move_cancel":t[2]/60.0,
			"end":t[3]/60.0,"hit_start":(t[0]-2.0)/60.0,"hit_end":(t[0]+3.0)/60.0,
			"reach":0.78 if n.begins_with("twin") else LANCER_REACH,"arc_deg":128.0 if n.begins_with("twin") else 55.0})
	for n in ["twin_cross","twin_rush","knight_step","knight_rush","knight_aegis","knight_roar","twin_impact","knight_impact","twin_leap","knight_bash"]:
		visual.override_clip(n,n)
	visual.override_clip(&"spin","twin_spin" if twin else "spin_sweep", {"end": 68.0/60.0} if twin else {})
	var dash_table: Dictionary = AssetConfig.get_value("hero", "dash_clips", {})
	if twin:
		visual.override_clip(&"dash", "twin_roll", {"start": 0.0, "end": 24.0 / 60.0})
	else:
		visual.override_clip(&"dash", Game.tuning.hero_dash_clip, dash_table.get(Game.tuning.hero_dash_clip, {}))

func _safe_stride(direction: Vector3, wanted: float, delta: float) -> float:
	_lunge_dir = direction
	_lunge_speed = wanted/maxf(delta,0.00001)
	var travel := minf(wanted,_lunge_room(delta))
	if travel <= 0.0: return 0.0
	var collision := move_and_collide(direction*travel,true)
	if collision: travel = minf(travel,maxf(0.0,collision.get_travel().dot(direction)-0.005))
	return travel

const STEP_CLIP := 29.0 / 60.0  ## knight_step's own length (s), stretched to flow.backstep_time
const STEP_TRAVEL := 0.283  ## and the part of it he is moving

## The Lancer's evade: a hop straight back from where the hero faces, shield kept forward.
func _backstep() -> void:
	_finish_pause()
	_q_window = 0.0
	_resume_left = 0.0
	enter_combat()
	state = State.DASH
	state_time = 0.0
	combo_index = 0
	_move_vel = Vector3.ZERO
	var look := aim_dir.normalized() if aim_dir.length_squared() > 0.01 else forward()
	_dash_dir = -look
	facing_yaw = yaw_of(look)
	_step_total = maxf(float(flow.backstep_time), 0.1)
	_step_distance = float(flow.backstep_range)
	# through monsters from the first tick (solid terrain still stops it)
	set_collision_mask_value(3, false)
	var rate := STEP_CLIP / _step_total
	visual.play(&"knight_step", rate, get_physics_process_delta_time() * rate, 0.033)
	Sfx.play(&"step_back")
	dashed.emit()


func _step_tick(delta: float) -> void:
	var dur := STEP_TRAVEL * _step_total / STEP_CLIP
	var u := clampf(state_time / dur, 0.0, 1.0)
	var prev := clampf((state_time - delta) / dur, 0.0, 1.0)
	var distance := _step_distance * (smoothstep(0.0, 1.0, u) - smoothstep(0.0, 1.0, prev))
	var advance := distance
	var wall := move_and_collide(_dash_dir * distance, true) if distance > 0.0 else null
	if wall:
		advance = minf(distance, maxf(0.0, wall.get_travel().dot(_dash_dir) - 0.005))
	if advance < distance - 0.00001:
		_step_distance = 0.0
	_move_vel = _dash_dir * advance / maxf(delta, 0.00001)
	if state_time + 0.000001 >= _step_total:
		_move_vel = Vector3.ZERO
		_enter_move()


func _covered(e: Monster) -> bool:
	var y := Vector3.UP * 0.51
	var ray := PhysicsRayQueryParameters3D.create(global_position+y,e.global_position+y,1)
	ray.hit_from_inside = true
	return not get_world_3d().direct_space_state.intersect_ray(ray).is_empty()

func _start_skill(rush: bool) -> bool:
	if rush:
		if _buffer != &"counter": return false
		if rush_cd > 0.0:
			_consume()
			return false
	elif role != Role.SWORDSMAN or _buffer != &"crescent" or crescent_cd > 0.0: return false
	_finish_pause()
	_resume_left = 0.0
	_consume()
	enter_combat()
	_begin_cast(State.RUSH if rush else State.CROSS)
	_rush_enemy = null
	_impact_age = -1.0
	_skill_stage = 0
	_left_trail.clear()
	_blade_trail.clear()
	var dt := get_physics_process_delta_time()
	if rush:
		_q_window = 0.0
		_cd_reward = false  # Passing Cut opens its own fast Q, at the full cooldown
		_knock = Vector3.ZERO
		rush_cd = flow.rush_cd if role == Role.LANCER else flow.twin_rush_cd
		_travel_left = flow.rush_range
		Sfx.play(&"skill_breakthrough" if role == Role.LANCER else &"dash")
		if role == Role.LANCER:
			_cast_rate = _rate(&"rush_rate") * _pace
		visual.play(&"knight_rush" if role == Role.LANCER else &"twin_rush", _cast_rate, dt * _cast_rate, 0.048)
		_special.start_rush(_cast_direction)
	else:
		crescent_cd = flow.cross_cd
		_flurry_cd_halved = _cd_reward and _q_window > 0.0
		if _flurry_cd_halved:
			crescent_cd *= float(flow.cross_combo_cd)
		_cd_reward = false
		_travel_left = 0.0
		q_entry_frame = _take_q_entry()
		_q_rate = (1.0 if q_entry_frame > 0.0 else maxf(float(flow.cross_slow), 0.1)) * _pace
		_flurry_winding = false
		_flurry_right_trail = false
		_flurry_left_trail = false
		var start_s := q_entry_frame / 60.0
		var blend_s := Q_FAST_ENTRY_BLEND if q_entry_frame > 0.0 else 0.048
		visual.play(&"twin_cross", _q_rate, start_s + dt * _q_rate, blend_s / _q_rate)
		_special.start_flurry(global_position, _cast_direction, q_entry_frame, _q_rate)
	return true


func _skill_tick(delta: float) -> Vector3:
	facing_yaw = rotate_toward(facing_yaw,yaw_of(_cast_direction),deg_to_rad(1550.0)*delta)
	if state == State.CROSS:
		return _cross_tick(delta)
	if _impact_age >= 0.0:
		_rush_follow_through(delta, role == Role.LANCER)
		return Vector3.ZERO
	return _rush_travel(delta, role == Role.LANCER)


## Share of the Rush distance covered after share u of its time: short ramps, steady middle.
static func _rush_curve(u: float) -> float:
	var a := RUSH_RAMP
	var x := clampf(u, 0.0, 1.0)
	if x < a:
		return x * x / (2.0 * a) / (1.0 - a)
	if x > 1.0 - a:
		return 1.0 - (1.0 - x) * (1.0 - x) / (2.0 * a) / (1.0 - a)
	return (x - a * 0.5) / (1.0 - a)


## Lancer: brace to F8, run to F30 (at flow.rush_rate). Swordsman: brace to F7, run to F23.
## A body, a wall or the end of the range starts the follow-up there.
func _rush_travel(delta: float, heavy: bool) -> Vector3:
	var frame := state_time * 60.0 * _cast_rate + 0.0001
	var first := 8.0 if heavy else 7.0
	var last := 30.0 if heavy else 23.0
	if frame < first:
		return Vector3.ZERO
	var u := clampf((frame - first) / (last - first), 0.0, 1.0)
	var total := _travel_left + _travelled
	var request := clampf(total * _rush_curve(u) - _travelled, 0.0, _travel_left)
	_rush_enemy = null
	var advance := _safe_stride(_cast_direction, request, delta)
	var velocity_step := _cast_direction * advance / maxf(delta, 0.00001)
	_travelled += advance
	_travel_left -= advance
	# the first body that limited travel, including a point-blank start
	if is_instance_valid(_rush_enemy) and not _covered(_rush_enemy):
		var end_gap := CombatMath.flat(_rush_enemy.global_position-global_position-_cast_direction*advance)
		if end_gap.length() <= RADIUS + _rush_enemy.hit_radius() + LUNGE_STOP_GAP + 0.001:
			_start_rush_impact(heavy)
			return velocity_step
	_rush_enemy = null
	var blocked := advance < request - 0.00001
	if blocked or u >= 1.0:
		# max range or a wall: the attack still finishes there
		_start_rush_impact(heavy)
	return velocity_step


## The Rush is under way and hasn't reached anybody.
func rushing() -> bool:
	return state == State.RUSH and _impact_age < 0.0


## Passing Cut's blades are cutting (its two cuts, with the moment before and after each).
func rush_cutting() -> bool:
	return state == State.RUSH and _impact_age >= 0.0 and _impact_age * 60.0 * _cast_rate < 16.0


func _start_rush_impact(heavy: bool) -> void:
	_impact_age = 0.0
	_travel_left = 0.0
	visual.play(&"knight_impact" if heavy else &"twin_impact",_cast_rate,get_physics_process_delta_time()*_cast_rate,0.05)


## The clip frame of a Flurry `t` seconds in: steady, but for the slow wind-up before the fan.
static func flurry_frame(entry: float, t: float, rate: float) -> float:
	var over := entry + t * 60.0 * rate - FLURRY_WIND_FROM
	if over <= 0.0:
		return FLURRY_WIND_FROM + over
	return FLURRY_WIND_FROM + maxf(minf(over * FLURRY_WIND_RATE, FLURRY_WIND_TO - FLURRY_WIND_FROM),
			over - (FLURRY_WIND_TO - FLURRY_WIND_FROM) * (1.0 / FLURRY_WIND_RATE - 1.0))


func _cross_tick(_delta: float) -> Vector3:
	var frame := flurry_frame(q_entry_frame, state_time, _q_rate) + 0.0001
	var winding := frame > FLURRY_WIND_FROM and frame < FLURRY_WIND_TO
	if winding != _flurry_winding:
		_flurry_winding = winding
		visual.seek_action(frame / 60.0)
		visual.set_speed(_q_rate * (FLURRY_WIND_RATE if winding else 1.0))
	var right_on := (frame >= 55.0 and frame <= 59.0) or _flurry_hand_ribbon(frame, true)
	var left_on := (frame >= 55.0 and frame <= 59.0) or _flurry_hand_ribbon(frame, false)
	if right_on and not _flurry_right_trail and _blade_trail:
		_blade_trail.clear()
	if left_on and not _flurry_left_trail:
		_left_trail.clear()
	_flurry_right_trail = right_on
	_flurry_left_trail = left_on
	if right_on or left_on:
		_draw_twin_trails(right_on, left_on)
	while _skill_stage < FLURRY_FRAMES.size() and frame >= float(FLURRY_FRAMES[_skill_stage]):
		var beat := _skill_stage
		_skill_stage += 1
		_flurry_strike(beat)
	if frame >= 62.0 and move_input != Vector3.ZERO:
		_enter_move()
		return Vector3.ZERO
	if frame >= 66.0:
		_enter_move()
	return Vector3.ZERO


static func _flurry_hand_ribbon(frame: float, right: bool) -> bool:
	var start_idx := 0 if right else 1
	for idx in range(start_idx, FLURRY_FRAMES.size() - 1, 2):
		var cut_f := float(FLURRY_FRAMES[idx])
		if frame >= cut_f - 1.0 and frame <= cut_f + 2.0:
			return true
	return false


## Frames after the stop. Guardian: thrusts at +6 / +14 / +22, over at +32. Duelist: cuts at
## +5 / +13, over at +21. Arms Q fast-entry after the last strike; roll or Q can cancel recovery.
func _rush_follow_through(delta: float, heavy: bool) -> void:
	_impact_age += delta
	var frame := _impact_age * 60.0 * _cast_rate + 0.0001
	if heavy:
		while _skill_stage < 3 and frame >= float(LANCER_RUSH_HITS[_skill_stage]):
			_skill_stage += 1
			_rush_thrust(_skill_stage - 1)
		if _skill_stage >= 3:
			_arm_q_fast_entry()
		if frame >= 24.0:
			if _buffer == &"crescent" and _try_aegis_impact(): return
	else:
		# two beats (Astra 34): the left blade scoops up (F5), the right drops through (F13), left ribbon first
		if frame >= 2.0 and frame <= 8.0: _draw_twin_trails(false,true)
		if frame >= 9.0 and frame <= 15.0: _draw_twin_trails(true,false)
		while _skill_stage < TWIN_RUSH_HITS.size() and frame >= float(TWIN_RUSH_HITS[_skill_stage]):
			_skill_stage += 1
			_rush_slash(_skill_stage - 1)
		if _skill_stage >= TWIN_RUSH_HITS.size():
			_arm_q_fast_entry()
		if frame >= 13.0:
			if _buffer == &"crescent" and _start_skill(false): return
	if frame >= (32.0 if heavy else 21.0):
		_rush_enemy = null
		_enter_move()


func _in_thrust(e: Monster) -> bool:
	return is_instance_valid(e) and e.can_be_hit() and not _covered(e) \
			and CombatMath.in_arc(global_position,_cast_direction,e.global_position,e.hit_radius(),LANCER_REACH,42.0)


## One beat of the Lancer's Rush, on the enemy the charge stopped at. With none (max range
## or a wall), the first one found in the thrust cone takes it and the thrusts after it.
func _rush_thrust(beat: int) -> void:
	_special.start_cut(&"pierce")
	Sfx.play(&"swing_heavy" if beat == 2 else &"swing")
	if _rush_enemy == null:
		var nearest := INF
		for other: Monster in _enemies():
			var gap := CombatMath.flat(other.global_position - global_position).length()
			if gap < nearest and _in_thrust(other):
				nearest = gap
				_rush_enemy = other
	var e := _rush_enemy
	if not _in_thrust(e): return
	var last := beat == 2
	var hit := _skill_hit(e, float(LANCER_RUSH_DAMAGE[beat]) * SkillCatalog.growth(&"breakthrough"), _cast_direction, 0.5)
	hit.is_finisher = last
	hit.knockback = 3.6 if last else 0.0
	hit.stagger = 0.44 if last else 0.0
	hit.land_as(Impact.HEAVY if last else Impact.LIGHT)
	e.take_hit(hit)
	record_skill_hit(hit)
	_class_sparks(hit)
	Fx.hit_feel(hit)
	Sfx.play(&"hit_crit" if hit.is_crit or hit.is_finisher else &"hit",hit.contact)


## The Swordsman's Rush ends in two cuts (TWIN_RUSH_HITS) through everyone in front.
func _rush_slash(beat: int) -> void:
	var second := beat == TWIN_RUSH_HITS.size() - 1
	_felt = false  # each cut has its own weight
	_stopped = false
	if beat == 0:  # one sound for both cuts
		_rush_marked = false
		Sfx.play(&"skill_passing_cut", global_position, 0.0, 0.04)
	var nearest: Monster = null
	for e: Monster in _enemies():
		if not e.can_be_hit() or _covered(e): continue
		if not CombatMath.in_arc(global_position,_cast_direction,e.global_position,e.hit_radius(),1.05,135.0): continue
		# the former single cut (24 damage, push 1.6 m, stagger 0.27 s) is shared out: the scoop does
		# 10 and pushes nothing (so the second beat still reaches whoever stood at the edge), the drop does 14
		# and carries the push and stagger
		var hit := _skill_hit(e, TWIN_RUSH_DAMAGE[beat] * SkillCatalog.growth(&"passing_cut"), CombatMath.flat(e.global_position-global_position).normalized(), 0.5)
		hit.knockback = 1.6 if second else 0.0
		hit.stagger = 0.27 if second else 0.0
		hit.land_as(Impact.HEAVY if second else Impact.LIGHT)
		e.take_hit(hit)
		record_skill_hit(hit)
		_class_sparks(hit)
		Sfx.play(&"hit_crit" if hit.is_crit else &"hit",hit.contact)
		_feel_cast(hit)
		if e.state != Monster.State.DEAD and (nearest == null
				or global_position.distance_squared_to(e.global_position) < global_position.distance_squared_to(nearest.global_position)):
			nearest = e
	if nearest and not _rush_marked:
		_rush_marked = true
		mark(nearest)


## The Duelist's mark (D228): Passing Cut's first cut puts it on the nearest enemy it hits, and takes it off the last one.
func mark(foe: Monster) -> void:
	if is_instance_valid(_marked) and _marked != foe:
		_marked.mark_left = 0.0
	_marked = foe
	foe.mark_left = float(flow.mark_time)


var _marked: Variant  ## a Monster, or one that is gone
var _rush_marked := false  ## this Passing Cut has marked someone


func _skill_hit(e: Monster, damage: float, knock: Vector3, height: float) -> HitInfo:
	var hit := HitInfo.new()
	hit.attacker = self
	hit.source_pos = global_position
	hit.kind = &"skill"
	hit.knock_dir = knock
	hit.raw_damage = damage * effective_attack_mult()
	hit.is_crit = randf() < crit_rate
	hit.crit_multiplier = crit_damage
	hit.contact = e.global_position + Vector3.UP * height - CombatMath.flat(e.global_position-global_position).normalized() * e.hit_radius()
	return hit

func _draw_twin_trails(right: bool,left: bool) -> void:
	if not Game.tuning.blade_trail: return
	if right:
		var b := visual.blade_world()
		_blade_trail.color = KINTSUGI_GOLD if weapon_awakened else visual.trail_color(ICE)
		_blade_trail.add(b[0],b[1])
	if left:
		var b := visual.left_blade()
		_left_trail.color = KINTSUGI_CORE if weapon_awakened else visual.trail_color(SILVER, true)
		_left_trail.add(b[0],b[1])

## One beat of Crystal Flurry: beats 0-9 are rapid alternating cuts (no stop/shake/push,
## independent crit rolls); beat 10 (F56) is the wide crystal fan: the heavy one, always a crit.
func _flurry_strike(beat: int) -> void:
	var fan := beat == FLURRY_FRAMES.size() - 1
	if fan:
		_special.fan_out()
		Sfx.play(&"skill_crystal_flurry_fan", global_position)
	else:
		Sfx.play(&"skill_crystal_flurry_cut", global_position, 0.0, 0.12)
	var reach := FLURRY_FAN_REACH if fan else FLURRY_RAPID_REACH
	var arc := FLURRY_FAN_ARC if fan else FLURRY_RAPID_ARC
	var dmg := FLURRY_FAN_DAMAGE if fan else float(flow.cross_cut_damage)
	_felt = false
	_stopped = false
	_crit_sfx = false
	for e: Monster in _enemies():
		if not e.can_be_hit() or _covered(e): continue
		if not CombatMath.in_arc(global_position, _cast_direction, e.global_position, e.hit_radius(), reach, arc): continue
		var id := e.get_instance_id()
		if _struck.get(id, 0) == _skill_stage: continue
		_struck[id] = _skill_stage
		var hit := HitInfo.new()
		hit.attacker = self
		hit.source_pos = global_position
		hit.kind = &"skill"
		hit.knock_dir = CombatMath.flat(e.global_position - global_position).normalized()
		if hit.knock_dir == Vector3.ZERO:
			hit.knock_dir = _cast_direction
		hit.raw_damage = dmg * effective_attack_mult() * SkillCatalog.growth(&"crystal_flurry")
		hit.is_crit = fan or randf() < crit_rate
		hit.crit_multiplier = crit_damage
		hit.is_finisher = fan
		hit.contact = e.global_position + Vector3.UP * (0.50 if fan else 0.48) - hit.knock_dir * e.hit_radius()
		hit.knockback = 3.6 if fan else 0.0
		hit.stagger = 0.55 if fan else 0.0
		if fan:
			hit.land_as(Impact.EXPLOSIVE)
		e.take_hit(hit)
		record_skill_hit(hit)
		if fan:
			_class_sparks(hit)
		else:
			var num_color := Fx.COLOR_GOLD if hit.is_crit else ICE
			Fx.number(hit.contact + Vector3.UP * 1.02, hit.damage, hit.is_crit, num_color)
			Fx.impact(hit.contact, hit.knock_dir, Fx.COLOR_GOLD if hit.is_crit else _spark_color(), Impact.LIGHT, hit.is_crit)
		if not _felt:
			_crit_sfx = hit.is_crit
			Sfx.play(&"hit_crit" if hit.is_crit else &"hit", hit.contact, 0.0 if fan or hit.is_crit else -4.0)
		elif hit.is_crit and not _crit_sfx:
			_crit_sfx = true
			Sfx.play(&"hit_crit", hit.contact)
		_feel_cast(hit)

## The colour of what his hits throw off: gold for the Guardian and an awakened weapon, ice for the Duelist.
func _spark_color() -> Color:
	if weapon_awakened and role != Role.FISTS: return KINTSUGI_GOLD
	return ICE if role == Role.SWORDSMAN else Fx.COLOR_GOLD


func _class_sparks(hit: HitInfo) -> void:
	Fx.impact(hit.contact, hit.knock_dir, _spark_color(), hit.strength, hit.is_crit)
	var num_color := Fx.COLOR_GOLD if hit.is_crit else (ICE if role == Role.SWORDSMAN else Fx.COLOR_WHITE)
	Fx.number(hit.contact+Vector3.UP*1.05,hit.damage,hit.is_crit,num_color)
