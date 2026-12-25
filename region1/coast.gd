extends Node3D
## Single active island at world origin. Bind the player after instantiation.
var walker: Node3D
var surfaces=[]
var reach=25.50
var map_pass=false

## Toward the light, as region1/air.gdshaderinc has it: his own shading and everyone's agrees with the island's.
const SUN=Vector3(.387,.735,-.557)

func _enter_tree():
 RenderingServer.global_shader_parameter_set("sun_direction",SUN)

func _exit_tree():
 RenderingServer.global_shader_parameter_set("sun_direction",ProjectSettings.get_setting("shader_globals/sun_direction").value)

func _ready():
 process_priority=10
 var world=WorldEnvironment.new()
 world.environment=Environment.new()
 world.environment.background_mode=Environment.BG_SKY
 var s=Sky.new()
 var m=ShaderMaterial.new()
 m.shader=preload("res://region1/sky.gdshader")
 s.sky_material=m
 s.radiance_size=Sky.RADIANCE_SIZE_64
 world.environment.sky=s
 add_child(world)
 for child in $Island.get_children():
  if child is MeshInstance3D:
   var mat=child.mesh.surface_get_material(0)
   if not mat in surfaces:surfaces.append(mat)

func _process(_dt):
 if map_pass or not is_instance_valid(walker):return
 var cam=get_viewport().get_camera_3d()
 if not cam:return
 var ots=cam.projection==Camera3D.PROJECTION_PERSPECTIVE
 var f=walker.global_position
 var dist=cam.global_position.distance_to(f)
 cam.far=reach+minf(9.,dist)+1. if ots else 54.
 if not ots:cam.near=maxf(.1,dist-22.) # over the shoulder and in a talk it is the camera rig's
 for mat in surfaces:
  mat.set_shader_parameter("focus",f)
  mat.set_shader_parameter("reach",reach)


# Invoke once on each spawned non-player actor with imported mesh LODs.
func fit_actor(actor:Node3D):
 for geo in actor.find_children("*","MeshInstance3D",true,false):
  geo.lod_bias=.27
