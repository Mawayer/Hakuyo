extends Node3D
const SET=["Combo","Crystal Flurry","Passing Cut","Blade Spiral","First cut","Return cut","Rising cut","Finisher","Quick Flurry","Early stop","E into Q"]
const END=[75.6,66.,44.,47.,19.2,18.,20.4,27.6,61.,34.,105.]
const R=Vector3(.70710678,0,-.70710678)
var actors=[]
var cam=Camera3D.new()
var mode=0
var f=0.
var paused=false
var speed=.5
var shot=false
var angle=0
var tight=true
var both=true
var info=[]
var foot
var title
var tick
var progress
var G=Color("80f4e5")
var anims=[]
func mat(color,lit=true):
 var m=StandardMaterial3D.new()
 m.albedo_color=Color(color)
 m.roughness=.9
 if not lit:m.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
 return m
func pad(p,r,h,c):
 var mi=MeshInstance3D.new()
 var mesh=CylinderMesh.new()
 mesh.top_radius=r
 mesh.bottom_radius=r
 mesh.height=h
 mesh.radial_segments=64
 mi.mesh=mesh
 mi.material_override=mat(c)
 add_child(mi)
 mi.position=p
func rect(x,y,w,h,color):
 var q=ColorRect.new()
 q.color=Color(color)
 q.position=Vector2(x,y)
 q.size=Vector2(w,h)
 add_child(q)
 return q
func label(x,y,w,strg,sz,color):
 var l=Label.new()
 l.position=Vector2(x,y)
 l.size=Vector2(w,32)
 l.text=strg
 l.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
 l.add_theme_font_size_override("font_size",sz)
 l.add_theme_color_override("font_color",Color(color))
 add_child(l)
 return l
func actor(i):
 var n=Node3D.new()
 add_child(n)
 var model=load("res://hero.glb").instantiate()
 n.add_child(model)
 model.rotation_degrees.y=180
 var sk=model.find_children("*","Skeleton3D",true,false)[0]
 var ap=model.find_children("*","AnimationPlayer",true,false)[0]
 var lib=load(["res://main.res","res://refined.res"][i])
 ap.add_animation_library("combat",lib)
 ap.callback_mode_process=AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_MANUAL
 var props=[]
 for side in ["Right","Left"]:
  var sword=load("res://sword.glb").instantiate()
  n.add_child(sword)
  props.append([sword,sk.find_bone(side+"Hand"),Transform3D(Basis.from_euler(Vector3(0,PI/2.,PI/2.)).scaled(Vector3.ONE*.496),Vector3(-.038 if side=="Right" else .0342,.055,-.025))])
 actors.append([n,ap,sk,props])
func _ready():
 var env=Environment.new()
 env.background_mode=Environment.BG_COLOR
 env.background_color=Color("1a2835")
 env.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR
 env.ambient_light_color=Color("f5f4ff")
 env.ambient_light_energy=.33
 cam.environment=env
 cam.projection=Camera3D.PROJECTION_ORTHOGONAL
 add_child(cam)
 cam.rotation_degrees=Vector3(-30,45,0)
 cam.position=cam.basis.z*12+Vector3.UP*.572
 for i in 2:
  var lamp=DirectionalLight3D.new()
  add_child(lamp)
  lamp.rotation_degrees=Vector3(-49,12,0) if i==0 else Vector3(-25,202,0)
  lamp.light_energy=.44 if i==0 else .32
  lamp.light_color=Color("ffeccf" if i==0 else "9ce5ff")
  lamp.shadow_enabled=i==0
  lamp.directional_shadow_max_distance=19.
 pad(Vector3.DOWN*.10,24.,.10,"263547")
 for i in 2:
  actor(i)
  var a=R*(i*2-1)*1.17
  pad(a-Vector3.UP*.052,1.114,.076,"536378" if i==0 else "358581")
  pad(a-Vector3.UP*.025,1.098,.05,"354356")
  pad(a-Vector3.UP*.005,.702,.013,"57657a")
  pad(a-Vector3.UP*.004,.694,.013,"38485c")
 rect(0,0,1080,52,"101c2a")
 title=label(0,9,1080,"",23,"fff2cc")
 rect(539,52,2,456,"485b6c")
 for i in 2:
  info.append(label(540*i,63,540,["MAIN   /   CURRENT","30   /   VARIATION"][i],18,["dce4eb","80f4e5"][i]))
 rect(0,508,1080,52,"101c2a")
 rect(0,507,1080,3,"394563")
 progress=rect(0,507,20,3,"80f4e5")
 foot=label(0,521,1080,"",16,"dce4eb")
 tick=label(899,11,158,"",17,"80f4e5")
 show_at(0,0.)
func ramp(u):
 var a=.12
 var x=clampf(u,0.,1.)
 if x<a:return x*x/(2.*a)/(1.-a)
 if x>1.-a:return 1.-(1.-x)*(1.-x)/(2.*a)/(1.-a)
 return (x-a*.5)/(1.-a)
func part(id,t):
 if id==0:
  if t<16:return ["cut1",t]
  if t<31:return ["cut2",t-16]
  if t<48:return ["cut3",t-31]
  return ["cut4",t-48]
 if id==2 or id==9 or id==10:
  var stop=13. if id==9 else 23.
  if t<stop:return ["rush",t]
  if id==10 and t>=44:return ["cross",t-39.]
  return ["impact",t-stop]
 if id==3:return ["spin",t]
 if id>=4 and id<8:return ["cut"+str(id-3),t]
 return ["cross",t+(5. if id==8 else 0.)]
func show_at(id,t):
 mode=id
 f=t
 var spec=part(id,t)
 var clip="combat/twin_"+spec[0]
 cam.size=2.44 if tight else 9.4
 for i in 2:
  var a=actors[i]
  var actor_root=a[0]
  var ap=a[1]
  var sk=a[2]
  var dir=[-73.,-135.,-45.,30.][angle]
  actor_root.rotation_degrees.y=dir
  var motion=0.
  if id in [2,9,10]:
   var u=ramp((minf(t,13. if id==9 else 23.)-7.)/16.)
   motion=(u-.5)*(.61 if tight else 3.6)
  actor_root.position=R*(i*2-1)*(1.17 if tight else 4.53)-actor_root.basis.z*motion
  if ap.current_animation!=clip:ap.play(clip,0.)
  ap.seek(minf(spec[1]/60.,ap.get_animation(clip).length),true)
  sk.force_update_all_bone_transforms()
  for entry in a[3]:
   entry[0].global_transform=(sk.global_transform*sk.get_bone_global_pose(entry[1])).orthonormalized()*entry[2]
 title.text=SET[id]+"     /     twin_"+spec[0]
 tick.text="F%02d   ·   %s×"%[roundi(spec[1]),str(speed)]
 progress.size.x=minf(t,END[id])/END[id]*1080.
 foot.text="1–4   Solo cuts       A   Chain       Q   Flurry       E   Passing Cut       R   Spiral       V   View       Space   Pause       ← →   Step"
 if shot:foot.text="HAKUYŌ      /      DUELIST                                  "+["Four linked cuts","Ten alternating cuts and fan","Run and planted slash","One full rotation","Right","Left","Right","Both","Skip five frames","Short approach","Quick follow-up"][id]
func _process(dt):
 if shot or paused:return
 var n=f+dt*60.*speed
 if n>=END[mode]+6:n=0
 show_at(mode,n)
func _unhandled_key_input(e):
 if not e.pressed or (e.echo and e.keycode not in [KEY_RIGHT,KEY_LEFT]):return
 var k=e.keycode
 var idx=[KEY_A,KEY_Q,KEY_E,KEY_R,KEY_1,KEY_2,KEY_3,KEY_4,KEY_F,KEY_T,KEY_Y].find(k)
 if idx>=0:
  paused=false
  show_at(idx,0)
  return
 match k:
  KEY_SPACE:paused=not paused
  KEY_RIGHT,KEY_LEFT:
   paused=true
   f=clampf(f+(1 if k==KEY_RIGHT else -1),0,END[mode])
  KEY_S:speed=.25 if speed==.5 else (1. if speed==.25 else .5)
  KEY_V:angle=(angle+1)%4
  KEY_Z:tight=not tight
  KEY_ESCAPE:get_tree().quit()
 show_at(mode,minf(END[mode],f))
