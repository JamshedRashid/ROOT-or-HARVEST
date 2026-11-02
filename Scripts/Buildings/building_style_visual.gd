extends Node3D
var kind := "well"
var original: Node3D
var alternative: Node3D
var variants: Dictionary = {}
var imported_rotors: Array[Node3D]=[]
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
func build(variant: int = 1) -> void:
 alternative=Node3D.new()
 add_child(alternative)
 variants[variant]=alternative
 var imported: bool=preload("res://Scripts/Economy/building_styles.gd").quaternius(kind,variant)
 if imported or kind=="coop" or (kind=="well" and variant==2):
  var path: String="res://Assets/Models/QuaterniusFarm/"+str({"coop":"ChickenCoop","well":"Well","windmill":"Windmill","pump":"Windmill"}[kind])+".fbx" if imported else "res://Assets/Models/FarmHarvest/"+("mdvl_farm_chicken_coop_01" if kind=="coop" else "mdvl_farm_well_cover_01")+".glb"
  var model: Node3D=load(path).instantiate()
  alternative.add_child(model)
  var box:=AABB()
  var found:=false
  for mesh: MeshInstance3D in model.find_children("*","MeshInstance3D",true,false):
   if imported and kind in ["windmill","pump"] and mesh.get_aabb().size.y<mesh.get_aabb().size.x*0.15:imported_rotors.append(mesh)
   var local_box: AABB=(alternative.global_transform.affine_inverse()*mesh.global_transform)*mesh.get_aabb()
   box=local_box if not found else box.merge(local_box)
   found=true
  var factor:=minf(bounds.size.y/maxf(0.01,box.size.y),bounds.size.x/maxf(0.01,box.size.x))
  alternative.scale=Vector3.ONE*factor
  alternative.position=bounds.get_center()-box.get_center()*factor
  alternative.position.y=bounds.position.y-box.position.y*factor
  return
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
 var selected: int=int(services.worker_levels.get(kind+"_style",0))
 if selected>0 and not variants.has(selected):build(selected)
 original.visible=selected==0
 for variant: int in variants:variants[variant].visible=variant==selected
 if rotor!=null:rotor.rotation.z=fposmod(rotor.rotation.z+delta*0.65,TAU)
 for fan: Node3D in imported_rotors:fan.rotate_object_local(Vector3.UP,delta*0.65)
