extends Node
## Measures every attack clip and writes the results into config/assets.cfg
## (run:  run_game.bat -- --measure-hits). Added by Game for that argument.
##
## For each clip it steps the animation at 120 samples per second and follows the real
## hit shape (the hero's sword tip from the sword mesh, the monster's mitten from its
## hand bones), in the actor's own space (forward = -Z):
##   hit_start / hit_end   the cut: starting from the clip's reviewed impact frame, back
##                         while the tip moves at >= PRE_FRACTION of its speed around the
##                         impact, forward while >= POST_FRACTION (the follow-through
##                         still cuts), at most MAX_FOLLOW s past the impact. The blade
##                         can only hit inside this span, and only where it really is.
##   reach                 farthest horizontal distance of the tip in that span (m)
##   arc_deg / arc_center_deg   angular span the tip covers while it is out away from the
##                         body (>= 60% of reach), and its centre (0 = straight ahead,
##                         positive = to the actor's left). Drives the slash effect.
##   reach_angle_deg       direction of that farthest point (the monster turns it to the hero)
##   height                average height of the middle of the blade / hand
##   sweep                 +1 swings right-to-left, -1 left-to-right

const RATE := 120.0
const PRE_FRACTION := 0.4
const POST_FRACTION := 0.25
const MAX_FOLLOW := 0.3
## Every hero attack entry: sw_* (blade) and punch* (fist) in the hero's clips table.
func _hero_clips(hero: Hero) -> Array:
	var out := []
	var table: Dictionary = AssetConfig.get_value("hero", "clips", {})
	for k in table:
		if String(k).begins_with("sw_") or String(k).begins_with("punch"):
			out.append(StringName(k))
	return out


func _hero_segment(hero: Hero, logical: StringName) -> Callable:
	if String(logical).begins_with("punch"):
		var left := String(hero.visual.clip(logical).get("hand", "right")) == "left"
		return func() -> PackedVector3Array:
			var s := hero.visual.hand_segment(left)
			return PackedVector3Array([s[0], s[1]]) if not s.is_empty() else PackedVector3Array()
	return func() -> PackedVector3Array: return hero.visual.blade_world()

var _results := {}


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_run.call_deferred()


func _run() -> void:
	for i in 5:
		await get_tree().process_frame
	var hero := get_tree().get_first_node_in_group("hero") as Hero
	var monster := get_tree().get_first_node_in_group("enemy") as Monster
	if hero == null or monster == null or not hero.visual.has_anims():
		push_error("[measure] needs the real hero and monster models")
		get_tree().quit(1)
		return
	monster.passive = true
	# the Guardian with the full-size sword in place of the pike: the sword clips, the punches and
	# the shield are all there (the Duelist's twin blades are drawn smaller)
	hero.switch_class(Hero.Role.LANCER)
	hero.visual.set_weapon(&"prop_sword")
	for i in 3:
		await get_tree().process_frame
	if _arg("--idle-shots=") != "":
		await _idle_shots(hero, monster, _arg("--idle-shots="))
		get_tree().quit(0)
		return
	if _arg("--gait-cal") != "":
		await _gait_cal(hero, monster)
		get_tree().quit(0)
		return
	if _arg("--gait-check") != "":
		await _gait_check(hero)
		get_tree().quit(0)
		return
	if _arg("--block-shots=") != "":
		await _block_shots(hero, monster, _arg("--block-shots="))
		get_tree().quit(0)
		return
	if _arg("--pose-shots=") != "":
		await _pose_shots(hero, monster, _arg("--pose-shots="))
		get_tree().quit(0)
		return
	if _arg("--hand-shots=") != "":
		await _hand_shots(hero, monster, _arg("--hand-shots="))
		get_tree().quit(0)
		return
	if _arg("--review-clips=") != "":
		await _review_clips(hero, monster, _arg("--review-clips="), _arg("--review-dir="))
		get_tree().quit(0)
		return
	for c in _hero_clips(hero):
		_results[["hero", c]] = _measure(hero, hero.visual, c, _hero_segment(hero, c), 0.0)
	var hold: float = monster.visual.clip(&"attack").get("windup_hold", 0.2)
	var r := _measure(monster, monster.visual, &"attack",
			func() -> PackedVector3Array:
				var s := monster.visual.hand_segment()
				return PackedVector3Array([s[0], s[1]]) if not s.is_empty() else PackedVector3Array(),
			hold)
	_results[["monster", &"attack"]] = r
	_lancer_reach(hero)
	_duelist_cuts_measure(hero)
	_duelist_flurry_measure(hero)
	_guardian_roar_measure(hero)
	_class_attack_measure(hero)
	if _arg("--measure-shots=") != "":
		await _shots(hero, monster, _arg("--measure-shots="))
	if _arg("--measure-dump=") == "" or _arg("--measure-write") != "":
		_write_config()
	get_tree().quit(0)


## The Lancer's thrusts (knight_jab1-3) with its pike in the hand: how far the pike's tip
## reaches from the hero's centre inside each hit window (Hero.CLASS_CLIPS: impact -2 to +3
## frames). Printed only; the class "reach" for them is set in hero.gd (_class_clips).
func _lancer_reach(hero: Hero) -> void:
	var vis := hero.visual
	var ap := vis.anim_player
	vis.set_weapon(&"prop_pike")
	vis.tree.active = false
	ap.active = true
	hero.global_position = Vector3.ZERO
	hero.facing_yaw = 0.0
	hero.rotation.y = 0.0
	var inv := hero.global_transform.affine_inverse()
	for n in ["knight_jab1", "knight_jab2", "knight_jab3"]:
		if not ap.has_animation(n):
			continue
		var imp: float = float(Hero.CLASS_CLIPS[n][0])
		ap.play(n, 0.0)
		ap.speed_scale = 0.0
		var far := 0.0
		var lo := 99.0
		var f := imp - 2.0
		while f <= imp + 3.0 + 0.001:
			ap.seek(f / 60.0, true)
			var tip := inv * vis.blade_world()[1]
			far = maxf(far, Vector2(tip.x, tip.z).length())
			lo = minf(lo, tip.y)
			f += 0.5
		print("[measure] Lancer %s with the pike: tip reaches %.2f m (lowest %.2f m) in its hit window" % [n, far, lo])
	ap.speed_scale = 1.0
	ap.stop()
	ap.active = false
	vis.tree.active = true
	vis.set_weapon(&"prop_sword")


## The Duelist's basic cuts: where each cutting blade's tip is at the contact frame of Hero.CLASS_CLIPS,
## and the frame on which it reaches farthest forward. The two frames should agree to about 1.
func _duelist_cuts_measure(hero: Hero) -> void:
	hero.switch_class(Hero.Role.SWORDSMAN)
	var vis := hero.visual
	var ap := vis.anim_player
	vis.tree.active = false
	ap.active = true
	hero.global_position = Vector3.ZERO
	hero.facing_yaw = 0.0
	hero.rotation.y = 0.0
	var inv := hero.global_transform.affine_inverse()
	var entries := hero.combo_entries()
	for i in entries.size():
		var n := entries[i]
		if not ap.has_animation(n):
			push_warning("[measure] %s missing from hero AnimationPlayer" % n)
			continue
		var imp := float(Hero.CLASS_CLIPS[n][0])
		var hands := ["R"] if i == 0 else (["L"] if i == 1 else ["R", "L"])
		ap.play(n, 0.0)
		ap.speed_scale = 0.0
		for hand: String in hands:
			var best := -99.0
			var best_f := 0.0
			var at := Vector3.ZERO
			var f := 0.0
			while f <= float(Hero.CLASS_CLIPS[n][1]):
				ap.seek(f / 60.0, true)
				var seg := vis.blade_world() if hand == "R" else vis.left_blade()
				var tip := inv * seg[1]
				if -tip.z > best:
					best = -tip.z
					best_f = f
				if is_equal_approx(f, imp):
					at = tip
				f += 0.5
			print("[measure] Duelist cut %d (%s, %s blade): contact F%.0f, tip %.2f m out, %.2f m forward, y %.2f; farthest forward F%.1f (%.2f m)" % [
				i + 1, n, hand, imp, Vector2(at.x, at.z).length(), -at.z, at.y, best_f, best])
	ap.speed_scale = 1.0
	ap.stop()
	ap.active = false
	vis.tree.active = true
	hero.switch_class(Hero.Role.LANCER)
	vis.set_weapon(&"prop_sword")


## The Duelist's Crystal Flurry (twin_cross): verifies every hit frame in Hero.FLURRY_FRAMES
## against the baked clip and prints the active blade's reach, forward Z and height.
func _duelist_flurry_measure(hero: Hero) -> void:
	hero.switch_class(Hero.Role.SWORDSMAN)
	var vis := hero.visual
	var ap := vis.anim_player
	if not ap.has_animation("twin_cross"):
		push_warning("[measure] twin_cross missing from hero AnimationPlayer")
		return
	var anim := ap.get_animation("twin_cross")
	vis.tree.active = false
	ap.active = true
	hero.global_position = Vector3.ZERO
	hero.facing_yaw = 0.0
	hero.rotation.y = 0.0
	var inv := hero.global_transform.affine_inverse()
	ap.play("twin_cross", 0.0)
	ap.speed_scale = 0.0
	var summary := PackedStringArray()
	for i in Hero.FLURRY_FRAMES.size():
		var f: float = float(Hero.FLURRY_FRAMES[i])
		var t := f / 60.0
		ap.seek(t, true)
		var fan := i == Hero.FLURRY_FRAMES.size() - 1
		var r_seg := vis.blade_world()
		var l_seg := vis.left_blade()
		var r_tip := inv * r_seg[1] if r_seg.size() > 1 else Vector3.ZERO
		var l_tip := inv * l_seg[1] if l_seg.size() > 1 else Vector3.ZERO
		if fan:
			var r_reach := Vector2(r_tip.x, r_tip.z).length()
			var l_reach := Vector2(l_tip.x, l_tip.z).length()
			summary.append("F%.0f(FAN R%.2f/L%.2f z%.2f/%.2f)" % [f, r_reach, l_reach, -r_tip.z, -l_tip.z])
		else:
			var is_right := i % 2 == 0
			var tip := r_tip if is_right else l_tip
			var reach := Vector2(tip.x, tip.z).length()
			summary.append("F%.0f(%s %.2fm z%.2f y%.2f)" % [f, "R" if is_right else "L", reach, -tip.z, tip.y])
	print("[measure] Duelist twin_cross (%.2f s, %d hits): %s" % [anim.length, Hero.FLURRY_FRAMES.size(), "  ".join(summary)])
	ap.speed_scale = 1.0
	ap.stop()
	ap.active = false
	vis.tree.active = true
	hero.switch_class(Hero.Role.LANCER)
	vis.set_weapon(&"prop_sword")


## Guardian's Roar (knight_roar, 1.0 s, shout & taunt on F30): inspects key beats (F0, F17 plant,
## F13 shout, F15 crest, F33 return) against the baked clip (shield height + pike butt height).
func _guardian_roar_measure(hero: Hero) -> void:
	hero.switch_class(Hero.Role.LANCER)
	var vis := hero.visual
	var ap := vis.anim_player
	if not ap.has_animation("knight_roar"):
		push_warning("[measure] knight_roar missing from hero AnimationPlayer")
		return
	var anim := ap.get_animation("knight_roar")
	vis.set_weapon(&"prop_pike")
	vis.tree.active = false
	ap.active = true
	hero.global_position = Vector3.ZERO
	hero.facing_yaw = 0.0
	hero.rotation.y = 0.0
	ap.play("knight_roar", 0.0)
	ap.speed_scale = 0.0
	var summary := PackedStringArray()
	for f: float in [0.0, 17.0, 30.0, 33.0, 60.0]:
		ap.seek(f / 60.0, true)
		var sh := vis.shield_disc()
		var sh_y := float((sh[0] as Vector3).y) if not sh.is_empty() else 0.0
		var b := vis.blade_world()
		var tip_y := float(b[1].y) if b.size() > 1 else 0.0
		summary.append("F%.0f(shY=%.3fm tipY=%.3fm)" % [f, sh_y, tip_y])
	print("[measure] Guardian knight_roar (%.3f s, shout F30): %s" % [anim.length, "  ".join(summary)])
	ap.speed_scale = 1.0
	ap.stop()
	ap.active = false
	vis.tree.active = true
	vis.set_weapon(&"prop_sword")


## The C attacks. twin_leap: when the feet leave the floor and are back on it, and where the blades are
## then (Hero.LEAP_*). knight_bash: the frame each hand reaches farthest forward (Hero.BASH_*).
func _class_attack_measure(hero: Hero) -> void:
	var vis := hero.visual
	var ap := vis.anim_player
	var sk := vis.skeleton
	for clip: String in ["twin_leap", "knight_bash"]:
		if not ap.has_animation(clip):
			push_warning("[measure] %s missing from hero AnimationPlayer" % clip)
			continue
		hero.switch_class(Hero.Role.SWORDSMAN if clip == "twin_leap" else Hero.Role.LANCER)
		vis.set_weapon(&"prop_sword" if clip == "twin_leap" else &"prop_pike")
		vis.tree.active = false
		ap.active = true
		hero.global_position = Vector3.ZERO
		hero.facing_yaw = 0.0
		hero.rotation.y = 0.0
		ap.play(clip, 0.0)
		ap.speed_scale = 0.0
		var foot := func() -> float:
			var y := 9.0
			for n in ["LeftFoot", "RightFoot"]:
				y = minf(y, (sk.global_transform * sk.get_bone_global_pose(sk.find_bone(n))).origin.y)
			return y
		ap.seek(0.0, true)
		var ground: float = foot.call()
		var off := -1.0
		var down := -1.0
		var apex := 0.0
		var best := {"shield": [0.0, 0.0], "pike": [0.0, 0.0]}
		for i in roundi(ap.get_animation(clip).length * 120.0) + 1:
			var f := i * 0.5
			ap.seek(f / 60.0, true)
			var up: float = foot.call() - ground
			apex = maxf(apex, up)
			if up > 0.06 and off < 0.0: off = f
			if up > 0.06: down = f + 0.5
			if clip == "knight_bash":
				var disc := vis.shield_disc()
				if f <= 12.0 and -(disc[0] as Vector3).z > float(best.shield[0]) + 0.002: best.shield = [-(disc[0] as Vector3).z, f]
				var tip := -vis.blade_world()[1].z
				if f > 12.0 and tip > float(best.pike[0]) + 0.002: best.pike = [tip, f]
		if clip == "twin_leap":
			for f: float in [20.0, 22.0, 24.0, 26.0]:
				ap.seek(f / 60.0, true)
				var a := vis.blade_world()[1]
				var b := vis.left_blade()[1]
				print("[measure] Duelist twin_leap F%.0f%s: tips %.2f / %.2f m high, %.2f / %.2f m out" % [f, " (the slash hits)" if f == Hero.LEAP_CUT_FRAME else "", a.y, b.y, Vector2(a.x, a.z).length(), Vector2(b.x, b.z).length()])
			ap.seek(Hero.LEAP_LAND_FRAME / 60.0, true)
			var r := vis.blade_world()[1]
			var l := vis.left_blade()[1]
			print("[measure] Duelist twin_leap: feet off the floor F%.1f, back on it F%.1f, %.2f m up at most; the landing hits on F%.0f, tips then %.2f / %.2f m high, %.2f / %.2f m ahead" % [off, down, apex, Hero.LEAP_LAND_FRAME, r.y, l.y, -r.z, -l.z])
		else:
			ap.seek(Hero.BASH_SHIELD_FRAME / 60.0, true)
			var at_hit := -(vis.shield_disc()[0] as Vector3).z
			print("[measure] Guardian knight_bash: shield farthest F%.1f (%.3f m; %.3f m on its hit, F%.0f), pike's tip farthest F%.1f (%.2f m, hit F%.0f)" % [best.shield[1], best.shield[0], at_hit, Hero.BASH_SHIELD_FRAME, best.pike[1], best.pike[0], Hero.BASH_PIKE_FRAME])
		ap.speed_scale = 1.0
		ap.stop()
		ap.active = false
		vis.tree.active = true
	vis.set_weapon(&"prop_sword")


## Visual check: poses each clip across its hit window with the F2 view on and saves
## screenshots, so the measured blade / hand line can be compared with the drawn sword.
func _shots(hero: Hero, monster: Monster, dir: String) -> void:
	Game.debug_draw = true
	Game.debug_draw_changed.emit(true)
	Game.tuning.camera_ortho_size = 3.2  # close-up
	var jobs := []
	for c in _hero_clips(hero):
		jobs.append([hero, c, _hero_segment(hero, c)])
	jobs.append([monster, &"attack", func() -> PackedVector3Array:
		var s := monster.visual.hand_segment()
		return PackedVector3Array([s[0], s[1]])])
	for job in jobs:
		var actor: Node3D = job[0]
		var other: Node3D = monster if actor == hero else hero
		other.global_position = Vector3(30, 0, 30)
		actor.global_position = Vector3.ZERO
		actor.set("facing_yaw", deg_to_rad(-135.0))
		actor.rotation.y = deg_to_rad(-135.0)
		var vis: CharacterVisual = actor.visual
		var r: Dictionary = _results[["hero" if actor == hero else "monster", job[1]]]
		if actor == hero:
			vis.set_weapon_drawn(String(job[1]).begins_with("sw_"))
		var ap := vis.anim_player
		vis.tree.active = false
		ap.active = true
		ap.play(vis.clip(job[1]).clip, 0.0)
		ap.speed_scale = 0.0
		var sweep := PackedVector3Array()
		var k := 0
		var t: float = r.hit_start
		while t <= float(r.hit_end) + 0.0001:
			ap.seek(t, true)
			var seg: PackedVector3Array = job[2].call()
			sweep.append(seg[0])
			sweep.append(seg[1])
			t += 1.0 / 60.0
		actor.set("debug_sweep", sweep)
		# whole swing, every 0.05 s of clip time (file name = clip time in ms)
		var c := vis.clip(job[1])
		var t0: float = c.get("start", 0.0)
		var t1: float = minf(float(c.get("impact", 0.5)) + 0.45, ap.get_animation(c.clip).length)
		var times := []
		var tt := t0
		while tt <= t1:
			times.append(tt)
			tt += 0.05 if _arg("--measure-fine") == "" else 1.0 / 30.0
		for ft in times:
			ap.seek(ft, true)
			for w in 3:
				await get_tree().process_frame
			await RenderingServer.frame_post_draw
			var img := get_viewport().get_texture().get_image()
			var cx := img.get_width() / 2
			var cy := img.get_height() / 2 - 60
			img.get_region(Rect2i(cx - 360, cy - 330, 720, 720)).save_png(dir.path_join("%s_%s_%04d.png" % [actor.name, job[1], int(ft * 1000.0)]))
		ap.speed_scale = 1.0
		ap.stop()
		ap.active = false
		vis.tree.active = true


## Jog blend check: which foot is ahead at each 16th of the gait cycle, for walk-only,
## a jog blend and run-only. Matching rows = walk and run are phase-locked.
func _gait_check(hero: Hero) -> void:
	hero.set_physics_process(false)
	hero.set_process(false)
	var vis := hero.visual
	var sk := vis.skeleton
	var lf := sk.find_bone("LeftFoot")
	var rf := sk.find_bone("RightFoot")
	# Stride amplitude (max foot separation front-to-back) for walk, a 50/50 jog and run.
	# Feet in step: the jog lands near the average of the two. Out of step: it collapses.
	for clip in ["run", "run2", "run3"]:
		vis.set_loco_clip(2, clip)
		var amps := []
		for pos in [1.0, 1.5, 2.0]:
			vis.locomote(pos, 1.0, 0.0)
			for w in 10:
				await get_tree().process_frame
			var amp := 0.0
			var t0 := Time.get_ticks_usec()
			while (Time.get_ticks_usec() - t0) / 1_000_000.0 < vis.gait_cycle * 1.5:
				await get_tree().process_frame
				amp = maxf(amp, absf(sk.get_bone_global_pose(lf).origin.z - sk.get_bone_global_pose(rf).origin.z))
			amps.append(amp)
		var avg: float = (amps[0] + amps[2]) * 0.5
		print("[gait] walk+%-4s cycle %.3f  stride walk %.1f  jog %.1f  run %.1f   jog/avg %.0f%%" % [clip, vis.gait_cycle,
				amps[0], amps[1], amps[2], 100.0 * amps[1] / maxf(avg, 0.001)])


## Candidate review (--review-clips=a,b,c --review-dir=<dir>): for each raw animation,
## prints the sword tip's speed peaks (each a cut: time, speed, reach, direction) and
## saves a close-up frame every `--review-step` s (default 0.1) with the sword in hand.
func _review_clips(hero: Hero, monster: Monster, names: String, dir: String) -> void:
	monster.global_position = Vector3(30, 0, 30)
	monster.set_physics_process(false)
	monster.visible = false
	hero.set_physics_process(false)
	hero.set_process(false)
	var vis := hero.visual
	vis.set_weapon_drawn(true)
	for anim_name in names.split(","):  # the Lancer's clips are reviewed with its pike in the hand
		vis.set_weapon(&"prop_pike" if anim_name.begins_with("knight_") else &"prop_sword")
		break
	var ap := vis.anim_player
	var step := float(_arg("--review-step=")) if _arg("--review-step=") != "" else 0.1
	Game.tuning.camera_ortho_size = float(_arg("--review-zoom=")) if _arg("--review-zoom=") != "" else 3.0
	for anim_name in names.split(","):
		if not ap.has_animation(anim_name):
			print("[review] %s: not in model" % anim_name)
			continue
		vis.override_clip(&"_review", anim_name)
		var anim := ap.get_animation(anim_name)
		vis.tree.active = false
		ap.active = true
		hero.global_position = Vector3.ZERO
		hero.facing_yaw = 0.0
		hero.rotation.y = 0.0
		hero.reset_physics_interpolation()
		ap.play(anim_name, 0.0)
		ap.speed_scale = 0.0
		var inv := hero.global_transform.affine_inverse()
		var n := int(anim.length * RATE) + 1
		var tips := PackedVector3Array()
		for k in n:
			ap.seek(float(k) / RATE, true)
			var seg := vis.blade_world()
			tips.append(inv * seg[1] if seg.size() == 2 else Vector3.ZERO)
		var speed := PackedFloat32Array()
		speed.resize(n)
		for k in range(1, n):
			speed[k] = tips[k].distance_to(tips[k - 1]) * RATE
		if _arg("--review-csv=") != "":
			var f := FileAccess.open(_arg("--review-csv=").path_join("%s.csv" % anim_name), FileAccess.WRITE)
			f.store_line("t,x,y,z")
			for j in n:
				f.store_line("%.4f,%.4f,%.4f,%.4f" % [float(j) / RATE, tips[j].x, tips[j].y, tips[j].z])
			f.close()
		var sm := PackedFloat32Array()
		sm.resize(n)
		for k in n:
			var acc := 0.0
			var cnt := 0
			for j in range(maxi(k - 3, 0), mini(k + 4, n)):
				acc += speed[j]
				cnt += 1
			sm[k] = acc / cnt
		var top := 0.0
		for v in sm:
			top = maxf(top, v)
		var line := "[review] %-14s len %.2f s  peak %.1f m/s  cuts:" % [anim_name, anim.length, top]
		var k := 1
		while k < n - 1:
			# local maxima above 45% of the clip's top speed, at least 0.15 s apart
			if sm[k] >= top * 0.45 and sm[k] >= sm[k - 1] and sm[k] >= sm[k + 1]:
				var best := k
				for j in range(k, mini(k + int(0.15 * RATE), n)):
					if sm[j] > sm[best]:
						best = j
				var p := tips[best]
				var ang := rad_to_deg(atan2(-p.x, -p.z))
				var d := tips[mini(best + 3, n - 1)] - tips[maxi(best - 3, 0)]
				var dir_txt := "R>L" if Vector2(-d.z, -d.x).angle_to(Vector2(-p.z, -p.x)) < 0.0 else "L>R"
				if absf(d.y) > Vector2(d.x, d.z).length():
					dir_txt = "down" if d.y < 0.0 else "up"
				line += "  %.2fs %.1fm/s reach %.2f @%+.0f %s h%.2f" % [float(best) / RATE, sm[best],
						Vector2(p.x, p.z).length(), ang, dir_txt, p.y]
				k = best + int(0.15 * RATE)
				continue
			k += 1
		print(line)
		if dir != "":
			hero.facing_yaw = deg_to_rad(float(_arg("--review-yaw=")) if _arg("--review-yaw=") != "" else -135.0)
			hero.rotation.y = hero.facing_yaw
			hero.reset_physics_interpolation()
			var t := 0.0
			while t <= anim.length + 0.001:
				ap.seek(t, true)
				for w in 2:
					await get_tree().process_frame
				await RenderingServer.frame_post_draw
				var img := get_viewport().get_texture().get_image()
				var cx := img.get_width() / 2
				var cy := img.get_height() / 2 - 40
				var hh := mini(img.get_height(), int(560.0 * 2.2 / maxf(Game.tuning.camera_ortho_size, 0.5)))
				var ww := int(hh * 520.0 / 560.0)
				var r := Rect2i(cx - ww / 2, cy - int(hh * 0.62), ww, hh).intersection(Rect2i(Vector2i.ZERO, img.get_size()))
				if _arg("--review-full") != "":
					r = Rect2i(Vector2i.ZERO, img.get_size())
				img.get_region(r).save_png(dir.path_join("%s_%04d.png" % [anim_name, int(round(t * 1000.0))]))
				t += step
		ap.speed_scale = 1.0
		ap.stop()
		ap.active = false
		vis.tree.active = true


## F2 shots of the shield (--block-shots=<dir>): the monster's real swipe at a blocking
## hero facing it (blocked at the shield) and turned away (the hand reaches the body).
func _block_shots(hero: Hero, monster: Monster, dir: String) -> void:
	Game.debug_draw = true
	Game.debug_draw_changed.emit(true)
	Game.tuning.camera_ortho_size = 3.6
	Game.tuning.monster_windup_turn_deg = 0.0
	monster.passive = true
	for job in [["blocked", 0.0], ["hit_beside_shield", 100.0]]:
		TimeManager.clear_all()
		hero.hp = hero.max_hp
		hero._iframes = 0.0
		var rot := deg_to_rad(-45.0)  # the monster swipes toward screen-right
		hero.global_position = Vector3(0.3, 0, -1.0).rotated(Vector3.UP, rot)
		var face := (-hero.global_position).normalized().rotated(Vector3.UP, deg_to_rad(float(job[1])))
		hero.facing_yaw = Hero.yaw_of(face)
		hero.aim_override_on = true
		hero.aim_override = hero.global_position + face * 2.0
		hero.reset_physics_interpolation()
		monster.global_position = Vector3.ZERO
		monster.facing_yaw = rot
		monster.rotation.y = rot
		monster.reset_physics_interpolation()
		Input.action_press(&"block")
		hero._enter_block()
		for w in 30:
			await get_tree().physics_frame
		monster._set_state(Monster.State.WINDUP)
		var hits0 := monster.debug_hits.size()
		var block0 := hero.debug_block_ms
		for k in 3 * Engine.physics_ticks_per_second:
			await get_tree().physics_frame
			if monster.debug_hits.size() != hits0 or hero.debug_block_ms != block0:
				break
		for w in 2:
			await get_tree().process_frame
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png(dir.path_join("block_%s.png" % job[0]))
		print("[shots] %s: hero %s, blocked %s" % [job[0], Hero.State.keys()[hero.state], hero.debug_block_ms != block0])
		Input.action_release(&"block")
		for w in 120:
			await get_tree().physics_frame
		monster._set_state(Monster.State.IDLE)


## Close-ups for the sword / stance review (--pose-shots=<dir>): calm with the sword on
## the back (front and back views), the combat stance, the held block, and walking
## (calm and in combat). The back views show the buckler's outer face.
func _pose_shots(hero: Hero, monster: Monster, dir: String) -> void:
	monster.global_position = Vector3(30, 0, 30)
	monster.set_physics_process(false)
	monster.visible = false
	hero.set_physics_process(false)
	hero.set_process(false)
	hero.global_position = Vector3.ZERO
	Game.tuning.camera_ortho_size = float(_arg("--review-zoom=")) if _arg("--review-zoom=") != "" else 2.4
	var vis := hero.visual
	if _arg("--pose-weapon=") != "":  # e.g. prop_pike: the stance, back and block with the pike
		vis.set_weapon(StringName(_arg("--pose-weapon=")))
	if _arg("--pose-block=") != "":  # compare another block clip (e.g. the old block_guard)
		var bt: Dictionary = AssetConfig.get_value("hero", "block_clips", {})
		vis.override_clip(&"block", _arg("--pose-block="), bt.get(_arg("--pose-block="), {}))
	var jobs := [["calm_front", -135.0, false, &""], ["calm_back", 45.0, false, &""], ["calm_side", -45.0, false, &""],
			["combat_front", -135.0, true, &""], ["combat_side", -45.0, true, &""], ["combat_back", 45.0, true, &""],
			["block_front", -135.0, true, &"block"], ["block_side", -45.0, true, &"block"],
			["walk_front", -135.0, false, &"walk"], ["combat_walk_front", -135.0, true, &"walk"],
			["combat_walk_side", -45.0, true, &"walk"], ["combat_walk_back", 45.0, true, &"walk"],
			["guard_front", -135.0, false, &""], ["guard_side", -45.0, false, &""], ["guard_back", 45.0, false, &""],
			["guard_walk_front", -135.0, false, &"walk"]]
	for j in jobs:
		# guard_*: the unarmed set (bare fists, no buckler)
		var unarmed := String(j[0]).begins_with("guard")
		var armed := StringName(_arg("--pose-weapon=")) if _arg("--pose-weapon=") != "" else &"prop_sword"
		_hold_weapon(hero, unarmed, armed)
		hero.facing_yaw = deg_to_rad(float(j[1]))
		hero.rotation.y = hero.facing_yaw
		vis.set_weapon_drawn(j[2])
		vis.set_shield_shown(not unarmed)
		vis.set_combat_idle(j[2] or unarmed, true)
		if j[3] == &"":
			vis.locomote(0.0, 1.0, 0.0)
		elif j[3] == &"walk":  # mid-stride: the walk blend point, legs at normal speed
			vis.locomote(1.0, 1.0, 0.0)
		else:
			vis.play(j[3], 1.0, -1.0, 0.0)
		for w in 70:
			await get_tree().process_frame
			if j[3] == &"block":
				var hold: float = vis.clip(&"block").get("hold", 1.0)
				if vis.current_time() >= hold:
					vis.set_speed(0.0)
		print("[pose] %s clip %s t %.2f mix %.2f drawn %s" % [j[0], vis.current_clip(), vis.current_time(), vis.idle_mix(), vis.weapon_drawn])
		await RenderingServer.frame_post_draw
		var img := get_viewport().get_texture().get_image()
		var cx := img.get_width() / 2
		var cy := img.get_height() / 2 - 40
		img.get_region(Rect2i(cx - 300, cy - 380, 600, 640)).save_png(dir.path_join("pose_%s.png" % j[0]))
	_hold_weapon(hero, false)


## Close-ups of the hands (--hand-shots=<dir>): the sword grip and the left hand in the
## combat idle, the held block, a cut and the unarmed guard, each from four sides, with
## their own camera aimed at the right hand (--hand-zoom= metres across, default 0.45).
func _hand_shots(hero: Hero, monster: Monster, dir: String) -> void:
	monster.global_position = Vector3(30, 0, 30)
	monster.set_physics_process(false)
	monster.visible = false
	hero.set_physics_process(false)
	hero.set_process(false)
	hero.global_position = Vector3.ZERO
	hero.facing_yaw = 0.0
	hero.rotation.y = 0.0
	var vis := hero.visual
	var cam := Camera3D.new()
	cam.projection = Camera3D.PROJECTION_ORTHOGONAL
	cam.size = float(_arg("--hand-zoom=")) if _arg("--hand-zoom=") != "" else 0.45
	cam.near = 0.01
	cam.far = 10.0
	add_child(cam)
	cam.make_current()
	var jobs := [["combat_idle", &"", 0.0, "RightHand", "sword"], ["block", &"block", 0.12, "RightHand", "sword"],
			["cut1", &"sw_cut1", 0.2, "RightHand", "sword"], ["guard_right", &"", 0.0, "RightHand", "unarmed"],
			["guard_left", &"", 0.0, "LeftHand", "unarmed"], ["shield_hand", &"", 0.0, "LeftHand", "sword"]]
	for j in jobs:
		var sword: bool = j[4] == "sword"
		_hold_weapon(hero, not sword)
		vis.set_weapon_drawn(sword)
		vis.set_shield_shown(sword)
		vis.set_combat_idle(true, true)
		if j[1] == &"":
			vis.locomote(0.0, 0.0, 0.0)
		else:
			vis.play(j[1], 1.0, -1.0, 0.0)
		for w in 4:
			await get_tree().physics_frame
		if j[1] != &"":
			vis.set_speed(0.0)
			vis.seek_action(float(j[2]))
		for w in 3:
			await get_tree().physics_frame
		# aim at the middle of the closed hand (the sword's grip): 5.5 cm along the hand
		# bone and 3 cm to the palm side; views along the hand bone's own axes
		var hx := vis.skeleton.global_transform * vis.skeleton.get_bone_global_pose(vis.skeleton.find_bone(j[3]))
		var hb := hx.basis.orthonormalized()
		var palm := -1.0 if j[3] == "RightHand" else 1.0
		var at := hx * (Vector3(0.03 * palm, 0.055, 0.0) / hx.basis.get_scale().x)
		for side in [["back", hb.x * -palm, hb.y], ["palm", hb.x * palm, hb.y], ["tips", hb.y, hb.x],
				["thumb", hb.z, hb.y], ["pinky", -hb.z, hb.y], ["game", Vector3(0.6, 1.0, 0.6), Vector3.UP]]:
			cam.global_position = at + (side[1] as Vector3).normalized() * 0.3
			var up: Vector3 = side[2]
			if absf(up.normalized().dot((side[1] as Vector3).normalized())) > 0.95:
				up = Vector3.FORWARD
			cam.look_at(at, up)
			for w in 2:
				await get_tree().process_frame
			await RenderingServer.frame_post_draw
			var img := get_viewport().get_texture().get_image()
			var hh := img.get_height()
			img.get_region(Rect2i((img.get_width() - hh) / 2, 0, hh, hh)).save_png(dir.path_join("hand_%s_%s.png" % [j[0], side[0]]))
		print("[hand] %s done" % j[0])
	_hold_weapon(hero, false)
	cam.queue_free()


## Unarmed stances are the Wanderer's; the rest the Guardian's with `weapon` (see _run).
func _hold_weapon(hero: Hero, unarmed: bool, weapon := &"prop_sword") -> void:
	hero.switch_class(Hero.Role.FISTS if unarmed else Hero.Role.LANCER)
	if not unarmed:
		hero.visual.set_weapon(weapon)


## Close-ups of the hero standing in each idle clip (for comparing idles).
func _idle_shots(hero: Hero, monster: Monster, dir: String) -> void:
	monster.global_position = Vector3(30, 0, 30)
	hero.set_physics_process(false)
	hero.global_position = Vector3.ZERO
	hero.facing_yaw = deg_to_rad(-135.0)
	hero.rotation.y = hero.facing_yaw
	Game.tuning.camera_ortho_size = 2.6
	for clip in ["idle_combat", "idle_calm"]:
		hero.visual.set_loco_clip(0, clip)
		hero.visual.locomote(0.0, 1.0, 0.0)
		for w in 60:
			await get_tree().process_frame
		await RenderingServer.frame_post_draw
		var img := get_viewport().get_texture().get_image()
		var cx := img.get_width() / 2
		var cy := img.get_height() / 2 - 40
		img.get_region(Rect2i(cx - 300, cy - 380, 600, 640)).save_png(dir.path_join("idle_%s.png" % clip))


func _arg(prefix: String) -> String:
	for a in OS.get_cmdline_user_args():
		if a.begins_with(prefix):
			return a.substr(prefix.length()) if prefix.ends_with("=") else a
	return ""


## Steps one clip and returns its measured hit data.
func _measure(actor: Node3D, vis: CharacterVisual, logical: StringName, segment: Callable, search_from: float) -> Dictionary:
	var is_monster := actor is Monster
	var c := vis.clip(logical)
	var ap := vis.anim_player
	var anim := ap.get_animation(c.clip)
	# drive the AnimationPlayer directly while measuring (the tree is paused)
	vis.tree.active = false
	ap.active = true
	actor.global_position = Vector3.ZERO
	actor.set("facing_yaw", 0.0)
	actor.rotation.y = 0.0
	ap.play(c.clip, 0.0)
	ap.speed_scale = 0.0
	var inv := actor.global_transform.affine_inverse()
	var n := int(anim.length * RATE) + 1
	var tips := PackedVector3Array()
	var mids := PackedVector3Array()
	for k in n:
		ap.seek(float(k) / RATE, true)
		var seg: PackedVector3Array = segment.call()
		tips.append(inv * seg[1])
		mids.append(inv * (seg[0] + seg[1]) * 0.5)
	ap.speed_scale = 1.0
	ap.stop()
	ap.active = false
	vis.tree.active = true
	var dump := _arg("--measure-dump=")
	if dump != "":
		var f := FileAccess.open(dump.path_join("%s_%s.csv" % [actor.name, logical]), FileAccess.WRITE)
		f.store_line("t,tx,ty,tz,mx,my,mz,bx,by,bz")
		for k in n:
			var base := mids[k] * 2.0 - tips[k]
			f.store_line("%.4f,%.4f,%.4f,%.4f,%.4f,%.4f,%.4f,%.4f,%.4f,%.4f" % [float(k) / RATE, tips[k].x, tips[k].y, tips[k].z,
					mids[k].x, mids[k].y, mids[k].z, base.x, base.y, base.z])
		f.close()
	# tip speed per sample, smoothed over 5 samples (~0.04 s)
	var raw := PackedFloat32Array()
	raw.resize(n)
	for k in range(1, n):
		raw[k] = tips[k].distance_to(tips[k - 1]) * RATE
	var speed := PackedFloat32Array()
	speed.resize(n)
	for k in n:
		var acc := 0.0
		var cnt := 0
		for j in range(maxi(k - 2, 0), mini(k + 3, n)):
			acc += raw[j]
			cnt += 1
		speed[k] = acc / cnt
	var impact: float = c.get("impact", anim.length * 0.5)
	var ki := clampi(int(impact * RATE), 1, n - 1)
	var peak := 0.0
	for k in range(maxi(ki - int(0.08 * RATE), 0), mini(ki + int(0.08 * RATE) + 1, n)):
		peak = maxf(peak, speed[k])
	var first_k := int(maxf(search_from, c.get("start", 0.0)) * RATE)
	# a punch only strikes while the fist travels outward: its fast pull-back (wind-up,
	# often behind the body) and its recoil are not part of the blow
	var outward_only := String(logical).begins_with("punch")
	var radial := func(k: int) -> float: return Vector2(tips[k].x, tips[k].z).length()
	var a := ki
	while a > first_k and speed[a - 1] >= peak * PRE_FRACTION and (not outward_only or radial.call(a - 1) <= radial.call(a) + 0.002):
		a -= 1
	var b := ki
	var last_k := mini(int(minf(impact + MAX_FOLLOW, float(c.get("end", 99.0))) * RATE), n - 1)
	while b < last_k and speed[b + 1] >= peak * POST_FRACTION and (not outward_only or radial.call(b + 1) >= radial.call(b) - 0.002):
		b += 1
	var peak_k := ki
	# shape of the cut inside [a, b]
	var reach := 0.0
	var reach_k := a
	for k in range(a, b + 1):
		var hd := Vector2(tips[k].x, tips[k].z).length()
		if hd > reach:
			reach = hd
			reach_k = k
	var amin := INF
	var amax := -INF
	var h := 0.0
	var prev_ang := 0.0
	var started := false
	var turn := 0.0
	for k in range(a, b + 1):
		var p := tips[k]
		h += mids[k].y
		if Vector2(p.x, p.z).length() < reach * 0.6:
			continue
		var ang := rad_to_deg(atan2(-p.x, -p.z))
		if started:  # unwrap so a swing across "behind" stays continuous
			while ang - prev_ang > 180.0: ang -= 360.0
			while ang - prev_ang < -180.0: ang += 360.0
			turn += ang - prev_ang
		started = true
		prev_ang = ang
		amin = minf(amin, ang)
		amax = maxf(amax, ang)
	var sweep := 1.0 if turn >= 0.0 else -1.0
	var out := {
		"hit_start": snappedf(float(a) / RATE, 0.001),
		"hit_end": snappedf(float(b) / RATE, 0.001),
		"reach": snappedf(reach, 0.01),
		"arc_deg": snappedf(clampf(amax - amin, 10.0, 340.0), 0.1),
		"arc_center_deg": snappedf((amax + amin) * 0.5, 0.1),
		"reach_angle_deg": snappedf(rad_to_deg(atan2(-tips[reach_k].x, -tips[reach_k].z)), 0.1),
		"height": snappedf(h / float(b - a + 1), 0.01),
		"sweep": sweep,
	}
	if is_monster:
		out.merge(_lunge_path(c, tips, a, b), true)
	print("[measure] %-8s %-7s hit %.3f-%.3f s (impact %.2f)  tip %.1f m/s  reach %.2f m  arc %.0f deg centred %+.0f  height %.2f  %s" % [
		actor.name, logical, out.hit_start, out.hit_end, impact, speed[peak_k], out.reach, out.arc_deg,
		out.arc_center_deg, out.height, "right-to-left" if sweep > 0 else "left-to-right"])
	return out


## Monster: the hand path counted from where the attack starts, with the lunge added
## (the lunge carries the hand forward while it sweeps). Gives the real danger zone:
##   lunge_reach      farthest the hand gets from the start point (m)
##   lunge_arc_min/max  angular span of that path (deg, + = the monster's left)
##   reach_angle_deg  direction of the farthest point (the monster turns it to the hero)
func _lunge_path(c: Dictionary, tips: PackedVector3Array, a: int, b: int) -> Dictionary:
	var t := Game.tuning
	var hold: float = c.get("windup_hold", 0.2)
	var sp := clampf((float(c.get("impact", 0.33)) - hold) / maxf(t.monster_attack_active_start, 0.02), 0.2, 6.0)
	var best := -1.0
	var ang := 0.0
	var amin := INF
	var amax := -INF
	for k in range(a, b + 1):
		var st := (float(k) / RATE - hold) / sp  # seconds into the ATTACK state
		var lunge := t.monster_lunge_distance * clampf(st / maxf(t.monster_lunge_time, 0.01), 0.0, 1.0)
		var p := tips[k] + Vector3(0, 0, -lunge)
		var d := Vector2(p.x, p.z).length()
		var g := rad_to_deg(atan2(-p.x, -p.z))
		amin = minf(amin, g)
		amax = maxf(amax, g)
		if d > best:
			best = d
			ang = g
	print("[measure] Monster  swipe with lunge: hand reaches %.2f m at %+.0f deg, sweeps %+.0f to %+.0f deg" % [best, ang, amax, amin])
	return {"lunge_reach": snappedf(best, 0.01), "lunge_arc_min": snappedf(amin, 0.1),
			"lunge_arc_max": snappedf(amax, 0.1), "reach_angle_deg": snappedf(ang, 0.1)}


## Rewrites only the measured clip lines in assets.cfg, keeping every comment and line.
func _write_config() -> void:
	var path := ProjectSettings.globalize_path(AssetConfig.PATH)
	var f := FileAccess.open(path, FileAccess.READ)
	if f == null:
		push_error("[measure] cannot read %s" % path)
		return
	var lines := f.get_as_text().split("\n")
	f.close()
	var section := ""
	for i in lines.size():
		var line := lines[i]
		var st := line.strip_edges()
		if st.begins_with("[") and st.ends_with("]"):
			section = st.substr(1, st.length() - 2)
			continue
		for key in _results:
			if key[0] != section:
				continue
			var prefix := "\"%s\": {" % key[1]
			if not st.begins_with(prefix):
				continue
			var body := st.substr(st.find("{"))
			var trailing := body.ends_with(",")
			if trailing:
				body = body.substr(0, body.length() - 1)
			var d: Variant = JSON.parse_string(body)
			if typeof(d) != TYPE_DICTIONARY:
				push_warning("[measure] could not parse %s" % st)
				continue
			(d as Dictionary).merge(_results[key], true)
			lines[i] = "\"%s\": %s%s" % [key[1], JSON.stringify(d, "", false), "," if trailing else ""]
	var w := FileAccess.open(path, FileAccess.WRITE)
	w.store_string("\n".join(lines))
	w.close()
	AssetConfig.reload()
	print("[measure] wrote %d clips to %s" % [_results.size(), AssetConfig.PATH])


## `--measure-hits --gait-cal`: each walk / run clip played in place at rate 1. The planted
## foot's speed backward is the ground speed the clip's feet match at 1x (assets.cfg ref_speed).
func _gait_cal(hero: Hero, monster: Monster) -> void:
	monster.set_physics_process(false)
	hero.set_physics_process(false)
	hero.set_process(false)
	for spec in [[hero, 1.0, "hero walk"], [hero, 2.0, "hero run"], [hero, 1.6, "hero jog 1.6"],
			[monster, 1.0, "monster walk"], [monster, 2.0, "monster run"]]:
		var a: Node3D = spec[0]
		var v: CharacterVisual = a.visual
		v.locomote(float(spec[1]), 1.0, 0.0)
		for i in 60:
			await get_tree().physics_frame
		var samples := [[], []]
		var prev := [v.bone_world("LeftFoot"), v.bone_world("RightFoot")]
		for n in 360:
			await get_tree().physics_frame
			for k in 2:
				var p := v.bone_world("LeftFoot" if k == 0 else "RightFoot")
				samples[k].append([p.y - a.global_position.y,
						CombatMath.flat(p - prev[k]).length() * Engine.physics_ticks_per_second])
				prev[k] = p
		var out := ""
		for k in 2:
			var low := 9.0
			for sample in samples[k]:
				low = minf(low, sample[0])
			var total := 0.0
			var count := 0
			for sample in samples[k]:
				if sample[0] < low + 0.012:  # the foot is planted
					total += sample[1]
					count += 1
			out += "  %s %.2f m/s (%d samples)" % ["L" if k == 0 else "R", total / maxf(count, 1), count]
		print("[gait-cal] %-13s%s" % [spec[2], out])
