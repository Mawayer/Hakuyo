extends MeshInstance3D
## Background quad behind everything. Uses the painted backdrop from assets.cfg
## ([environment] backdrop_texture) if set, otherwise the soft gradient.


func _ready() -> void:
	var tex := AssetConfig.load_resource("environment", "backdrop_texture") as Texture2D
	if tex:
		var mat := (mesh as QuadMesh).material as ShaderMaterial
		mat.set_shader_parameter("use_texture", true)
		mat.set_shader_parameter("backdrop_texture", tex)
