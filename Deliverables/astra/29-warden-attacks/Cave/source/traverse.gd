extends SceneTree
var s
var steps=0
var peak=0.
var closest=20.
var fast=false
var rooms={}
var failed=0
func _initialize():run.call_deferred()
func run():
 s=load("res://Living.tscn").instantiate()
 s.inspection=true
 root.add_child(s)
 await physics_frame
 await physics_frame
 print("Route length ",s.route.get_baked_length()," m. GLB scale ",s.warden.scale)
 var f=FileAccess.open("res://shots/placements.csv", FileAccess.WRITE)
 f.store_line("anchor,asset,animation,x,y,z,error_m")
 var count=0
 for key in s.actors:
  if not key.begins_with("R"): continue
  var a=s.actors[key]
  var p=a[1].global_position
  var error=p.distance_to(s.anchors.get_node(key).global_position)
  f.store_line("%s,%s,%s,%.3f,%.3f,%.3f,%.5f"%[key,a[0],a[2].current_animation,p.x,p.y,p.z,error])
  if error>.00001 or not a[2].is_playing() or a[2].current_animation!="idle" or a[2].get_animation("idle").loop_mode!=Animation.LOOP_LINEAR: failed+=1
  count+=1
 f.close()
 if count!=36:failed+=1
 for w in 2:
  var n=[0,0,0,0,0,0,0]
  for key in s.actors:
   if key.begins_with("R") and s.actors[key][1].is_visible_in_tree(): n[int(key[1])-1]+=1
  print("Tab group ",w+1," populations ",n)
  if n!=[[3,4,4,4,7,0,1],[3,4,4,6,7,0,1]][w]: failed+=1
  var tab=InputEventKey.new()
  tab.keycode=KEY_TAB
  tab.pressed=true
  s.inspection=false
  s._unhandled_key_input(tab)
  s.inspection=true
 for i in 7:
  s.jump(i)
  if s.room!=i or not s.safe(s.shiori.position):failed+=1
 s.start()
 s.tour=1
 physics_frame.connect(walk)
func walk():
 for j in 30:
  s.drive(1./60.,Vector3.ZERO,fast)
  steps+=1
  rooms[s.room]=true
  var p=s.shiori.position
  var gap=p.distance_to(s.hero.position)
  peak=maxf(gap,peak)
  if steps>70: closest=minf(closest,gap)
  if not s.safe(p) or gap>3.6 or steps>3800 or s.player(s.shiori).current_animation!="glide_follow":
   print("FAIL ",steps," ",p," ",s.hero.position," gap ",gap)
   physics_frame.disconnect(walk)
   quit(2)
   return
  if s.tour<0:
   if s.hero.position.distance_to(s.anchors.get_node("Exit").position)>.1 or rooms.size()!=7:failed+=1
   print("Fast ",fast," physics steps ",steps," rooms ",rooms.size()," end ",s.hero.position," Shiori gap after start ",closest," to ",peak)
   if fast:
    physics_frame.disconnect(walk)
    print("Failures ",failed)
    quit(failed)
    return
   s.start()
   s.tour=1
   s.set_wave(1)
   fast=true
   steps=0
   rooms.clear()
   peak=0.
   closest=20.
