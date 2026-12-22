extends Control
const TITLES = ["wanderer","guardian","duelist","boss","skills_guardian","skills_duelist","skills_wanderer","chest"]
const CD = {2:5.0,3:6.0,4:5.0,5:5.0,6:8.0,8:4.5,9:10.0,10:8.0,11:3.0,12:8.0,15:4.5}
const DROPS = [
	{"item":"Shrine coins × 120","icon":"coin","odds":"100%","won":true},
	{"item":"Iron ore × 3","icon":"ore","odds":"60%","won":true},
	{"item":"Warden’s bell","icon":"bell","odds":"25%"},
	{"item":"Frostleaf Twin Blades","icon":"frostleaf","odds":"8%"}]
@onready var ui = $CoastHUD
var art := {}
var selected := 1
var frame := {}
var capturing := false
var charge_time := 0.0
var pop_time := 0.0
var running := true
var last_role := 2

func _ready() -> void:
	for id in ["coast","warden","cult","guardian","duelist","wanderer"]:
		art[id] = load("res://preview/demo_"+id+".png")
	var args := OS.get_cmdline_user_args()
	capturing = "--capture" in args or "--checks" in args
	preset(1)
	if "--checks" in args:
		_checks.call_deferred()
	elif capturing:
		_capture.call_deferred()

func preset(i: int) -> void:
	selected = i
	if ui.modal!="":
		ui.close_panel()
	var role: int = [1,2,3,3,2,3,1,3][i]
	last_role = role
	var cds := {}
	for id: int in CD:
		cds[id] = [0.0,CD[id]]
	frame = {"demo":true,"role":role,"hp":83.0,"max_hp":100.0,"mp":24.0,"mp_max":30.0,"guard":68.0,"guard_max":100.0,"level":4,"xp":675,"xp_max":1000,"rolls":1,"roll_max":2,"recharge":.56,"cd":cds,"quick":0.0,"chain_window":0.0,"block_window":0.0,"locks":{},"combo":0,"map":{"name":"Dusk Coast","dots":[Vector2(.43,-.33),Vector2(.78,.24)],"angle":.91,"sample":true},"book_note":"Preview progression   /   Level 4"}
	frame.enemies = [{"label":"Tide Cultist","at":Vector2(1145,461),"fraction":.55,"ghost":.74},{"label":"Tide Caster","at":Vector2(1369,365),"fraction":.91}]
	charge_time = 2.0
	pop_time = 0.0
	if role==1:
		frame.level = 1
		frame.xp = 85
		frame.xp_max = 200
		frame.book_note = "Preview progression   /   Level 1"
		frame.combo = 3
		frame.cd[15][0] = 2.4
		frame.hits = [{"amount":14,"crit":false,"at":Vector2(1045,526)}]
	if role==2:
		frame.cd[5][0] = 3.2
		frame.cd[6][0] = 6.1
		frame.block_window = .74
		frame.quick = 24.0
		frame.combo = 6
		frame.hits = [{"amount":36,"crit":false,"at":Vector2(1036,538)},{"amount":72,"crit":true,"at":Vector2(1244,405)}]
	if role==3:
		frame.cd[9][0] = 4.1
		frame.cd[10][0] = .6
		frame.chain_window = .88
		frame.quick = 18.0
		frame.mp = 5.0
		frame.combo = 11
		frame.hits = [{"amount":24,"crit":false,"at":Vector2(1035,535)},{"amount":86,"crit":true,"at":Vector2(1245,405)}]
	if i==3 or i==7:
		frame.enemies = []
		frame.boss = {"name":"The Bell Warden","fraction":.62,"phase_at":.45}
		frame.map.name = "Tide Cave"
		frame.map.dots = [Vector2(.55,-.42)]
		frame.cd[10][0] = 0.0
		frame.cd[11][0] = 1.8
		frame.mp = 20.0
		frame.hp = 58.0
		frame.ally = {"ready":.82,"casting":true,"progress":.56}
		frame.hits = [{"amount":48,"crit":false,"at":Vector2(981,424)},{"amount":124,"crit":true,"at":Vector2(1328,340)}]
	if i in [4,5]:
		frame.locks = {5:"Reach level 5",6:"Defeat the Bell Warden"} if i==4 else {11:"Reach level 5",12:"Defeat the Bell Warden"}
	if i>=4:
		frame.chain_window = 0
		frame.block_window = 0
		frame.hits = []
		frame.combo = 0
	ui.set_snapshot(frame)
	if i in [4,5,6]:
		ui._set_modal("skills")
	if i==7:
		ui.show_rewards("The Bell Warden",DROPS,true)
	if capturing:
		ui.pulse = 0
		ui._ghost = ui._old_hp
	queue_redraw()

func _draw() -> void:
	draw_texture_rect(art.coast,Rect2(0,0,1920,1080),false)
	if frame.has("boss"):
		draw_rect(Rect2(0,0,1920,1080),Color("28234067"))
		draw_arc(Vector2(1160,653),277,0,TAU,90,Color("e0ab8644"),3,true)
		draw_texture_rect(art.warden,Rect2(935,270,465,418),false)
	else:
		draw_texture_rect(art.cult,Rect2(1291,387,156,140),false,Color("c3c2e2"))
		draw_texture_rect(art.cult,Rect2(1049,482,192,173),false)
	draw_texture_rect(art[["","wanderer","guardian","duelist"][last_role]],Rect2(745,509,268,241),false)

func _process(dt: float) -> void:
	if capturing or not running or ui.modal!="" or frame.is_empty():
		return
	for id: int in frame.cd:
		frame.cd[id][0] = maxf(0,frame.cd[id][0]-dt)
	frame.quick = maxf(0,frame.quick-dt)
	frame.chain_window = maxf(0,frame.chain_window-dt/.8)
	frame.block_window = maxf(0,frame.block_window-dt/3.0)
	frame.mp = minf(frame.mp_max,frame.mp+2*dt)
	if frame.rolls<2:
		charge_time = maxf(0,charge_time-dt)
		frame.recharge = 1-charge_time/4.5
		if charge_time<=0:
			frame.rolls += 1
			charge_time = 4.5
			frame.cd[8][0] = 0.0
	if frame.has("hits") and not frame.hits.is_empty():
		pop_time += dt
		for hit: Dictionary in frame.hits:
			hit.at.y -= 56*dt
		if pop_time>.85:
			frame.hits = []
	ui.set_snapshot(frame)

func _cast(id: int) -> void:
	if frame.locks.has(id) or (frame.cd.has(id) and frame.cd[id][0]>0):
		return
	if id==12:
		if frame.mp<9:
			return
		frame.mp -= 9
	if id==3 and frame.block_window<=0:
		return
	if id==8:
		if frame.rolls<=0:
			return
		if frame.rolls==2:
			charge_time=4.5
		frame.rolls-=1
		frame.cd[8][0]=charge_time if frame.rolls==0 else 0.0
	elif frame.cd.has(id):
		frame.cd[id][0]=frame.cd[id][1]
	if id in [0,7,14]:
		frame.combo+=1
	if id==1:
		frame.block_window=1.0
		frame.guard=maxf(0,frame.guard-10)
	elif id in [3,4,5,6,10,11,12] or (id in [0,7] and frame.combo%3==0):
		frame.block_window=0
		frame.chain_window=1.0 if id in [0,5,7,11] else 0.0
	ui.set_snapshot(frame)

func _unhandled_input(e: InputEvent) -> void:
	if capturing or ui.modal!="" or not e.is_pressed() or e.is_echo():
		return
	if e is InputEventKey:
		var key: int = e.physical_keycode
		if key>=KEY_1 and key<=KEY_3:
			preset(key-KEY_1)
		elif key==KEY_B:
			preset(3)
		elif key==KEY_T:
			ui.show_rewards("The Bell Warden",DROPS,true)
		elif key==KEY_U:
			frame.quick = 30
		elif key==KEY_P:
			running = not running
		elif key==KEY_L:
			preset([0,6,4,5][last_role])
		elif key==KEY_J:
			frame.hp=maxf(1,frame.hp-10)
		elif key==KEY_F:
			frame.chain_window=1.0
		elif key==KEY_M:
			frame.mp=0
		elif key==KEY_G and last_role==2:
			frame.broken=not frame.get("broken",false)
			frame.guard=9.0 if frame.broken else 85.0
		elif key==KEY_ESCAPE:
			get_tree().quit()
		elif key in [KEY_SPACE,KEY_Q,KEY_E,KEY_R]:
			var id: int = [[0],[15,-1,-1,-1],[3,4,5,6],[9,10,11,12]][last_role][[KEY_SPACE,KEY_Q,KEY_E,KEY_R].find(key)]
			if id>=0:
				_cast(id)
	elif e is InputEventMouseButton:
		if e.button_index==MOUSE_BUTTON_LEFT:
			_cast([0,14,0,7][last_role])
		if e.button_index==MOUSE_BUTTON_RIGHT and last_role!=1:
			_cast(1 if last_role==2 else 8)
		if e.button_index==MOUSE_BUTTON_MIDDLE and last_role==2:
			_cast(2)
	ui.set_snapshot(frame)

func _capture() -> void:
	# Capture the actual Control at each backing resolution independently of monitor size.
	var vp := SubViewport.new()
	vp.disable_3d = true
	vp.size = Vector2i(1920,1080)
	vp.size_2d_override = Vector2i(1920,1080)
	vp.size_2d_override_stretch = true
	vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	get_tree().root.add_child(vp)
	reparent(vp,false)
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	for n in TITLES.size()+3:
		var id := n if n<TITLES.size() else 2
		var res := Vector2i(1920,1080) if n<TITLES.size() else [Vector2i(1280,720),Vector2i(2560,1440),Vector2i(3840,2160)][n-TITLES.size()] as Vector2i
		vp.size = res
		preset(id)
		for t in 3:
			await RenderingServer.frame_post_draw
		var img := vp.get_texture().get_image()
		var filename: String = TITLES[id] if n<TITLES.size() else "duelist_%dp" % res.y
		var path := ProjectSettings.globalize_path("res://../mockups/"+filename+".png")
		if img.get_size()!=res or img.save_png(path)!=OK:
			push_error("Capture failed "+filename)
			get_tree().quit(1)
			return
		print("Captured ",filename," ",img.get_size())
	get_tree().quit()

func _checks() -> void:
	var ok := true
	for i in TITLES.size():
		preset(i)
		await get_tree().process_frame
		ok = ok and (ui.prompt_id==[ -1,3,10,10,-1,-1,-1,-1][i])
	preset(1)
	frame.cd[3][0]=1.0
	ui.set_snapshot(frame)
	ok = ok and ui.prompt_id==3
	_cast(3)
	ok = ok and frame.block_window>0
	frame.cd[3][0]=0
	_cast(3)
	ok = ok and ui.prompt_id==-1 and frame.cd[3][0]==6
	_cast(0)
	frame.combo=8
	_cast(0)
	ok = ok and ui.prompt_id==4
	preset(2)
	_cast(12)
	ok = ok and frame.mp==5 and frame.cd[12][0]==0
	_cast(8)
	ok = ok and frame.rolls==0 and frame.cd[8][0]>0
	frame.mp=16.0
	_cast(12)
	ok = ok and frame.mp==7 and frame.cd[12][0]==8
	_cast(11)
	ok = ok and ui.prompt_id==10
	ui.show_rewards("Preview",DROPS+DROPS,true)
	ui._page(1)
	ok = ok and ui.page==1
	ui.close_panel()
	ok = ok and ui.modal.is_empty() and ui.mouse_filter==Control.MOUSE_FILTER_IGNORE
	var fixture := preload("res://preview/fixture.gd").new()
	add_child(fixture)
	var bridge := preload("res://hud38/bridge.gd").new()
	var tuning := {"q_fast_entry_window":.8,"guard_reblock_frac":.35}
	bridge.update(ui,fixture,tuning,{"xp":42,"xp_max":100,"level":1})
	ok = ok and ui.prompt_id==3 and ui.data.cd[3][0]==1.2 and ui.data.xp==42
	fixture.role=3
	fixture.r_cd=3.8
	bridge.update(ui,fixture,tuning)
	ok = ok and ui.prompt_id==10 and ui.data.cd[12][1]==4 and ui.data.cd[8][0]==0
	fixture.rolls=0
	bridge.update(ui,fixture,tuning)
	ok = ok and ui.data.cd[8][0]==1.5
	ui.data.demo = true
	for code in [KEY_K,KEY_K,KEY_H,KEY_H]:
		var ev := InputEventKey.new()
		ev.physical_keycode=code
		ev.pressed=true
		var was: bool = ui.modal==""
		Input.parse_input_event(ev)
		await get_tree().process_frame
		await get_tree().process_frame
		ok = ok and (ui.modal!="")==was
		ev = ev.duplicate()
		ev.pressed=false
		Input.parse_input_event(ev)
		await get_tree().process_frame
	preset(2)
	frame.quick = 30.0
	frame.cd[10][0] = 0.5
	frame.chain_window = 1.0
	capturing=false
	_process(0.51)
	ok = ok and ui.prompt_id==10 and frame.cd[10][0]==0.0 and is_equal_approx(frame.quick,29.49)
	_process(.30)
	ok = ok and ui.prompt_id==-1 and frame.quick>29.0
	_process(1.2)
	ok = ok and frame.rolls==2
	_process(28.0)
	ok = ok and frame.quick==0
	preset(1)
	frame.cd[3][0] = 5
	_process(3.1)
	ok = ok and ui.prompt_id==-1 and frame.cd[3][0]>0
	capturing=true
	print("HUD 38 behavioral checks ", "PASS" if ok else "FAIL")
	get_tree().quit(0 if ok else 1)
