extends SceneTree
const NEW=["twin_reap","lunge_charge","bell_toll"]
func _initialize():go.call_deferred()
func go():
 var node=load("res://assets/characters/boss_bell_warden/boss_bell_warden.glb").instantiate()
 root.add_child(node)
 var sk=node.find_children("*","Skeleton3D",true,false)[0]
 var mi=node.find_children("*","MeshInstance3D",true,false)[0]
 var ap=node.find_children("*","AnimationPlayer",true,false)[0]
 var mesh=mi.mesh
 var ar=mesh.surface_get_arrays(0)
 var binds={}
 var skin=mi.skin
 for j in skin.get_bind_count():
  var key=String(skin.get_bind_name(j))
  binds[key]=[sk.find_bone(key),skin.get_bind_pose(j),PackedVector3Array()]
 for v in ar[Mesh.ARRAY_VERTEX].size():
  var name=String(skin.get_bind_name(ar[Mesh.ARRAY_BONES][4*v]))
  binds[name][2].append(ar[Mesh.ARRAY_VERTEX][v])
 print("Geometry ",ar[Mesh.ARRAY_INDEX].size()/3," tris bones ",sk.get_bone_count()," height ",mesh.get_aabb().size.y," surfaces ",mesh.get_surface_count())
 var lib=AnimationLibrary.new()
 var out=FileAccess.open("res://../evidence/motion.csv",FileAccess.WRITE)
 out.store_line("clip,t,frame60,leftF,leftR,leftX,leftY,leftZ,rightF,rightR,rightX,rightY,rightZ,leftFootLow,rightFootLow,leftPalmLow,rightPalmLow,cuffGap,maskLow")
 for k in ap.get_animation_list():
  var a=ap.get_animation(k)
  print(k," ",a.length," tracks ",a.get_track_count())
  if not k in NEW:continue
  lib.add_animation(k,a.duplicate(true))
  ap.play(k)
  var times=[]
  for i in range(ceili(a.length*120.-.0001)+1):
   times.append(minf(i/120.,a.length))
   if k=='lunge_charge' and i==147:
    times.insert(147,1.22)
  for t in times:
   ap.seek(t,true)
   sk.force_update_all_bone_transforms()
   var line=[k,t,t*60.]
   var lows={}
   var hands=[]
   for name in ["LeftHand","RightHand","LeftFoot","RightFoot","LeftToeBase","RightToeBase","Head"]:
    var pair=binds[name]
    var xf=sk.global_transform*sk.get_bone_global_pose(pair[0])
    var pts=(xf*pair[1])*pair[2]
    var max_f=-INF
    var max_r=0.
    var low=INF
    for p in pts:
     low=minf(low,p.y)
     if name.ends_with("Hand"):
      max_f=maxf(max_f,p.z)
      max_r=maxf(max_r,p.x*p.x+p.z*p.z)
    lows[name]=low
    if name.ends_with("Hand"):
     var h=xf.origin
     line.append_array([max_f,sqrt(max_r),h.x,h.y,h.z])
     hands.append(h)
   line.append_array([minf(lows.LeftFoot,lows.LeftToeBase),minf(lows.RightFoot,lows.RightToeBase),lows.LeftHand,lows.RightHand,hands[0].distance_to(hands[1]),lows.Head])
   var csv=PackedStringArray([k])
   for j in range(1,line.size()):csv.append("%.6f"%line[j])
   out.store_csv_line(csv)
  ap.stop()
 out.close()
 var path="res://../evidence/warden_attacks.res"
 var err=ResourceSaver.save(lib,path,ResourceSaver.FLAG_COMPRESS)
 print("Extra library ",error_string(err))
 node.free()
 quit(err)

