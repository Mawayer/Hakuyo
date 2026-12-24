extends SceneTree
var s
var out
var mx=0
var md=0
func _initialize():run.call_deferred()
func sample(test,j):
 await process_frame
 await RenderingServer.frame_post_draw
 var d=RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME)
 var t=RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME)
 var p=s.hero.position
 var sp=s.shiori.position
 md=maxi(md,d)
 mx=maxi(mx,t)
 out.store_line("%s,R%d,%d,%.4f,%.4f,%.4f,%.4f,%d,%d"%[test,s.room+1,j,p.x,p.z,sp.x,sp.z,d,t])
func run():
 s=load("res://Living.tscn").instantiate()
 root.add_child(s)
 s.inspection=true
 await physics_frame
 await physics_frame
 s.set_wave(1)
 var baseline="before" in OS.get_cmdline_user_args()
 s.cast.visible=not baseline
 out=FileAccess.open("res://shots/continuous_before.csv" if baseline else "res://shots/continuous.csv",FileAccess.WRITE)
 out.store_line("test,room,frame,x,z,follower_x,follower_z,draws,primitives")
 s.tour=1
 var n=0
 while s.tour>=0 and n<3500:
  s.drive(1./60.,Vector3.ZERO,false)
  await sample("walk",n)
  if not baseline and n in [174,830,1420,2380]:
   var image=root.get_texture().get_image()
   image.save_png("res://shots/tour%d.png"%n)
   image.resize(640,360,Image.INTERPOLATE_LANCZOS)
   image.save_png("res://cache/tour%d.png"%n)
  n+=1
 print("Tour frames ",n," end ",s.hero.position," peaks ",md," ",mx)
 var good=s.hero.position.distance_to(s.anchors.get_node("Exit").position)<.1
 s.place(Vector3(-1,0,32),Vector3(-2.05,0,34.56))
 for j in 240:await sample("hold",j)
 print("Including hold ",md," ",mx)
 out.close()
 quit(0 if good and mx<=120000 else 1)
