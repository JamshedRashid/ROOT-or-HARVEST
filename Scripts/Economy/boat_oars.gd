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
 for side in [-1,1]:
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
 boat.boatman.left_arm.rotation.x = -0.8+stroke*0.28
 boat.boatman.right_arm.rotation.x = -0.8+stroke*0.28
 boat.boatman.left_elbow.rotation.x = -0.75-stroke*0.18
 boat.boatman.right_elbow.rotation.x = -0.75-stroke*0.18
 boat.boatman.rig.rotation.x = stroke*0.055
 for i in range(2):
  var hand: Node3D = boat.boatman.left_elbow if i==0 else boat.boatman.right_elbow
  var grip := hand.to_global(Vector3(0,-0.36,0))
  var side := -1.0 if boat.vessel.to_local(grip).x<0 else 1.0
  var direction := boat.vessel.global_basis * Vector3(side*2.9,lerpf(-0.7,-2.2+lift,blend),stroke*1.0)
  var x := direction.normalized()
  var z := x.cross(Vector3.UP).normalized()
  var y := z.cross(x).normalized()
  oars[i].global_transform = Transform3D(Basis(x,y,z).scaled(Vector3.ONE*boat.vessel.scale.x),grip)
