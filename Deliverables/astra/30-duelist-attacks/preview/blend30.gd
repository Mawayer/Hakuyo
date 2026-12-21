extends SceneTree
func _initialize():go.call_deferred()
func go():
 var s=load("res://Study.tscn").instantiate()
 root.add_child(s)
 s.shot=true
 s.angle=1
 s.show_at(5,15.)
 s.title.text="Cut 2   →   Cut 3     /     35 ms blend"
 s.info[0].text="FIRST PASS   /   170°"
 s.info[1].text="CORRECTED   /   36°"
 s.foot.text="Left forearm rotation change since the previous sample     •     120 Hz"
 for a in s.actors:
  var ap=a[1]
  ap.stop()
  ap.add_animation_library("test",load("res://first.res" if a==s.actors[0] else "res://refined.res"))
  ap.play("test/twin_cut2",0.)
  ap.seek(15./60.,true)
 var prev=[null,null]
 for k in 11:
  var line=""
  for i in 2:
   var a=s.actors[i]
   var ap=a[1]
   var sk=a[2]
   if k==1:ap.play("test/twin_cut3",.035)
   if k>0:ap.advance(1./120.)
   sk.force_update_all_bone_transforms()
   var q=sk.get_bone_pose_rotation(sk.find_bone("LeftForeArm"))
   line+="%.2f "%(0. if k==0 else rad_to_deg(q.angle_to(prev[i])))
   prev[i]=q
   for e in a[3]:e[0].global_transform=(sk.global_transform*sk.get_bone_global_pose(e[1])).orthonormalized()*e[2]
  s.tick.text="%d ms"%roundi(k*1000./120.)
  s.foot.text="Left forearm   /   angular step in degrees      "+line
  print(k," ",line)
  await process_frame
  await RenderingServer.frame_post_draw
  var im=root.get_texture().get_image()
  im.save_png("res://shots/blend%02d.png"%k)
 quit()
