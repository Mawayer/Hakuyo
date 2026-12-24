extends SceneTree
var s
func _initialize():run.call_deferred()
func tick():
 await process_frame
 await RenderingServer.frame_post_draw
func snap(tag):
 var pic=root.get_texture().get_image()
 pic.save_png("res://shots/"+tag+".png")
 pic.resize(640,360,Image.INTERPOLATE_LANCZOS)
 pic.save_png("res://cache/"+tag+".png")
func run():
 s=load("res://Living.tscn").instantiate()
 s.inspection=true
 root.add_child(s)
 await physics_frame
 await physics_frame
 var f=FileAccess.open("res://shots/views.csv",FileAccess.WRITE)
 f.store_line("tag,visible_group,draws,primitives")
 for i in 7:
  for w in ([0,1] if i in [0,2,3] else [0]):
   s.set_wave(w)
   s.jump(i)
   for j in 12:await tick()
   var n=0
   for key in s.actors:
    if key.begins_with("R"+str(i+1)+"/") and s.actors[key][1].is_visible_in_tree():n+=1
   var tag="R%d_%d"%[i+1,w+1]
   var calls=RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME)
   var tris=RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME)
   f.store_line("%s,%d,%d,%d"%[tag,n,calls,tris])
   snap(tag)
 s.bell_slam()
 var apex=false
 var impact=false
 var mx=0
 var md=0
 for j in 170:
  await tick()
  var t=s.slam.current_animation_position
  mx=maxi(mx,RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME))
  md=maxi(md,RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME))
  if not apex and t>=1.016:
   snap("Slam")
   print("warning at ",t," visible ",s.warning.visible)
   apex=true
  if not impact and t>=1.198:
   snap("Impact")
   print("impact at ",t," visible ",s.warning.visible)
   impact=true
 f.store_line("BellSlam,1,%d,%d"%[md,mx])
 f.close()
 print("returned ",s.slam.current_animation," ring ",s.warning.visible)
 quit(0 if apex and impact and s.slam.current_animation=="idle" and not s.warning.visible else 2)
