extends Node3D
var kind := "well"
var original: Node3D
var alternative: Node3D
var rotor: Node3D
var world: Node
var bounds := AABB()
func configure(visual: Node3D, id: String) -> void:
 kind=id
 original=visual.get_node("Model")
 visual.add_child(self)
 var current: Node=visual
 while current!=null and not current.has_node("SaveManager"): current=current.get_parent()
 world=current
 var found:=false
 for mesh: MeshInstance3D in original.find_children("*","MeshInstance3D",true,false):
  var box: AABB=(visual.global_transform.affine_inverse()*mesh.global_transform)*mesh.get_aabb()
  bounds=box if not found else bounds.merge(box)
  found=true
func build() -> void:
 alternative=Node3D.new()
 add_child(alternative)
 if kind=="well":
  for part in ["Prop_Well_1","Prop_Well_Inside"]:
   var mesh:=MeshInstance3D.new()
   mesh.mesh=load("res://Assets/Models/ModularVillage/"+part+".obj")
   alternative.add_child(mesh)
  alternative.scale=Vector3.ONE*minf(bounds.size.y/1.5144,bounds.size.x/1.3617)
  alternative.position.y=bounds.position.y
 else:
  FarmVisuals.box(alternative,Vector3(0,2.65,0),Vector3(2.6,5.3,2.6),Color("b8aa91"))
  for y in [0.2,2.8,5.0]: FarmVisuals.box(alternative,Vector3(0,y,0),Vector3(2.8,0.18,2.8),Color("62503d"))
  var roof:=MeshInstance3D.new()
  var cone:=CylinderMesh.new()
  cone.top_radius=0
  cone.bottom_radius=2.0
  cone.height=1.5
  cone.radial_segments=4
  roof.mesh=cone
  roof.position.y=6.0
  var mat:=StandardMaterial3D.new()
  mat.albedo_color=Color("934431")
  roof.material_override=mat
  alternative.add_child(roof)
  FarmVisuals.box(alternative,Vector3(0,0.9,1.32),Vector3(0.85,1.8,0.08),Color("614e39"))
  rotor=Node3D.new()
  alternative.add_child(rotor)
  rotor.position=Vector3(0,4.5,1.65)
  var fan:=MeshInstance3D.new()
  fan.mesh=load("res://Assets/Models/ModularVillage/Wall_Prop_Windmill_1.obj")
  fan.rotation.y=PI/2
  fan.scale=Vector3.ONE*0.7
  rotor.add_child(fan)
  alternative.scale=Vector3.ONE*minf(bounds.size.y/6.95,bounds.size.x/4.9)
  alternative.position.y=bounds.position.y
func _process(delta: float) -> void:
 if world==null:return
 var services:=world.get_node_or_null("SoloServices")
 if services==null:return
 var selected: bool=int(services.worker_levels.get(kind+"_style",0))==1
 if selected and alternative==null:build()
 original.visible=not selected
 if alternative!=null:alternative.visible=selected
 if rotor!=null:rotor.rotation.z=fposmod(rotor.rotation.z+delta*0.65,TAU)
