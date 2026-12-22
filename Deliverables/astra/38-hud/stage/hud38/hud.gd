extends Control
## Hakuyō / Pack 38. 1920 × 1080 design space, canvas_items + keep.
## Data-only control. The project adapter or preview supplies snapshots.
signal chest_closed
signal panel_changed(open: bool)

const SHEET = preload("res://hud38/skills/atlas.png")
const SPENT = preload("res://hud38/skills/spent.png")
const ROLES = ["", "Wanderer", "Guardian", "Duelist"]
const NAMES = ["Thrust","Guard","Step Back","Shield Bash","Shieldquake","Breakthrough","Guardian’s Roar","Blade Combo","Dash","Leaping Slash","Crystal Flurry","Passing Cut","Blade Spiral","Quickening","Fist Combo","Roll"]
const KITS = [[],[14,15],[0,1,2,3,4,5,6],[7,8,9,10,11,12]]
const KEYS = ["LMB","RMB","MMB","Space","Q","E","R","LMB","RMB","Space","Q","E","R","","LMB","Space"]
const HINTS = ["Chain three pike thrusts.","Hold to block incoming strikes.","Hop back without turning.","Counter after a successful block.","Drive the shield into the ground.","Rush in and thrust three times.","Send a shockwave in all directions.","Cut right, left, then with both blades.","Roll using one of two charges.","Strike in the air and on landing.","Chain quick cuts into a heavy finish.","Rush in, then cut up and down.","Spin twice and strike nearby foes.","Raise attack speed for 30 seconds.","Finish two punches with an uppercut.","Roll in your movement direction."]
const PAPER = Color("fff2d5")
const GOLD = Color("edc083")
const MUTED = Color("d0bfad")
const DARK = Color("17141d")
const AQUA = Color("acddeb")
const STITCH = Color("916640")
const DIM = Color("92919b")
const SAGE = Color("d2dca5")
const ROSE = Color("ffab91")
const FILL = Color("251e26")
const ART = ["strap","panel","well","portrait","compass","shore","chest","coin","bell","ore","gem","lock","frostleaf","fists","roll"]
var art := {}
var frames := {}
var data := {}
var hover_id := ""
var font: Font
var heavy: FontVariation
var modal := ""
var page := 0
var prompt_id := -1
var pulse := 0.0
var _rects := {}
var _ghost := 1.0
var _linger := 0.0
var _old_hp := 1.0
var _old_role := -1
var _old_boss := ""
var _boss_ghost := 0.0
var _clock := 0
var _drops: Array = []
var _title := ""
var _sample := false

func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	font = theme.default_font
	heavy = font.duplicate() as FontVariation
	heavy.variation_opentype = {2003265652: 790.0}
	for id in ART:
		art[id] = load("res://hud38/art/" + id + ".png")
	for id in ["strap", "panel", "well"]:
		var style := StyleBoxTexture.new()
		style.texture = art[id]
		style.set_texture_margin_all(60 if id != "well" else 34)
		frames[id] = style
	_clock = Time.get_ticks_usec()

func set_snapshot(next: Dictionary) -> void:
	data = next
	var current := clampf(float(data.hp) / maxf(data.max_hp, 0.01), 0, 1)
	if _old_role != int(data.role):
		_ghost = current
		_old_hp = current
		_old_role = data.role
		prompt_id = -1
		page = 0
	if current < _old_hp:
		_linger = 0.24
	_ghost = maxf(current, _ghost)
	_old_hp = current
	var boss: Dictionary = data.get("boss", {})
	if str(boss.get("name","")) != _old_boss:
		_old_boss = str(boss.get("name",""))
		_boss_ghost = float(boss.get("fraction",0))
	_boss_ghost = maxf(_boss_ghost, float(boss.get("fraction",0)))
	var new_id := -1
	if data.role == 2 and float(data.get("block_window",0)) > 0:
		new_id = 3
	elif data.role != 1 and float(data.get("chain_window",0)) > 0:
		new_id = 4 if data.role == 2 else 10
	if new_id != prompt_id:
		prompt_id = new_id
		pulse = 1.0
	if data.hp <= 0 or data.get("hidden",false):
		prompt_id = -1
		if modal == "skills":
			close_panel()
	queue_redraw()

func _process(_dt: float) -> void:
	var now := Time.get_ticks_usec()
	var dt := clampf((now - _clock) * 0.000001,0.0,0.1)
	_clock = now
	if data.is_empty():
		return
	_linger = maxf(0.0,_linger-dt)
	var b: Dictionary = data.get("boss",{})
	if pulse > 0 or _ghost > _old_hp or _boss_ghost > float(b.get("fraction",0)):
		pulse = maxf(0,pulse - dt * 5)
		if _linger <= 0:
			_ghost = move_toward(_ghost,_old_hp,dt * 0.68)
		_boss_ghost = move_toward(_boss_ghost,float(b.get("fraction",0)),dt * 0.4)
		queue_redraw()

func _box(id: String,x: float,y: float,w: float,h: float,edge: float = 18.0) -> void:
	var style: StyleBoxTexture = frames[id]
	var sc := minf(edge,minf(w,h)*0.49) / style.get_texture_margin(SIDE_LEFT)
	draw_set_transform(Vector2(x,y),0,Vector2.ONE*sc)
	draw_style_box(style, Rect2(0,0,w/sc,h/sc))
	draw_set_transform(Vector2.ZERO)

func _pic(id: String,x: float,y: float,s: float,tint := Color.WHITE) -> void:
	if art.has(id):
		draw_texture_rect(art[id],Rect2(x,y,s,s),false,tint)

func _text(txt: String, x: float,y: float,sz: int = 22,c := PAPER,align: int = 0, bold: bool = false, stroke: int = 0, limit: float = 0.0) -> void:
	var f: Font = heavy if bold else font
	var wide := f.get_string_size(txt,HORIZONTAL_ALIGNMENT_LEFT,-1,sz).x
	if limit > 0 and wide > limit:
		sz = maxi(15,floori(sz*limit/wide))
		wide = f.get_string_size(txt,HORIZONTAL_ALIGNMENT_LEFT,-1,sz).x
		while wide > limit and txt.length() > 2:
			txt = txt.left(txt.length()-2) + "…"
			wide = f.get_string_size(txt,HORIZONTAL_ALIGNMENT_LEFT,-1,sz).x
	var at := Vector2(roundf(x-wide*align*0.5),roundf(y+(f.get_ascent(sz)-f.get_descent(sz))*0.5))
	if stroke:
		draw_string_outline(f,at,txt,HORIZONTAL_ALIGNMENT_LEFT,-1,sz,stroke,DARK)
	draw_string(f,at,txt,HORIZONTAL_ALIGNMENT_LEFT,-1,sz,c)

func _rect(x: float,y: float,w: float,h: float,c: Color) -> void:
	if w>0 and h>0:
		draw_rect(Rect2(x,y,w,h),c)

func _bar(x: float,y: float,w: float,h: float,value: float,c: Color,ghost: float = 0) -> void:
	_box("well",x-4,y-4,w+8,h+8,6)
	_rect(x,y,w,h,Color("1a151e"))
	_rect(x,y,w*clampf(ghost,0,1),h,Color("e5b681"))
	var n := w * clampf(value,0,1)
	_rect(x,y,n,h,c.darkened(.22))
	_rect(x,y+1,n,h*0.66,c)
	_rect(x,y,n,minf(3,h*.3),c.lightened(.42))
	_rect(x,y+h-2,n,1,Color(1,1,1,.23))
	if n>2 and h<17:
		_rect(x+n-2,y,2,h,PAPER)

func _tag(x: float,y: float,width: float,title: String,col := GOLD) -> void:
	_rect(x-width/2,y-14,width,28,DARK)
	draw_rect(Rect2(x-width/2,y-14,width,28),STITCH,false,1.5)
	_text(title,x,y,18,col,1,true,0,width-6)

func _vitals() -> void:
	var role: int = data.role
	var has_guard: bool = role == 2 and data.get("shield",true)
	var has_mp: bool = data.has("mp")
	var bottom := 154 if not has_guard else 183
	_box("panel",76,33,455,bottom-33,22)
	_pic("portrait",28,27,138)
	var lv := int(data.get("level",0))
	if lv>0:
		_tag(98,154,80,"Lv. %d" % lv)
	_text(ROLES[role],176,59,27,PAPER,0,true)
	if data.get("awakened",false):
		_text("Awakened",507,59,19,GOLD,2)
	var h := 24 if has_mp else 31
	_bar(176,82,330,h,_old_hp,Color("c7423f"),_ghost)
	_text("HP",184,82+h/2.0,18,PAPER,0,true,4)
	_text("%d / %d" % [ceili(data.hp),ceili(data.max_hp)],495,82+h/2.0,20,PAPER,2,true,4)
	if has_mp:
		_bar(176,115,330,21,float(data.mp)/maxf(1,data.mp_max),Color("3681b5"))
		_text("MP",184,125,17,PAPER,0,true,4)
		_text("%d / %d" % [floori(data.mp),roundi(data.mp_max)],495,125,18,PAPER,2,true,4)
	if has_guard:
		var broken: bool = data.get("broken",false)
		var v := float(data.guard)/maxf(1,data.guard_max)
		_bar(176,147,330,18,v,Color("d47739") if broken else Color("849ca5"))
		if broken:
			_rect(176+330*data.get("reblock",.3),143,3,26,PAPER)
		_text("BROKEN" if broken else "GUARD",184,155,16,PAPER,0,true,4)
		_text("%d%%" % roundi(100*v),495,155,17,PAPER,2,true,4)
	var y := maxi(181,bottom+12)
	if float(data.get("quick",0))>0:
		_box("strap",48,y,227,59,11)
		_icon(13,51,y+3,53)
		_text("Quickening",113,y+19,19,SAGE,0,true)
		_text("%ds" % ceili(data.quick),259,y+37,18,PAPER,2)
		_bar(114,y+39,85,6,float(data.quick)/30,SAGE)
	if float(data.get("burn",0))>0:
		_tag(372,y+26,142,"Burn  %.1fs" % data.burn,ROSE)
	if data.has("ally"):
		var ally: Dictionary = data.ally
		_box("strap",48,y+67,240,66,11)
		_text("Shiori",64,y+87,19,Color("acdcc4"),0,true)
		_text("Mend  %d%%" % roundi(100*ally.ready),270,y+87,16,PAPER,2)
		if ally.casting:
			_bar(65,y+108,204,8,ally.progress,Color("6fc6aa"))
		else:
			_text("Companion",65,y+112,16,MUTED)

func _icon(id: int,x: float,y: float,s: float,grey := false,tint := Color.WHITE) -> void:
	if id >= 14:
		_pic("fists" if id==14 else "roll",x,y,s,tint)
		return
	draw_texture_rect_region(SPENT if grey else SHEET,Rect2(x,y,s,s),Rect2((id%7)*256,floori(id/7.0)*256,256,256),tint)

func _key(id: int) -> String:
	return data.get("keys",{}).get(id,KEYS[id])

func _time(v: float) -> String:
	return str(ceili(v)) if v>=10 else "%.1f" % (ceilf(v*10)*0.1)

func _sweep(x: float,y: float,s: float,v: float) -> void:
	# Trace the perimeter of a square clockwise from noon.
	var frac := clampf(v,0,1)
	if frac <= 0:
		return
	var mid := Vector2(x+s/2,y+s/2)
	var points := PackedVector2Array([mid,mid+Vector2.UP*s*.5])
	for i in 4:
		var t := .125+i*.25
		if t >= frac:
			break
		var dir := Vector2.UP.rotated(TAU*t)
		points.append(mid+dir*s*.70710678)
	var end := Vector2.UP.rotated(frac*TAU)
	points.append(mid+end*(s*.5/maxf(absf(end.x),absf(end.y))))
	if frac >= .99999:
		_rect(x,y,s,s,Color("0b0c17b8"))
	else:
		draw_colored_polygon(points,Color("0b0c17b8"))
		draw_line(mid,points[-1],Color("fff2d591"),1.6,true)

func _slot(id: int,x: float,y: float,s: float,prompt := false) -> void:
	var cd: Array = data.get("cd",{}).get(id,[0.0,1.0])
	var wait := float(cd[0])
	var locked: bool = data.get("locks",{}).has(id)
	var low: bool = id==12 and data.get("mp",0)<data.get("spin_cost",9)
	var needs: bool = id==3 and float(data.get("block_window",0))<=0
	var faded := locked or wait>0 or low or needs
	_icon(id,x,y,s,faded,Color(.72,.72,.74) if faded else Color.WHITE)
	if locked:
		_pic("lock",x+s*.25,y+s*.22,s*.50)
	elif wait>0:
		_sweep(x+3,y+3,s-6,wait/maxf(.01,float(cd[1])))
		_text(_time(wait),x+s/2,y+s*.46,29,PAPER,1,true,7)
	elif low:
		_tag(x+s/2,y+s*.46,s-3,"Low MP",AQUA)
	elif needs:
		_tag(x+s/2,y+s*.46,s-7,"Block",MUTED)
	if id==8 and not locked:
		var count: int = data.get("roll_max",2)
		var bw := (s-10-(count-1)*5)/count
		for i in count:
			var progress := 1.0 if i<data.rolls else float(data.get("recharge",0)) if i==data.rolls else 0.0
			_bar(x+5+i*(bw+5),y-12,bw,6,progress,AQUA)
	if not prompt:
		var key := _key(id)
		_tag(x+s/2,y+s+4,clampf(21+key.length()*10,34,s),key,PAPER)

func _belt() -> void:
	var ids: Array = KITS[data.role]
	var width := 94*ids.size()+32
	var x := 960-width*.5
	_box("strap",x,904,width,124,23)
	for i in ids.size():
		var id: int = ids[i]
		var sx := x+23+i*94
		if id==prompt_id and not data.get("locks",{}).has(id) and float(data.get("cd",{}).get(id,[0])[0])<=0:
			_rect(sx-3,919,86,86,GOLD)
		_slot(id,sx,922,80)
	_pic("gem",x-11,953,25)
	_pic("gem",x+width-14,953,25)
	if data.has("xp") and data.get("xp_max",0)>0:
		var frac := clampf(float(data.xp)/data.xp_max,0,1)
		_box("well",549,1032,822,30,6)
		_bar(565,1040,535,13,frac,Color("bf8841"))
		for i in range(1,10):
			_rect(565+i*53.5,1040,2,13,DARK)
		_text("EXP   %s / %s" % [data.xp,data.xp_max],1231,1047,18,PAPER,1,true,0,235)
	if prompt_id>=0 and not data.get("locks",{}).has(prompt_id):
		var cd: Array = data.get("cd",{}).get(prompt_id,[0.0,1.0])
		var waiting := float(cd[0])>0
		var key := _key(prompt_id)
		var y := roundf(789+7*pulse*pulse)
		_box("panel",788,y,344,102,18)
		var s := 82+12*sin(PI*pulse)
		_slot(prompt_id,846-s/2,y+51-s/2,s,true)
		_tag(937,y+27,73,key,PAPER)
		_text("Cooldown" if waiting else "Follow-up",1000,y+27,19,MUTED if waiting else GOLD)
		_text(NAMES[prompt_id],904,y+58,24,PAPER,0,true,0,209)
		var fraction: float = data.get("block_window" if prompt_id==3 else "chain_window",0)
		_bar(904,y+78,203,5,fraction,MUTED if waiting else GOLD)
		_pic("gem",950,y+92,20)
	_tag(73,1026,40,"K")
	_text("Skills",105,1026,21,PAPER,0,true,5)
	_tag(208,1026,40,"H")
	_text("Controls",240,1026,21,PAPER,0,true,5)

func _world() -> void:
	var b: Dictionary = data.get("boss",{})
	if not b.is_empty():
		_box("panel",581,26,758,97,20)
		_pic("bell",605,32,48)
		_text(b.name,960,55,28,PAPER,1,true,0,588)
		_text("%d%%" % ceili(100*b.fraction),1307,55,21,GOLD,2,true)
		_bar(609,82,702,21,b.fraction,Color("ac3540"),_boss_ghost)
		var p := float(b.get("phase_at",.45))
		var x := 609+702*p
		_rect(x-3,77,6,32,DARK)
		_rect(x-1,77,2,32,GOLD)
		_pic("gem",x-12,68,24)
		_tag(x,127,65,"%d%%" % roundi(100*p))
	for enemy: Dictionary in data.get("enemies",[]):
		var pos: Vector2 = enemy.at
		if not Rect2(100,180,1720,665).has_point(pos):
			continue
		_text(enemy.label,pos.x,pos.y-18,18,PAPER,1,true,5,196)
		_bar(pos.x-65,pos.y,130,9,enemy.fraction,Color("cd5042"),enemy.get("ghost",0))
	for pop: Dictionary in data.get("hits",[]):
		_text(str(pop.amount),pop.at.x,pop.at.y,48 if pop.crit else 35,Color("ffd276") if pop.crit else Color.WHITE,1,true,8)
	var hits: int = data.get("combo",0)
	if hits>1:
		_text(str(hits),152,527,64,GOLD,2,true,9)
		_text("HITS",165,543,25,PAPER,0,true,6)
	if data.has("map"):
		var info: Dictionary = data.map
		_pic("compass",1658,31,222)
		if info.get("sample",false):
			_pic("shore",1658,31,222)
		elif info.get("texture") is Texture2D:
			draw_texture_rect(info.texture,Rect2(1684,57,170,170),false)
		_text("N",1769,39,20,PAPER,1,true,4)
		for dot: Vector2 in info.get("dots",[]):
			if dot.length()<.98:
				var at := Vector2(1769,142)+dot*80
				draw_circle(at,7,DARK)
				draw_circle(at,5,ROSE)
		draw_set_transform(Vector2(1769,142),info.get("angle",0.0))
		draw_colored_polygon(PackedVector2Array([Vector2(0,-17),Vector2(12,12),Vector2(0,8),Vector2(-12,12)]),DARK)
		draw_colored_polygon(PackedVector2Array([Vector2(0,-13),Vector2(9,9),Vector2(0,5),Vector2(-9,9)]),PAPER)
		draw_set_transform(Vector2.ZERO)
		_tag(1769,257,204,info.get("name",""),PAPER)

func _draw() -> void:
	if data.is_empty() or data.get("hidden",false):
		return
	_world()
	_vitals()
	if data.hp>0:
		_belt()
	if not modal.is_empty():
		_rect(0,0,1920,1080,Color("0c0d1ac9"))
		if modal=="skills":
			_book()
		elif modal=="help":
			_help()
		else:
			_chest()

func show_rewards(title: String, drops: Array, illustrative := false) -> void:
	# A read-only receipt. Never rolls loot, changes inventory or overwrites odds.
	_drops = drops.duplicate(true)
	_title = title
	_sample = illustrative
	page = 0
	_set_modal("rewards")

func _set_modal(which: String) -> void:
	modal = which
	hover_id = ""
	_rects.clear()
	mouse_filter = Control.MOUSE_FILTER_IGNORE if which.is_empty() else Control.MOUSE_FILTER_STOP
	queue_redraw()
	panel_changed.emit(not which.is_empty())

func close_panel() -> void:
	var was_chest := modal=="rewards"
	_set_modal("")
	if was_chest:
		chest_closed.emit()

func _unhandled_key_input(event: InputEvent) -> void:
	if data.is_empty() or not event is InputEventKey or not event.pressed or event.echo:
		return
	if event.physical_keycode==KEY_H and data.get("demo",false) and modal in ["","help"]:
		_set_modal("help" if modal.is_empty() else "")
	elif event.physical_keycode == KEY_K and modal!="rewards" and data.hp>0 and not data.get("hidden",false):
		_set_modal("skills" if modal.is_empty() else "")
	elif modal.is_empty():
		return
	elif event.physical_keycode in [KEY_ESCAPE, KEY_ENTER, KEY_KP_ENTER]:
		close_panel()
	elif modal=="rewards" and event.physical_keycode in [KEY_LEFT,KEY_RIGHT]:
		_page(1 if event.physical_keycode==KEY_RIGHT else -1)
	else:
		return
	get_viewport().set_input_as_handled()

func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseMotion:
		var found := ""
		for key: String in _rects:
			if _rects[key].has_point(event.position):
				found=key
		if found!=hover_id:
			hover_id=found
			queue_redraw()
	if event is InputEventMouseButton and event.pressed and event.button_index==MOUSE_BUTTON_LEFT:
		for key: String in _rects:
			if _rects[key].has_point(event.position):
				if key=="close":
					close_panel()
				else:
					_page(1 if key=="next" else -1)
				accept_event()
				return

func _page(step: int) -> void:
	page = clampi(page+step,0,maxi(0,ceili(_drops.size()/5.0)-1))
	queue_redraw()

func _button(id: String,txt: String,x: int,y: int,w: int) -> void:
	_rects[id] = Rect2(x,y,w,52)
	_box("strap",x,y,w,52,13)
	if id==hover_id:
		_rect(x+5,y+5,w-10,42,Color("e6bf7930"))
	_text(txt,x+w*.5,y+26,21,PAPER,1,true)

func _book() -> void:
	_rects.clear()
	var ids: Array = KITS[data.role]
	var h := 208 + ids.size()*91
	var y := (1080-h)*.5
	_box("panel",431,y,1058,h,42)
	_pic("portrait",483,y+25,85)
	_text(ROLES[data.role]+" skills",594,y+58,37,PAPER,0,true)
	_text(data.get("book_note",""),594,y+91,18,MUTED,0,false,0,580)
	_button("close","Close    K",1270,y+38,160)
	for i in ids.size():
		var id: int = ids[i]
		var a := y+128+91*i
		var lock: String = data.get("locks",{}).get(id,"")
		var off := not lock.is_empty()
		_rect(483,a,950,1,STITCH)
		if i%2==0:
			_rect(483,a+1,950,90,Color(1,1,1,.032))
		_icon(id,499,a+10,70,off,Color(.54,.54,.56) if off else Color.WHITE)
		if off:
			_pic("lock",514,a+24,40)
		_text(NAMES[id],598,a+30,24,DIM if off else PAPER,0,true)
		_text(HINTS[id],598,a+62,19,DIM if off else MUTED,0,false,0,469)
		if off:
			_text("Locked",1307,a+28,19,DIM,2,true)
			_text(lock,1307,a+58,19,GOLD,2,false,0,237)
		else:
			var cd: Array = data.get("cd",{}).get(id,[0,0])
			var note := String.num(float(cd[1]),2).trim_suffix(".00")+" s" if float(cd[1])>0 else ("Hold" if id==1 else "Basic")
			if id==12:
				note = str(data.get("spin_cost",9))+" MP   /   " + note
			_text(note,1307,a+44,21,AQUA if id==12 else MUTED,2,true)
		_tag(1371,a+45,82,_key(id),DIM if off else GOLD)
	_rect(483,y+h-80,950,1,STITCH)
	_text("Quickening    /    Attack speed up for 30 seconds",550,y+h-42,19,SAGE)
	_icon(13,492,y+h-65,46)

func _chest() -> void:
	_rects.clear()
	_box("panel",414,152,1092,776,43)
	_pic("chest",474,194,180)
	_text("Boss rewards",690,224,22,GOLD,0,true)
	_text(_title,688,277,42,PAPER,0,true,0,735)
	_text("Preview odds   /   Independent drops" if _sample else "Drop chances",690,333,20,MUTED)
	_rect(480,387,960,2,STITCH)
	_text("ITEM",571,414,18,GOLD,0,true)
	_text("CHANCE",1120,414,18,GOLD,2,true)
	_text("RESULT",1395,414,18,GOLD,2,true)
	if _drops.is_empty():
		_text("No drops recorded",960,570,25,MUTED,1)
	for i in mini(5,_drops.size()-page*5):
		var row: Dictionary = _drops[i+page*5]
		var y := 440+i*72
		var won: bool = row.get("won",false)
		_rect(480,y,960,70,Color("43332f") if won else Color("211e26"))
		_pic(row.get("icon","chest"),497,y+5,60)
		_text(str(row.item),572,y+35,23,PAPER,0,true,0,415)
		_text(str(row.get("odds","—")),1120,y+35,23,GOLD,2,true,0,120)
		_text(str(row.get("result","Received" if won else "Missed")),1395,y+35,21,SAGE if won else MUTED,2,false,0,242)
	if _drops.size()>5:
		_button("prev","Back",480,825,119)
		_button("next","Next",707,825,119)
		_text("%d / %d" % [page+1,ceili(_drops.size()/5.0)],653,852,18,MUTED,1)
	_button("close","Continue    Enter",1157,825,278)

func _help() -> void:
	_rects.clear()
	_box("panel",515,221,890,638,35)
	_text("Field controls",581,291,35,PAPER,0,true)
	_button("close","Close    H",1180,266,160)
	var lines := [
		["1    2    3","Wanderer, Guardian, Duelist"],
		["B    /    T","Boss encounter   /   Reward chest"],
		["K    /    L","Skills   /   Preview locked skills"],
		["LMB   × 3","Combo end"],
		["RMB   /   MMB","Block or roll   /   Step Back"],
		["Space   Q   E   R","Use the matching action on the belt"],
		["U   /   M   /   G","Quickening   /   Drain mana   /   Break guard"],
		["F   /   P","Follow-up prompt   /   Freeze timers"],
		["Esc","Close window or exit preview"]]
	for i in lines.size():
		var y := 370+i*52
		_rect(581,y-24,760,1,STITCH)
		_text(lines[i][0],592,y,21,GOLD,0,true)
		_text(lines[i][1],844,y,21,PAPER)
