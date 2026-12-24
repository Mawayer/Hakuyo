extends SceneTree
const S="res://source/"
const code="""
shader_type spatial;
render_mode unshaded,cull_disabled;
uniform sampler2D s0:source_color,filter_linear_mipmap;
uniform sampler2D s1:source_color,filter_linear_mipmap;
uniform sampler2D s2:source_color,filter_linear_mipmap;
uniform sampler2D s3:source_color,filter_linear_mipmap;
uniform sampler2D lightmap:filter_linear,repeat_disable;
uniform bool white;
varying vec3 p;
varying vec3 n;
void vertex(){
 p=VERTEX;
 n=normalize(NORMAL);
}
void fragment(){
 vec2 uv=fract(UV);
 vec3 a=COLOR.rgb;
 vec3 b=texture(lightmap,(p.xz+vec2(24.,18.))/vec2(48.,180.)).rgb;
 float sun=smoothstep(-.06,.39,dot(n,normalize(vec3(-.62,1.,-.42))));
 vec3 lit=mix(vec3(.53,.58,.73),vec3(.98,1.,1.05),sun);
 vec3 c=a*lit;
 if(!white){
  if(UV.x<4.){
   if(UV.x<1.)c*=texture(s0,uv).rgb;
   else if(UV.x<2.)c*=texture(s1,uv).rgb;
   else if(UV.x<3.)c*=texture(s2,uv).rgb;
   else c*=texture(s3,uv).rgb;
   if(UV.x>3. && uv.y<.5 && uv.x>.49){
    c*=vec3(.65,.87,1.02);
    c+=vec3(.035,.087,.095)*smoothstep(.52,.81,n.y)*(.55+.45*sin(p.x*2.4+p.z));
    c+=vec3(.02,.09,.105)*(1.-smoothstep(.0,.5,max(0.,p.y)));
   }
   if(UV.x>1. && UV.x<2. && uv.x>.75 && uv.y>.75)c=vec3(1.,.76,.32);
   c+=vec3(.07,.34,.39)*b.b+vec3(.33,.125,.025)*b.g;
  }else if(UV.y<.5){
   c*=lit;
  }else if(UV.y<1.5){
   float f=texture(s3,fract(p.xz*.32)*.221+.016).r;
   c*=.72+.29*f;
   c*=mix(vec3(.13,.26,.43),vec3(1.),b.r);
   c+=vec3(.04,.26,.29)*b.b+vec3(.37,.18,.026)*b.g;
   c+=vec3(.032,.064,.091)*max(0.,sin(p.z*1.2+cos(p.x*1.4))*sin(p.x*.72));
  }else if(UV.y<2.5){
   float w=sin(p.z*12.+p.x*7.+sin(p.x*3.+p.z*2.));
   float f=texture(s3,vec2(.265,.76)+fract(p.xz*.17)*.218).g;
   c=a*(.68+f*.51)+vec3(.047,.32,.34)*b.b+vec3(.5,.19,.02)*b.g;
   c+=vec3(.11,.29,.32)*smoothstep(.91,1.,w)*smoothstep(.57,.91,f);
   c+=vec3(.31,.13,.03)*smoothstep(.62,.97,w)*b.g;
  }else if(UV.y<3.5){
   c=a*(.83+.32*sun)+vec3(.33,.35,.38)*smoothstep(.28,.9,n.y);
  }else{c=a;}
 }
 ALBEDO=c;
}
"""
func add(parent,id,node):
 node.name=id
 parent.add_child(node)
 node.owner=stage
 return node
var stage=Node3D.new()
func _initialize():
 var tag="TideCave" if "dress" in OS.get_cmdline_user_args() else "Whitebox"
 if "modules" in OS.get_cmdline_user_args():tag="Modules"
 var data=JSON.parse_string(FileAccess.get_file_as_string(S+tag+".json"))
 var bin=FileAccess.open(S+tag+".bin",FileAccess.READ)
 var sh=Shader.new()
 sh.code=code
 var mat=ShaderMaterial.new()
 mat.shader=sh
 mat.set_shader_parameter("white",tag=="Whitebox")
 if tag!="Whitebox":
  var i=0
  for s in ["Joinery","Festival","Salvage","Shore"]:
   var im=Image.load_from_file("res://art/"+s+".png")
   im.generate_mipmaps()
   mat.set_shader_parameter("s"+str(i),ImageTexture.create_from_image(im))
   i+=1
 var bake=Image.create_from_data(480,1800,false,Image.FORMAT_RGB8,FileAccess.get_file_as_bytes(S+tag+".light"))
 mat.set_shader_parameter("lightmap",ImageTexture.create_from_image(bake))
 var mats=[]
 if tag=="Modules":
  var blank=Image.create(1,1,false,Image.FORMAT_RGB8)
  blank.fill(Color.RED)
  for j in 5:
   var m=mat.duplicate()
   m.set_shader_parameter("lightmap",ImageTexture.create_from_image(blank))
   for k in 4:
    if j!=k:m.set_shader_parameter("s"+str(k),null)
   var path="res://kit/Sheet"+str(j)+".res"
   if ResourceSaver.save(m,path,ResourceSaver.FLAG_COMPRESS)!=OK:quit(1);return
   m.take_over_path(path)
   mats.append(m)
 stage.name=tag
 root.add_child(stage)
 var scenery=add(stage,"Scenery",Node3D.new())
 for m in data.meshes:
  var count=int(m[1])
  var raw=bin.get_buffer(44*count).to_float32_array()
  var pos=PackedVector3Array()
  var norms=PackedVector3Array()
  var uv=PackedVector2Array()
  var colors=PackedColorArray()
  for j in count:
   var k=j*11
   pos.push_back(Vector3(raw[k],raw[k+1],raw[k+2]))
   norms.push_back(Vector3(raw[k+3],raw[k+4],raw[k+5]))
   uv.push_back(Vector2(raw[k+6],raw[k+7]))
   colors.push_back(Color(raw[k+8],raw[k+9],raw[k+10]))
  var arr=[]
  arr.resize(Mesh.ARRAY_MAX)
  arr[Mesh.ARRAY_VERTEX]=pos
  arr[Mesh.ARRAY_NORMAL]=norms
  arr[Mesh.ARRAY_TEX_UV]=uv
  arr[Mesh.ARRAY_COLOR]=colors
  arr[Mesh.ARRAY_INDEX]=bin.get_buffer(int(m[2])*4).to_int32_array()
  var geo=ArrayMesh.new()
  geo.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arr)
  if tag=="Modules":
   var sheet=4
   for p in uv:sheet=mini(sheet,int(p.x))
   geo.surface_set_material(0,mats[sheet])
   if n_limit(count,int(m[2])) or ResourceSaver.save(geo,"res://kit/"+m[0]+".res",ResourceSaver.FLAG_COMPRESS)!=OK:
    push_error(m[0])
    quit(1)
    return
   continue
  geo.surface_set_material(0,mat)
  var q=add(scenery,m[0],MeshInstance3D.new())
  q.mesh=geo
  q.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
 if tag=="Modules":
  print("Saved ",data.meshes.size()," kit meshes")
  quit()
  return
 var anchors=add(stage,"Anchors",Node3D.new())
 for m in data.marks:
  var here=anchors
  for id in m[0].split("/"):
   if not here.has_node(id):add(here,id,Marker3D.new() if id==m[0].get_file() else Node3D.new())
   here=here.get_node(id)
  here.position=Vector3(m[1],m[2],m[3])
  here.set_meta("role",m[4])
 var body=add(stage,"Boundary",StaticBody3D.new())
 for i in data.boxes.size():
  var b=data.boxes[i]
  var node=add(body,b[0]+"_"+str(i),CollisionShape3D.new())
  node.shape=BoxShape3D.new()
  node.shape.size=Vector3(b[4],b[5],b[6])
  node.position=Vector3(b[1],b[2],b[3])
 var path=add(stage,"Route",Path3D.new())
 path.curve=Curve3D.new()
 for p in data.route:path.curve.add_point(Vector3(p[0],0,p[1]))
 var ps=PackedScene.new()
 var err=ps.pack(stage)
 if err==OK:err=ResourceSaver.save(ps,"res://"+tag+".scn",ResourceSaver.FLAG_COMPRESS)
 print(tag," ",error_string(err)," path ",path.curve.get_baked_length()," markers ",data.marks.size())
 quit(err)
func n_limit(v,i):return v>3000 or i>7500
