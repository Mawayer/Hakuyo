extends Node3D
## Low-poly sage, split wood and iron. One vertex-colour batch per species.
var tool:SurfaceTool
var mat=StandardMaterial3D.new()
var rand=RandomNumberGenerator.new()

func _ready():
 mat.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
 mat.vertex_color_use_as_albedo=true
 mat.cull_mode=BaseMaterial3D.CULL_DISABLED
 for family in ["H","W","O"]:
  rand.seed=42
  tool=SurfaceTool.new()
  tool.begin(Mesh.PRIMITIVE_TRIANGLES)
  if family=="H":sage()
  elif family=="W":logs()
  else:ore()
  tool.set_material(mat)
  var mesh=tool.commit()
  for m in get_children():
   if not m.name.begins_with(family):continue
   var n=MeshInstance3D.new()
   n.mesh=mesh
   n.name="Resource"
   n.cast_shadow=0
   n.rotation.y=rand.randf_range(-.55,.55)
   m.add_child(n)

func tri(a,b,c,col):
 tool.set_color(col)
 tool.add_vertex(a)
 tool.add_vertex(b)
 tool.add_vertex(c)

func rod(a,b,r,t,n,side,top):
 var h=(b-a).normalized()
 var u=h.cross(Vector3.FORWARD if abs(h.z)<.95 else Vector3.RIGHT).normalized()
 var v=h.cross(u)
 for j in n:
  var d=TAU*j/n
  var e=TAU*(j+1)/n
  var p=u*cos(d)+v*sin(d)
  var q=u*cos(e)+v*sin(e)
  var c=Color(side)*(.73+.34*p.dot(Vector3(-.7,.6,-.35)))
  tri(a+p*r,b+p*t,a+q*r,c)
  if t>0:
   tri(b+p*t,b+q*t,a+q*r,c)
   tri(b+p*t,b,b+q*t,Color(top))
  tri(a+q*r,a,a+p*r,Color(top))

func sage():
 for i in 16:
  var axis=Vector3(cos(2.4*i),0,sin(2.4*i))
  var end=axis*rand.randf_range(.25,.5)+Vector3.UP*rand.randf_range(.17,.52)
  var rib=end*.49+Vector3.UP*.09
  var fin=axis.cross(Vector3.UP)*.112
  for s in [-1,1]:
   var side=rib+fin*s-Vector3.UP*.048
   var c=Color("9ccc61" if s>0 else "46896b")
   tri(Vector3.ZERO,rib,side,c*.79)
   tri(end,rib,side,c)
 for i in 4:
  var a=Vector3(cos(2.*i)*.21,.83-i*.07,sin(2.*i)*.21)
  rod(Vector3.ZERO,a,.023,.013,4,"6b943e","bdca53")
  for j in 3:
   var u=a-Vector3.UP*.083*j
   rod(u,u+Vector3.UP*.136,.071+j*.013,.042,5,["f7cada","dc85ca","aa69cb"][j],"ffe8be")

func logs():
 var axis=Vector3(.91,.10,.32)
 for i in 3:
  var p=Vector3(0,.108,.138)
  if i==1:p.z=-.138
  if i==2:p=Vector3(0,.303,0)
  var d=axis*(.61-.06*i)
  rod(p-d,p+d,.139,.117,8,"a06647","f5c27b")
  rod(p+d,p+d+axis*.006,.083,.083,8,"936141","c28551")
  rod(p+d+axis*.006,p+d+axis*.009,.047,.047,7,"936141","ffdc94")
  for s in [-.2,.2]:rod(p+axis*s,p+axis*(s+.055),.143,.145,8,"dfbb73","805236")
 rod(Vector3(0,.29,0),Vector3(.12,.52,-.17),.078,.046,6,"815040","e9b474")

func ore():
 for i in 6:
  var p=Vector3(cos(i*1.16),0,sin(i*1.16))*.33
  rod(p*.87-Vector3.UP*.08,p+Vector3.UP*(.23+.13*sin(i*2.)),.262,.143,6,"645569","888494")
 for i in 5:
  var d=Vector3(sin(i*2.1)*.45,.5+.22*cos(i*1.5),cos(i*2.1)*.37)
  rod(d*.12,d,.135,.083,5,"8199b7","e5f6ec")
  rod(d,d*1.14,.084,0.,5,"f8cc82","e6a34e")

