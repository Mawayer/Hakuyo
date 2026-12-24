extends CanvasLayer
## Playtest spawner (T, combat arena only): pick a monster type and a count, then spawn.
## Spawned monsters are extra to the arena's own one, which is never touched. They live
## until "Clear spawned" (X) or a restart. Nothing here is saved, and the arena starts
## exactly as before: the panel is closed and nothing is spawned until you ask.
##
## Types: the Hooded Cultist is the real thing. The Caster, Summoner and Boss are the
## modelled-but-not-yet-built enemies (design doc): here they are their own model on the
## cultist's melee AI, with placeholder HP, until their real behaviour is built.
##
## Keys while it is open: 1-4 pick the type, [ , ] (comma / period) count -/+, G spawn,
## B spawn the mix, X clear spawned. The mouse works on the panel too; clicks on it don't attack.
##
## The mix: a count per type (0 to 12 each), spawned together with B or "Spawn mix", for a
## mixed wave of every monster type at once. The arena's own monster counts toward the cap.

const MONSTER_SCENE := preload("res://scenes/monster.tscn")
## Most enemies alive at once, spawned or not (docs/PERF_BUDGET.md: nothing past 12).
const MAX_ENEMIES := 12
const MAX_COUNT := MAX_ENEMIES
const WIDTH := 330.0
## id, label, model folder (null = the cultist's own), model height, attack clip, prop
## [asset, bone], HP as a multiple of the cultist's, note.
const KINDS := [
	{"id": "monster", "label": "Hooded Cultist", "hp": 1.0, "note": "melee, as in the arena"},
	{"id": "caster", "label": "Cultist Caster", "model": "cultist_caster", "height": 1.15, "attack": "swipe",
			"prop": ["cultist_staff", "RightHand"], "hp": 0.8, "note": "melee stand-in, 80% HP"},
	{"id": "summoner", "label": "Cultist Summoner", "model": "cultist_summoner", "height": 1.15, "attack": "swipe",
			"prop": ["cultist_censer", "RightHand"], "hp": 1.0, "note": "melee stand-in"},
	{"id": "boss", "label": "Dungeon Boss", "model": "boss_dungeon_1", "height": 1.9, "attack": "swipe_attack",
			"hp": 5.0, "note": "melee stand-in, 5x HP (placeholder)"},
]

var kind_index := 0
var count := 1
## The mix: how many of each type (KINDS order) "Spawn mix" makes.
var mix: Array[int] = [0, 0, 0, 0]
var _mix_labels: Array[Label] = []
## Every monster this panel made.
var spawned: Array[Monster] = []
var type_picker: OptionButton
var count_label: Label
var info_label: Label
var _panel: PanelContainer
var _spawn_seq := 0


func _ready() -> void:
	layer = 26
	add_to_group("monster_spawner")
	_build()
	visible = false


func _exit_tree() -> void:
	Game.register_mouse_blocker(&"monster_spawner", false)


func toggle() -> void:
	if not visible:  # the skill window and the inventory are pages of their own: one at a time
		Game.close_modals()
	visible = not visible
	if not visible:
		Game.register_mouse_blocker(&"monster_spawner", false)
	else:
		_refresh()


func _unhandled_input(event: InputEvent) -> void:
	var key := event as InputEventKey
	if key == null or not key.pressed or key.echo:
		return
	if key.physical_keycode == KEY_T:
		toggle()
		get_viewport().set_input_as_handled()
		return
	if not visible:
		return
	match key.physical_keycode:
		KEY_1, KEY_2, KEY_3, KEY_4:
			select_kind(key.physical_keycode - KEY_1)
		KEY_COMMA:
			set_count(count - 1)
		KEY_PERIOD:
			set_count(count + 1)
		KEY_G:
			spawn()
		KEY_B:
			spawn_mix()
		KEY_X:
			clear_spawned()
		_:
			return
	get_viewport().set_input_as_handled()


func _process(_delta: float) -> void:
	if not visible:
		return
	Game.register_mouse_blocker(&"monster_spawner", _panel.get_global_rect().has_point(
			_panel.get_viewport().get_mouse_position()) or type_picker.get_popup().visible)
	if Engine.get_physics_frames() % 12 == 0:
		_refresh()


# ================================================================ actions
func select_kind(i: int) -> void:
	kind_index = clampi(i, 0, KINDS.size() - 1)
	type_picker.select(kind_index)
	_refresh()


func set_count(n: int) -> void:
	count = clampi(n, 1, MAX_COUNT)
	_refresh()


func set_mix(i: int, n: int) -> void:
	mix[i] = clampi(n, 0, MAX_ENEMIES)
	_refresh()


## Spawns the mix: each type's count in turn, until the arena is full. Returns how many appeared.
func spawn_mix() -> int:
	var want := 0
	var made := 0
	var parts := PackedStringArray()
	for i in KINDS.size():
		if mix[i] <= 0:
			continue
		want += mix[i]
		var n := spawn(i, mix[i], false)
		made += n
		if n > 0:
			parts.append("%d %s" % [n, KINDS[i].label])
	if want == 0:
		Game.note_posted.emit("The mix is empty: set a count per type first")
		return 0
	var msg := "Spawned " + (", ".join(parts) if not parts.is_empty() else "nothing")
	if made < want:
		msg += "  (arena full: %d enemies max)" % MAX_ENEMIES
	Game.note_posted.emit(msg)
	return made


func alive_enemies() -> int:
	return get_tree().get_nodes_in_group("enemy").size()


## Spawns `count` monsters of the picked type around the hero. Returns how many appeared
## (fewer than asked when the arena is full).
func spawn(kind_idx := -1, n := -1, announce := true) -> int:
	var hero := get_tree().get_first_node_in_group("hero") as Hero
	var arena := get_tree().get_first_node_in_group("arena")
	if hero == null or arena == null:
		return 0
	var kind: Dictionary = KINDS[kind_index if kind_idx < 0 else clampi(kind_idx, 0, KINDS.size() - 1)]
	var want := count if n < 0 else n
	var room := maxi(MAX_ENEMIES - alive_enemies(), 0)
	var made := 0
	if not _register(kind):
		Game.note_posted.emit("%s: model missing, not spawned" % kind.label)
		return 0
	var base_angle := randf() * TAU
	for i in mini(want, room):
		var m := _make(kind)
		var spot := _spot(hero, arena, base_angle + TAU * i / maxf(mini(want, room), 1))
		m.position = spot  # before it joins: a body is felt for a tick where it was added, and would shove him
		(arena.get_parent() as Node).add_child(m)
		m.max_hp = Game.tuning.monster_max_hp * float(kind.hp)  # _ready() set it from tuning
		m.hp = m.max_hp
		m.global_position = spot
		m.facing_yaw = Hero.yaw_of(CombatMath.flat(hero.global_position - spot).normalized())
		m.rotation.y = m.facing_yaw
		m.reset_physics_interpolation()
		m._spawn_immune = Game.tuning.monster_spawn_immunity
		Fx.spawn_puff(spot)
		spawned.append(m)
		made += 1
	if made > 0:
		Sfx.play(&"respawn")
	if announce:
		var msg := "Spawned %d x %s" % [made, kind.label]
		if made < want:
			msg += "  (arena full: %d enemies max)" % MAX_ENEMIES
		Game.note_posted.emit(msg)
	_refresh()
	return made


func clear_spawned() -> void:
	var n := 0
	for m in spawned:
		if is_instance_valid(m):
			m.remove_from_group("enemy")  # gone from the count and the stats panel right now
			m.queue_free()
			n += 1
	spawned.clear()
	Game.note_posted.emit("Cleared %d spawned monsters" % n)
	_refresh()


# ================================================================ helpers
func _make(kind: Dictionary) -> Monster:
	var m := MONSTER_SCENE.instantiate() as Monster
	m.get_node("Visual").config_section = kind.id  # before it enters the tree
	_spawn_seq += 1
	m.name = "Spawned_%s_%d" % [kind.id, _spawn_seq]
	m.set_meta("kind_label", kind.label)
	m.set_meta("hud_height", float(kind.get("height", 1.1)) + 0.35)
	m.spawn_yaw_deg = 0.0
	return m


## A free spot 4 to 5.5 m from the hero, on the floor, away from the other monsters.
func _spot(hero: Hero, arena: Node, angle: float) -> Vector3:
	var best := hero.global_position
	var best_score := -1.0
	for i in 10:
		var a := angle + i * 0.45
		var r := 4.0 + 1.5 * float(i % 2)
		var p: Vector3 = arena.clamp_to_floor(hero.global_position + Vector3(cos(a), 0, sin(a)) * r, 0.6)
		p.y = 0.0
		var score := p.distance_to(hero.global_position)
		for e: Node3D in get_tree().get_nodes_in_group("enemy"):
			score = minf(score, p.distance_to(e.global_position) + 1.0)
		if score > best_score:
			best_score = score
			best = p
	return best


## Wires the kind's model into the in-memory asset config (the same way tools/perf/
## stress_test.gd does), copied from the cultist's section. assets.cfg is never written.
func _register(kind: Dictionary) -> bool:
	if kind.id == "monster":
		return true
	var path := "res://assets/characters/%s/%s.glb" % [kind.model, kind.model]
	if not ResourceLoader.exists(path):
		return false
	AssetConfig.sections()  # loads the config once
	var cfg: ConfigFile = AssetConfig._cfg
	if cfg.has_section(kind.id):
		return true
	AssetConfig.borrow_monster(kind.id, path, kind.height, kind.attack)
	if kind.has("prop"):
		var prop: String = kind.prop[0]
		var section := "prop_" + prop
		cfg.set_value(section, "owner", kind.id)
		cfg.set_value(section, "model", "res://assets/props/%s/%s.glb" % [prop, prop])
		cfg.set_value(section, "bone", kind.prop[1])
		cfg.set_value(section, "size", 1.0)
	return true


# ================================================================ panel
func _refresh() -> void:
	if _panel == null:
		return
	count_label.text = str(count)
	for i in _mix_labels.size():
		_mix_labels[i].text = str(mix[i])
	var kind: Dictionary = KINDS[kind_index]
	spawned = spawned.filter(func(m: Monster) -> bool: return is_instance_valid(m))
	info_label.text = "%s\nEnemies now: %d / %d  (spawned by this panel: %d)" % [
			kind.note, alive_enemies(), MAX_ENEMIES, spawned.size()]


func _build() -> void:
	_panel = PanelContainer.new()
	_panel.position = Vector2(1920.0 / 2.0 - WIDTH / 2.0, 150)
	_panel.size = Vector2(WIDTH, 10)
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.08, 0.05, 0.12, 0.9)
	sb.set_corner_radius_all(10)
	sb.set_content_margin_all(12)
	sb.border_color = Color(0.9, 0.75, 0.45, 0.6)
	sb.set_border_width_all(1)
	_panel.add_theme_stylebox_override("panel", sb)
	add_child(_panel)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 6)
	_panel.add_child(box)
	box.add_child(_label("SPAWN MONSTERS   (T closes)", 18, Color(1, 0.9, 0.7)))
	type_picker = OptionButton.new()
	type_picker.focus_mode = Control.FOCUS_NONE
	for i in KINDS.size():
		type_picker.add_item("%d  %s" % [i + 1, KINDS[i].label])
	type_picker.item_selected.connect(func(i: int) -> void: select_kind(i))
	box.add_child(type_picker)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 8)
	row.add_child(_label("Count", 15, Color(0.95, 0.92, 1.0)))
	row.add_child(_button("-", func() -> void: set_count(count - 1), 32.0))
	count_label = _label("1", 18, Color(1, 1, 0.8))
	count_label.custom_minimum_size = Vector2(28, 0)
	count_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	row.add_child(count_label)
	row.add_child(_button("+", func() -> void: set_count(count + 1), 32.0))
	box.add_child(row)
	var go := HBoxContainer.new()
	go.add_theme_constant_override("separation", 8)
	go.add_child(_button("Spawn  (G)", func() -> void: spawn()))
	go.add_child(_button("Clear spawned  (X)", clear_spawned))
	box.add_child(go)
	box.add_child(HSeparator.new())
	box.add_child(_label("MIX: a count of each type", 15, Color(1, 0.9, 0.7)))
	for i in KINDS.size():
		var mrow := HBoxContainer.new()
		mrow.add_theme_constant_override("separation", 8)
		var name_label := _label(KINDS[i].label, 14, Color(0.95, 0.92, 1.0))
		name_label.custom_minimum_size = Vector2(150, 0)
		mrow.add_child(name_label)
		mrow.add_child(_button("-", func() -> void: set_mix(i, mix[i] - 1), 32.0))
		var ml := _label("0", 16, Color(1, 1, 0.8))
		ml.custom_minimum_size = Vector2(28, 0)
		ml.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		mrow.add_child(ml)
		_mix_labels.append(ml)
		mrow.add_child(_button("+", func() -> void: set_mix(i, mix[i] + 1), 32.0))
		box.add_child(mrow)
	var mgo := HBoxContainer.new()
	mgo.add_theme_constant_override("separation", 8)
	mgo.add_child(_button("Spawn mix  (B)", func() -> void: spawn_mix()))
	mgo.add_child(_button("One of each", func() -> void:
		for i in KINDS.size():
			mix[i] = 1
		spawn_mix()))
	box.add_child(mgo)
	info_label = _label("", 13, Color(0.85, 0.85, 0.95), true)
	box.add_child(info_label)
	box.add_child(_label("1-4 type  ,  .  count  G spawn  B mix  X clear", 12, Color(0.7, 0.7, 0.8)))


func _label(text: String, size: int, col: Color, wrap := false) -> Label:
	var l := Label.new()
	l.text = text
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", col)
	if wrap:
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		l.custom_minimum_size = Vector2(WIDTH - 30.0, 0)
	return l


func _button(text: String, cb: Callable, width := 0.0) -> Button:
	var b := Button.new()
	b.text = text
	b.focus_mode = Control.FOCUS_NONE
	b.add_theme_font_size_override("font_size", 14)
	b.custom_minimum_size = Vector2(width, 28)
	b.pressed.connect(cb)
	return b
