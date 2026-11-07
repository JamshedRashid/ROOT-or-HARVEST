extends Node3D
## Cosmetic rowing follows each trip's shared elapsed clock; no cargo mutations.
var oars: Array[MeshInstance3D] = []
var blend := 0.0
func _ready() -> void:
 var source: Mesh = load("res://Assets/Models/ModularVillage/SingleOar.obj")
 var tool := SurfaceTool.new()
 tool.begin(Mesh.PRIMITIVE_TRIANGLES)
 var direction := Vector3(-0.35,0,1.4).normalized()
 var across := direction.cross(Vector3.UP)
 var grip := Vector3(0.27,0.66456,-0.76)
 for point: Vector3 in source.get_faces():
  var relative := point-grip
  tool.add_vertex(Vector3(relative.dot(direction),relative.y,relative.dot(across))*2.5)
 tool.generate_normals()
 var mesh := tool.commit()
 var mat := StandardMaterial3D.new()
 mat.albedo_color = Color("a0845f")
 mat.roughness = 0.95
 for side in [1]:
  var oar := MeshInstance3D.new()
  oar.mesh = mesh
  oar.material_override = mat
  add_child(oar)
  oars.append(oar)
func animate(boat: TradeBoat, delta: float, moving: bool) -> void:
 blend = lerpf(blend,1.0 if moving else 0.0,1-exp(-5*delta))
 var angle := boat.elapsed*2.6
 var stroke := sin(angle)*blend
 var lift := (0.5+0.5*cos(angle))*0.5*blend
 boat.boatman.left_arm.rotation.x = -0.25
 boat.boatman.right_arm.rotation.x = -0.86+stroke*0.2
 boat.boatman.left_elbow.rotation.x = -0.35
 boat.boatman.right_elbow.rotation.x = -0.68-stroke*0.14
 boat.boatman.rig.rotation.x = stroke*0.055
 for i in range(oars.size()):
  var hand: Node3D = boat.boatman.right_elbow
  var grip := hand.to_global(Vector3(0,-0.36,0))
  var side := -1.0 if boat.vessel.to_local(grip).x<0 else 1.0
  var direction := boat.vessel.global_basis * Vector3(side*2.7,lerpf(-2.7,-3.2+lift,blend),stroke*0.65)
  var x := direction.normalized()
  var z := x.cross(Vector3.UP).normalized()
  var y := z.cross(x).normalized()
  oars[i].global_transform = Transform3D(Basis(x,y,z).scaled(Vector3.ONE*boat.vessel.scale.x),grip)
