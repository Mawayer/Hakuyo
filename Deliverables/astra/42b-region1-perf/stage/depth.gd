extends SceneTree
func _initialize():
 var land=load("res://region1/opt.scn").instantiate()
 var visited={}
 for n in land.get_children():
  if not n is MeshInstance3D:continue
  var m=n.mesh.surface_get_material(0)
  if visited.has(m):continue
  visited[m]=true
  var code=m.shader.code
  var begin=code.find("vec3 c;")+7
  var tail=code.find("bool play=")
  var fog=code.find("float d=length(pos.xz-focus.xz)")
  var core=code.substr(begin,tail-begin)
  var pre=code.substr(tail,fog-tail)
  var ending=code.substr(fog)
  pre=pre+"}\n float radius2=dot(pos.xz-focus.xz,pos.xz-focus.xz);\n if(play && ots && radius2>reach*reach){c=vec3(0.);}else{\n"
  m.shader.code=code.left(begin)+pre+core+"\n}\n if(play){"+ending
 var pack=PackedScene.new()
 pack.pack(land)
 var err=ResourceSaver.save(pack,"res://region1/land.scn",ResourceSaver.FLAG_COMPRESS)
 print(error_string(err)," ",ResourceLoader.get_dependencies("res://region1/land.scn"))
 land.free()
 quit(err)
