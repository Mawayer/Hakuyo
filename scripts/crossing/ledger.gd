extends CanvasLayer
## Ink, silk and brass. Everything uses the 1920 x 1080 design grid.
const INK := Color("101428")
const PAPER := Color("fff1d3")
const GOLD := Color("f5c276")
const RED := Color("ee5358")
const BLUE := Color("82dbf2")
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

func label(txt:String,x:float,y:float,size:int,c:Color=PAPER,font:Font=sans,align:=0,stroke:=0) -> void:
	var w := font.get_string_size(txt,HORIZONTAL_ALIGNMENT_LEFT,-1,size).x
	var p := Vector2(x-w*(align+1)*.5,y).round()
	if stroke>0: ink.draw_string_outline(font,p,txt,HORIZONTAL_ALIGNMENT_LEFT,-1,size,stroke,INK)
	ink.draw_string(font,p,txt,HORIZONTAL_ALIGNMENT_LEFT,-1,size,c)

func diamond(q: Vector2,w: float,h: float,c: Color) -> void:
	ink.draw_colored_polygon(PackedVector2Array([q+Vector2(-w,0),q+Vector2(0,-h),q+Vector2(w,0),q+Vector2(0,h)]),c)

func panel(x: float,y: float,w: float,h: float) -> void:
	var pts := PackedVector2Array()
	for pt in [Vector2(0,12),Vector2(12,0),Vector2(w-17,0),Vector2(w,17),Vector2(w,h-12),Vector2(w-12,h),Vector2(16,h),Vector2(0,h-16),Vector2(0,12)]:
		pts.append(Vector2(x,y)+pt)
	ink.draw_colored_polygon(pts.slice(0,-1),Color("101427f0"))
	ink.draw_polyline(pts,Color("b78a57"),2,true)
	ink.draw_line(Vector2(x+22,y+5),Vector2(x+w-26,y+5),Color("7c624c"),1)
	diamond(Vector2(x+7,y+7),4,4,GOLD)
	diamond(Vector2(x+w-7,y+h-7),4,4,GOLD)

func bar(x:float,y:float,w:float,h:float,frac:float,c:Color) -> void:
	ink.draw_rect(Rect2(x-2,y-2,w+4,h+4),Color("111020"))
	ink.draw_rect(Rect2(x,y,w,h),Color("403946"))
	var width:=w*clampf(frac,0.0,1.0)
	ink.draw_rect(Rect2(x,y,width,h),c)
	ink.draw_rect(Rect2(x,y,width,2),Color(PAPER,0.45))

func portrait(tex: Texture2D,x: float,y: float,size: float) -> void:
	ink.draw_rect(Rect2(x-2,y-2,size+4,size+4),GOLD)
	var side := minf(tex.get_width(),tex.get_height())
	ink.draw_texture_rect_region(tex,Rect2(x,y,size,size),Rect2((tex.get_width()-side)*.5,0,side,side))

func _paint() -> void:
	if frames < 5 and trial.stage==trial.Stage.WAIT:
		ink.draw_rect(Rect2(0,0,1920,1080),INK)
		label("H A K U Y Ō",960,523,64,PAPER,serif)
		label("T H E   U N W R I T T E N   C R O S S I N G",960,592,23,GOLD)
		return
	var s = trial
	var h: Hero = s.hero
	var m: Monster = s.foe
	var t: float = s.clock
	for i in 22:
		var q := Vector2(fposmod(i*137.3+t*(14+i%7)+sin(t+i)*17,1930),fposmod(i*359+t*(23+i%9),1090))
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
		var b:=project(m.global_position+Vector3.UP*1.38)
		var ward_top := project(h.global_position+Vector3.UP*1.58)
		if absf(ward_top.x-b.x)<123.0 and absf(ward_top.y-b.y)<190.0:
			b.y=minf(ward_top.y,b.y)
		if absf(b.x-960)<240 and b.y<214: b.x+=235 if b.x>960 else -235
		b.y=maxf(b.y,32.0)
		bar(b.x-83,b.y,166,9,m.hp/m.max_hp,Color("db7aef"))
		diamond(b+Vector2(-86,4),5,7,GOLD)
		diamond(b+Vector2(86,4),5,7,GOLD)
		if m.stunned>0: label("Stunned",b.x,b.y-10,23,GOLD,sans,0,6)
		elif m.state==Monster.State.WINDUP: label("RMB  Guard",b.x,b.y-10,23,BLUE,sans,0,6)
	if s.stage==s.Stage.WAIT:
		var q:=project(h.position)
		label("YOU",q.x,q.y+48,19,GOLD,sans,0,5)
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
	bar(181,113,278,8,h.guard_meter/h.guard_max,GOLD)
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
	if s.stage in [s.Stage.WAIT,s.Stage.HOME,s.Stage.FALLEN]:
		var intro: bool = s.stage==s.Stage.WAIT
		var lost: bool = s.stage==s.Stage.FALLEN
		panel(470,781,980,158)
		portrait(DRY if intro else QUIET,488,799,122)
		label("OLD HARU",640,824,20,GOLD,sans,-1)
		var line1: String = "“Three seals on my ledger. And no name on the cover.”"
		var line2: String = "Aim with the mouse. Hold LMB to strike or press Q at range."
		if lost:
			line1 = "“The ferry goes both ways, you know.”"
			line2 = "Press R to try again."
		elif not intro:
			line1 = "“Haru. Yes, that's me. But this entry is for you.”"
			line2 = "Your landing was recorded before you were born.     R   Replay"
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
		label(["Aim and press Q to send a Crescent","Guard a violet swipe, then press E to stun","H A — —     •     The name he writes each morning"][s.returned],960,912,24,PAPER,sans,0,6)
	panel(101,970,1718,78)
	var x:=145.0
	for pair in [["WASD","Move"],["LMB","Slash"],["RMB","Guard"],["SPACE","Roll"],["Q","Crescent"],["E","Counter"],["I","Gear"],["M","Sound" if not s.muted else "Muted"],["R","Retry"],["ESC","Pause"]]:
		var key:String = pair[0]
		var action:String = pair[1]
		var w:=sans.get_string_size(key,HORIZONTAL_ALIGNMENT_LEFT,-1,21).x+22.0
		var n:=sans.get_string_size(action,HORIZONTAL_ALIGNMENT_LEFT,-1,23).x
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
		ink.draw_rect(Rect2(x,990,w,38),Color("493349") if key=="Q" else Color("283043"))
		if key=="E" and ready>0.0 and h.counter_cd<=0.0:
			ink.draw_rect(Rect2(x-4,986,w+n+21,45),Color("9d5a21"))
		label(key,x+w*.5,1016,21,GOLD)
		label(action,x+w+11,1016,23,PAPER,sans,-1)
		if key in ["Q","SPACE","E"]: bar(x,1033,w+n+11,3,ready,Color("da93ff") if key=="Q" else GOLD if key=="E" else BLUE)
		x+=w+n+47
