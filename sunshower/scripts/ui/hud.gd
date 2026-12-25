class_name Hud
extends Control
## Everything on the glass, drawn by hand: hearts, the two umbrellas, the drummer's two bars, words in the air, menus.

const INK := Color("23303f")
const PAPER := Color("fffaf0")
const RED := Color("f0503c")
const BLUE := Color("3f8cf0")

var open := ""                ## which page: "", title, menu, keys, settings, lost, won
var hit_glow := 0.0
var pulse := 0.0
var font: Font
var _t := 0.0
var _words: Array = []        ## [at, text, colour, size, age, life, drift, pop]
var _banner := {}
var _line := ""
var _line_t := 99.0
var _hp := 5.0
var _boss_hp := 1.0
var _buttons: Array = []      ## [rect, id]
var _over := ""
var _s := 1.0                 ## the size of everything
var _show := 0.0
var _back := ""
var _drag := ""


func _ready() -> void:
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	mouse_filter = MOUSE_FILTER_IGNORE
	var f := FontVariation.new()
	f.base_font = load("res://ui/Bitter.ttf")
	f.variation_opentype = {TextServerManager.get_primary_interface().name_to_tag("wght"): 800}
	font = f
	G.banner.connect(func(a: String, b: String, c: Color) -> void: _banner = {"a": a, "b": b, "c": c, "t": 0.0})


func say(line: String) -> void:
	_line = line
	_line_t = 0.0


func number(at: Vector3, text_: String, col: Color, size_ := 1.0, pop := false) -> void:
	if _words.size() > 40:
		_words.pop_front()
	_words.append([at, text_, col, size_, 0.0, 1.0 if pop else 1.3, Vector2(randf_range(-20, 20), -60 if pop else -46), pop])


func damage(at: Vector3, v: float, crit: bool, heavy: bool) -> void:
	if _words.size() > 40:
		_words.pop_front()
	_words.append([at, str(maxi(roundi(v), 1)), Color("ffe07a") if crit else Color.WHITE, 0.95 if crit or heavy else 0.62, 0.0, 0.7, Vector2(randf_range(-46, 46), -70), crit])


func _process(delta: float) -> void:
	_t += delta
	_line_t += delta
	hit_glow = maxf(hit_glow - delta * 1.8, 0.0)
	pulse = maxf(pulse - delta * 1.6, 0.0)
	for w: Array in _words:
		w[4] += delta
	_words = _words.filter(func(w: Array) -> bool: return w[4] < w[5])
	if not _banner.is_empty():
		_banner.t += delta
		if _banner.t > 4.2:
			_banner = {}
	_show = move_toward(_show, 1.0 if open == "" and G.game.state != "title" else 0.0, delta * 3.0)
	if G.hero:
		_hp = move_toward(_hp, G.hero.hp, delta * 4.0)
	queue_redraw()


# ---------------------------------------------------------------- drawing
func _draw() -> void:
	if G.hero == null or font == null:
		return
	_s = minf(size.x / 1600.0, size.y / 900.0)
	_buttons.clear()
	_edges()
	if _show > 0.01:
		_words_in_the_air()
		_foe_bars()
		_hearts()
		_umbrellas()
		_boss()
		_hints()
	if not _banner.is_empty() and open in ["", "won"]:
		_big_words()
	match open:
		"title": _title()
		"menu": _menu("Paused", [["on", "Go on"], ["again", "Start this storm again" if G.game.state != "won" else "Call the next storm"], ["keys", "How to play"], ["settings", "Settings"], ["quit", "Leave the game"]])
		"lost": _menu("Soaked to the bone", [["rise", "Shake it off and try again"], ["again", "Start this storm again"], ["quit", "Leave the game"]])
		"won": _menu("The sun is out", [["next", "Call the next storm"], ["stroll", "Stay a while in the flowers"], ["quit", "Leave the game"]])
		"keys": _keys()
		"settings": _settings()


func text(at: Vector2, s: String, px: float, col: Color, align := 0, outline := 0.0, ink := INK) -> float:
	var n := maxi(int(px * _s), 6)
	var w := font.get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, n).x
	var p := at - Vector2(w * (0.0 if align == 0 else (0.5 if align == 1 else 1.0)), 0)
	if outline > 0.0:
		draw_string_outline(font, p, s, HORIZONTAL_ALIGNMENT_LEFT, -1, n, int(outline * _s), Color(ink, ink.a * col.a))
	draw_string(font, p, s, HORIZONTAL_ALIGNMENT_LEFT, -1, n, col)
	return w


func _edges() -> void:
	var low := 0.0
	if G.hero.alive and G.game.state != "title" and G.hero.hp <= 1.5:
		low = 0.35 + 0.15 * sin(_t * 5.0)
	var a := maxf(hit_glow * 0.65, low)
	if a > 0.01:
		var c := Color(0.95, 0.18, 0.16, a * _show)
		var n := Color(c, 0.0)
		var w := size.x * 0.16
		var h := size.y * 0.20
		draw_polygon([Vector2.ZERO, Vector2(w, h), Vector2(w, size.y - h), Vector2(0, size.y)], [c, n, n, c])
		draw_polygon([Vector2(size.x, 0), Vector2(size.x - w, h), Vector2(size.x - w, size.y - h), size], [c, n, n, c])
		draw_polygon([Vector2.ZERO, Vector2(size.x, 0), Vector2(size.x - w, h), Vector2(w, h)], [c, c, n, n])
		draw_polygon([Vector2(0, size.y), size, Vector2(size.x - w, size.y - h), Vector2(w, size.y - h)], [c, c, n, n])
	if G.world.bolt > 0.5:
		draw_rect(Rect2(Vector2.ZERO, size), Color(1, 1, 0.92, (G.world.bolt - 0.5) * 0.35))


## An open umbrella as a sign.
func brolly(at: Vector2, r: float, col: Color, ink: Color, shut := false) -> void:
	if shut:
		var d := Vector2(0.55, -0.83)
		var n := Vector2(-d.y, d.x)
		draw_colored_polygon([at + d * r * 1.05, at + d * r * 0.2 + n * r * 0.20, at - d * r * 0.55 + n * r * 0.13, at - d * r * 0.55 - n * r * 0.13, at + d * r * 0.2 - n * r * 0.20], col)
		draw_line(at - d * r * 0.5, at - d * r * 1.0, col, r * 0.11, true)
		draw_arc(at - d * r * 1.0 + n * r * 0.15, r * 0.15, d.angle() + PI * 0.5, d.angle() + PI * 1.5, 8, col, r * 0.11, true)
		draw_line(at + d * r * 0.95, at + d * r * 1.25, col, r * 0.07, true)
		return
	var p := PackedVector2Array()
	for k in 17:
		var a := PI + PI * k / 16.0
		p.append(at + Vector2(cos(a) * r, sin(a) * r * 0.86))
	for k in 4:
		for j in 5:
			var x := 1.0 - (k + j / 5.0) * 0.5
			p.append(at + Vector2(x * r, -sin(PI * j / 5.0) * r * 0.15))
	draw_colored_polygon(p, col)
	for x: float in [-0.5, 0.0, 0.5]:
		draw_polyline([at + Vector2(0, -r * 0.86), at + Vector2(x * r * 0.92, -r * 0.45), at + Vector2(x * r, 0)], ink, r * 0.05, true)
	draw_line(at + Vector2(0, -r * 0.84), at + Vector2(0, -r * 1.05), col, r * 0.09, true)
	draw_line(at, at + Vector2(0, r * 0.62), col, r * 0.09, true)
	draw_arc(at + Vector2(r * 0.16, r * 0.62), r * 0.16, 0.0, PI, 8, col, r * 0.09, true)


func _heart(at: Vector2, r: float, col: Color, part := 1.0) -> void:
	var p := PackedVector2Array()
	for k in 25:
		var a := TAU * k / 24.0
		var q := Vector2(16.0 * pow(sin(a), 3.0), -(13.0 * cos(a) - 5.0 * cos(2.0 * a) - 2.0 * cos(3.0 * a) - cos(4.0 * a))) / 16.0 * r
		if part < 1.0:
			q.x = minf(q.x, lerpf(-r, r, part))
		if k == 24:
			continue
		if p.is_empty() or p[-1].distance_to(at + q) > 0.01:
			p.append(at + q)
	if p.size() > 3 and part > 0.05:
		if part < 1.0:
			# cut down the middle: a fan from the left keeps it whole
			var c := at + Vector2(-r * 0.35, 0)
			for k in p.size():
				draw_primitive([c, p[k], p[(k + 1) % p.size()]], [col, col, col], [])
		else:
			draw_colored_polygon(p, col)


func _slab(r: Rect2, col: Color) -> void:
	var c := r.size.y * 0.5
	draw_colored_polygon([r.position + Vector2(c * 0.5, 0), Vector2(r.end.x, r.position.y), r.end - Vector2(c * 0.5, 0), Vector2(r.position.x, r.end.y)], col)


func _bar(r: Rect2, part: float, col: Color, back := Color(0.10, 0.14, 0.20, 0.62)) -> void:
	_slab(r.grow(2.5 * _s), Color(1, 1, 1, 0.75 * _show))
	_slab(r, Color(back, 0.92 * _show))
	if part > 0.012:
		_slab(Rect2(r.position, Vector2(maxf(r.size.x * part, r.size.y * 0.6), r.size.y)), Color(col, _show))


func _hearts() -> void:
	var h: Hero = G.hero
	var o := Vector2(46, 0) * _s + Vector2(0, size.y - 56 * _s)
	brolly(o + Vector2(20, -8) * _s, 32 * _s, Color(PAPER, _show), Color(INK, 0.7 * _show))
	for k in int(h.max_hp):
		var at := o + Vector2(82 + 38 * k, -22) * _s
		var full := clampf(_hp - k, 0.0, 1.0)
		var r := 15.0 * _s * (1.0 + 0.28 * pulse * sin(_t * 18.0) + (0.10 * sin(_t * 9.0) if h.hp <= 1.5 and k < h.hp else 0.0))
		_heart(at + Vector2(0, 1.0 * _s), r * 1.22, Color(PAPER, 0.95 * _show))
		_heart(at, r, Color(INK, 0.85 * _show))
		if full > 0.02:
			_heart(at, r, Color(RED, _show), full if full < 0.98 else 1.0)
	# the great sunshower fills as he fights
	var r := Rect2(o + Vector2(68, 6) * _s, Vector2(196, 9) * _s)
	var ready := h.shine >= 100.0
	_bar(r, h.shine / 100.0, Color("ffc23a").lerp(Color.WHITE, 0.35 + 0.35 * sin(_t * 8.0)) if ready else Color("ffc23a"))
	text(r.position + Vector2(206, 10) * _s, "R  Sunshower" if ready else "", 17, Color(1, 0.95, 0.75, _show), 0, 6)


## One round button: what it is, its key, how much of its ring is full, how much is still to wait.
func _round(at: Vector2, r: float, col: Color, key: String, ring: float, wait: float, icon: Callable, on := false) -> void:
	draw_circle(at, r * 1.13, Color(PAPER, 0.92 * _show), true, -1, true)
	draw_circle(at, r, Color(INK.lerp(col, 0.35 if not on else 0.75), _show), true, -1, true)
	if ring > 0.0:
		draw_arc(at, r * 0.93, -PI * 0.5, -PI * 0.5 + TAU * ring, 40, Color(col.lightened(0.15), _show), r * 0.16, true)
	icon.call(at, r)
	if wait > 0.0:
		var p := PackedVector2Array([at])
		for k in 25:
			var a := -PI * 0.5 - TAU * wait * k / 24.0
			p.append(at + Vector2(cos(a), sin(a)) * r)
		for k in 24:
			draw_primitive([p[0], p[k + 1], p[k + 2]], [Color(INK, 0.62 * _show), Color(INK, 0.62 * _show), Color(INK, 0.62 * _show)], [])
	text(at + Vector2(0, r * 1.13 + 20 * _s), key, 18, Color(PAPER, _show), 1, 6)


func _umbrellas() -> void:
	var h: Hero = G.hero
	var y := size.y - 82 * _s
	var x := size.x
	var ink := Color(INK, 0.6 * _show)
	_round(Vector2(x - 78 * _s, y), 42 * _s, BLUE, "E", h.water / 3.0, h.cool.e / h.COOL.e, func(at: Vector2, r: float) -> void:
		brolly(at + Vector2(0, r * 0.08), r * 0.56, Color(PAPER, _show), ink), not h.toss.is_empty())
	_round(Vector2(x - 192 * _s, y), 42 * _s, RED, "Right button", h.shine / 100.0, 0.0, func(at: Vector2, r: float) -> void:
		brolly(at + Vector2(0, r * 0.08), r * 0.56, Color(PAPER, _show), ink), h.guarding)
	_round(Vector2(x - 292 * _s, y + 12 * _s), 28 * _s, Color("ffb038"), "Q", 0.0, h.cool.q / h.COOL.q, func(at: Vector2, r: float) -> void:
		for k in 3:
			var a := _t * 1.2 + TAU * k / 3.0
			draw_arc(at, r * 0.52, a, a + 1.4, 10, Color(PAPER, _show), r * 0.17, true))
	_round(Vector2(x - 372 * _s, y + 12 * _s), 28 * _s, Color("7fd0ff"), "Shift", h.dashes / 2.0, 1.0 if h.dashes == 0 else 0.0, func(at: Vector2, r: float) -> void:
		for k in 3:
			var o := at + Vector2(-0.38 + 0.32 * k, 0) * r
			draw_polyline([o + Vector2(-0.12, -0.34) * r, o + Vector2(0.18, 0) * r, o + Vector2(-0.12, 0.34) * r], Color(PAPER, _show), r * 0.14, true))
	# caught rain: three drops over the blue one
	for k in 3:
		var at := Vector2(x - (78 + 24 - 24 * k) * _s, y - 62 * _s)
		var full := h.water >= k + 1
		_drop(at, 9 * _s * (1.15 if full else 0.9), Color(PAPER, 0.9 * _show))
		_drop(at, 7 * _s * (1.15 if full else 0.9), Color(BLUE if full else INK, _show))


func _drop(at: Vector2, r: float, col: Color) -> void:
	var p := PackedVector2Array([at + Vector2(0, -r * 1.7)])
	for k in 11:
		var a := -0.35 + (PI + 0.7) * k / 10.0
		p.append(at + Vector2(cos(a), sin(a)) * r)
	draw_colored_polygon(p, col)


func _boss() -> void:
	var b: Boss = G.game.boss
	if not is_instance_valid(b) or b.state == "arrive":
		_boss_hp = 0.0
		return
	_boss_hp = move_toward(_boss_hp, b.hp / b.max_hp, get_process_delta_time() * 0.8)
	var w := 560.0 * _s
	var o := Vector2(size.x * 0.5 - w * 0.5 + 24 * _s, 44 * _s)
	_bar(Rect2(o, Vector2(w, 15 * _s)), _boss_hp, Color("7f9cc4").lerp(Color("ffcf4a"), 0.75 if b.second else 0.0))
	for k in range(1, 4):
		draw_line(o + Vector2(w * k / 4.0, 0), o + Vector2(w * k / 4.0 - 4 * _s, 15 * _s), Color(PAPER, 0.7 * _show), 2 * _s)
	_bar(Rect2(o + Vector2(0, 24 * _s), Vector2(w * 0.72, 8 * _s)), b.temper / 100.0, Color("ff8a5a") if b.state != "sulk" else Color("9fe0ff"))
	# his face
	var c := o + Vector2(-38, 14) * _s
	var r := 30.0 * _s
	draw_colored_polygon([c + Vector2(0, -r * 1.25), c + Vector2(r * 1.25, 0), c + Vector2(0, r * 1.25), c + Vector2(-r * 1.25, 0)], Color(PAPER, _show))
	draw_colored_polygon([c + Vector2(0, -r * 1.08), c + Vector2(r * 1.08, 0), c + Vector2(0, r * 1.08), c + Vector2(-r * 1.08, 0)], Color(INK, _show))
	for p: Vector3 in [Vector3(0, -0.10, 0.42), Vector3(-0.38, 0.05, 0.28), Vector3(0.38, 0.05, 0.28), Vector3(0, 0.12, 0.34)]:
		draw_circle(c + Vector2(p.x, p.y) * r, p.z * r, Color(PAPER, _show), true, -1, true)
	for s: float in [-1.0, 1.0]:
		draw_line(c + Vector2(0.08 * s, -0.04) * r, c + Vector2(0.34 * s, -0.22) * r, Color(INK, _show), r * 0.10, true)
		draw_circle(c + Vector2(0.20 * s, 0.02) * r, r * 0.075, Color(INK, _show), true, -1, true)
	draw_arc(c + Vector2(0, 0.32) * r, r * 0.14, PI, TAU, 8, Color(INK, _show), r * 0.08, true)
	text(o + Vector2(w * 0.74, 36 * _s), "Gorogoro" if b.state != "sulk" else "He sulks!", 20, Color(PAPER, _show), 0, 6)


func _on_glass(at: Vector3) -> Vector2:
	var eye := G.cam.eye
	if eye.is_position_behind(at):
		return Vector2(-9999, 0)
	return eye.unproject_position(at) / get_viewport_rect().size * size


func _words_in_the_air() -> void:
	for w: Array in _words:
		var p := _on_glass(w[0])
		if p.x < -999.0:
			continue
		var k: float = w[4] / w[5]
		var grow := 1.0 + 0.7 * maxf(0.0, 1.0 - w[4] * 9.0)
		p += (w[6] as Vector2) * _s * (1.0 - pow(1.0 - k, 2.0))
		text(p, w[1], 40.0 * w[3] * grow, Color(w[2], (1.0 - smoothstep(0.6, 1.0, k)) * _show), 1, 9.0)


func _foe_bars() -> void:
	for f: Actor in G.game.foes:
		if f is Boss or not f.alive or f.hp >= f.max_hp:
			continue
		var p := _on_glass(f.global_position + Vector3(0, f.tall + 0.45, 0))
		if p.x < -999.0:
			continue
		var w := (54.0 if not f.heavy else 96.0) * _s
		var r := Rect2(p - Vector2(w * 0.5, 0), Vector2(w, 6 * _s))
		draw_rect(r.grow(2 * _s), Color(PAPER, 0.85 * _show))
		draw_rect(r, Color(INK, 0.85 * _show))
		draw_rect(Rect2(r.position, Vector2(w * f.hp / f.max_hp, r.size.y)), Color(BLUE if f.soaked > 0.0 else RED, _show))
	var t_: Actor = G.hero.locked if is_instance_valid(G.hero.locked) else null
	if t_ and t_.alive:
		var p := _on_glass(t_.middle())
		draw_arc(p, 22 * _s, _t, _t + TAU * 0.8, 24, Color(PAPER, 0.9 * _show), 3 * _s, true)


## One thing to learn at a time, and only until he has done it.
func _hints() -> void:
	var g: Game = G.game
	var h: Hero = G.hero
	var tip := ""
	if g.state in ["wave", "calm", "boss"] and (not G.automated or G.args.get("check", "") == "keys"):
		var n: Dictionary = g.hints
		if h.combo >= 5: n["cut"] = true
		if h.water >= 1.0 and h.guarding: n["open"] = true
		if h.shots.size() > 0: n["fire"] = true
		if not h.toss.is_empty() or h.act.get("name", "") == "spin": n["soak"] = true
		if h.gliding: n["glide"] = true
		if g.state == "wave" or g.state == "boss":
			if not n.has("cut"): tip = "Left button: cut. The fifth blow opens the red umbrella"
			elif not n.has("open"): tip = "Hold the right button: Sun opens and keeps everything off. Open it at the last moment: POP"
			elif not n.has("fire"): tip = "Sun catches the rain. Let go of the right button and Rain fires it"
			elif not n.has("soak"): tip = "Q spins, E throws Rain. Blue soaks them, then a red finish: RAINBOW"
		elif not n.has("glide") and g.wave > 0:
			tip = "Jump on any umbrella roof and hold Space: it throws you up, and you glide"
	if tip != "":
		var y := size.y - 168 * _s
		var w := font.get_string_size(tip, HORIZONTAL_ALIGNMENT_LEFT, -1, int(21 * _s)).x
		_slab(Rect2(size.x * 0.5 - w * 0.5 - 26 * _s, y - 27 * _s, w + 52 * _s, 40 * _s), Color(INK, 0.55 * _show))
		text(Vector2(size.x * 0.5, y), tip, 21, Color(PAPER, _show), 1)
	if _line_t < 3.6:
		var a := smoothstep(0.0, 0.3, _line_t) * (1.0 - smoothstep(3.0, 3.6, _line_t)) * _show
		text(Vector2(size.x * 0.5, size.y * 0.26), _line, 30, Color(PAPER, a), 1, 8)
	if h.combo >= 5:
		var k := clampf(h.combo_until - h.age, 0.0, 1.0)
		text(Vector2(size.x - 46 * _s, size.y * 0.36), str(h.combo), 58, Color(1, 0.96, 0.86, k * _show), 2, 9)
		text(Vector2(size.x - 46 * _s, size.y * 0.36 + 28 * _s), "in a row", 20, Color(1, 0.96, 0.86, k * _show), 2, 6)


func _big_words() -> void:
	var k: float = _banner.t
	var a := smoothstep(0.0, 0.35, k) * (1.0 - smoothstep(3.4, 4.2, k))
	var y := size.y * 0.22
	var push := (1.0 - smoothstep(0.0, 0.4, k)) * 40.0 * _s
	text(Vector2(size.x * 0.5 - push, y), _banner.a, 66, Color(_banner.c, a), 1, 14)
	text(Vector2(size.x * 0.5 + push, y + 42 * _s), _banner.b, 25, Color(PAPER, a), 1, 8)


# ---------------------------------------------------------------- pages
func _button(id: String, label: String, at: Vector2, w := 380.0) -> void:
	var r := Rect2(at, Vector2(w, 50) * _s)
	var on := _over == id
	_slab(r, Color(RED if on else INK, 0.95 if on else 0.72))
	text(r.position + Vector2(28, 33) * _s, label, 24, PAPER)
	_buttons.append([r, id])


func _veil(a := 0.42) -> void:
	draw_rect(Rect2(Vector2.ZERO, size), Color(0.07, 0.12, 0.20, a))


func _title() -> void:
	var o := Vector2(110, 0) * _s + Vector2(0, size.y * 0.34)
	draw_polygon([Vector2.ZERO, Vector2(size.x * 0.52, 0), Vector2(size.x * 0.52, size.y), Vector2(0, size.y)], [Color(0.05, 0.12, 0.24, 0.50), Color(0.05, 0.12, 0.24, 0.0), Color(0.05, 0.12, 0.24, 0.0), Color(0.05, 0.12, 0.24, 0.60)])
	text(o, "Sunshower", 104, PAPER, 0, 18)
	text(o + Vector2(6, 44) * _s, "Two umbrellas, one bad-tempered thunderstorm", 25, Color("ffe9b8"), 0, 7)
	var n := int(G.saved.storm)
	_button("play", "Into the rain" if n <= 1 else "Into storm %d" % n, o + Vector2(0, 100) * _s)
	_button("keys", "How to play", o + Vector2(0, 162) * _s)
	_button("settings", "Settings", o + Vector2(0, 224) * _s)
	_button("quit", "Leave", o + Vector2(0, 286) * _s)
	text(Vector2(110 * _s, size.y - 42 * _s), "First playable sketch", 17, Color(1, 1, 1, 0.75), 0, 5)


func _menu(head: String, list: Array) -> void:
	_veil()
	var o := Vector2(size.x * 0.5 - 190 * _s, size.y * 0.32)
	text(Vector2(size.x * 0.5, o.y), head, 60, PAPER, 1, 14)
	for k in list.size():
		_button(list[k][0], list[k][1], o + Vector2(0, 50 + 62 * k) * _s)


const KEYS := [
	["W A S D, mouse", "Move and look. Tab holds the view on one foe"],
	["Left button", "Cut, five in a row. The fifth opens Sun: a red finish. In the air: dive"],
	["Right button, held", "Sun opens and keeps blows off. Opened at the last moment: POP, it goes back"],
	["Right button, let go", "What Sun caught, Rain fires as a blade of water (the blue ring, 3 drops)"],
	["E", "Throw Rain: it hangs and spins. Jump on it. E again calls it back"],
	["Q", "Spin with both open: soaks everyone round you, and ends in sunlight"],
	["Space", "Jump, jump again, hold to glide. Every umbrella roof throws you up"],
	["Shift", "Dash. Through a blow at the last moment: time slows"],
	["R", "Sunshower, when the yellow bar is full"],
	["Soaked + red", "RAINBOW: a burst that hits everyone near"],
]


func _keys() -> void:
	_veil(0.66)
	var o := Vector2(size.x * 0.5 - 540 * _s, size.y * 0.15)
	text(o, "How to play", 52, PAPER, 0, 12)
	for k in KEYS.size():
		var y := 62 + 50 * k
		text(o + Vector2(0, y) * _s, KEYS[k][0], 23, Color("ffd27a"))
		text(o + Vector2(270, y) * _s, KEYS[k][1], 21, PAPER)
	_button("back", "Back", o + Vector2(0, 80 + 50 * KEYS.size()) * _s, 220)


const DIALS := [["mouse", "Mouse speed", 0.3, 2.5], ["sound", "Sounds", 0.0, 1.0], ["music", "Music", 0.0, 1.0], ["shake", "Shaking", 0.0, 1.0], ["fov", "Width of view", 50.0, 80.0], ["sharp", "Sharpness", 0.5, 1.0]]


func _settings() -> void:
	_veil(0.66)
	var o := Vector2(size.x * 0.5 - 360 * _s, size.y * 0.17)
	text(o, "Settings", 52, PAPER, 0, 12)
	for k in DIALS.size():
		var d: Array = DIALS[k]
		var y := 70 + 56 * k
		text(o + Vector2(0, y) * _s, d[1], 23, PAPER)
		var r := Rect2(o + Vector2(280, y - 16) * _s, Vector2(400, 16) * _s)
		var part: float = (G.settings[d[0]] - d[2]) / (d[3] - d[2])
		_slab(r, Color(PAPER, 0.25))
		_slab(Rect2(r.position, Vector2(maxf(r.size.x * part, 8 * _s), r.size.y)), RED)
		draw_circle(r.position + Vector2(r.size.x * part, r.size.y * 0.5), 14 * _s, PAPER, true, -1, true)
		_buttons.append([r.grow(16 * _s), "dial:%d" % k])
	var y := 70.0 + 56 * DIALS.size()
	_button("full", "Full screen: %s" % ("yes" if G.settings.full else "no"), o + Vector2(0, y) * _s, 330)
	_button("auto", "Less sharp when slow: %s" % ("yes" if G.settings.auto else "no"), o + Vector2(350, y) * _s, 360)
	_button("flip", "Mouse up looks: %s" % ("down" if G.settings.flip_y else "up"), o + Vector2(0, y + 62) * _s, 330)
	_button("back", "Back", o + Vector2(0, y + 124) * _s, 220)


# ---------------------------------------------------------------- pointing and pressing
func point(at: Vector2, down := false, held := false) -> void:
	_over = ""
	for b: Array in _buttons:
		if b[0].has_point(at):
			_over = b[1]
	if held and _drag != "":
		var d: Array = DIALS[int(_drag.get_slice(":", 1))]
		var x0 := size.x * 0.5 - 80 * _s
		G.settings[d[0]] = lerpf(d[2], d[3], clampf((at.x - x0) / (400 * _s), 0.0, 1.0))
	if down:
		_drag = _over if _over.begins_with("dial:") else ""
		if _over != "" and _drag == "":
			press(_over)


func release() -> void:
	if _drag != "":
		_drag = ""
		G.keep_settings()


func press(id: String) -> void:
	Snd.play("small_bell_01", Vector3.INF, -14.0, 1.4)
	match id:
		"play":
			_close()
			G.game.begin()
		"on", "stroll": _close()
		"again":
			_close()
			G.game.begin()
		"next":
			_close()
			G.game.begin(int(G.saved.storm))
		"rise":
			_close()
			G.game.again()
		"keys", "settings":
			_back = open
			open = id
		"back": open = _back
		"full":
			G.settings.full = not G.settings.full
			G.keep_settings()
		"auto":
			G.settings.auto = not G.settings.auto
			G.sharp_now = 1.0
			G.keep_settings()
		"flip":
			G.settings.flip_y = not G.settings.flip_y
			G.keep_settings()
		"quit": get_tree().quit()


func _close() -> void:
	open = ""
	G.game.paused = false
	G.cam.grab(true)


func menu() -> void:
	match open:
		"":
			if G.game.state != "title":
				open = "menu"
				G.game.paused = true
				G.cam.grab(false)
		"menu": _close()
		"won": _close()
		"keys", "settings": open = _back
