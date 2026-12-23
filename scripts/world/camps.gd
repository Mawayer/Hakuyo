class_name Camps
extends Node3D
## The island's monster camps, built from the map's own markers (groups r1_camp and r1_spawn).
## A camp's monsters are made behind the loading card, wake when the hero comes near, sleep when he is far, never pass
## active_limit together, and come back a while after the whole camp has fallen.

signal cleared(camp: StringName)
## One monster fell: its camp and its place in it ("1B2K" is camp 1B's crab).
signal fell(camp: StringName, spot: StringName, monster: Monster)

const MONSTER := preload("res://scenes/monster.tscn")
const RETURN_CLEAR := 22.0  ## a fallen camp never comes back closer to the hero than this

class Camp:
	var id := &""
	var home := Vector3.ZERO
	var leash := 14.0
	var tokens := 2
	var respawn := 60.0
	var title := ""
	var spots: Array[Marker3D] = []
	var beasts: Array[Monster] = []
	var awake := false
	var down := -1.0  ## seconds since the camp fell, -1 while it stands

## Camps that stay empty for good, once their quest has settled them.
var retired := {}
## Camps that don't mind the hero until they are hit or called.
var docile := {}
## Single monsters that stay away for good: the summoner of 4B, the elite of 4D.
var gone := {}
var camps := {}
var wake_m := 36.0
var sleep_m := 44.0
var active_limit := 10
var paused := false  ## no camp wakes (a cutscene, or the hero is in the cave)
var hero: Hero
var coast: Node3D
var table := {}
var _making: Array = []  ## [camp, spot] still to be built, one a tick (build_all makes them all beforehand)


func _ready() -> void:
	table = JSON.parse_string(FileAccess.get_file_as_string("res://data/region1/camps.json"))
	hero = get_parent().get_node("Hero")
	coast = get_parent().get_node("Coast")
	wake_m = coast.get_meta("wake_m", wake_m)
	sleep_m = coast.get_meta("sleep_m", sleep_m)
	active_limit = coast.get_meta("active_limit", active_limit)
	for m: Marker3D in get_tree().get_nodes_in_group("r1_camp"):
		var c := Camp.new()
		c.id = StringName(m.get_meta("map_id"))
		c.home = m.global_position
		c.leash = m.get_meta("leash_m", 14.0)
		c.tokens = m.get_meta("tokens", 2)
		c.respawn = m.get_meta("respawn_s", 60.0)
		c.title = m.get_meta("title", "")
		camps[c.id] = c
	for m: Marker3D in get_tree().get_nodes_in_group("r1_spawn"):
		var c: Camp = camps.get(StringName(m.get_meta("camp")))
		if c and table.kinds[m.get_meta("model")].archetype != "shade":  # shades come from their summoner
			c.spots.append(m)
	for kind: String in table.kinds:
		var k: Dictionary = table.kinds[kind]
		if k.has("attack"):
			AssetConfig.borrow_monster(k.section, "res://assets/characters/%s/%s.glb" % [kind, kind], k.height, k.attack, k.get("clips", {}))


## A camp that isn't on the map's own list: the story's.
func add_camp(id: StringName, home: Vector3, leash: float, tokens: int, title: String, spots: Array, kind: String, level: int) -> Camp:
	var c := Camp.new()
	c.id = id
	c.home = home
	c.leash = leash
	c.tokens = tokens
	c.title = title
	for i in spots.size():
		var m := Marker3D.new()
		m.set_meta("map_id", "%s%d" % [id, i + 1])
		m.set_meta("model", kind)
		m.set_meta("level", level)
		add_child(m)
		m.global_position = spots[i]
		c.spots.append(m)
	camps[id] = c
	return c


## Wakes a camp's anger, whatever it was doing.
func rouse(id: StringName) -> void:
	docile.erase(id)
	for m in (camps[id] as Camp).beasts:
		if m.is_in_group("enemy") and m.state == Monster.State.IDLE:
			m._set_state(Monster.State.NOTICE)
			m.wake_camp()


func is_down(id: StringName) -> bool:
	return retired.has(id) or (camps.has(id) and (camps[id] as Camp).down >= 0.0)


func alive_in(id: StringName) -> int:
	var n := 0
	for m in (camps[id] as Camp).beasts:
		if m.is_in_group("enemy") and m.state != Monster.State.DEAD:
			n += 1
	return n


func active() -> int:
	var n := 0
	for e in get_tree().get_nodes_in_group("enemy"):
		if e is Monster and e.state != Monster.State.DEAD:
			n += 1
	return n


func _physics_process(delta: float) -> void:
	if not _making.is_empty():
		var next: Array = _making.pop_front()
		_build(next[0], next[1])
	var here := hero.global_position
	var near: Array[Camp] = []
	for c: Camp in camps.values():
		var d := CombatMath.flat(c.home - here).length()
		if c.down >= 0.0:
			c.down += delta
			if c.down > c.respawn and d > RETURN_CLEAR and not retired.has(c.id):
				c.down = -1.0
				if c.awake:
					_sleep(c)
		if c.awake and d > sleep_m:
			_sleep(c)
		elif not c.awake and c.down < 0.0 and not paused and d < wake_m and not retired.has(c.id):
			near.append(c)
	if near.is_empty() or not _making.is_empty():
		return
	near.sort_custom(func(a: Camp, b: Camp) -> bool: return a.home.distance_squared_to(here) < b.home.distance_squared_to(here))
	if active() + _wanted(near[0]).size() <= active_limit:
		_wake(near[0])
	else:  # room for the nearest: the farthest one that is only standing there goes back to sleep
		var far: Camp = null
		for c: Camp in camps.values():
			if c.awake and _calm(c) and (far == null or c.home.distance_squared_to(here) > far.home.distance_squared_to(here)):
				far = c
		if far and far.home.distance_to(here) > near[0].home.distance_to(here) + 6.0:
			_sleep(far)


func _wanted(c: Camp) -> Array[Marker3D]:
	return c.spots.filter(func(m: Marker3D) -> bool: return not gone.has(StringName(m.get_meta("map_id"))))


func _calm(c: Camp) -> bool:
	return c.beasts.all(func(m: Monster) -> bool: return m.state in [Monster.State.IDLE, Monster.State.DEAD])


func _wake(c: Camp) -> void:
	c.awake = true
	if c.beasts.is_empty():
		for m in _wanted(c):
			_making.append([c, m])
		return
	for m in c.beasts:
		if not gone.has(m.get_meta("spot")):
			m.wake_at_home()
			m.docile = docile.has(c.id)


func _sleep(c: Camp) -> void:
	c.awake = false
	_making = _making.filter(func(j: Array) -> bool: return j[0] != c)
	for m in c.beasts:
		m.free_shades()
		m.go_dormant()


## Every camp to sleep at once: the hero is carried off, or goes into the cave.
func sleep_all() -> void:
	for c: Camp in camps.values():
		if c.awake:
			_sleep(c)


## Makes every camp's monsters and puts them to sleep. Await it behind the loading card: making one takes
## 16 to 70 ms. Without it (the tests), a camp makes its own when the hero first comes near.
func build_all() -> void:
	var since := Time.get_ticks_msec()
	for c: Camp in camps.values():
		if c.awake or not c.beasts.is_empty():
			continue
		for spot in _wanted(c):
			_build(c, spot)
			c.beasts[-1].go_dormant()
			if Time.get_ticks_msec() - since > 50:
				await get_tree().process_frame
				since = Time.get_ticks_msec()


## One monster of each kind with its warning and its glowing hand, side by side in front of `cam` for a few
## frames, so that their shaders and textures are ready before the first fight. Only while all are asleep.
func show_kinds(cam: Camera3D) -> void:
	var seen := {}
	for c: Camp in camps.values():
		for m in c.beasts:
			if not seen.has(m.visual.config_section):
				seen[m.visual.config_section] = m
	var row := seen.values()
	for i in row.size():
		(row[i] as Monster).show_once(cam.global_position - cam.global_basis.z * (cam.near + 6.0) - cam.global_basis.y
				+ cam.global_basis.x * (i - (row.size() - 1) * 0.5) * 0.9)
	for i in 4:  # not frame_post_draw: without a screen (the tests) it never comes
		await get_tree().process_frame
	for m: Monster in row:
		m.shown()


func _build(c: Camp, spot: Marker3D) -> void:
	var kind: Dictionary = table.kinds[spot.get_meta("model")]
	var at_level: Dictionary = table.levels[str(int(spot.get_meta("level")))]
	var m := MONSTER.instantiate() as Monster
	(m.get_node("Visual") as CharacterVisual).config_section = kind.section
	m.archetype = StringName(kind.archetype)
	m.is_elite = kind.archetype == "elite"
	m.camp = c.id
	m.home = spot.global_position
	m.leash_m = c.leash
	m.pack_attack_tokens = c.tokens
	m.reward_tier = StringName(table.tiers.get(String(c.id).left(1), "A"))
	m.respawn_enabled = false
	m.set_meta("kind_label", kind.label)
	m.set_meta("spot", StringName(spot.get_meta("map_id")))
	m.spawn_yaw_deg = rad_to_deg(Hero.yaw_of(CombatMath.flat(c.home - spot.global_position + Vector3(0.01, 0, 0))))
	m.position = spot.global_position
	m.docile = docile.has(c.id)
	add_child(m)
	m.max_hp = roundf(float(at_level.melee_hp) * float(kind.hp))
	m.hp = m.max_hp
	m.attack_damage_override = (float(at_level.melee_dmg[0]) + float(at_level.melee_dmg[1])) * 0.5 * float(kind.dmg)
	if m.archetype == &"summoner":
		var shade: Dictionary = table.kinds.bound_shade
		m.configure_summoner(self, {"config_section": shade.section, "label": shade.label, "scale": 1.0, "move_speed": 2.45,
				"l4_hp": roundf(float(at_level.melee_hp) * float(shade.hp)),
				"l4_dmg_min": float(at_level.melee_dmg[0]) * float(shade.dmg), "l4_dmg_max": float(at_level.melee_dmg[1]) * float(shade.dmg)}, false)
	coast.fit_actor(m)
	m.died.connect(_on_died.bind(c, m))
	c.beasts.append(m)


func _on_died(c: Camp, m: Monster) -> void:
	fell.emit(c.id, m.get_meta("spot"), m)
	if alive_in(c.id) == 0 and c.down < 0.0 and _making.is_empty():
		c.down = 0.0
		for b in c.beasts:
			b.free_shades()
		cleared.emit(c.id)
