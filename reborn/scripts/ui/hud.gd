class_name Hud
extends Control
## Everything on the glass. Drawn by hand each frame on one sheet, so it stays light and all of a piece:
## dark lacquer, a gold line, vermilion for what matters now.

const INK := Color("1a1229")
const LACQUER := Color(0.085, 0.060, 0.145, 0.88)
const GOLD := Color("e8c27a")
const PALE := Color("f6eee4")
const DIM := Color("b7abc6")
const RED := Color("e2473c")
const GREEN := Color("7fe0a4")

var font: Font
var icons: Texture2D
var icons2: Texture2D
var items: Texture2D
var coin: Texture2D
var numbers: Array = []       ## [world, text, colour, size, age, life, drift]
var chat_lines: Array = []    ## [who, text, colour, time]
var notes: Array = []         ## [text, colour, time]
var finds: Array = []         ## [item, time]
var ban := {}
var talk := {}
var open := ""                ## which window: bag, map, skills, menu, or title
var hot: Array = []           ## [rect, what a click does, right click, tooltip item or text]
var mouse := Vector2.ZERO
var t := 0.0
var hit_glow := 0.0
var hp_shown := 1.0
var foe_shown := 1.0
var _foe: Actor
var pick := "duelist"
var save: Variant = null
var sure := false
var drag := ""
var quest_glow := 0.0
var lines_mat: ShaderMaterial
var glass: ColorRect
var fps := 60.0
var hidden_all := false
var still: Hud                ## a second sheet for what changes slowly, drawn every third frame
var whole: Hud                ## on that second sheet: the first
var cost := 0                 ## microseconds spent drawing, for the benchmark


func _init() -> void:
	name = "Hud"


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	var bold := FontVariation.new()
	bold.base_font = load("res://ui/Bitter.ttf")
	bold.variation_opentype = {TextServerManager.get_primary_interface().name_to_tag("wght"): 720}
	font = bold
	icons = load("res://ui/icons.png")
	icons2 = load("res://ui/icons_caller.png")
	items = load("res://ui/items.png")
	coin = load("res://ui/coin.png")
	if whole:
		set_process_input(false)
		chat_lines = whole.chat_lines
		return
	still = Hud.new()
	still.whole = self
	add_child(still)
	glass = ColorRect.new()
	glass.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	glass.mouse_filter = Control.MOUSE_FILTER_IGNORE
	glass.show_behind_parent = true
	lines_mat = ShaderMaterial.new()
	lines_mat.shader = load("res://shaders/glass.gdshader")
	glass.material = lines_mat
	add_child(glass)
	G.note.connect(func(s: String, c: Color) -> void: notes.append([s, c, t]))
	G.chat.connect(func(w: String, s: String, c: Color) -> void:
		chat_lines.append([w, s, c, t])
		if chat_lines.size() > 7:
			chat_lines.pop_front())
	G.banner.connect(func(a: String, b: String, c: Color) -> void: ban = {"a": a, "b": b, "c": c, "t": t})


# ---------------------------------------------------------------- what the game tells it
func number(at: Vector3, text: String, col: Color, size_ := 1.0) -> void:
	numbers.append([at, text, col, 30.0 * size_, 0.0, 1.1, Vector2(0, -46)])


func damage(at: Vector3, amount: float, crit: bool, heavy: bool) -> void:
	# blows that land together on one spot become one number that grows
	for n: Array in numbers:
		if n.size() > 7 and n[4] < 0.22 and (n[0] as Vector3).distance_squared_to(at) < 2.6:
			n[7] += amount
			n[8] = n[8] or crit
			n[1] = _comma(int(n[7])) + ("!" if n[8] else "")
			if crit:
				n[2] = Color("ffd24a")
				n[5] = 0.95
			n[3] = minf(maxf(n[3], 37.0 if crit else 25.0) + 1.5, 46.0)
			return
	if numbers.size() > 18:
		numbers.pop_front()
	var s := 25.0 + (7.0 if heavy else 0.0) + (12.0 if crit else 0.0)
	numbers.append([at, _comma(int(amount)) + ("!" if crit else ""), Color("ffd24a") if crit else (Color("ffe9d0") if heavy else Color.WHITE), s, 0.0, 0.95 if crit else 0.72, Vector2(randf_range(-85, 85), randf_range(-120, -55)), amount, crit])


func damage_taken(at: Vector3, amount: float, part: float) -> void:
	hit_glow = minf(hit_glow + 0.35 + part * 2.0, 1.0)
	numbers.append([at, "-" + _comma(int(amount)), Color("ff6a5c"), 26.0, 0.0, 0.9, Vector2(randf_range(-40, 40), -40)])


func speak(who: String, text: String) -> void:
	talk = {"who": who, "text": text, "t": t}


func quest_changed() -> void:
	quest_glow = 1.0


func found(it: Dictionary) -> void:
	finds.append([it, t])
	if finds.size() > 4:
		finds.pop_front()


static func _comma(v: int) -> String:
	var s := str(v)
	var out := ""
	while s.length() > 3:
		out = "," + s.right(3) + out
		s = s.left(-3)
	return s + out


# ---------------------------------------------------------------- input
func _input(e: InputEvent) -> void:
	if G.game and not G.game.scene.is_empty():
		if (e is InputEventKey or e is InputEventMouseButton) and e.pressed and G.game.scene.t > 0.4:
			G.game.end_scene()
			get_viewport().set_input_as_handled()
		return
	if e is InputEventMouseMotion:
		mouse = e.position
		if G.cam and G.cam.caught and G.hero:
			G.cam.turn(e.relative)
		if drag != "" and e.button_mask & MOUSE_BUTTON_MASK_LEFT:
			_slide()
		return
	if e is InputEventMouseButton and e.pressed:
		if open != "" or (G.cam and not G.cam.caught):
			if e.button_index in [MOUSE_BUTTON_LEFT, MOUSE_BUTTON_RIGHT]:
				for k in range(hot.size() - 1, -1, -1):
					if (hot[k][0] as Rect2).has_point(e.position):
						var c: Callable = hot[k][1] if e.button_index == MOUSE_BUTTON_LEFT else hot[k][2]
						if c.is_valid():
							Snd.play("small_bell_01", Vector3.INF, -16.0, 1.5)
							c.call()
						get_viewport().set_input_as_handled()
						return
				if open == "" and G.game and G.game.running:
					G.cam.grab(true)
			return
		if e.button_index == MOUSE_BUTTON_WHEEL_UP:
			G.cam.far = maxf(G.cam.far - 0.7, 3.4)
		elif e.button_index == MOUSE_BUTTON_WHEEL_DOWN:
			G.cam.far = minf(G.cam.far + 0.7, 15.0)
		elif e.button_index == MOUSE_BUTTON_LEFT and G.hero:
			G.hero.press("strike")
		elif e.button_index == MOUSE_BUTTON_RIGHT and G.hero and G.hero.calling != "guardian":
			G.hero.press("special")
		elif e.button_index == MOUSE_BUTTON_MIDDLE and G.hero:
			G.hero.toggle_lock()
		return
	if e is InputEventMouseButton and not e.pressed:
		if drag != "":
			drag = ""
			G.keep_settings()
		return
	if not (e is InputEventKey) or not e.pressed or e.echo or G.game == null or not G.game.running:
		return
	var h: Hero = G.hero
	if e.is_action("menu"):
		show_window("" if open != "" else "menu")
	elif e.is_action("bag"):
		show_window("" if open == "bag" else "bag")
	elif e.is_action("map"):
		show_window("" if open == "map" else "map")
	elif e.is_action("skills"):
		show_window("" if open == "skills" else "skills")
	elif open == "":
		if not h.alive:
			if e.is_action("jump") and h.fallen > 1.5:
				G.game.rise()
			return
		for k: String in ["jump", "dash", "q", "e", "r", "potion"]:
			if e.is_action(k):
				h.press(k)
				return
		if e.is_action("lock"):
			h.toggle_lock()
		elif e.is_action("use"):
			G.game.use()
		elif e.is_action("equip"):
			_wear_best()


func show_window(w: String) -> void:
	open = w
	sure = false
	G.cam.fixed = {}
	if G.hero:
		G.hero.steer = w == ""
	G.cam.grab(w == "")
	Snd.play("small_bell_01", Vector3.INF, -14.0, 1.2 if w != "" else 0.9)
	if w == "" and G.game.running:
		G.game.keep()


func _notification(what: int) -> void:
	if whole:
		return
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT and G.game and G.game.running and open == "" and not G.automated:
		show_window("menu")
	if what == NOTIFICATION_WM_CLOSE_REQUEST and G.game and G.game.running:
		G.game.keep()


func _wear_best() -> void:
	for k in range(finds.size() - 1, -1, -1):
		var it: Dictionary = finds[k][0]
		if G.hero.bag.has(it) and better(it):
			G.hero.put_on(it)
			finds.remove_at(k)
			return


func better(it: Dictionary) -> bool:
	return it.calling == G.hero.calling and it.power > int(G.hero.worn.get(it.slot, {"power": -1}).power)


# ---------------------------------------------------------------- drawing
func _process(delta: float) -> void:
	if whole:
		t = whole.t
		fps = whole.fps
		hp_shown = whole.hp_shown
		quest_glow = whole.quest_glow
		if Engine.get_process_frames() % 3 == 0:
			queue_redraw()
		return
	delta = delta / maxf(Engine.time_scale, 0.05)
	t += delta
	fps = lerpf(fps, Engine.get_frames_per_second(), 0.1)
	hit_glow = maxf(hit_glow - delta * 1.6, 0.0)
	quest_glow = maxf(quest_glow - delta * 0.6, 0.0)
	for k in range(numbers.size() - 1, -1, -1):
		numbers[k][4] += delta
		if numbers[k][4] > numbers[k][5]:
			numbers.remove_at(k)
	var h: Hero = G.hero
	if h:
		hp_shown = lerpf(hp_shown, h.hp / h.max_hp, 1.0 - exp(-4.0 * delta))
		lines_mat.set_shader_parameter("speed", G.cam.speed_lines if open == "" else 0.0)
		lines_mat.set_shader_parameter("hurt", maxf(hit_glow, clampf(0.35 - h.hp / h.max_hp, 0.0, 0.35) * (1.6 + 0.5 * sin(t * 5.0))) if h.alive else 0.75)
		lines_mat.set_shader_parameter("dark", 0.0 if h.alive else clampf(h.fallen * 0.5, 0.0, 0.6))
	lines_mat.set_shader_parameter("t", t)
	queue_redraw()


func text(p: Vector2, s: String, px: int, col: Color, align := 0, line := 5) -> void:
	var w := font.get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x if align != 0 else 0.0
	p.x -= w * 0.5 * align
	if line > 0:
		draw_string_outline(font, p, s, HORIZONTAL_ALIGNMENT_LEFT, -1, px, line, Color(INK, col.a * 0.85))
	draw_string(font, p, s, HORIZONTAL_ALIGNMENT_LEFT, -1, px, col)


func wide(s: String, px: int) -> float:
	return font.get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x


## A sheet of lacquer with cut corners and a gold line.
func plate(r: Rect2, cut := 12.0, col := LACQUER, edge := Color(0.91, 0.76, 0.48, 0.55), w := 1.5) -> void:
	var a := r.position
	var b := r.end
	var pts := PackedVector2Array([Vector2(a.x + cut, a.y), Vector2(b.x - cut, a.y), Vector2(b.x, a.y + cut), Vector2(b.x, b.y - cut), Vector2(b.x - cut, b.y), Vector2(a.x + cut, b.y), Vector2(a.x, b.y - cut), Vector2(a.x, a.y + cut)])
	draw_colored_polygon(pts, col)
	if edge.a > 0.0:
		pts.append(pts[0])
		draw_polyline(pts, edge, w, true)


## A bar with leaning ends.
func bar(r: Rect2, part: float, col: Color, behind := Color(0.06, 0.04, 0.10, 0.82), ghost := -1.0, lean := 0.35) -> void:
	var s := r.size.y * lean
	var x := r.position.x
	var w := r.size.x
	var p := clampf(part, 0.0, 1.0)
	_quad(r, s, x - 2, x + w + 2, Color(INK, behind.a), -0.12, 1.12)
	if r.size.y > 8.0:
		_quad(r, s, x, x + w, behind)
	if ghost > part:
		_quad(r, s, x + w * p, x + w * clampf(ghost, 0, 1), Color(1, 0.93, 0.85, 0.75))
	_quad(r, s, x, x + w * p, col)
	if r.size.y > 8.0:
		_quad(r, s, x, x + w * p, Color(1, 1, 1, 0.22), 0.0, 0.42)


func _quad(r: Rect2, s: float, x0: float, x1: float, c: Color, top := 0.0, low := 1.0) -> void:
	if x1 - x0 < 0.5:
		return
	var y0 := r.position.y + r.size.y * top
	var y1 := r.position.y + r.size.y * low
	draw_primitive(PackedVector2Array([Vector2(x0 + s * (1.0 - top), y0), Vector2(x1 + s * (1.0 - top), y0), Vector2(x1 + s * (1.0 - low), y1), Vector2(x0 + s * (1.0 - low), y1)]), PackedColorArray([c, c, c, c]), PackedVector2Array())


func _draw() -> void:
	var t0 := Time.get_ticks_usec()
	_paint()
	(whole if whole else self).cost += Time.get_ticks_usec() - t0


func _paint() -> void:
	if whole:
		if whole.hidden_all or whole.open != "" or G.game == null or not G.game.running or G.hero == null or not G.game.scene.is_empty():
			return
		_self(G.hero)
		_skills(G.hero)
		_party(G.hero)
		_quest(G.hero)
		_minimap(G.hero)
		_chat()
		return
	hot.clear()
	if hidden_all:
		return
	if open == "title":
		_title()
		return
	if G.game == null or not G.game.running or G.hero == null:
		return
	var h: Hero = G.hero
	if not G.game.scene.is_empty():
		draw_rect(Rect2(0, 0, size.x, size.y * 0.09), Color(0.03, 0.02, 0.06))
		draw_rect(Rect2(0, size.y * 0.91, size.x, size.y * 0.09), Color(0.03, 0.02, 0.06))
		_banner()
		return
	_world_signs(h)
	if open == "":
		_numbers()
		_target(h)
		_notes()
		_prompt(h)
		_banner()
		_talk()
		if not h.alive:
			_fallen(h)
	elif open == "bag":
		_bag(h)
	elif open == "map":
		_map(h)
	elif open == "skills":
		_book(h)
	elif open == "menu":
		_menu()


func _at(p: Vector3) -> Vector2:
	var e := G.cam.eye
	if e.is_position_behind(p):
		return Vector2(-9999, 0)
	var s := e.unproject_position(p)
	return s if s.x > -600.0 and s.x < size.x + 600.0 and s.y > -600.0 and s.y < size.y + 600.0 else Vector2(-9999, 0)


# ---------------------------------------------------------------- over people's heads
func _world_signs(h: Hero) -> void:
	var eye := G.cam.eye.global_position
	for m: Mob in G.game.mobs:
		if not m.alive or m.big() or not m.visible or (m.hp >= m.max_hp and m != h.target):
			continue
		var far := m.global_position.distance_to(eye)
		if far > 46.0:
			continue
		var p := _at(m.global_position + Vector3(0, m.tall + 0.35, 0))
		if p.x < -100:
			continue
		var w := clampf(1050.0 / far, 44.0, 104.0)
		bar(Rect2(p.x - w / 2, p.y, w, 7 if far < 24 else 5), m.hp / m.max_hp, RED if m != h.target else Color("ff6a4c"))
		if m.guard_max > 0.0:
			bar(Rect2(p.x - w / 2, p.y + 9, w, 4), m.guard / m.guard_max if m.broken <= 0.0 else m.broken / 4.5, Color("ffe08a") if m.broken <= 0.0 else Color.WHITE)
		if m == h.target and far < 30.0:
			text(p + Vector2(0, -7), "%s  %d" % [m.title, m.level], 15, PALE, 1, 5)
	if G.settings.names:
		for b: Actor in G.game.people:
			if b == h or not b.visible or G.game.storm_on and b.global_position.y > 40.0 and not G.game.party.has(b):
				continue
			var far := b.global_position.distance_to(eye)
			if far > 38.0:
				continue
			var p := _at(b.global_position + Vector3(0, b.tall + 0.55 + (0.9 if b.gliding else 0.0), 0))
			if p.x < -100:
				continue
			var mine: bool = G.game.party.has(b)
			var a := clampf(2.2 - far / 18.0, 0.0, 1.0)
			var col := Color("a8ffd0") if mine else Color("cfe6ff")
			text(p, b.title, 15, Color(col, a), 1, 5)
			var w := wide(b.title, 15)
			text(p + Vector2(w / 2 + 5, 0), "AI", 11, Color(DIM, a * 0.9), 0, 4)
			if b.hp < b.max_hp * 0.98 and b.alive:
				bar(Rect2(p.x - 30, p.y + 5, 60, 4), b.hp / b.max_hp, GREEN)
	for n: Npc in G.game.npcs:
		var far := n.global_position.distance_to(eye)
		if far > 32.0 or not n.visible:
			continue
		var p := _at(n.global_position + Vector3(0, n.tall + 0.45, 0))
		if p.x < -100:
			continue
		var a := clampf(2.4 - far / 13.0, 0.0, 1.0)
		text(p, n.title, 16, Color(1.0, 0.88, 0.62, a), 1, 5)
		if G.game.q().kind == "talk" and G.game.q().of.has(n.id):
			_diamond(p + Vector2(0, -30 + 4 * sin(t * 4.0)), 11, GOLD)
	# the lantern he can catch
	var use: Dictionary = G.game.near_use
	if use.get("kind", "") == "lantern" and h.zip.is_empty() and open == "":
		var p := _at(use.at)
		if p.x > -100:
			var r := 25.0 + 3.0 * sin(t * 5.0)
			draw_arc(p, r, 0, TAU, 40, Color(GOLD, 0.95), 2.5, true)
			for k in 4:
				var a := t * 1.4 + k * PI / 2
				draw_line(p + Vector2(cos(a), sin(a)) * (r + 4), p + Vector2(cos(a), sin(a)) * (r + 11), GOLD, 2.5, true)
			_key(p + Vector2(0, r + 26), "F")
	# the way
	var g: Vector3 = G.game.goal()
	if g != Vector3.INF and open == "":
		var far := g.distance_to(h.global_position)
		if far > 14.0:
			var e := G.cam.eye
			var p := _at(g + Vector3(0, 3.0, 0))
			var behind := e.is_position_behind(g)
			var box := Rect2(70, 130, size.x - 140, size.y - 330)
			if behind or not box.has_point(p):
				var d := e.global_basis.inverse() * (g - e.global_position)
				var v := Vector2(d.x, -d.y)
				if behind:
					v.y = absf(v.y) + 0.5 * v.length()
				v = v.normalized() if v.length() > 0.001 else Vector2(0, 1)
				var c := box.get_center()
				var s := minf(box.size.x / 2 / maxf(absf(v.x), 0.001), box.size.y / 2 / maxf(absf(v.y), 0.001))
				p = c + v * s
			_diamond(p, 9, GOLD)
			text(p + Vector2(0, 27), "%d m" % int(far), 14, PALE, 1, 5)


func _diamond(p: Vector2, r: float, col: Color) -> void:
	draw_colored_polygon(PackedVector2Array([p + Vector2(0, -r - 2.5), p + Vector2(r + 2.5, 0), p + Vector2(0, r + 2.5), p + Vector2(-r - 2.5, 0)]), INK)
	draw_colored_polygon(PackedVector2Array([p + Vector2(0, -r), p + Vector2(r, 0), p + Vector2(0, r), p + Vector2(-r, 0)]), col)
	draw_colored_polygon(PackedVector2Array([p + Vector2(0, -r), p + Vector2(r * 0.5, -r * 0.5), p + Vector2(-r * 0.5, r * 0.5), p + Vector2(-r, 0)]), Color(1, 1, 1, 0.35))


func _dot(p: Vector2, r: float, col: Color) -> void:
	draw_primitive(PackedVector2Array([p + Vector2(0, -r), p + Vector2(r, 0), p + Vector2(0, r), p + Vector2(-r, 0)]), PackedColorArray([col, col, col, col]), PackedVector2Array())


func _key(p: Vector2, k: String, col := PALE) -> void:
	var w := maxf(wide(k, 15) + 14, 25)
	plate(Rect2(p.x - w / 2, p.y - 12, w, 24), 5, Color(0.10, 0.07, 0.17, 0.92), Color(GOLD, 0.8), 1.5)
	text(p + Vector2(0, 5.5), k, 15, col, 1, 0)


func _numbers() -> void:
	for n: Array in numbers:
		var p := _at(n[0])
		if p.x < -100:
			continue
		var k: float = n[4] / n[5]
		p += (n[6] as Vector2) * (1.0 - pow(1.0 - k, 3.0))
		var pop := 1.0 + 0.75 * maxf(0.0, 1.0 - n[4] / 0.10)
		var a := 1.0 - smoothstep(0.62, 1.0, k)
		# drawn at one of a few sizes and stretched: a new size every frame makes the font draw its letters anew
		var px := 24 if n[3] < 30.0 else 40
		draw_set_transform(p, 0.0, Vector2.ONE * (n[3] * pop / px))
		text(Vector2.ZERO, n[1], px, Color(n[2], a), 1, 8)
	draw_set_transform(Vector2.ZERO)


# ---------------------------------------------------------------- him
func _self(h: Hero) -> void:
	var c := Vector2(size.x / 2, size.y - 128)
	var w := 420.0
	bar(Rect2(c.x - w / 2, c.y, w, 19), h.hp / h.max_hp, Color("58cf86") if h.hp > h.max_hp * 0.35 else Color("f0693f"), Color(0.05, 0.03, 0.09, 0.85), hp_shown)
	if h.barrier > 0.0:
		bar(Rect2(c.x - w / 2, c.y - 6, w * clampf(h.barrier / h.max_hp, 0.0, 1.0), 5), 1.0, Color("ffe08a"))
	text(c + Vector2(3, 15), "%s / %s" % [_comma(int(h.hp)), _comma(int(h.max_hp))], 14, Color.WHITE, 1, 5)
	# level and what he has learned of it
	_diamond(Vector2(c.x - w / 2 - 26, c.y + 10), 21, Color("6b2f3f"))
	text(Vector2(c.x - w / 2 - 26, c.y + 17), str(h.level), 19, Color("ffe9c0"), 1, 4)
	var part := h.xp / Data.need(h.level)
	draw_rect(Rect2(0, size.y - 5, size.x, 5), Color(0.05, 0.03, 0.09, 0.7))
	draw_rect(Rect2(0, size.y - 5, size.x * part, 5), Color("c79bff"))
	if h.combo > 4:
		var k := clampf((h.combo_until - h.age) / 3.0, 0.0, 1.0)
		var p := Vector2(size.x - 250, size.y * 0.47)
		text(p, str(h.combo), 52, Color(Color("ffd24a"), minf(k * 2.0, 1.0)), 2, 10)
		text(p + Vector2(10, -4), "hits", 20, Color(PALE, minf(k * 2.0, 1.0)), 0, 6)
	# a small mark for the middle of the view
	if h.target == null:
		draw_circle(size / 2, 2.2, Color(1, 1, 1, 0.55))


func icon(r: Rect2, i: int, grey := false) -> void:
	if i >= 16:
		draw_texture_rect_region(icons2, r, Rect2((i - 16) * 256, 256 if grey else 0, 256, 256))
	else:
		draw_texture_rect_region(icons, r, Rect2(i % 8 * 256, (i / 8 + (2 if grey else 0)) * 256, 256, 256))


func _slot(r: Rect2, i: int, key: String, wait: float, full: float, count := -1, ok := true) -> void:
	icon(r, i, not ok or wait > 0.0 and count <= 0)
	if wait > 0.0 and full > 0.0 and count <= 0:
		var c := r.get_center()
		var part := clampf(wait / full, 0.0, 1.0)
		var pts := PackedVector2Array([c])
		var n := 28
		for k in n + 1:
			var a := -PI / 2 + TAU * (1.0 - part) + TAU * part * k / n
			pts.append(c + Vector2(cos(a), sin(a)) * r.size.x * 0.47)
		if part > 0.02:
			draw_colored_polygon(pts, Color(0.05, 0.03, 0.10, 0.62))
		text(c + Vector2(0, 9), str(ceili(wait)) if wait > 1.0 else "%.1f" % wait, 24, Color.WHITE, 1, 7)
	if count >= 0:
		for k in count:
			_diamond(Vector2(r.position.x + r.size.x / 2 + (k - (count - 1) / 2.0) * 12, r.position.y - 7), 4, GOLD)
	_key(Vector2(r.position.x + r.size.x / 2, r.end.y + 3), key)


func _skills(h: Hero) -> void:
	var c: Dictionary = Data.CALLINGS[h.calling]
	var ic: Dictionary = c.icons
	var y := size.y - 92.0
	var s := 58.0
	var gap := 8.0
	var order := [["strike", "LMB"], ["special", "RMB"], ["q", "Q"], ["e", "E"], ["r", "R"], ["dash", "Shift"]]
	var all := order.size() * s + (order.size() - 1) * gap + 14
	var x := size.x / 2 - all / 2
	for o: Array in order:
		var id: String = o[0]
		var r := Rect2(x, y, s, s)
		match id:
			"strike": _slot(r, ic.strike, o[1], 0.0, 0.0)
			"special": _slot(r, ic.special, o[1], 0.0 if h.calling == "guardian" else (h.cool.special if h.charges.special == 0 else 0.0), h.cool_full.special, -1 if h.calling == "guardian" else h.charges.special)
			"dash": _slot(r, ic.dash, o[1], h.cool.dash if h.charges.dash == 0 else 0.0, h.cool_full.dash, h.charges.dash)
			"r":
				r = Rect2(x - 1, y - 14, s + 16, s + 16)
				var full: bool = h.spirit >= 100.0 and h.known.r
				var m := r.get_center()
				if full:
					for k in 3:
						draw_arc(m, r.size.x * (0.56 + 0.05 * k + 0.02 * sin(t * 6.0)), 0, TAU, 40, Color(c.colour, 0.5 - 0.14 * k), 4, true)
				icon(r, ic.r, not full)
				draw_arc(m, r.size.x * 0.52, -PI / 2, -PI / 2 + TAU * h.spirit / 100.0, 40, c.colour if h.known.r else DIM, 5, true)
				_key(Vector2(m.x, r.end.y + 3), "R")
				x += 14
			_:
				_slot(r, ic[id], o[1], h.cool[id], h.cool_full[id], -1, h.known[id])
				if not h.known[id]:
					text(r.get_center() + Vector2(0, 7), "Lv %d" % {"q": 2, "e": 3}[id], 16, PALE, 1, 6)
		x += s + gap
	# the dumpling
	var r := Rect2(size.x / 2 + all / 2 + 22, y + 8, 48, 48)
	plate(r, 8, Color(0.10, 0.07, 0.17, 0.8), Color(GOLD, 0.45))
	draw_texture_rect_region(items, r.grow(-4), Rect2(140, 4, 128, 128), Color.WHITE if h.potion <= 0.0 else Color(0.4, 0.4, 0.45))
	if h.potion > 0.0:
		text(r.get_center() + Vector2(0, 8), str(ceili(h.potion)), 20, Color.WHITE, 1, 6)
	_key(Vector2(r.get_center().x, r.end.y + 9), "1")


func _party(h: Hero) -> void:
	var y := 26.0
	for b: Bot in G.game.party:
		var c: Color = Data.CALLINGS[b.calling].colour
		_diamond(Vector2(38, y + 17), 13, c if b.alive else Color("5a5262"))
		text(Vector2(62, y + 11), b.title, 17, PALE if b.alive else DIM, 0, 5)
		text(Vector2(62 + wide(b.title, 17) + 7, y + 11), "AI  %s" % Data.CALLINGS[b.calling].name, 12, DIM, 0, 4)
		bar(Rect2(62, y + 18, 178, 10), b.hp / b.max_hp if b.alive else 0.0, GREEN)
		if b.barrier > 0.0:
			bar(Rect2(62, y + 14, 178 * clampf(b.barrier / b.max_hp, 0, 1), 3), 1.0, Color("ffe08a"))
		if not b.alive:
			text(Vector2(151, y + 28), "back in %d" % ceili(9.0 - b._rise), 13, PALE, 1, 5)
		y += 48
	text(Vector2(size.x - 18, size.y - 16), "%d fps" % roundi(fps), 12, Color(DIM, 0.6), 2, 3)
	var gx := 28.0
	var gy := size.y - 34.0
	draw_texture_rect(coin, Rect2(gx, gy, 20, 20), false)
	text(Vector2(gx + 26, gy + 16), _comma(h.gold), 16, Color("ffe6ae"), 0, 5)
	text(Vector2(gx + 44 + wide(_comma(h.gold), 16), gy + 16), "Gear power %d" % h.power, 14, DIM, 0, 4)


func _target(h: Hero) -> void:
	var boss: Mob = null
	for m: Mob in G.game.mobs:
		if m.alive and m.big() and m.state != "rest" and m.global_position.distance_to(h.global_position) < 60.0:
			boss = m
	if boss == null:
		_foe = null
		return
	if _foe != boss:
		_foe = boss
		foe_shown = 1.0
	foe_shown = lerpf(foe_shown, boss.hp / boss.max_hp, 0.05)
	var w := minf(760.0, size.x * 0.5)
	var c := Vector2(size.x / 2, 44)
	text(c + Vector2(0, -8), boss.title, 27, Color("ffe9d6"), 1, 8)
	bar(Rect2(c.x - w / 2, c.y + 4, w, 17), boss.hp / boss.max_hp, Color("d8382f"), Color(0.07, 0.03, 0.08, 0.88), foe_shown)
	text(c + Vector2(0, 18), "%d%%" % ceili(boss.hp / boss.max_hp * 100.0), 14, Color.WHITE, 1, 5)
	var br := boss.broken > 0.0
	bar(Rect2(c.x - w * 0.36, c.y + 27, w * 0.72, 6), boss.broken / 4.5 if br else boss.guard / boss.guard_max, Color.WHITE if br else Color("ffcf5e"))
	if br:
		text(c + Vector2(0, 54), "Guard broken: hit it hard!", 19, Color("ffe08a"), 1, 6)


func _quest(h: Hero) -> void:
	var q: Dictionary = G.game.q()
	var x := size.x - 24.0
	var y := 262.0
	var g := quest_glow
	text(Vector2(x, y), q.title, 20, GOLD.lerp(Color.WHITE, g), 2, 6)
	var line: String = q.line
	if q.get("again", false):
		line = "Defeat the Bell Warden: storm %d" % (G.game.tier + 1)
	if q.n > 1:
		line += "  %d / %d" % [G.game.done, q.n]
	text(Vector2(x, y + 23), line, 16, PALE.lerp(Color("fff0a8"), g), 2, 5)
	var yy := y + 47
	if G.game.quest >= 8 and not G.game.storm_on:
		var s: int = maxi(int(G.game.storm_in), 0)
		text(Vector2(x, yy), "Next storm in %d:%02d" % [s / 60, s % 60], 15, Color("ff9a8a"), 2, 5)
		yy += 22
	elif G.game.storm_on:
		text(Vector2(x, yy), "The Warden is on the summit!", 16, Color("ff8a7a"), 2, 5)
		yy += 22
	if g > 0.0:
		draw_rect(Rect2(x - 260, y + 31, 260 * (1.0 - g), 1.5), Color(GOLD, g))
	if h.level < 3 and G.game.clock < 150.0:
		var tips := [["WASD", "run"], ["Space", "jump, again in the air, hold to glide"], ["Shift", "dash"], ["LMB", "strike, from the air: plunge"], ["Mouse wheel", "zoom"]]
		yy += 8
		for tip: Array in tips:
			text(Vector2(x, yy), tip[1], 14, DIM, 2, 4)
			text(Vector2(x - wide(tip[1], 14) - 8, yy), tip[0], 14, PALE, 2, 4)
			yy += 20


func _minimap(h: Hero) -> void:
	var r := 96.0
	var c := Vector2(size.x - r - 24, r + 24)
	var span := 58.0
	draw_circle(c, r + 5, Color(INK, 0.75))
	var pts := PackedVector2Array()
	var uvs := PackedVector2Array()
	var hp := Vector2(h.global_position.x, h.global_position.z)
	for k in 40:
		var a := TAU * k / 40.0
		var d := Vector2(cos(a), sin(a))
		pts.append(c + d * r)
		uvs.append((hp + d * span) / 360.0 + Vector2(0.5, 0.5))
	draw_colored_polygon(pts, Color("a9b4e4"))
	draw_polygon(pts, PackedColorArray([Color.WHITE]), uvs, G.world.tex.map)
	draw_arc(c, r + 2, 0, TAU, 64, GOLD, 2.5, true)
	var put := func(p: Vector3, col: Color, s: float, keep := false) -> void:
		var d := (Vector2(p.x, p.z) - hp) / span * r
		if d.length() > r - 5:
			if not keep:
				return
			d = d.normalized() * (r - 5)
		if keep:
			_diamond(c + d, s, col)
		else:
			_dot(c + d, s + 1.6, Color(INK, 0.8))
			_dot(c + d, s + 0.3, col)
	for l: Vector3 in G.game.lanterns:
		put.call(l, Color("ffc46a"), 2.0)
	for m: Mob in G.game.mobs:
		if m.alive:
			put.call(m.global_position, Color("ff5a48"), 2.6 if not m.big() else 6.0)
	for n: Npc in G.game.npcs:
		put.call(n.global_position, Color("ffe6a8"), 2.6)
	for b: Actor in G.game.people:
		if b != h:
			put.call(b.global_position, Color("8ff0c4") if G.game.party.has(b) else Color("a8d4ff"), 3.0)
	for ch: Dictionary in G.game.chests:
		if not ch.open:
			put.call(ch.at, Color("ffe08a"), 3.0)
	var g: Vector3 = G.game.goal()
	if g != Vector3.INF:
		put.call(g, GOLD, 6.0, true)
	var look := -G.cam.yaw - PI / 2
	draw_colored_polygon(PackedVector2Array([c, c + Vector2.from_angle(look - 0.5) * 44, c + Vector2.from_angle(look + 0.5) * 44]), Color(1, 1, 1, 0.16))
	var a := -h.yaw - PI / 2
	draw_colored_polygon(PackedVector2Array([c + Vector2.from_angle(a) * 11, c + Vector2.from_angle(a + 2.5) * 9, c + Vector2.from_angle(a - 2.5) * 9]), INK)
	draw_colored_polygon(PackedVector2Array([c + Vector2.from_angle(a) * 8.5, c + Vector2.from_angle(a + 2.5) * 6.5, c + Vector2.from_angle(a - 2.5) * 6.5]), Color.WHITE)
	text(c + Vector2(0, r + 22), "M map   I bag   K skills", 13, Color(DIM, 0.9), 1, 4)


func _chat() -> void:
	var y := size.y - 60.0
	for k in range(chat_lines.size() - 1, -1, -1):
		var l: Array = chat_lines[k]
		var a := clampf(1.0 - (t - l[3] - 9.0) / 2.0, 0.0, 1.0)
		if a <= 0.0:
			continue
		text(Vector2(28, y), l[0], 15, Color(l[2], a), 0, 5)
		text(Vector2(28 + wide(l[0], 15) + 8, y), l[1], 15, Color(PALE, a), 0, 5)
		y -= 21


func _notes() -> void:
	var y := size.y * 0.30
	for k in range(notes.size() - 1, -1, -1):
		var n: Array = notes[k]
		var age: float = t - n[2]
		if age > 4.0:
			notes.remove_at(k)
			continue
		text(Vector2(size.x / 2, y), n[0], 18, Color(n[1], clampf(4.0 - age, 0.0, 1.0)), 1, 6)
		y += 26
	# what he picked up
	y = size.y - 250.0
	for k in range(finds.size() - 1, -1, -1):
		var f: Array = finds[k]
		var age: float = t - f[1]
		var it: Dictionary = f[0]
		var good := G.hero.bag.has(it) and better(it)
		if age > (11.0 if good else 4.5):
			finds.remove_at(k)
			continue
		var slide := 1.0 - pow(1.0 - clampf(age / 0.25, 0.0, 1.0), 3.0)
		var w := 286.0
		var r := Rect2(size.x - w * slide - 20, y - 58, w, 56)
		var col: Color = Data.RARITY_COLOUR[it.rarity]
		plate(r, 9, LACQUER, Color(col, 0.9), 2.0)
		item_icon(Rect2(r.position + Vector2(6, 5), Vector2(46, 46)), it, false)
		text(r.position + Vector2(60, 23), it.name, 16, col, 0, 4)
		if good:
			var up: int = it.power - int(G.hero.worn.get(it.slot, {"power": 0}).power)
			_key(r.position + Vector2(72, 40), "G")
			text(r.position + Vector2(90, 45), "wear   +%d power" % up, 14, GREEN, 0, 4)
		else:
			text(r.position + Vector2(60, 44), "%s  %d power" % [Data.RARITY[it.rarity], it.power], 13, DIM, 0, 4)
		y -= 64


func _prompt(h: Hero) -> void:
	var use: Dictionary = G.game.near_use
	if use.get("kind", "") == "talk":
		var p := _at(use.at)
		if p.x > -100:
			_key(p + Vector2(-wide(use.line, 16) / 2 - 20, 30), "F")
			text(p + Vector2(4, 36), use.line, 16, PALE, 1, 5)
	if h.locked:
		var p := _at(h.locked.middle())
		if p.x > -100:
			for k in 4:
				var a := t * 0.8 + k * PI / 2
				var o := p + Vector2(cos(a), sin(a)) * 34.0
				draw_colored_polygon(PackedVector2Array([o, o + Vector2.from_angle(a + 0.4) * 13, o + Vector2.from_angle(a - 0.4) * 13]), Color("ff7a5c"))


func _banner() -> void:
	if ban.is_empty():
		return
	var age: float = t - ban.t
	if age > 3.8:
		ban = {}
		return
	var a := smoothstep(0.0, 0.25, age) * (1.0 - smoothstep(3.1, 3.8, age))
	var c := Vector2(size.x / 2, size.y * 0.22)
	var w := wide(ban.a, 54) * 0.5 + 90.0 * smoothstep(0.0, 0.6, age)
	for s: float in [-1.0, 1.0]:
		draw_line(c + Vector2(s * (w + 70), -18), c + Vector2(s * (w - 60), -18), Color(ban.c, a * 0.8), 2.0, true)
		_diamond(c + Vector2(s * (w - 58), -18), 5, Color(ban.c, a))
	draw_set_transform(c, 0.0, Vector2.ONE * (1.0 + 0.48 * maxf(0.0, 1.0 - age / 0.22)))
	text(Vector2.ZERO, ban.a, 54, Color(ban.c, a), 1, 12)
	draw_set_transform(Vector2.ZERO)
	if ban.b != "":
		text(c + Vector2(0, 34), ban.b, 21, Color(PALE, a), 1, 7)


func _talk() -> void:
	if talk.is_empty():
		return
	var age: float = t - talk.t
	var long := 3.0 + String(talk.text).length() * 0.055
	if age > long:
		talk = {}
		return
	var a := smoothstep(0.0, 0.2, age) * (1.0 - smoothstep(long - 0.4, long, age))
	var shown := String(talk.text).left(int(age * 55.0))
	var w := maxf(wide(talk.text, 19) + 64, 320)
	var r := Rect2(size.x / 2 - w / 2, size.y - 232, w, 66)
	plate(r, 12, Color(LACQUER, 0.86 * a), Color(GOLD, 0.6 * a))
	text(r.position + Vector2(26, 25), talk.who, 17, Color(GOLD, a), 0, 0)
	text(r.position + Vector2(26, 50), shown, 19, Color(PALE, a), 0, 0)


func _fallen(h: Hero) -> void:
	var a := clampf(h.fallen - 0.4, 0.0, 1.0)
	text(size / 2 + Vector2(0, -30), "You have fallen", 58, Color(Color("ffd0c8"), a), 1, 14)
	if h.fallen > 1.5:
		text(size / 2 + Vector2(0, 22), "Press Space to rise at the %s" % ("Summit Gate" if G.game.storm_on and h.global_position.y > 30.0 else G.game.shrine + " shrine"), 22, PALE, 1, 7)


# ---------------------------------------------------------------- windows
func button(r: Rect2, label: String, what: Callable, on := false, px := 19) -> void:
	var over := r.has_point(mouse)
	plate(r, 9, Color("7a2f36") if on else (Color(0.27, 0.17, 0.36, 0.96) if over else Color(0.16, 0.11, 0.24, 0.94)), Color(GOLD, 1.0 if over or on else 0.5), 1.8)
	text(r.get_center() + Vector2(0, px * 0.36), label, px, Color.WHITE if over or on else PALE, 1, 0)
	hot.append([r, what, Callable(), null])


func item_icon(r: Rect2, it: Dictionary, frame := true) -> void:
	var col: Color = Data.RARITY_COLOUR[it.rarity]
	if frame:
		plate(r, 7, Color(col.r * 0.22 + 0.05, col.g * 0.20 + 0.04, col.b * 0.22 + 0.08, 0.95), Color(col, 0.9), 2.0)
	draw_texture_rect_region(items, r.grow(-r.size.x * 0.07), Rect2(it.icon[0], it.icon[1], 128, 128))


func _shade(a := 0.55) -> void:
	draw_rect(Rect2(Vector2.ZERO, size), Color(0.05, 0.03, 0.10, a))


func _head(title_: String) -> void:
	text(Vector2(64, 78), title_, 40, Color("ffe9d0"), 0, 8)
	draw_line(Vector2(64, 94), Vector2(64 + wide(title_, 40) + 120, 94), GOLD, 2.0, true)
	button(Rect2(size.x - 170, 42, 116, 42), "Close", func() -> void: show_window(""))


func _bag(h: Hero) -> void:
	# he stands to the left, seen from the front, in what he wears
	var f := h.dir()
	var side := f.cross(Vector3.UP)
	var look := h.global_position + Vector3(0, 0.88, 0)
	G.cam.fixed = {"eye": look + f * 4.6 + Vector3(0, 0.35, 0) + side * -0.9, "at": look + side * -0.95, "fov": 34.0}
	draw_rect(Rect2(size.x * 0.43, 0, size.x * 0.57, size.y), Color(0.05, 0.03, 0.10, 0.80))
	draw_line(Vector2(size.x * 0.43, 0), Vector2(size.x * 0.43, size.y), Color(GOLD, 0.7), 2.0)
	_head("%s, level %d" % [Data.CALLINGS[h.calling].name, h.level])
	var tip: Dictionary = {}
	# what he wears
	var y := 128.0
	for s: String in Data.SLOTS:
		var r := Rect2(64, y, 66, 66)
		if h.worn.has(s):
			var it: Dictionary = h.worn[s]
			item_icon(r, it)
			if r.has_point(mouse):
				tip = it
			hot.append([r, Callable(), func() -> void: h.take_off(s), null])
		else:
			plate(r, 7, Color(0.10, 0.07, 0.17, 0.7), Color(GOLD, 0.3))
			text(r.get_center() + Vector2(0, 5), Data.SLOT_NAME[s], 13, DIM, 1, 3)
		y += 76
	# what it adds up to
	var x0 := size.x * 0.43 + 34
	var rows := [["Attack", _comma(int(h.attack))], ["Health", _comma(int(h.max_hp))], ["Defense", _comma(int(h.defense))], ["Crit chance", "%.1f%%" % (h.crit * 100.0)], ["Crit damage", "%d%%" % roundi(h.crit_damage * 100.0)], ["Haste", "%.1f%%" % (h.haste * 100.0)]]
	for k in rows.size():
		var p := Vector2(x0 + (k % 3) * 250, 132 + (k / 3) * 40)
		text(p, rows[k][0], 16, DIM, 0, 0)
		text(p + Vector2(204, 0), rows[k][1], 21, Color.WHITE, 2, 0)
	text(Vector2(x0 + 750, 172), "", 16, DIM)
	draw_line(Vector2(x0, 190), Vector2(size.x - 54, 190), Color(GOLD, 0.4), 1.5)
	text(Vector2(x0, 222), "Bag  %d / 48" % h.bag.size(), 18, GOLD, 0, 0)
	text(Vector2(x0 + 150, 222), "Click to wear, right click to sell", 14, DIM, 0, 0)
	button(Rect2(size.x - 262, 200, 208, 34), "Sell everything weaker", _sell_weak, false, 16)
	var cell := 72.0
	var cols := int((size.x - 54 - x0) / cell)
	var sorted := h.bag.duplicate()
	sorted.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return a.power > b.power)
	for k in 48:
		var r := Rect2(x0 + (k % cols) * cell, 246 + (k / cols) * cell, cell - 7, cell - 7)
		if r.end.y > size.y - 118:
			break
		if k >= sorted.size():
			plate(r, 6, Color(0.10, 0.07, 0.17, 0.55), Color(GOLD, 0.12), 1.0)
			continue
		var it: Dictionary = sorted[k]
		item_icon(r, it)
		if better(it):
			draw_colored_polygon(PackedVector2Array([r.end + Vector2(-20, -6), r.end + Vector2(-6, -6), r.end + Vector2(-13, -19)]), GREEN)
		if r.has_point(mouse):
			tip = it
		hot.append([r, func() -> void: h.put_on(it), func() -> void:
			h.bag.erase(it)
			h.gold += Game.sells(it), null])
	# the look
	var ly := size.y - 88.0
	text(Vector2(x0, ly + 28), "Look", 18, GOLD, 0, 0)
	if h.calling != "caller":
		_chooser(Rect2(x0 + 70, ly, 300, 42), Game.CLOTHES[G.game.clothes][0], func(d: int) -> void:
			G.game.clothes = posmod(G.game.clothes + d, Game.CLOTHES.size())
			G.game.redress())
		_chooser(Rect2(x0 + 384, ly, 300, 42), Game.HATS[G.game.hat][0], func(d: int) -> void:
			G.game.hat = posmod(G.game.hat + d, Game.HATS.size())
			G.game.redress())
	else:
		text(Vector2(x0 + 70, ly + 28), "The Spirit Caller keeps their own robes; gear shows as power.", 15, DIM, 0, 0)
	if not tip.is_empty():
		_tip(tip, h)


func _chooser(r: Rect2, label: String, by: Callable) -> void:
	plate(r, 8, Color(0.12, 0.08, 0.19, 0.95), Color(GOLD, 0.4))
	text(r.get_center() + Vector2(0, 6), label, 16, PALE, 1, 0)
	button(Rect2(r.position.x, r.position.y, 36, r.size.y), "<", func() -> void: by.call(-1))
	button(Rect2(r.end.x - 36, r.position.y, 36, r.size.y), ">", func() -> void: by.call(1))


func _sell_weak() -> void:
	var h: Hero = G.hero
	for it: Dictionary in h.bag.duplicate():
		if not better(it):
			h.bag.erase(it)
			h.gold += Game.sells(it)


func _tip(it: Dictionary, h: Hero) -> void:
	var on: Dictionary = h.worn.get(it.slot, {})
	var same: bool = on == it
	var lines := []
	var keys: Dictionary = {}
	for k: String in it.stats:
		keys[k] = true
	if not on.is_empty() and not same:
		for k: String in on.stats:
			keys[k] = true
	for k: String in ["attack", "hp", "defense", "crit", "crit_damage", "haste"]:
		if not keys.has(k):
			continue
		var v: float = it.stats.get(k, 0.0)
		var d: float = v - on.stats.get(k, 0.0) if not same and not on.is_empty() else (v if not same else 0.0)
		lines.append([Data.stat_line(k, v) if v > 0.0 else "", k, d])
	var w := 330.0
	var hh := 96.0 + lines.size() * 24
	var p := mouse + Vector2(22, 12)
	p.x = minf(p.x, size.x - w - 12)
	p.y = minf(p.y, size.y - hh - 12)
	var col: Color = Data.RARITY_COLOUR[it.rarity]
	plate(Rect2(p, Vector2(w, hh)), 10, Color(0.07, 0.05, 0.12, 0.97), Color(col, 0.95), 2.0)
	text(p + Vector2(18, 32), it.name, 21, col, 0, 0)
	text(p + Vector2(18, 54), "%s %s   item level %d" % [Data.RARITY[it.rarity], Data.SLOT_NAME[it.slot].to_lower(), it.ilvl], 14, DIM, 0, 0)
	text(p + Vector2(w - 18, 32), str(it.power), 21, PALE, 2, 0)
	var y := 84.0
	for l: Array in lines:
		text(p + Vector2(18, y), l[0] if l[0] != "" else "no " + String(l[1]).replace("_", " "), 17, PALE if l[0] != "" else DIM, 0, 0)
		if absf(l[2]) > 0.0005 and not same:
			text(p + Vector2(w - 18, y), ("+" if l[2] > 0 else "-") + Data.stat_line(l[1], absf(l[2])).get_slice(" ", 0), 16, GREEN if l[2] > 0 else Color("ff8a78"), 2, 0)
		y += 24


func _map(h: Hero) -> void:
	_shade(0.78)
	var s := minf(size.y - 150, size.x - 480)
	var r := Rect2(size.x / 2 - s / 2 + 90, 112, s, s)
	draw_rect(r.grow(6), Color(INK, 0.9))
	draw_rect(r, Color("93a2de"))
	draw_texture_rect(G.world.tex.map, r, false)
	draw_rect(r.grow(3), GOLD, false, 2.5)
	_head("Sky Isles of Hakuyo")
	var to := func(p: Vector3) -> Vector2:
		return r.position + (Vector2(p.x, p.z) / 360.0 + Vector2(0.5, 0.5)) * s
	for l: Vector3 in G.game.lanterns:
		draw_circle(to.call(l), 3.4, INK)
		draw_circle(to.call(l), 2.4, Color("ffc46a"))
	for id: String in G.game.camps:
		var c: Dictionary = G.game.camps[id]
		var one: bool = Data.CAMPS[id][1] == 1
		draw_arc(to.call(c.at), 9 if not one else 13, 0, TAU, 24, Color("ff6a55"), 2.0 if not one else 3.5, true)
		var lv: int = G.game._camp_level(id)
		text(to.call(c.at) + Vector2(0, 5), str(lv), 13, Color("ffd8d0"), 1, 4)
	for place: Array in [["Petal Meadow", Vector3(0, 0, 134)], ["The Town", Vector3(0, 0, 52)], ["Hot Springs", Vector3(-98, 0, 42)], ["Maple Hollow", Vector3(98, 0, 44)], ["Bellstorm Summit", Vector3(0, 0, -148)]]:
		text(to.call(place[1]), place[0], 19, Color("fff2dc"), 1, 7)
	for ch: Dictionary in G.game.chests:
		if not ch.open:
			_diamond(to.call(ch.at), 4, Color("ffe08a"))
	for b: Actor in G.game.party:
		draw_circle(to.call(b.global_position), 5, GREEN)
	var g: Vector3 = G.game.goal()
	if g != Vector3.INF:
		_diamond(to.call(g) + Vector2(0, -18 + 3 * sin(t * 4)), 10, GOLD)
	for sh: String in Game.SHRINES:
		var p: Vector2 = to.call(Game.SHRINES[sh])
		var box := Rect2(p - Vector2(17, 17), Vector2(34, 34))
		var over := box.has_point(mouse)
		draw_circle(p, 13 if over else 10, INK)
		draw_circle(p, 10.5 if over else 7.5, Color("9fe8ff"))
		if over:
			text(p + Vector2(0, -22), "Travel to %s" % sh, 17, Color.WHITE, 1, 7)
		hot.append([box, func() -> void:
			show_window("")
			G.game.travel(sh), Callable(), null])
	var a := -h.yaw - PI / 2
	var c: Vector2 = to.call(h.global_position)
	draw_colored_polygon(PackedVector2Array([c + Vector2.from_angle(a) * 16, c + Vector2.from_angle(a + 2.5) * 13, c + Vector2.from_angle(a - 2.5) * 13]), INK)
	draw_colored_polygon(PackedVector2Array([c + Vector2.from_angle(a) * 12, c + Vector2.from_angle(a + 2.5) * 9.5, c + Vector2.from_angle(a - 2.5) * 9.5]), Color.WHITE)
	var y := 170.0
	for k: Array in [[Color("9fe8ff"), "Shrine: click to travel"], [Color("ffc46a"), "Sky lantern"], [Color("ff6a55"), "Monster camp and its level"], [Color("ffe08a"), "Treasure chest  %d / 15" % G.game.opened.size()], [GOLD, "Where the story goes"]]:
		draw_circle(Vector2(76, y - 6), 7, k[0])
		text(Vector2(96, y), k[1], 17, PALE, 0, 0)
		y += 34


func _book(h: Hero) -> void:
	_shade(0.72)
	var c: Dictionary = Data.CALLINGS[h.calling]
	_head(c.name)
	text(Vector2(64, 126), c.line, 19, PALE, 0, 0)
	var y := 164.0
	var rows := [["special", "Right mouse", c.special], ["q", "Q", c.q], ["e", "E", c.e], ["r", "R", c.r]]
	for r: Array in rows:
		var box := Rect2(64, y, 860, 104)
		plate(box, 12)
		icon(Rect2(box.position + Vector2(14, 12), Vector2(80, 80)), c.icons[r[0]])
		text(box.position + Vector2(114, 42), r[2][0], 25, Color("ffe9d0"), 0, 0)
		text(box.position + Vector2(114, 74), r[2][1], 18, PALE, 0, 0)
		var note_: String = r[1]
		if r[0] in ["q", "e"]:
			note_ += "   %d s" % int(h.cool_full[r[0]])
		elif r[0] == "r":
			note_ += "   full spirit"
		text(box.position + Vector2(840, 40), note_, 17, GOLD, 2, 0)
		y += 116
	var x := 966.0
	text(Vector2(x, 186), "Moving", 24, Color("ffe9d0"), 0, 0)
	y = 222
	for m: Array in [["Space", "Jump, and once more in the air"], ["Hold Space", "Open the umbrella and glide"], ["Shift", "Dash. Slip a blow at the last moment and time slows"], ["Run", "Out of a fight you pick up speed by yourself"], ["F", "Catch a sky lantern, talk"], ["Strike in the air", "Plunge: the higher, the harder"], ["Wind columns", "Step in and hold Space to ride up"], ["Tab", "Lock on to one foe"], ["1", "Eat a dumpling"], ["G", "Wear the better thing you just found"]]:
		text(Vector2(x, y), m[0], 17, GOLD, 0, 0)
		text(Vector2(x + 148, y), m[1], 17, PALE, 0, 0)
		y += 32


func _menu() -> void:
	_shade(0.72)
	_head("Paused")
	var x := 64.0
	button(Rect2(x, 140, 280, 50), "Back to the game", func() -> void: show_window(""))
	button(Rect2(x, 202, 280, 50), "Unstick: to the shrine", func() -> void:
		show_window("")
		G.game.travel(G.game.shrine))
	button(Rect2(x, 264, 280, 50), "Save and go to the title", func() -> void:
		G.game.keep()
		Engine.time_scale = 1.0
		get_tree().reload_current_scene())
	button(Rect2(x, 326, 280, 50), "Save and quit", func() -> void:
		G.game.keep()
		get_tree().quit())
	var sx := 470.0
	var y := 160.0
	for s: Array in [["mouse", "Mouse speed", 0.2, 3.0], ["fov", "Field of view", 55.0, 90.0], ["shake", "Camera shake", 0.0, 1.5], ["sound", "Sound", 0.0, 1.0], ["music", "Music", 0.0, 1.0], ["sharp", "3D sharpness (lower is faster)", 0.6, 1.0]]:
		text(Vector2(sx, y), s[1], 19, PALE, 0, 0)
		var r := Rect2(sx + 320, y - 15, 340, 18)
		var part: float = (G.settings[s[0]] - s[2]) / (s[3] - s[2])
		bar(r, part, GOLD)
		_diamond(Vector2(r.position.x + r.size.x * part + 3, r.get_center().y), 10, Color("ffe9d0"))
		text(Vector2(r.end.x + 64, y), ("%d" if s[0] == "fov" else "%.2f") % G.settings[s[0]], 17, DIM, 2, 0)
		hot.append([r.grow(9), func() -> void:
			drag = s[0]
			set_meta("drag", [r, s[2], s[3]])
			_slide(), Callable(), null])
		y += 48
	for s: Array in [["auto", "Lower the 3D sharpness by itself when it gets slow"], ["flip_y", "Turn the mouse upside down"], ["full", "Full screen"], ["names", "Names over heads"], ["others", "AI adventurers and party (they are played by the game, not people)"]]:
		var r := Rect2(sx, y - 20, 28, 28)
		plate(r, 6, Color(0.12, 0.08, 0.19, 0.95), Color(GOLD, 0.8))
		if G.settings[s[0]]:
			_diamond(r.get_center(), 7, GOLD)
		text(Vector2(sx + 42, y), s[1], 19, PALE, 0, 0)
		hot.append([Rect2(sx, y - 24, 660, 36), func() -> void:
			G.settings[s[0]] = not G.settings[s[0]]
			G.keep_settings()
			if s[0] == "others":
				G.game._company(), Callable(), null])
		y += 44


func _slide() -> void:
	var d: Array = get_meta("drag")
	var r: Rect2 = d[0]
	G.settings[drag] = lerpf(d[1], d[2], clampf((mouse.x - r.position.x) / r.size.x, 0.0, 1.0))


# ---------------------------------------------------------------- the title
func _title() -> void:
	var c: Dictionary = Data.CALLINGS[pick]
	draw_rect(Rect2(0, 0, size.x * 0.40, size.y), Color(0.05, 0.03, 0.10, 0.62))
	draw_line(Vector2(size.x * 0.40, 0), Vector2(size.x * 0.40, size.y), Color(GOLD, 0.6), 2.0)
	text(Vector2(62, 118), "HAKUYO", 84, Color("fff0e2"), 0, 12)
	text(Vector2(68, 154), "Reborn: the sky isles", 25, Color("ff9fc4"), 0, 6)
	var x := 66.0
	var w := size.x * 0.40 - 130
	var bw := (w - 20) / 3
	var y := 196.0
	for k: String in ["duelist", "guardian", "caller"]:
		var i := ["duelist", "guardian", "caller"].find(k)
		button(Rect2(x + i * (bw + 10), y, bw, 52), Data.CALLINGS[k].name, func() -> void:
			pick = k
			sure = false
			G.game.get_parent().call("chosen", k), pick == k, 18)
	text(Vector2(x, y + 92), c.role, 21, c.colour, 0, 5)
	_wrap(Vector2(x, y + 122), c.line, 18, PALE, w)
	var yy := y + 178
	for s: Array in [["special", c.special], ["q", c.q], ["e", c.e], ["r", c.r]]:
		icon(Rect2(x, yy, 58, 58), c.icons[s[0]])
		text(Vector2(x + 72, yy + 22), s[1][0], 19, Color("ffe9d0"), 0, 4)
		_wrap(Vector2(x + 72, yy + 43), s[1][1], 14, DIM, w - 76, 17)
		yy += 70
	yy = size.y - 152
	if save is Dictionary:
		var label := "Continue: %s, level %d" % [Data.CALLINGS[save.calling].name, int(save.level)]
		button(Rect2(x, yy, w, 52), label, func() -> void: G.game.get_parent().call("play", save), true, 20)
		button(Rect2(x, yy + 62, w, 46), "New %s" % c.name if not sure else "This replaces your saved hero. Click again to start", func() -> void:
			if not sure:
				sure = true
				return
			G.game.get_parent().call("play", {}), false, 17)
	else:
		button(Rect2(x, yy + 24, w, 60), "Begin as %s" % c.name, func() -> void: G.game.get_parent().call("play", {}), true, 23)


func _wrap(p: Vector2, s: String, px: int, col: Color, w: float, step := 24) -> void:
	var line := ""
	for word in s.split(" "):
		if wide(line + word, px) > w:
			text(p, line, px, col, 0, 4)
			p.y += step
			line = ""
		line += word + " "
	text(p, line, px, col, 0, 4)
