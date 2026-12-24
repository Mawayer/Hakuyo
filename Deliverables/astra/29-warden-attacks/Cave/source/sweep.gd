extends SceneTree
var s
var f
var maxima={}
func _initialize(): run.call_deferred()
func read_view(kind,r,w,p,warm):
 for j in (5 if warm else 1):
  await process_frame
  await RenderingServer.frame_post_draw
 var d=RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME)
 var t=RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME)
 var a=maxima.get(r,[0,0])
 maxima[r]=[maxi(a[0],d),maxi(a[1],t)]
 f.store_line("%s,R%d,%d,%.3f,%.3f,%.3f,%d,%d"%[kind,r+1,w+1,s.cam.size,p.x,p.z,d,t])
func run():
 s=load("res://Living.tscn").instantiate()
 s.inspection=true
 root.add_child(s)
 await physics_frame
 await physics_frame
 s.motion.play("walk")
 print("Viewport ",root.get_texture().get_size())
 for before in [false,true]:
  s.cast.visible=not before
  var tag="before" if before else "living"
  f=FileAccess.open("res://shots/"+tag+".csv",FileAccess.WRITE)
  f.store_line("test,room,group,zoom,x,z,draws,primitives")
  maxima.clear()
  for i in 7:
   var q=s.rooms[i]
   for wave in ([0,1] if i in [0,2,3] else [0]):
    s.set_wave(wave)
    for zoom in [9.4,8.272]:
     s.cam.size=zoom
     for x in range(0,int(q[3])+1,2):
      for z in range(0,int(q[4])+1,2):
       var p=Vector3(q[1]+clampf(x,.4,q[3]-.4)-q[3]*.5,0,q[2]+clampf(z,.4,q[4]-.4)-q[4]*.5)
       s.hero.position=p
       s.hero.rotation.y=PI
       s.shiori.position=p+Vector3(1.05 if x<q[3]*.5 else -1.05,0,2.56 if z<q[4]*.5 else -2.56)
       s.focus(p)
       await read_view("grid",i,wave,p,x==0 and z==0)
   f.flush()
   print(tag," grid R",i+1," ",maxima[i])
  s.set_wave(1)
  for zoom in [9.4,8.272]:
   s.cam.size=zoom
   var length=s.route.get_baked_length()
   for j in range(ceili(length*2)+1):
    var offset=minf(length,j*.5)
    var p=s.route.sample_baked(offset)
    var sp=s.route.sample_baked(maxf(0,offset-2.62))
    s.shiori.position=sp+Vector3(.89,0,0)
    s.hero.position=p
    s.focus(p)
    await read_view("road",s.room,1 if s.room in [0,2,3] else 0,p,j==0)
  print(tag," final ",maxima)
  f.close()
 quit()
