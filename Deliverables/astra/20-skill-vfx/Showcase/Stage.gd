extends Node3D
const BRUSH=preload("res://Brush.gd")
const ECHO=preload("res://Echo.gd")
const TITLES=["Thrust","Shieldquake","Breakthrough","Guardian's Roar","Guard break","Blade Combo","Crystal Flurry","Passing Cut","Blade Spiral","Bell Slam","Roar + Bell Slam","Spiral + Bell Slam"]
const LENGTH=[77.,53.,62.,33.,42.,68.,66.,44.,47.,152.,152.,152.]
const U=Vector3.UP
const R=Vector3(.70710678,0,-.70710678)
const V=Vector3(-.35355339,.8660254,-.35355339)
const N=Vector3(.6123724,.5,.6123724)
const C=Color("63edff")
const BLUE=Color("3895ff")
const G=Color("ffd175")
const HOT=Color("fff2be")
const S=Color("e4f7ff")
const RED=Color("ff3840")
const HOME=Vector3(-1,0,34)
var cave
var sk
var ap
var boss
var boss_ap
var actor
var forward
var axis
var props={}
var history={}
var beat=0.
var mode=0
var fast=false
var frozen=false
var testing=false
var show_fx=true
var detailed=true
var data=[]
var hero_fx=Node3D.new()
var boss_fx=Node3D.new()
var a=BRUSH.new()
var b=BRUSH.new()
var spirit=ECHO.new()
var red=BRUSH.new()
var sparks=BRUSH.new()
var phase_mesh
var hero_start=HOME
var boss_start=HOME
var current_skill=0
var rate=1.
var peak_view=false
var ground_hit=Vector3.ZERO
func _ready():
 cave=load("res://Living.tscn").instantiate()
 cave.inspection=true
 add_child(cave)
 cave.set_process(false)
 cave.set_physics_process(false)
 cave.set_process_unhandled_key_input(false)
 cave.set_wave(1)
 actor=cave.actors["Ward"][1]
 ap=cave.motion
 sk=actor.find_children("*","Skeleton3D",true,false)[0]
 boss=cave.warden
 boss_ap=cave.slam
 for key in cave.actors:
  var player=cave.actors[key][2]
  player.callback_mode_process=AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_MANUAL
 for id in ["moves","knight_aegis","knight_roar","duelist"]:
  ap.add_animation_library(id,load("res://Clips/"+id+".res"))
 add_child(hero_fx)
 add_child(boss_fx)
 for layer in [a,b,spirit]:hero_fx.add_child(layer)
 for layer in [red,sparks]:boss_fx.add_child(layer)
 phase_mesh=cave.warning
 phase_mesh.reparent(boss_fx)
 phase_mesh.material_override.shader=preload("res://Crimson.gdshader")
 for item in ["pike","kite_shield","left","right"]:
  var obj=load("res://props/"+("sword" if item in ["left","right"] else item)+".glb").instantiate()
  add_child(obj)
  props[item]=obj
  for m in obj.find_children("*","MeshInstance3D",true,false):
   var mat=ShaderMaterial.new()
   mat.shader=preload("res://Dusk.gdshader")
   mat.set_shader_parameter("pigment",m.mesh.surface_get_material(0).albedo_texture)
   m.material_override=mat
 change(0)
func title():
 if testing:return
 DisplayServer.window_set_title("Hakuyo / "+TITLES[mode]+(" fast entry" if fast and mode==6 else "")+"   |   1-0 play   Q/W stress   P peak   R replay   Z zoom   Space pause   Arrows step   S slow   F effects   E entry   Esc")
func orient(direction):
 forward=direction.normalized()
 axis=forward.cross(U).normalized()
 cave.hero.rotation.y=atan2(forward.x,forward.z)
func change(i):
 mode=i
 current_skill=[3,8][i-10] if i>=10 else i
 beat=0
 frozen=false
 history.clear()
 for key in cave.actors:
  var ch=cave.actors[key][1]
  if key=="Ward":ch.visible=i!=9
  elif ch==boss:ch.visible=i>=9
  else:ch.visible=i>=10 and (key=="Shiori" or key.begins_with("R5/"))
 cave.shiori.position=HOME+Vector3(1.97,0,3.48)
 cave.shiori.rotation.y=PI
 for k in props:props[k].visible=i!=9 and (current_skill in [5,6,7,8])==(k in ["left","right"])
 hero_start=HOME if i<10 else HOME+Vector3(-.9,0,1.78)
 if peak_view and i>=10:hero_start=Vector3(0,0,31)
 boss_start=HOME if i==9 else HOME+Vector3(.55,0,-1.60)
 boss.position=boss_start
 boss.rotation.y=0 if i==9 else -.4
 orient(Vector3(1.,0,-.05) if i<10 else boss_start-hero_start)
 zoom()
 title()
 draw_at(0.)
func zoom():
 cave.cam.size=9.4 if mode>=10 or not detailed else [3.1,4.3,4.7,8.,3.,3.35,3.3,4.7,4.35,6.4][mode]
 cave.focus(hero_start if mode>=10 and peak_view else HOME+U*(.46 if detailed and mode<10 else .0))
func motion(id,f):
 match id:
  0:
   if f<20:return ["moves/knight_jab1",f,0.]
   if f<39:return ["moves/knight_jab2",f-20,0.]
   return ["moves/knight_jab3",f-39,0.]
  1:return ["knight_aegis/knight_aegis",f,-.6+1.2*clampf((f-7)/21.,0,1)]
  2:
   if f<30:return ["moves/knight_rush",f,-1.8+3.6*ramp((f-8)/22.)]
   return ["moves/knight_impact",f-30,1.8]
  3:return ["knight_roar/knight_roar",f,0.]
  4:
   if f<12:return ["moves/shield_block",f+12.,0.]
   return ["hurt",(f-12.)*3.25,0.]
  5:
   if f<14:return ["duelist/twin_cut1",f,0.]
   if f<27:return ["duelist/twin_cut2",f-14,0.]
   if f<42:return ["duelist/twin_cut3",f-27,0.]
   return ["duelist/twin_cut4",f-42,0.]
  6:return ["duelist/twin_cross",f,0.]
  7:
   if f<23:return ["duelist/twin_rush",f,-1.8+3.6*ramp((f-7)/16.)]
   return ["duelist/twin_impact",f-23,1.8]
  8:return ["duelist/twin_spin",f,0.]
 return ["idle_free",0.,0.]
func ramp(u):
 u=clampf(u,0,1)
 if u<.12:return u*u/.2112
 if u>.88:return 1.-(1.-u)*(1.-u)/.2112
 return (u-.06)/.88
func seek(player,name,f):
 if player.current_animation!=name:player.play(name,0.)
 player.seek(clampf(f/60.,0.,player.current_animation_length-.00001),true)
func socket(left,duel):
 var bone=sk.find_bone("LeftHand" if left else "RightHand")
 var transform_hand=sk.global_transform*sk.get_bone_global_pose(bone)
 var shield=left and not duel
 var pos=Vector3(-.05,.02,0) if shield else Vector3(.0342 if left else -.038,.055,-.025)
 var rot=Vector3(0,-90,0) if shield else Vector3(0,90,90)
 var size=.46 if shield else (.496 if duel else 1.1)
 return transform_hand.orthonormalized()*Transform3D(Basis.from_euler(rot*PI/180.).scaled(Vector3.ONE*size),pos)
func sample(id,f):
 var m=motion(id,f)
 cave.hero.position=hero_start+forward*m[2]
 seek(ap,m[0],m[1])
 return [socket(false,id>=5),socket(true,id>=5),cave.hero.position]
func draw_at(t):
 var id=current_skill
 var f=t
 if mode>=10:f=t-(59. if id==3 else 44.)
 if mode==6 and fast:f+=5.
 for node in [a,b,spirit,red,sparks]:node.start()
 phase_mesh.hide()
 hero_fx.visible=show_fx
 boss_fx.visible=show_fx
 if id!=9:
  if id==1 and not history.has(31):
   history[31]=sample(1,31.)
   ground_hit=history[31][1]*Vector3(-.5,0,.06)
  data=[]
  var local=clampf(f,0.,LENGTH[id])
  for k in range(7,0,-1):
   var idx=maxi(int(floor(local))-k,0)
   if not history.has(idx):history[idx]=sample(id,idx)
   data.append(history[idx])
  data.append(sample(id,local))
  props["right" if id>=5 else "pike"].global_transform=data[-1][0]
  props["left" if id>=5 else "kite_shield"].global_transform=data[-1][1]
  if f>=0 and f<LENGTH[id]:draw_skill(id,f)
 if mode>=9:
  if t<151.2:
   seek(boss_ap,"bell_slam",t)
   warden_fx(t)
  else:seek(boss_ap,"idle",t-151.2)
 if mode>=10:
  for key in cave.actors:
   var item=cave.actors[key]
   if key=="Shiori" or key.begins_with("R5/"):
    var p=item[2]
    p.seek(fmod(t/60.+float(posmod(key.hash(),83))*.013,p.current_animation_length),true)
 for node in [a,b,spirit,red,sparks]:node.finish()
func _process(dt):
 if testing or frozen:return
 beat+=dt*60.*rate
 if beat>LENGTH[mode]+32:beat=0
 draw_at(beat)
func _unhandled_key_input(e):
 if testing or not e.pressed:return
 if e.echo and e.keycode not in [KEY_LEFT,KEY_RIGHT]:return
 if e.keycode>=KEY_1 and e.keycode<=KEY_9:change(e.keycode-KEY_1)
 match e.keycode:
  KEY_0:change(9)
  KEY_P:
   peak_view=not peak_view
   change(10 if mode<10 else mode)
  KEY_Q:change(10)
  KEY_W:change(11)
  KEY_SPACE:frozen=not frozen
  KEY_F:show_fx=not show_fx
  KEY_S:rate=.25 if rate==1 else 1.
  KEY_E:
   fast=not fast
   change(6)
  KEY_R:change(mode)
  KEY_Z:
   detailed=not detailed
   zoom()
  KEY_LEFT,KEY_RIGHT:
   frozen=true
   beat=clampf(floor(beat)+(-1 if e.keycode==KEY_LEFT else 1),0,LENGTH[mode])
  KEY_ESCAPE:get_tree().quit()
 draw_at(beat)
 if frozen: DisplayServer.window_set_title(TITLES[mode]+"  /  F"+str(int(beat))+"    Space resume   Arrows step   Z zoom")
 else:title()
func glow_strike(p,beat_age,tint,size=.28):
 if beat_age<0 or beat_age>=7:return
 b.star(p,size*(1.-beat_age*.09),tint,1.-beat_age/7.)
 b.burst(p,12,.15,.27,beat_age/7.,tint)
func blade(hand,tint,amount,segments=6):
 var points=[]
 for j in range(segments,-1,-1):
  var tr=data[7-j][hand]
  var tip=tr*Vector3(0,.83,0)
  var hilt=tr*Vector3(0,.04,0)
  points.append([tip.lerp(hilt,(1.-float(j)/(segments+1))*.87),tip])
 a.ribbon(points,tint,S,amount)
func shield_accent(tr,amount):
 var shape=[Vector3(.51,0,.095),Vector3(.325,.36,.11),Vector3(-.07,.29,.12),Vector3(-.5,0,.12),Vector3(-.07,-.29,.12),Vector3(.325,-.36,.11),Vector3(.51,0,.095)]
 for i in 6:
  var p=tr*shape[i]
  var q=tr*shape[i+1]
  a.streak(p,q,.029,Color(G,amount),.029)
 a.star(tr*Vector3(.08,0,.228),.21,G,amount)
func draw_skill(id,f):
 var p=data[-1][2]
 var right=data[-1][0]
 var left=data[-1][1]
 var tip=right*Vector3(0,.67,0)
 var floor_p=p+U*.046
 match id:
  0,2:
   if id==2 and f>=8 and f<36:
    var fade=smoothstep(8.,12.,f)*(1.-smoothstep(30.,36.,f))
    for side in [-1.,1.]:
     var wake=p+axis*.28*side+U*.08
     a.streak(wake,wake-forward*1.25,.063,Color(G,.8*fade),0.,.05)
     a.streak(wake+U*.064,wake+U*.025-forward*.73,.02,Color(HOT,fade))
    shield_accent(left,.72*fade)
    for j in 4:
     var age=f-(10+j*5)
     if age>=0 and age<9:b.burst(data[clampi(7-int(age),0,7)][2]+U*.06,9,.13,.32,age/9,G)
   var hits=[12,31,57] if id==0 else [36,44,52]
   for i in 3:
    var age=f-hits[i]
    if age< -4 or age>=7:continue
    var intensity=smoothstep(-4.,0.,age)*(1.-smoothstep(0.,6.,age))
    var root=right*Vector3(0,.06,0)
    a.streak(tip,root,.092,Color(G,.45*intensity),.009,.05)
    a.streak(tip,root,.034,Color(HOT,intensity),.006,.12)
    for side in [-1,1]:
     var d=axis*side
     a.streak(tip+d*.065,root+d*.14,.021,Color(G,intensity),0.,0.)
     if id==2:
      var v=tip-forward*.18
      a.streak(v,v-forward*.19+U*.17*side,.053,Color(G,intensity),.003)
    if age>=0:
     var at=data[maxi(0,7-int(age))][0]*Vector3(0,.67,0)
     glow_strike(at,age,G,.24+.044*i)
  1:
   shield_accent(left,smoothstep(27.,31.,f)*(1.-smoothstep(33.,39.,f)))
   var h=f-31.
   if h>=0 and h<16:
    var t=h/16.
    var fade=1.-smoothstep(.26,1.,t)
    var radius=1.85*(1.-pow(1.-minf(h/7.,1.),2.))
    a.circle(floor_p,1.821,.029,Color(G,.68*fade))
    a.circle(floor_p,maxf(.0,radius-.072),.072*fade,Color(G,.84*fade))
    a.circle(floor_p,radius*.94,.023,Color(HOT,fade))
    for i in 14:
     var d=forward.rotated(U,i*TAU/14.)
     var l=d.cross(U)
     var end=radius*(.86+.116*cos(13.*i))
     var pt=floor_p+d*.11
     for j in 4:
      var out=floor_p+d*end*(j+1)*.25+l*.097*sin(74.*i+17.*j)
      a.streak(pt,out,.063*(1.-.18*j),Color(HOT,fade),.046*(1.-.21*j))
      if j==2:a.streak(pt,out+l*.19,.029,Color(G,fade))
      pt=out
     var chip=floor_p+d*(.38+.9*t)+U*(.15+.23*absf(sin(i*3.51)))*sin(t*PI)
     b.tri(chip,chip+d*.114+U*.084,chip+l*.074,Color(G,fade))
    b.burst(floor_p,39,.46,1.85,t,G)
    b.star(ground_hit+U*.08,.64,G,fade)
  3:
   var center=p+U*.05
   spirit.knight(p-forward*.38,f)
   if f>7 and f<26:
    var q=sin(PI*(f-7)/19.)
    for k in 30:
     var d=forward.rotated(U,k*2.39996)
     var v=p+d*(.53+.26*sin(k))+U*(.18+fmod(k*.778+f*.056,1.5))
     b.streak(v,v+U*.084,.013,Color(S,q),.003)
    a.streak(tip,tip.lerp(right.origin,.31),.027,Color(HOT,q),.015)
    shield_accent(left,q)
   if f>=13 and f<32:
    var u=clampf((f-13)/10.,0,1)
    var fade=1.-smoothstep(23.,32.,f)
    var r=.08+5.92*u
    a.circle(center,5.975,.025,Color(S,.66*fade),104)
    a.circle(center,r-.057,.057,Color(S,fade),104)
    a.circle(center,maxf(.0,r-.164),.037,Color(G,.96*fade),96)
    a.circle(center,maxf(0.,r-.17),.169,Color(S,.19*fade),96)
    for n in 45:
     var d=forward.rotated(U,n*2.4)
     var pt=center+d*(r-.28+.14*sin(n))+U*(.05+.12*absf(cos(n)))
     b.streak(pt,pt-d*.135+U*.057,.028,Color(S,fade),0.)
    for j in [0.,3.]:
     var age=f-13-j
     if age>=0 and age<10:
      for signum in [-1.,1.]:
       var c=p+U*.9+forward*.2
       for k in 11:
        var angle=.6+.095*k
        var v1=forward.rotated(U,angle*signum)
        var v2=forward.rotated(U,(angle+.095)*signum)
        var radius=.19+age*.094
        a.face(c+v1*radius,c+v1*(radius+.019),c+v2*(radius+.019),c+v2*radius,Color(S,1.-age*.10))
  4:
   var h=f-12.
   if h>=0 and h<18:
    var t=h/18.
    var at=hero_start+forward*.52+U*.67+N*.31
    var amber=Color("ffa03b")
    for j in 4:
     var ang=(j+.5)*PI*.5
     var d=R*cos(ang)+V*sin(ang)
     var side=d.cross(N)
     var base=at+d*(.06+.13*sin(t*PI))-V*.51*t*t
     var far=base+d*(.28*(1.-.4*t))
     var l=base+d*.165-side*.15
     var r=base+d*.18+side*.15
     a.face(base,l,far,r,Color(amber,.28*(1.-t)))
     for seg in [[base,l],[l,far],[far,r],[r,base]]:
      a.streak(seg[0],seg[1],.021,Color(amber,1.-t),.012)
    b.burst(at,23,.06,.35,t,amber)
    glow_strike(at,h,amber,.35)
  5:
   for h in [[7,0],[21,1],[35,0],[53,1],[55,0]]:
    var age=f-h[0]
    if age< -3 or age>=5:continue
    var ink=C if h[1]==0 else BLUE
    blade(h[1],ink,smoothstep(-3.,.1,age)*(1.-smoothstep(1.,5.,age)),5)
    if age>=0:
     var point=data[7-int(age)][h[1]]*Vector3(0,.74,0)
     glow_strike(point,age,ink,.21)
    if h[0]>=53:
     var signum=1. if h[1]==0 else -1.
     var mid=p+forward*.71+U*.57
     var d=R*.48+V*.34*signum
     var val=smoothstep(-2.,0.,age)*(1.-smoothstep(0.,5.,age))
     a.streak(mid-d,mid+d,.085,Color(ink,val*.8),.005)
     a.streak(mid-d,mid+d,.024,Color(S,val),.002)
  6:
   var point=p+forward*.71+U*.46
   for j in 10:
    var age=f-[7,12,17,22,27,32,37,42,47,51][j]
    if age< -1 or age>=4:continue
    var side=1. if j%2==0 else -1.
    var hand=data[-1][j%2].origin
    var target=point+U*(.078*sin(8*j))+axis*side*.075
    var tint=C if side==1 else Color("68b6ff")
    var val=smoothstep(-1.,0.,age)*(1.-smoothstep(.26,4.,age))
    var base=hand.lerp(target,.12)
    a.streak(target+forward*.222,base,.062,Color(tint,.74*val),.008)
    a.streak(target+forward*.23,base,.018,Color(S,val),.004)
    a.streak(target+U*.037,base+U*.068,.02,Color(C,val),.0)
    b.star(target,.145,tint,val)
   var h=f-56.
   if h>=0 and h<10:
    var t=h/10.
    var fade=1.-smoothstep(5.,10.,h)
    for j in 9:
     var d=forward.rotated(U,(j-4)*PI/16.)
     var dir=(d+U*(.3*sin(j*3.9))).normalized()
     var pivot=p+U*.47+dir*(.60+.80*(1.-pow(1.-minf(1,h/6.),2)))
     var length=.32 if j%2==0 else .23
     var side=dir.cross(N).normalized()*(.048 if j%2==0 else .032)
     var base=pivot-dir*length
     var cut=base+dir*length*.32
     a.tri(base,cut+side,pivot,Color(S,fade))
     a.tri(base,cut-side,pivot,Color(C,fade))
     a.streak(pivot,base-dir*.19,.034,Color(BLUE,fade),0.,0.)
     a.streak(pivot,base,.013,Color(S,fade),.008)
    for k in 13:
     var dir=forward.rotated(U,sin(k*8.52)*.78)+U*cos(k*36.16)*.43
     var e=p+U*.47+dir*(.53+.93*t)
     a.streak(e,e-dir*.095,.026,Color(C,fade),0.)
    b.star(point,.36,C,1.-smoothstep(1.,5.,h))
    for hand in 2:blade(hand,C,fade)
  7:
   if f>7 and f<29:
    var val=1.-smoothstep(23.,29.,f)
    for k in 2:
     var tail=data[-1][k]*Vector3(0,.83,0)
     a.streak(tail,tail-forward*1.61,.067,Color(C if k==0 else BLUE,val),0.,0.)
     a.streak(tail,tail-forward*1.25,.018,Color(S,val),0.,0.)
   if f>=24 and f<41:
    var t=(f-24)/17.
    var fade=1.-smoothstep(32.,41.,f)
    for j in 2:
     blade(j,C if j==0 else BLUE,fade)
     var pts=[]
     for k in 28:
      var u=k/27.
      var d=forward.rotated(U,(t*1.5+u*.67)*TAU+j*PI)
      var pt=p+d*(.58+.42*sin(PI*u))+U*(.18+u*.76+.29*sin(PI*t))
      pts.append([pt-U*(.11*u),pt])
     a.ribbon(pts,C if j==0 else BLUE,S,fade)
    glow_strike(p+forward*.73+U*.73,f-31,C,.37)
  8:
   if f>=10 and f<45:
    var val=smoothstep(10.,14.,f)*(1.-smoothstep(35.,45.,f))
    for j in 2:
     var pts=[]
     for k in 42:
      var u=k/41.
      var angle=TAU*((f-11.)/21.-(1-u)*.61)+j*PI
      var d=forward.rotated(U,angle)
      var top=p+d*(1.45-.10*cos(u*TAU))+U*(.35+.34*j+.079*sin(angle*2))
      pts.append([top-U*(.16*u)-d*.085,top])
     a.ribbon(pts,C if j==0 else BLUE,S,val)
     blade(j,C if j==0 else BLUE,val*.78)
    for j in 25:
     var d=forward.rotated(U,j*2.41+.091*f)
     var pt=p+d*(1.45+.085*sin(j*13.))+U*(.31+.32*sin(6.*j+f*.21))
     b.streak(pt,pt+d.cross(U)*.144+U*.04,.022,Color(C,val))
    for mark in [16,28,34]:
     glow_strike(p+forward*1.33+U*(.72 if mark==28 else .37),f-mark,C,.20)

func warden_fx(t):
 phase_mesh.visible=t<79.5
 phase_mesh.position=boss_start+U*.039
 phase_mesh.material_override.set_shader_parameter("phase",t)
 var bones=boss.find_children("*","Skeleton3D",true,false)[0]
 if t>=34 and t<81:
  var fade=smoothstep(34.,61.,t)*(1.-smoothstep(72.,81.,t))
  for name in ["LeftHand","RightHand","Head"]:
   var pos=(bones.global_transform*bones.get_bone_global_pose(bones.find_bone(name))).origin
   var face=name=="Head"
   if face:pos+=boss.global_basis.z*.28
   red.halo(pos+N*(.18 if face else .13),.34,.24,Color(RED,.69*fade))
   if not face:red.star(pos+N*.16,.17,RED,.71*fade)
 if t>=72 and t<90:
  var fade=1.-smoothstep(73.,90.,t)
  var p=boss_start+U*.065
  var r=.41+3.03*(1.-pow(1.-(t-72.)/18.,2.))
  sparks.circle(p,r,.06,Color("ffb190",fade),86)
  sparks.circle(p,r-.155,.14,Color(RED,.45*fade),74)
  for name in ["LeftHand","RightHand"]:
   var point=(bones.global_transform*bones.get_bone_global_pose(bones.find_bone(name))).origin
   point.y=.15
   sparks.star(point+N*.18,.58,Color('ff8057'),fade)
   sparks.burst(point,24,.44,1.6,(t-72.)/18.,RED)
  for i in 22:
   var d=Vector3.FORWARD.rotated(U,i*2.3999)
   sparks.streak(p+d*r,p+d*(r-.53)+U*.19,.06,Color(RED,fade),.004,0.)
