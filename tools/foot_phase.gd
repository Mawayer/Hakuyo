extends SceneTree
## Prints, for each locomotion clip, the fraction of the cycle where the LEFT foot is
## furthest forward. Used to line up walk and run so a blended jog keeps the feet in step.
## Run: godot --headless --path . -s tools/foot_phase.gd

func _init() -> void:
	_run.call_deferred()


func _run() -> void:
	await process_frame
	for who in ["hero", "monster"]:
		await _measure(who)
	quit()


func _measure(who: String) -> void:
	var scene: PackedScene = load("res://assets/characters/%s/%s.glb" % [who, who])
	var inst := scene.instantiate()
	root.add_child(inst)
	await process_frame
	var ap: AnimationPlayer = inst.find_children("*", "AnimationPlayer", true, false)[0]
	var sk: Skeleton3D = inst.find_children("*", "Skeleton3D", true, false)[0]
	var foot := sk.find_bone("LeftFoot")
	var rfoot := sk.find_bone("RightFoot")
	var hips := sk.find_bone("Hips")
	for clip in ["walk", "run", "run2", "run3"]:
		if not ap.has_animation(clip):
			continue
		var anim := ap.get_animation(clip)
		ap.play(clip)
		ap.speed_scale = 0.0
		var n := 96
		var best := -INF
		var best_u := 0.0
		var amp := 0.0
		for k in n:
			var u := float(k) / n
			ap.seek(u * anim.length, true)
			sk.force_update_all_bone_transforms()
			var lf := sk.get_bone_global_pose(foot).origin
			var rf := sk.get_bone_global_pose(rfoot).origin
			var d := lf.z - rf.z  # model faces +Z
			amp = maxf(amp, absf(d))
			if d > best:
				best = d
				best_u = u
		print("%s %s len %.3f  left foot forward at %.3f of cycle  stride %.2f" % [who, clip, anim.length, best_u, amp])
	inst.queue_free()
