extends "res://source/arena.gd"
func go():
 s=load("res://Living.tscn").instantiate()
 s.inspection=true
 root.add_child(s)
 s.set_process(false)
 await tick(4)
 s.jump(6)
 s.hero.position=Vector3(.15,.012,3.25)
 s.shiori.position=Vector3(1.37,0,4.)
 s.cam.size=7.95
 for id in [1,2,3]:
  s.focus([o,Vector3(0,0,-.04),Vector3(0,0,.27),Vector3(-1.65,0,-1.3)][id])
  for f in range(0,ceili(s.gesture.DURATION[id])+1,3):
   sample(id,f)
   await tick(3 if f==0 else 1)
   var im=root.get_texture().get_image()
   im.resize(800,450,Image.INTERPOLATE_LANCZOS)
   im.save_png("res://cache/reel-%d-%03d.png"%[id,f])
  print(s.gesture.CLIPS[id]," captured")
 quit()
