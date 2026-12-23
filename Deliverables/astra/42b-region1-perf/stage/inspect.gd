extends SceneTree
func _initialize():
 var land=load("res://Coast/Dressed.scn").instantiate()
 print(ResourceLoader.get_dependencies("res://Coast/Dressed.scn"))
 for n in land.get_children():
  if n is MeshInstance3D:
   if n.name.begins_with("Art"): continue
   if n.name.begins_with("Floor") and not n.name.contains("Deep"): continue
  print(n.name," ",n.get_class()," ",n.get_child_count())
 print(land.find_children("*","CollisionShape3D",true,false).size())
 land.free()
 quit()
