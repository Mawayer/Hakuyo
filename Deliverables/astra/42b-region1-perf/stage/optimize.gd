extends SceneTree
# Specialise the shared pack 42 surface. No coverage kill on the ground or ocean.
func _initialize():
 var land=load("res://region1/land.scn").instantiate()
 var mats={}
 for n in land.get_children():
  if not n is MeshInstance3D:continue
  var m=n.mesh.surface_get_material(0)
  var floor_mesh=n.name.begins_with("F")
  var key="land" if floor_mesh else "art"
  if not mats.has(key):
   var code=m.shader.code
   var sh=Shader.new()
   var a=code.find("if(terrain){")
   var b=code.rfind("}else{",code.find("vec2 uv=fract(UV)"))
   var c=code.find("bool play=")
   if a<0 or b<0 or c<0:
    print("missing",a,b,c)
    quit(1)
    return
   var prefix=code.left(a)
   var tail=code.substr(c)
   if floor_mesh:
    tail=tail.left(tail.find("vec3 f="))+tail.substr(tail.find("float d=length(pos.xz-focus.xz)"))
    code=prefix+code.substr(a+12,b-a-12)+tail
    code=code.replace("uniform bool world;","const bool world=true;")
   else:
    code=prefix+code.substr(b+6,c-b-6).strip_edges().trim_suffix("}")+"\n"+tail
    code=code.replace("!terrain && ","")
   sh.code=code
   var copy=m.duplicate()
   copy.shader=sh
   for param in ["bake","s0","s1","s2","s3","rect"]:
    copy.set_shader_parameter(param,m.get_shader_parameter(param))
   mats[key]=copy
   FileAccess.open("res://../qa/"+key+".txt",FileAccess.WRITE).store_string(code)
  n.mesh.surface_set_material(0,mats[key])
 var pack=PackedScene.new()
 pack.pack(land)
 var err=ResourceSaver.save(pack,"res://region1/opt.scn",ResourceSaver.FLAG_COMPRESS)
 print(error_string(err)," ",ResourceLoader.get_dependencies("res://region1/opt.scn"))
 land.free()
 quit(err)
