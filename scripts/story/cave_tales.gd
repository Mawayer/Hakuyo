class_name CaveTales
extends Node3D
## What the rooms of Tide Cave tell (region1-story.md, Quest 5): the weapon stirs twice, a toll floods the causeway's
## low path, one paper lamp of hundreds burns, the walkers in the nave kneel with their backs to him, and three hooks
## hang in Shiori's room.

signal flooded

const CAUSEWAY := 3
const CISTERN := 4
const NAVE := 5

const TOLL_FIRST := 6.0  ## seconds after he comes in
const TOLL_EVERY := 14.0
const RISE := 0.9  ## from the toll until the low path is under
const FLOOD := 3.0
const EBB := 0.7
const LOW_PATH := 3.0  ## m from each side wall that go under; the painted channel is in it
const DEEP := 0.13

const HEARS := 7.0  ## the bell tolls in the nave when he is this near to someone who kneels

## The lamp that burns, in the cave's own metres, and the part of the cave where the others are out.
const LAMP := Vector3(-5.94, -0.1, 58.27)
const OUT := Rect2(-9.0, 49.0, 28.0, 26.5)
const PAPER := "if(UV.x>1. && UV.x<2. && uv.x>.75 && uv.y>.75)c=vec3(1.,.76,.32);"
const BAKED := "vec3 b=texture(lightmap,(p.xz+vec2(24.,18.))/vec2(48.,180.)).rgb;"

const SAYS := {
	"toll": "He used to ring it so softly you had to stop walking.",
	"lamps": ["A lamp for every boat that's out.", "That one was lit before you were born. He won't let me near it."],
}

var gate: SeaGate
var cave: CaveRooms
var toll_in := TOLL_FIRST
var wet := 0.0  ## how much of the low path is under, 0 to 1
var _since := INF  ## the last toll in the causeway
var _sheets: Array[MeshInstance3D] = []
var _water: ShaderMaterial
var _rang := false
var _bow_left := -1.0
var _hooks_at := Vector3.INF


func setup(on: SeaGate) -> void:
	gate = on
	cave = on.cave
	cave.cleared.connect(_on_cleared)
	_make_water()
	_put_out_the_lamps()
	if gate.first and not gate.story.flags.has("bookmark"):
		var hooks := StoryProps.hooks()
		add_child(hooks)
		hooks.position = cave.anchor("ShrineRespawn") + Vector3(-3.3, 0, -1.9)
		hooks.rotation.y = PI * 0.5
		_hooks_at = hooks.position
		gate.spots.add("hooks", hooks.position, "Look at the three hooks", "!flag:bookmark,!flag:landed", gate.talk_hooks, null).reach = 2.2


# ---------------------------------------------------------------- the causeway
func _make_water() -> void:
	var floor := cave.rooms[CAUSEWAY - 1].floor
	_water = ShaderMaterial.new()
	_water.shader = preload("res://shaders/cave_flood.gdshader")
	_water.set_shader_parameter("size", Vector2(LOW_PATH, floor.size.y))
	for side: float in [-1.0, 1.0]:
		var plane := PlaneMesh.new()
		plane.size = Vector2(LOW_PATH, floor.size.y)
		plane.material = _water
		var sheet := MeshInstance3D.new()
		sheet.mesh = plane
		sheet.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(sheet)
		sheet.position = Vector3(floor.get_center().x + side * (floor.size.x - LOW_PATH) * 0.5, 0.02, floor.get_center().y)
		sheet.rotation.y = 0.0 if side < 0.0 else PI  # its shore looks to the middle of the room
		sheet.visible = false
		_sheets.append(sheet)


func toll() -> void:
	toll_in = TOLL_EVERY
	_since = 0.0
	Sfx.play(&"sea_toll", Vector3.ZERO, -4.0, 0.0)
	Sfx.play(&"sea_draw", Vector3.ZERO, 0.0, 0.03, 0.0)
	Fx.shake(0.12)
	for e in get_tree().get_nodes_in_group("enemy"):
		if e is Monster and cave.room_at(e.global_position) == CAUSEWAY:
			(e as Monster).hear_toll(cave.anchor("BossEntry"))
	if not gate.story.flags.has("cave_told_toll"):
		gate.story.flags["cave_told_toll"] = true
		gate.cards.say("Shiori", SAYS.toll)


func is_under(p: Vector3) -> bool:
	var floor := cave.rooms[CAUSEWAY - 1].floor
	return wet > 0.6 and floor.has_point(Vector2(p.x, p.z)) and absf(p.x - floor.get_center().x) > floor.size.x * 0.5 - LOW_PATH


func _tick_flood(delta: float) -> void:
	if cave.here == CAUSEWAY and cave.down < CAUSEWAY:
		toll_in -= delta
		if toll_in <= 0.0:
			toll()
	if _since == INF:
		return
	_since += delta
	var was := wet
	wet = smoothstep(0.0, RISE, _since) * (1.0 - smoothstep(RISE + FLOOD, RISE + FLOOD + EBB, _since))
	for s in _sheets:
		s.visible = wet > 0.0
		s.position.y = 0.02 + DEEP * wet
	_water.set_shader_parameter("wet", wet)
	if was <= 0.6 and wet > 0.6:
		flooded.emit()
	if _since > RISE + FLOOD + EBB:
		_since = INF
	var hero := cave.hero
	if is_under(hero.global_position) and hero.has_burn():
		hero.cleanse_burn()
		Sfx.play(&"sea_draw", hero.global_position, -4.0, 0.05)


# ---------------------------------------------------------------- the cistern
## Astra's lamps all burn: the scene's own shader paints their paper and the warm light round them. Here only one does.
## The scene stays in memory with its lamps out, so there is nothing to do the next time he comes in.
func _put_out_the_lamps() -> void:
	var done := {}
	for m: MeshInstance3D in cave.scenery():
		var mat := m.get_active_material(0) as ShaderMaterial
		if mat == null or done.has(mat.shader) or mat.shader.has_meta(&"lamps_out"):
			continue
		var code := mat.shader.code
		if not (code.contains(PAPER) and code.contains(BAKED)):
			push_error("[CaveTales] the cave's shader has changed: the lamps of the cistern stay lit")
			return
		var inside := "smoothstep(%.1f,%.1f,p.x)*(1.-smoothstep(%.1f,%.1f,p.x))*smoothstep(%.1f,%.1f,p.z)*(1.-smoothstep(%.1f,%.1f,p.z))" % [
				OUT.position.x, OUT.position.x + 1.5, OUT.end.x - 1.5, OUT.end.x, OUT.position.y, OUT.position.y + 1.5, OUT.end.y - 1.5, OUT.end.y]
		var away := "distance(p.xz,vec2(%.2f,%.2f))" % [LAMP.x, LAMP.z]
		code = code.replace(BAKED, BAKED + "\n float unlit=%s;\n float off=%s;\n b.g*=1.-unlit*smoothstep(1.5,5.5,off);" % [inside, away])
		var cold := "step(1.,UV.x)*step(UV.x,2.)*step(.5,unlit)*step(.8,off)"  # the festival sheet: the lamps and their caps
		code = code.replace(PAPER, "if(UV.x>1. && UV.x<2. && uv.x>.75 && uv.y>.75)c=mix(vec3(1.,.76,.32),vec3(.36,.38,.47)*(.75+.35*sun),step(.5,unlit)*step(.8,off));\n   else c=mix(c,vec3(dot(c,vec3(.3,.59,.11)))*vec3(.52,.60,.78),%s);" % cold)
		var shader := Shader.new()
		shader.code = code
		shader.set_meta(&"lamps_out", true)
		done[mat.shader] = true
		mat.shader = shader
		done[shader] = true
	var glow := StoryProps.glow(Color("ffb95c"), 2.6)
	add_child(glow)
	glow.position = LAMP + CaveRooms.HOME


# ---------------------------------------------------------------- the nave
## They kneel until he is near. Then the bell tolls, they bow to it, and that is his moment for the first blow.
func _tick_nave(delta: float) -> void:
	if cave.here != NAVE or cave.down >= NAVE or cave.rooms[NAVE - 1].packs.is_empty():
		return
	var pack: Array = cave.rooms[NAVE - 1].packs[0]
	var kneeling := pack.filter(func(m: Monster) -> bool: return m.praying and m.state != Monster.State.DEAD)
	if kneeling.is_empty():
		return
	if not _rang:
		if kneeling.any(func(m: Monster) -> bool: return m.global_position.distance_to(cave.hero.global_position) < HEARS):
			_rang = true
			_bow_left = Monster.BOW_TIME
			Sfx.play(&"sea_toll", Vector3.ZERO, -2.0, 0.0)
			Fx.shake(0.15)
			for m: Monster in kneeling:
				m.hear_toll(cave.anchor("BossEntry"))
		return
	_bow_left -= delta
	if _bow_left <= 0.0:
		(kneeling[0] as Monster).wake_camp()
		(kneeling[0] as Monster).notice()


# ---------------------------------------------------------------- the weapon
func _on_cleared(room: int) -> void:
	match room:
		2: stir(1)
		CISTERN:
			if not gate.story.flags.has("cave_told_lamps"):
				gate.story.flags["cave_told_lamps"] = true
				for line: String in SAYS.lamps:
					gate.cards.say("Shiori", line)


## Where Shiori stands to tell him of the hooks: near them, a step from him, with the light on her face.
func beside_hooks(him: Vector3) -> Vector3:
	var sun := get_tree().get_first_node_in_group("sun") as Node3D
	var light := CombatMath.flat(sun.global_basis.z).normalized() if sun else Vector3.BACK
	var floor := cave.rooms[CaveRooms.SHRINE - 1].floor.grow(-0.6)
	var best := him + Vector3(0, 0, -1.5)
	var most := -INF
	for i in 16:
		var to := Vector3.BACK.rotated(Vector3.UP, TAU * i / 16.0)  # from her to him
		var at := him - to * 1.5
		var far := CombatMath.flat(at - _hooks_at).length()
		if not floor.has_point(Vector2(at.x, at.z)) or far < 0.9:
			continue
		var good := to.dot(light) - far * 0.35
		if good > most:
			most = good
			best = at
	return best


## The weapon remembers a little more of its name: once each in a story.
func stir(n: int) -> void:
	if not gate.first or gate.story.flags.has("stirred_%d" % n):
		return
	gate.story.flags["stirred_%d" % n] = true
	var name_now: String = SeaGate.NAME_OF[str(gate.story.flag("class"))][n - 1]
	var hero := cave.hero
	Fx.ring(hero.global_position, 1.5 + 0.4 * n, Hero.KINTSUGI_GOLD, 0.6)
	Fx.sparks(hero.global_position + Vector3(0, 0.8, 0), hero.forward(), Hero.KINTSUGI_GOLD, 0.8 + 0.4 * n)
	Fx.text(hero.global_position + Vector3.UP * 1.7, name_now, HudKit.GOLD, 1.5, 2.6)
	Sfx.play(&"weapon_awaken", hero.global_position, -7.0, 0.0)
	Game.note_posted.emit("A gold seam opens in your weapon, and letters in it" if n == 1 else "The seam runs on. Half a name")


func _physics_process(delta: float) -> void:
	if cave == null or cave.hero == null or cave.hero.state == Hero.State.DEAD:
		return
	_tick_flood(delta)
	_tick_nave(delta)
