extends CanvasLayer
## Ink, silk and brass. Everything uses the 1920 x 1080 design grid.
## All HUD vector geometry (panels, borders, bars, embers, diamonds, keycaps) is packed into
## one ArrayMesh draw call per frame, and strings reuse cached TextLine buffers (zero per-frame
## HarfBuzz shaping) so the HUD stays lightweight on Intel UHD and inside PERF_BUDGET.md.
const INK := Color("101428")
const PAPER := Color("fff1d3")
const GOLD := Color("f5c276")
const RED := Color("ee5358")
const BLUE := Color("82dbf2")
const MUTED_INK := Color("c9bfa9")
const CALM = preload("res://assets/portraits/portrait_knight_calm.png")
const GUARDED = preload("res://assets/portraits/portrait_knight_guarded.png")
const DRY = preload("res://assets/portraits/portrait_haru_dry.png")
const QUIET = preload("res://assets/portraits/portrait_haru_quiet.png")
var trial
var ink := Node2D.new()
var serif := SystemFont.new()
var sans := SystemFont.new()
var scale_factor := 1.0
var frames := 0

var _mesh := ArrayMesh.new()
var _verts := PackedVector2Array()
var _cols := PackedColorArray()
var _pics: Array = []       # [Texture2D, Rect2, Rect2]
var _sans_out: Array = []   # [TextLine, Vector2, int]
var _sans_txt: Array = []   # [TextLine, Vector2, Color]
var _serif_out: Array = []
var _serif_txt: Array = []
var _tl_cache := {}

func _ready() -> void:
	layer = 8
	serif.font_names = ["Georgia","Cambria","Times New Roman"]
	sans.font_names = ["Segoe UI","Arial"]
	sans.font_weight = 600
	add_child(ink)
	ink.draw.connect(_paint)

func _process(_delta: float) -> void:
	scale_factor = get_viewport().get_visible_rect().size.x/1920.0
	ink.scale = Vector2.ONE*scale_factor
	frames += 1
	ink.queue_redraw()

func project(v: Vector3) -> Vector2:
	return trial.cam.unproject_position(v)/scale_factor

func _text_line(font: Font, txt: String, size: int) -> TextLine:
	var key := "%d|%d|%s" % [1 if font == serif else 0, size, txt]
	var cached = _tl_cache.get(key)
	if cached != null:
		return cached
	if _tl_cache.size() > 256:
		_tl_cache.clear()
	var tl := TextLine.new()
	tl.add_string(txt, font, size)
	_tl_cache[key] = tl
	return tl

func _tri(a: Vector2, b: Vector2, c: Vector2, col: Color) -> void:
	_verts.append(a); _verts.append(b); _verts.append(c)
	_cols.append(col); _cols.append(col); _cols.append(col)

func _q_rect(r: Rect2, c: Color) -> void:
	var p0 := r.position
	var p1 := Vector2(r.position.x + r.size.x, r.position.y)
	var p2 := r.position + r.size
	var p3 := Vector2(r.position.x, r.position.y + r.size.y)
	_tri(p0, p1, p2, c)
	_tri(p0, p2, p3, c)

func _q_poly(pts: PackedVector2Array, c: Color) -> void:
	var n := pts.size()
	if n < 3:
		return
	var origin := pts[0]
	for i in range(1, n - 1):
		_tri(origin, pts[i], pts[i + 1], c)

func _q_seg(a: Vector2, b: Vector2, w: float, c: Color) -> void:
	var d := b - a
	var len_sq := d.length_squared()
	if len_sq < 0.0001:
		return
	var perp := Vector2(-d.y, d.x) * (w * 0.5 / sqrt(len_sq))
	var p0 := a - perp
	var p1 := a + perp
	var p2 := b + perp
	var p3 := b - perp
	_tri(p0, p1, p2, c)
	_tri(p0, p2, p3, c)

func label(txt:String,x:float,y:float,size:int,c:Color=PAPER,font:Font=sans,align:=0,stroke:=0) -> void:
	var tl := _text_line(font, txt, size)
	var w := tl.get_line_width()
	var p := Vector2(x-w*(align+1)*.5, y - tl.get_line_ascent()).round()
	if font == serif:
		if stroke>0: _serif_out.append([tl, p, stroke])
		_serif_txt.append([tl, p, c])
	else:
		if stroke>0: _sans_out.append([tl, p, stroke])
		_sans_txt.append([tl, p, c])

func diamond(q: Vector2,w: float,h: float,c: Color) -> void:
	var l := q + Vector2(-w, 0)
	var t := q + Vector2(0, -h)
	var r := q + Vector2(w, 0)
	var b := q + Vector2(0, h)
	_tri(l, t, r, c)
	_tri(l, r, b, c)

func panel(x: float,y: float,w: float,h: float) -> void:
	var pts := PackedVector2Array([
		Vector2(x,y+12),Vector2(x+12,y),Vector2(x+w-17,y),Vector2(x+w,y+17),
		Vector2(x+w,y+h-12),Vector2(x+w-12,y+h),Vector2(x+16,y+h),Vector2(x,y+h-16)
	])
	_q_poly(pts, Color("101427f0"))
	var border := Color("b78a57")
	for i in pts.size():
		_q_seg(pts[i], pts[(i + 1) % pts.size()], 2.0, border)
	_q_seg(Vector2(x+22,y+5), Vector2(x+w-26,y+5), 1.0, Color("7c624c"))
	diamond(Vector2(x+7,y+7),4,4,GOLD)
	diamond(Vector2(x+w-7,y+h-7),4,4,GOLD)

func bar(x:float,y:float,w:float,h:float,frac:float,c:Color) -> void:
	_q_rect(Rect2(x-2,y-2,w+4,h+4),Color("111020"))
	_q_rect(Rect2(x,y,w,h),Color("403946"))
	var width:=w*clampf(frac,0.0,1.0)
	if width > 0.5:
		_q_rect(Rect2(x,y,width,h),c)
		_q_rect(Rect2(x,y,width,2),Color(PAPER,0.45))

func portrait(tex: Texture2D,x: float,y: float,size: float) -> void:
	_q_rect(Rect2(x-2,y-2,size+4,size+4),GOLD)
	var side := minf(tex.get_width(),tex.get_height())
	_pics.append([tex, Rect2(x,y,size,size), Rect2((tex.get_width()-side)*.5,0,side,side)])

func _flush() -> void:
	if not _verts.is_empty():
		_mesh.clear_surfaces()
		var arr := []
		arr.resize(Mesh.ARRAY_MAX)
		arr[Mesh.ARRAY_VERTEX] = _verts
		arr[Mesh.ARRAY_COLOR] = _cols
		_mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
		ink.draw_mesh(_mesh, null)
	for pic in _pics:
		ink.draw_texture_rect_region(pic[0], pic[1], pic[2])
	var ci := ink.get_canvas_item()
	for o in _sans_out:
		(o[0] as TextLine).draw_outline(ci, o[1], o[2], INK)
	for tx in _sans_txt:
		(tx[0] as TextLine).draw(ci, tx[1], tx[2])
	for o in _serif_out:
		(o[0] as TextLine).draw_outline(ci, o[1], o[2], INK)
	for tx in _serif_txt:
		(tx[0] as TextLine).draw(ci, tx[1], tx[2])
	_verts.clear()
	_cols.clear()
	_pics.clear()
	_sans_out.clear()
	_sans_txt.clear()
	_serif_out.clear()
	_serif_txt.clear()

func _paint() -> void:
	if frames < 5 and trial.stage==trial.Stage.WAIT:
		_q_rect(Rect2(0,0,1920,1080),INK)
		label("H A K U Y Ō",960,523,64,PAPER,serif)
		label("T H E   U N W R I T T E N   C R O S S I N G",960,592,23,GOLD)
		_flush()
		return
	var s = trial
	var h: Hero = s.hero
	var m: Monster = s.foe
	var t: float = s.clock
	for i in 14:
		var q := Vector2(fposmod(i*151.3+t*(14+i%7)+sin(t+i)*17,1930),fposmod(i*359+t*(23+i%9),1090))
		diamond(q,2.8,1.2+absf(sin(t+i))*4,GOLD if i%3==0 else Color("ec794bca"))
	if s.stage==s.Stage.LETTER:
		var p := project(s.seal)
		p.y += sin(t*4)*9-74
		diamond(p,32,48,INK)
		diamond(p,29,45,GOLD)
		diamond(p,26,40,Color("812939"))
		label(["H","A","RU"][s.returned],p.x,p.y+11,28 if s.returned==2 else 39,PAPER,serif)
		label("Walk here",p.x,p.y-57,23,PAPER,sans,0,6)
	elif s.stage==s.Stage.DUEL or s.stage==s.Stage.WAIT:
		var b:=project(m.global_position+Vector3.UP*1.42)
		var ward_top := project(h.global_position+Vector3.UP*1.68)
		if absf(ward_top.x-b.x)<155.0 and absf(ward_top.y-b.y)<210.0:
			b.y=minf(b.y, ward_top.y-54.0)
		if absf(b.x-960.0)<235.0 and b.y<218.0: b.x+=235.0 if b.x>=960.0 else -235.0
		b.y=maxf(b.y,44.0)
		bar(b.x-83,b.y,166,9,m.hp/m.max_hp,Color("db7aef"))
		diamond(b+Vector2(-86,4),5,7,GOLD)
		diamond(b+Vector2(86,4),5,7,GOLD)
		if m.stunned>0: label("Stunned",b.x,b.y-10,23,GOLD,sans,0,6)
		elif m.state==Monster.State.WINDUP: label("RMB  Guard" if h.has_shield_equipped() else "SPACE  Roll",b.x,b.y-10,23,BLUE,sans,0,6)
	if s.stage==s.Stage.DUEL and h.combo_count>1:
		label("%d   HIT" % h.combo_count,1798,460,32,GOLD,serif,0,6)
	# The weathered nameboard hangs below the gate.
	var plaque := project(Vector3(-4.25,0,-4.25))
	var py:=plaque.y-86
	panel(817,py-41,286,64)
	label(["—  —  —  —","H  —  —  —","H  A  —  —","H  A  R  U"][s.returned],960,py+3,33,GOLD if s.returned==3 else PAPER,serif)
	panel(40,34,441,137)
	portrait(GUARDED if h.in_combat() else CALM,56,50,104)
	label("The Ward",181,77,29,PAPER,serif,-1)
	label("%d / %d" % [ceil(h.hp),h.max_hp],459,75,21,PAPER,sans,1)
	bar(181,89,278,17,h.hp/h.max_hp,RED)
	if h.has_shield_equipped(): bar(181,113,278,8,h.guard_meter/h.guard_max,GOLD)  # no shield, no block (D103)
	label("MP",181,150,17,BLUE,sans,-1)
	bar(217,138,196,8,h.reserve.mp/Hero.MP_MAX,BLUE)
	label("%d"%floor(h.reserve.mp),459,150,19,BLUE,sans,1)
	panel(1416,34,464,137)
	label("THE UNWRITTEN CROSSING",1443,74,22,GOLD,sans,-1)
	var goal: String = ["Face the masked echo","Break the echo","Recover the gold seal","Ledger restored","The crossing is lost"][s.stage]
	label(goal,1443,117,31,PAPER,serif,-1)
	for i in 3:
		diamond(Vector2(1454+i*31,144),10,9,GOLD)
		if i>=s.returned: diamond(Vector2(1454+i*31,144),7,6,INK)
	label("%d / 3   seals"%s.returned,1852,151,20,PAPER,sans,1)
	label("I Gear  ·  M %s  ·  R Retry  ·  F3 Stats  ·  Esc Pause" % ("Muted" if s.muted else "Sound"), 1880, 198, 17, MUTED_INK, sans, 1, 4)
	if s.stage in [s.Stage.WAIT,s.Stage.HOME,s.Stage.FALLEN]:
		var intro: bool = s.stage==s.Stage.WAIT
		var lost: bool = s.stage==s.Stage.FALLEN
		panel(470,781,980,158)
		portrait(DRY if intro else QUIET,488,799,122)
		label("OLD HARU",640,824,20,GOLD,sans,-1)
		var line1: String = "“Three seals on my ledger. And no name on the cover.”"
		var line2: String = "Aim with the mouse. Hold LMB to strike, RMB to guard, or press Q." if h.has_shield_equipped() else "Aim with the mouse. Hold LMB to strike, or press Q."
		if lost:
			line1 = "“The ferry goes both ways, you know.”"
			line2 = "Press R to try again."
		elif not intro:
			line1 = "“Haru. Yes—that's the name I keep written down.”"
			line2 = "The court remembers the ferryman. (Standalone trial)     R   Replay"
		label(line1,640,869,28,PAPER,serif,-1)
		label(line2,640,910,22,BLUE,sans,-1)
	elif s.warning>0:
		panel(676,857,568,63)
		label("Red toll   /   Roll out of the circle",960,898,26,Color("ff9a89"))
	elif h.counter_window>0 and h.counter_cd<=0 and h.has_shield_equipped():
		panel(740,857,440,62)
		label("E    Shield Counter     %.1f" % h.counter_window,960,898,26,GOLD)
	elif s.note_left>0:
		label(s.note,960,910,29,GOLD,serif,0,6)
	elif s.stage==s.Stage.DUEL and s.age<3.8:
		label(["Aim and press Q to send a Crescent","Guard a violet swipe, then press E to stun" if h.has_shield_equipped() else "No shield: roll out of violet swipes","H A — —     •     The name he writes each morning"][s.returned],960,912,24,PAPER,sans,0,6)
	# Compact combat action bar (utility keys sit cleanly under the top-right goal card).
	var pairs := [["WASD","Move"],["LMB","Slash"],["RMB","Guard"],["SPACE","Roll"],["Q","Crescent"],["E","Counter"]]
	var gap := 48.0
	var total_w := -gap
	var slot_w: Array[float] = []
	var key_w: Array[float] = []
	for pair in pairs:
		var kw := _text_line(sans, pair[0], 21).get_line_width() + 22.0
		var nw := _text_line(sans, pair[1], 23).get_line_width()
		key_w.append(kw)
		slot_w.append(nw)
		total_w += kw + 11.0 + nw + gap
	var bar_w := total_w + 76.0
	var bar_x := 960.0 - bar_w * 0.5
	panel(bar_x, 974, bar_w, 72)
	var x := bar_x + 38.0
	for idx in pairs.size():
		var key: String = pairs[idx][0]
		var action: String = pairs[idx][1]
		var w := key_w[idx]
		var n := slot_w[idx]
		var ready := 1.0
		if key=="SPACE": ready=1.0-h.dash_cooldown_frac()
		if key=="E":
			ready=clampf(h.counter_window/1.5,0,1)
			if h.counter_cd>0: action="%.1f s"%h.counter_cd
			elif not h.has_shield_equipped(): action="No shield"
		if key=="Q":
			ready=minf(1.0-h.crescent_cd/Hero.CRESCENT_CD,h.reserve.mp/Hero.CRESCENT_COST)
			if not h.is_sword(): action="No sword"
			elif h.crescent_cd>0.0: action="%.1f s"%h.crescent_cd
			elif h.reserve.mp<Hero.CRESCENT_COST: action="Low MP"
		if key=="E" and ready>0.0 and h.counter_cd<=0.0:
			_q_rect(Rect2(x-4,988,w+n+21,44),Color("9d5a21"))
		_q_rect(Rect2(x,992,w,36),Color("493349") if key=="Q" else Color("283043"))
		label(key,x+w*.5,1017,21,GOLD)
		label(action,x+w+11,1017,23,MUTED_INK.darkened(0.35) if key=="RMB" and not h.has_shield_equipped() else PAPER,sans,-1)
		if key in ["Q","SPACE","E"]: bar(x,1033,w+n+11,3,ready,Color("da93ff") if key=="Q" else GOLD if key=="E" else BLUE)
		x+=w+11.0+n+gap
	_flush()
