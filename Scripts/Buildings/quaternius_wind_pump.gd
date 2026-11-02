extends Node3D
var rotor: MeshInstance3D
func _ready() -> void:
 var model: Node3D=load("res://Assets/Models/QuaterniusFarm/Windmill.fbx").instantiate()
 add_child(model)
 var bounds:=AABB()
 var found:=false
 for mesh: MeshInstance3D in model.find_children("*","MeshInstance3D",true,false):
  var box: AABB=(global_transform.affine_inverse()*mesh.global_transform)*mesh.get_aabb()
  bounds=box if not found else bounds.merge(box)
  found=true
  if str(mesh.name).contains("Blades"):rotor=mesh
 var factor:=minf(3.4/maxf(0.01,bounds.size.x),7/maxf(0.01,bounds.size.y))
 model.scale=Vector3.ONE*factor
 model.position=Vector3(-bounds.get_center().x*factor,-bounds.position.y*factor,-bounds.get_center().z*factor)
func _process(delta: float) -> void:
 if rotor!=null:rotor.rotate_object_local(Vector3.UP,delta*0.65)
