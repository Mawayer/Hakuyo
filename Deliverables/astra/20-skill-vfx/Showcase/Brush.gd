extends MeshInstance3D
# World-space batched strokes. Each active brush submits a single surface.
const U=Vector3.UP
const R=Vector3(.70710678,0,-.70710678)
const V=Vector3(-.35355339,.8660254,-.35355339)
const N=Vector3(.6123724,.5,.6123724)
const SKIP=Vector2(-2,-2)
var paint=ShaderMaterial.new()
var count=0
func _init():
 mesh=ImmediateMesh.new()
 paint.shader=preload("res://Paint.gdshader")
 cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
func start():
 mesh.clear_surfaces()
 count=0
func point(p,c,uv=SKIP):
 if count==0:mesh.surface_begin(Mesh.PRIMITIVE_TRIANGLES,paint)
 mesh.surface_set_color(c)
 mesh.surface_set_uv(uv)
 mesh.surface_add_vertex(p)
 count+=1
func finish():
 if count: mesh.surface_end()
func tri(a,b,c,col):
 point(a,col)
 point(b,col)
 point(c,col)
func face(a,b,c,d,ink,tail=null):
 if tail==null:tail=ink
 point(a,ink)
 point(b,ink)
 point(c,tail)
 point(a,ink)
 point(c,tail)
 point(d,tail)
func streak(a,b,width,c,end_width=0.0,faint=1.0):
 var cross=(b-a).cross(N).normalized()
 var h=cross*width*.5
 var k=cross*end_width*.5
 face(a-h,a+h,b+k,b-k,c,Color(c,c.a*faint))
func halo(p,w,h,c):
 var l=R*w
 var u=V*h
 point(p-l-u,c,Vector2(-1,-1))
 point(p-l+u,c,Vector2(-1,1))
 point(p+l+u,c,Vector2(1,1))
 point(p-l-u,c,Vector2(-1,-1))
 point(p+l+u,c,Vector2(1,1))
 point(p+l-u,c,Vector2(1,-1))
func star(p,w,color,a):
 halo(p,w*1.22,w*.9,Color(color,.68*a))
 for i in 4:
  var x=[R,V,-R,-V][i]
  var l=w*(1.0 if i%2==0 else .67)
  streak(p,p+x*l,l*.21,Color(color,.62*a))
  streak(p+N*.002,p+N*.002+x*l*.85,l*.088,Color("fffae8",a))
func circle(p,r,width,c,segments=72,arc=TAU,offset=0.):
 for i in segments:
  var t=offset+arc*i/segments
  var u=t+arc/segments
  var x=Vector3(cos(t),0,sin(t))
  var y=Vector3(cos(u),0,sin(u))
  face(p+x*r,p+x*(r+width),p+y*(r+width),p+y*r,c)
func burst(center,n,rise,span,t,ink,seednum=1):
 if t<0 or t>=1:return
 var rng=RandomNumberGenerator.new()
 rng.seed=seednum*9787
 for i in n:
  var dir=Vector3.RIGHT.rotated(U,rng.randf_range(0,TAU))
  var speed=rng.randf_range(.34,1.)
  var p=center+dir*span*speed*(.1+.9*(1.-pow(1.-t,2)))+U*rise*rng.randf_range(.36,1.)*sin(t*2.93)
  var a=pow(1.-t,.7)
  var v=(dir*.75+U*(1.-2.*t)).normalized()*(.025+speed*.108)*a
  var side=v.cross(N).normalized()*a*.018
  var c=Color(ink if i%4!=1 else Color.WHITE,a)
  face(p-v,p-side,p+v*.55,p+side,c,Color(c,.7*a))
func ribbon(points,ink,edge,alpha):
 for i in range(1,points.size()):
  var t=float(i)/points.size()
  var x=points[i-1][0]
  var y=points[i-1][1]
  var a=points[i][0]
  var b=points[i][1]
  var l=x.lerp(y,.80+.18*(1.-t))
  var m=a.lerp(b,.80+.18*(1.-t))
  face(x,y,b,a,Color(ink,alpha*t*.44),Color(ink,alpha*t*.67))
  face(l,y,b,m,Color(edge,alpha*t),Color(edge,alpha))
  streak(y,b,.024,Color(edge,alpha*t),.018)

