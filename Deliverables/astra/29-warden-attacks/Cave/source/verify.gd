extends SceneTree
func _initialize():check.call_deferred()
func check():
 var s=load("res://Living.tscn").instantiate()
 s.inspection=true
 root.add_child(s)
 s.set_process(false)
 s.jump(6)
 var lib=ResourceLoader.load(ProjectSettings.globalize_path("res://../optional/warden_attacks.res")) as AnimationLibrary
 assert(lib and lib.get_animation_list().size()==3)
 var ap=s.slam
 var was=ap.get_animation_library("")
 var sk=ap.get_node(ap.root_node)
 for id in [1,2,3]:
  var key=s.gesture.CLIPS[id]
  var a=lib.get_animation(key)
  assert(a and a.get_track_count()==22 and is_equal_approx(a.length,s.gesture.DURATION[id]/60.))
  assert(a.loop_mode==Animation.LOOP_NONE)
  for j in a.get_track_count():
   var path=a.track_get_path(j)
   var bone=sk.get_node(NodePath(str(path.get_concatenated_names()))) as Skeleton3D
   assert(bone and bone.find_bone(path.get_subname(0))>=0)
   assert(was.get_animation(key).find_track(path,a.track_get_type(j))>=0)
  s.perform(id)
  assert(ap.current_animation==key)
  ap.advance(s.gesture.HIT[id]/60.)
  s.update_warning()
  assert(s.gesture.visible)
  ap.advance(a.length-s.gesture.HIT[id]/60.+.035)
  ap.advance(.04)
  s.update_warning()
  assert(ap.current_animation=="idle" and not s.gesture.visible)
  print(key," OK, 22 bound tracks, contact and return to idle")
 s.bell_slam()
 assert(ap.current_animation=="bell_slam")
 print("PASS, Bell Slam still plays")
 quit()

