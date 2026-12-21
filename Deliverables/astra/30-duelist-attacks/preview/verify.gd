extends SceneTree
func _initialize():go.call_deferred()
var failed=0
func check(ok,n):
 if not ok:
  print("FAIL ",n)
  failed+=1
func go():
 var main=load("res://main.res")
 var first=load("res://baseline.res")
 var lib=load("res://duelist.res")
 var who=load("res://hero.glb").instantiate()
 root.add_child(who)
 var ap=who.find_children("*","AnimationPlayer",true,false)[0]
 var sk=who.find_children("*","Skeleton3D",true,false)[0]
 ap.add_animation_library("candidate",lib)
 ap.add_animation_library("current",main)
 var events={"cut1":[9.],"cut2":[8.],"cut3":[10.],"cut4":[13.],"cross":[7.,12.,17.,22.,27.,32.,37.,42.,47.,51.,56.],"rush":[],"impact":[8.],"spin":[11.]}
 for n in lib.get_animation_list():
  var a=lib.get_animation(n)
  var o=main.get_animation(n)
  var b=first.get_animation(n)
  check(is_equal_approx(a.length,o.length) and a.loop_mode==0,[n,"duration",a.length,o.length,a.loop_mode])
  check(a.get_track_count()==o.get_track_count() and a.get_track_count()==25,[n,"tracks",o.get_track_count()])
  var diff=0.
  var newdiff=0.
  var maxspeed=0.
  var joint=""
  for i in a.get_track_count():
   var path=a.track_get_path(i)
   var kind=a.track_get_type(i)
   var j=o.find_track(path,kind)
   check(j>=0 and sk.find_bone(str(path.get_subname(0)))>=0,path)
   if j<0:continue
   var prev
   for k in a.track_get_key_count(i):
    var t=a.track_get_key_time(i,k)
    var x=a.track_get_key_value(i,k)
    check(x.is_finite(),path)
    if kind==Animation.TYPE_ROTATION_3D:
     var y=o.rotation_track_interpolate(j,t)
     diff=maxf(diff,rad_to_deg(b.rotation_track_interpolate(i,t).angle_to(y)))
     newdiff=maxf(newdiff,rad_to_deg(x.angle_to(y)))
     if prev!=null:
      var turn=rad_to_deg(x.angle_to(prev))
      if turn>maxspeed:
       maxspeed=turn
       joint=str(path.get_subname(0))+"@"+str(k)
     prev=x
  check(newdiff>1.,n)
  for group in ["candidate/","current/"]:
   ap.play(group+n)
   for f in events[str(n).trim_prefix("twin_")]+[a.length*60.]:
    ap.seek(minf(f/60.,a.length),true)
    check(ap.assigned_animation==group+n,[n,group,"assigned",f,ap.assigned_animation])
    if f<a.length*60.-.001:check(ap.current_animation==group+n,[n,"playing",f,ap.current_animation])
    for hand in ["LeftHand","RightHand","Hips","Head","LeftFoot","RightFoot"]:
     check(sk.get_bone_global_pose(sk.find_bone(hand)).is_finite(),hand)
  print(n," F%.2f current rebake delta %.3f deg, variation %.2f, max joint step %.2f "%[a.length*60.,diff,newdiff,maxspeed],joint)
 for seq in [["cut1",16,"cut2",0,.04],["cut2",15,"cut3",0,.04],["cut3",17,"cut4",0,.04],["cut4",24,"cross",5,.025],["impact",17,"cross",5,.025],["rush",7,"impact",0,.05],["rush",13,"impact",0,.05],["rush",23,"impact",0,.05]]:
  var a=lib.get_animation("twin_"+seq[0])
  var b=lib.get_animation("twin_"+seq[2])
  var turn=0.
  var joint=""
  for j in a.get_track_count():
   if a.track_get_type(j)!=Animation.TYPE_ROTATION_3D:continue
   var delta_angle=rad_to_deg(a.rotation_track_interpolate(j,seq[1]/60.).angle_to(b.rotation_track_interpolate(j,seq[3]/60.)))
   if delta_angle>turn:
    turn=delta_angle
    joint=str(a.track_get_path(j).get_subname(0))
  print("Entry ",seq[0]," F",seq[1]," to ",seq[2]," raw gap %.2f deg "%turn,joint)
  ap.play("candidate/twin_"+seq[0],0.)
  ap.seek(seq[1]/60.,true)
  ap.play("candidate/twin_"+seq[2],seq[4])
  ap.seek(seq[3]/60.,true)
  for j in 8:ap.advance(1./120.)
  check(ap.current_animation=="candidate/twin_"+seq[2],seq)
 print("Clips ",lib.get_animation_list().size()," keys bound, 8 transition smoke checks. Failures ",failed)
 quit(failed)
