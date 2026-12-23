extends Node3D
## Cloth, copper and honey-coloured pools pick out the shrines and port.
func _ready():
 var cloth=ShaderMaterial.new()
 cloth.shader=preload("res://region1/pennants.gdshader")
 var banner=PlaneMesh.new()
 banner.orientation=PlaneMesh.FACE_Z
 banner.size=Vector2(.72,1.98)
 banner.subdivide_depth=10
 banner.subdivide_width=4
 banner.material=cloth
 var wood=StandardMaterial3D.new()
 wood.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
 wood.albedo_color=Color("633c36")
 var gold=wood.duplicate()
 gold.albedo_color=Color("eaac59")
 for v in [[84.,1.5,38.6,0.],[110.,1.5,31.,-1.],[88.65,12.5,143.,0.],[95.35,12.5,143.,0.],[87.2,4.5,114.,0.],[96.8,4.5,114.,0.],[257.7,1.53,96.,-1.],[257.7,1.53,92.3,-1.],[266.,1.53,94.7,0.],[274.,1.53,94.7,0.]]:
  var pole=StaticBody3D.new()
  add_child(pole)
  pole.global_position=Vector3(v[0],v[1],-v[2])
  pole.rotation.y=v[3]
  var hit=CollisionShape3D.new()
  hit.shape=CylinderShape3D.new()
  hit.shape.height=3.15
  hit.shape.radius=.08
  hit.position.y=1.575
  pole.add_child(hit)
  for dim in [[.108,3.21,.108,0.,1.605,0.],[1.14,.074,.08,.34,3.,0.],[.16,.19,.16,0.,3.23,1.],[.22,.39,.22,0.,.195,0.]]:
   var b=BoxMesh.new()
   b.size=Vector3(dim[0],dim[1],dim[2])
   b.material=gold if dim[5] else wood
   put(pole,b,Vector3(dim[3],dim[4],0.))
  put(pole,banner,Vector3(.46,1.99,0.))
 var glow=ShaderMaterial.new()
 glow.shader=Shader.new()
 glow.shader.code="""shader_type spatial;
render_mode unshaded,blend_add,cull_disabled,depth_draw_never;
void vertex(){MODELVIEW_MATRIX=VIEW_MATRIX*mat4(INV_VIEW_MATRIX[0],INV_VIEW_MATRIX[1],INV_VIEW_MATRIX[2],MODEL_MATRIX[3]);}
void fragment(){float d=length(UV-.5); ALBEDO=vec3(1.,.52,.12); ALPHA=pow(max(0.,1.-2.*d),3.)*(.63+.06*sin(TIME*3.));}"""
 var light=QuadMesh.new()
 light.size=Vector2(3.,3.)
 light.material=glow
 for pos in get_tree().get_nodes_in_group("r1_lantern"):
  put(pos,light,Vector3.UP*1.47)
func put(parent,mesh,p):
 var n=MeshInstance3D.new()
 n.mesh=mesh
 n.position=p
 n.cast_shadow=0
 parent.add_child(n)

