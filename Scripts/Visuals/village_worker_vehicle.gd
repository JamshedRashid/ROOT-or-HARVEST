extends "res://Scripts/Buildings/village_expansion_visual.gd"
var wheels: Array[Node3D] = []
var previous := Vector3.ZERO
func _ready() -> void:
 set_process(true)
 vehicle(Vector3.ZERO,kind)
 # A seated driver is part of the transported worker, rather than a second worker.
 beam(Vector3(0,1.12,0.4),Vector3(0.4,0.5,0.3),"d6bd7e")
 ball(Vector3(0,1.52,0.4),0.17,"b98c64")
 round_piece(Vector3(0,1.7,0.4),0.23,0.07,"9b8b5d")
 for side in [-1,1]: rod(Vector3(side*0.18,1.2,0.35),Vector3(side*0.2,0.98,0),0.05,"b98c64")
 for side in [-1,1]:
  for z: float in [-0.65,0.65]:
   var wheel := Node3D.new()
   wheel.position=Vector3(side*0.65,0.4,z)
   add_child(wheel)
   for part in get_children():
    if not part is MeshInstance3D or signf(part.position.x)!=side or signf(part.position.z)!=signf(z): continue
    if part.material_override not in [materials["393d37"],materials["b5a272"],materials["4b4c41"]]: continue
    var transform_before: Transform3D=part.transform
    remove_child(part)
    wheel.add_child(part)
    part.transform=transform_before
    part.position-=wheel.position
   var combined := ArrayMesh.new()
   for color: String in ["393d37","b5a272","4b4c41"]:
    var surface := SurfaceTool.new()
    surface.begin(Mesh.PRIMITIVE_TRIANGLES)
    for part in wheel.get_children():
     if part.material_override==materials[color]: surface.append_from(part.mesh,0,part.transform)
    surface.set_material(materials[color])
    surface.commit(combined)
   for part in wheel.get_children(): part.free()
   var model := MeshInstance3D.new()
   model.mesh=combined
   wheel.add_child(model)
   wheels.append(wheel)
 merge_static()
 previous=get_parent().global_position
func _process(_delta: float) -> void:
 var at: Vector3=get_parent().global_position
 var travel := at.distance_to(previous)
 if travel<2.0:
  for wheel in wheels: wheel.rotation.x=fmod(wheel.rotation.x+travel/0.33,TAU)
 previous=at
