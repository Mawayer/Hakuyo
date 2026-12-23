extends SceneTree
const BASE="res://region1/"
var land
var bins={}
var mats={}
func _initialize():
 land=load("res://Coast/Dressed.scn").instantiate()
 land.name="Island"
 for nm in ["Guide","Anchors"]:land.get_node(nm).free()
 for n in land.get_children():
  if not n is MeshInstance3D: continue
  var m=n.mesh
  var floor_mesh=n.name.begins_with("Floor")
  var mat=m.surface_get_material(0)
  var k="F" if floor_mesh else "A"
  if not mats.has(k):
   var copy=mat.duplicate()
   if not mats.has("shader"):
    var sh=Shader.new()
    sh.code=mat.shader.code.replace("void vertex(){","uniform vec3 focus=vec3(0.,-100.,0.);\nuniform float reach=42.;\nvoid vertex(){").replace("p.y*2.)","p.y*2.+TIME*1.3)").replace("p.y*6.-p.x","p.y*6.-p.x+TIME").replace("sin(p.y*14.","sin(TIME*1.8+p.y*14.").replace("ALBEDO=c;",FileAccess.get_file_as_string("res://finish.txt"))
    mats.shader=sh
   copy.shader=mats.shader
   mats[k]=copy
  if n.name=="Floor_Deep":
   m.surface_set_material(0,mats[k])
   continue
  var a=m.surface_get_arrays(0)
  var v=a[0]
  var ix=a[Mesh.ARRAY_INDEX]
  var step=12.0 if floor_mesh else 7.5
  var groups={}
  for i in range(0,ix.size(),3):
   var p=(v[ix[i]]+v[ix[i+1]]+v[ix[i+2]])/(3.*step)
   var key=Vector2i(floori(p.x),floori(p.z))
   if not groups.has(key):groups[key]=[]
   groups[key].append(i)
  for g in groups:
   var key=k+"_%d_%d"%[g.x,-g.y]
   if not bins.has(key):bins[key]=[[],[],[],[],[]]
   var b=bins[key]
   var lookup={}
   for i in groups[g]:
    for j in 3:
     var id=ix[i+j]
     if not lookup.has(id):
      lookup[id]=b[0].size()
      b[0].append(v[id])
      b[1].append(a[1][id])
      b[2].append(a[Mesh.ARRAY_TEX_UV][id])
      b[3].append(a[Mesh.ARRAY_COLOR][id])
     b[4].append(lookup[id])
  n.free()
 for key in bins:
  var b=bins[key]
  var ar=[]
  ar.resize(Mesh.ARRAY_MAX)
  ar[0]=PackedVector3Array(b[0])
  ar[1]=PackedVector3Array(b[1])
  ar[Mesh.ARRAY_TEX_UV]=PackedVector2Array(b[2])
  ar[Mesh.ARRAY_COLOR]=PackedColorArray(b[3])
  ar[Mesh.ARRAY_INDEX]=PackedInt32Array(b[4])
  var mesh=ArrayMesh.new()
  mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,ar)
  mesh.surface_set_material(0,mats[key.left(1)])
  var cell=MeshInstance3D.new()
  cell.name=key
  cell.mesh=mesh
  cell.cast_shadow=0
  land.add_child(cell)
  cell.owner=land
 var pack=PackedScene.new()
 var err=pack.pack(land)
 if err==OK:err=ResourceSaver.save(pack,BASE+"land.scn",ResourceSaver.FLAG_COMPRESS)
 print("Saved ",bins.size()," cells. ",error_string(err)," ",ResourceLoader.get_dependencies(BASE+"land.scn"))
 land.free()
 quit(err)
