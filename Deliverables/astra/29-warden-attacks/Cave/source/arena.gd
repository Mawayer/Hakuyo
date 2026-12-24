extends SceneTree
var s
var csv
var o=Vector3(0,0,-1.8)
func _initialize():go.call_deferred()
func tick(n=1):
 for j in n:
  await process_frame
  await RenderingServer.frame_post_draw
func photo(tag):
 var im=root.get_texture().get_image()
 im.save_png("res://shots/"+tag+".png")
 im.resize(720,405,Image.INTERPOLATE_LANCZOS)
 im.save_png("res://cache/"+tag+".png")
func rec(pass_id,m,t,p):
 var d=RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME)
 var tris=RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME)
 csv.store_line("%s,%s,%.3f,%.2f,%.2f,%.3f,%d,%d"%[pass_id,m,t,p.x,p.z,s.cam.size,d,tris])
func sample(id,f):
 s.slam.play(s.gesture.CLIPS[id])
 s.slam.seek(f/60.,true)
 s.slam.pause()
 s.warden.position=o
 s.warden.rotation.y=0.
 s.warning.visible=(id==0 and f<79.2)
 s.warning.material_override.set_shader_parameter("phase",f/60.)
 s.gesture.visible=id!=0
 s.gesture.evaluate(id,f,s.warden,o,Vector3.BACK,Vector3(-4.8,0,-1),3.80,id!=0)
func go():
 s=load("res://Living.tscn").instantiate()
 s.inspection=true
 root.add_child(s)
 s.set_process(false)
 await tick(4)
 s.jump(6)
 s.hero.position=Vector3(.15,.012,3.25)
 s.shiori.position=Vector3(1.37,0,4.)
 print("Spawn ",s.warden.position," room ",s.rooms[6]," ring ",s.warning.mesh.size)
 var nearest=99.
 var source=""
 for node in s.cave.get_node("Boundary").get_children():
  if node.position.y<=0.:continue
  var v=(node.position-o).abs()-node.shape.size*.5
  var r=Vector2(maxf(0.,v.x),maxf(0.,v.z)).length()
  if r<nearest:
   nearest=r
   source=node.name
 print("Nearest solid ",source," ",nearest," m. South seal ",s.anchors.get_node("SouthSeal").position.z-o.z)
 var deco=INF
 for mi in s.cave.get_node("Scenery").get_children():
  if not mi is MeshInstance3D:continue
  var ar=mi.mesh.surface_get_arrays(0)
  var v=ar[Mesh.ARRAY_VERTEX]
  var indices=ar[Mesh.ARRAY_INDEX]
  for k in range(0,indices.size(),3):
   var a=v[indices[k]]
   if a.z>12 or a.z< -16 or absf(a.x)>16:continue
   var b=v[indices[k+1]]
   var c=v[indices[k+2]]
   if maxf(a.y,maxf(b.y,c.y))<.05:continue
   a.y=0
   b.y=0
   c.y=0
   for pair in [[a,b],[b,c],[c,a]]:
    deco=minf(deco,o.distance_to(Geometry3D.get_closest_point_to_segment(o,pair[0],pair[1])))
 print("Decorative geometry over 5 cm, closest projected edge ",deco)
 csv=FileAccess.open("res://results/arena.csv",FileAccess.WRITE)
 csv.store_line("pass,clip,frame,x,z,zoom,draws,primitives")
 s.focus(o)
 sample(0,69)
 s.cam.size=22.
 await tick(5)
 photo("platform")
 for zoom in [9.4,8.272]:
  s.cam.size=zoom
  for pass_id in ["scenery","full"]:
   var show=pass_id=="full"
   s.cast.visible=show
   s.hero.visible=show
   s.gesture.visible=false
   for i in 17:
    for j in 17:
     var p=Vector3(clampf(i-8.,-7.6,7.6),0,clampf(j-10.,-9.6,5.6))
     s.focus(p)
     s.hero.position=p+Vector3.UP*.012
     s.shiori.position=p.lerp(o,.25)+Vector3.RIGHT*.6
     await tick(3 if i+j==0 else 1)
     rec(pass_id,"bell_slam",69,p)
  s.hero.position=Vector3(.15,.012,3.25)
  s.shiori.position=Vector3(1.37,0,4.)
  for id in 4:
   var spot=Vector3(-1.65,0,-1.3) if id==3 else Vector3(0,0,.27)
   s.focus(spot)
   for f in range(ceili(s.gesture.DURATION[id])+1):
    sample(id,f)
    await tick(3 if f==0 else 1)
    rec("sequence",s.gesture.CLIPS[id],f,spot)
    if zoom>9. and f in [[69,72],[51,84],[54,73],[57,135]][id]:photo(s.gesture.CLIPS[id]+str(f))
   if zoom>9. and id>0:
    for f in [[0],[51,84],[54,73],[57,135]][id]:
     sample(id,f)
     s.gesture.hide()
     s.cam.size=3.9
     s.focus(s.warden.position)
     await tick(3)
     photo("detail"+str(id)+"-"+str(f))
    s.cam.size=zoom
 csv.close()
 print("Arena complete")
 quit()
