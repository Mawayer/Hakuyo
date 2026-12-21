extends SceneTree
func _initialize():go.call_deferred()
func go():
 var s=load("res://Study.tscn").instantiate()
 root.add_child(s)
 s.shot=true
 for i in 5:await process_frame
 for id in 4:
  for j in range(0,ceili(s.END[id])+1,2):
   if "--quick" in OS.get_cmdline_user_args() and j not in [4,8,16,32]:continue
   s.show_at(id,j)
   await process_frame
   await RenderingServer.frame_post_draw
   var image=root.get_texture().get_image()
   image.save_png("res://shots/%d-%03d.png"%[id,j])
  print("Rendered ",s.SET[id])
 quit()
