extends Node3D
## Procedural, bounded mesh animation for the pack's unrigged vertex-coloured models.
var species:=""
var mesh_node: MeshInstance3D
var material: ShaderMaterial
var phase:=0.0
var elapsed:=0.0
var rest_y:=0.0
var locomotion:=0.0
var feeding:=0.0
var flying:=0.0
var fold:=0.0
var small_legs: Node3D
const FLIGHT=["Pigeon","Crow","Gull","Goose","Dove","SnowyOwl","ArcticTern","Condor","Eagle","Falcon","Grackle","Hummingbird","Mallard","Swallow","Vulture","MonarchButterfly","Bee"]
func configure(kind: String, seed_value: int=0) -> void:
 species=kind
 phase=posmod(seed_value,137)*0.17
 mesh_node=MeshInstance3D.new()
 mesh_node.mesh=load("res://Assets/Models/EverythingAnimals/"+kind+".res")
 mesh_node.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
 add_child(mesh_node)
 var box:=mesh_node.mesh.get_aabb()
 material=ShaderMaterial.new()
 material.shader=preload("res://Assets/Shaders/library_animal_motion.gdshader")
 material.set_shader_parameter("mesh_min",box.position)
 material.set_shader_parameter("mesh_size",box.size)
 material.set_shader_parameter("hop",1.0 if kind in ["Rabbit","RedSquirrel"] else 0.0)
 material.set_shader_parameter("bird",1.0 if kind in FLIGHT else 0.0)
 mesh_node.material_override=material
 var length:=maxf(box.size.x,maxf(box.size.y,box.size.z))
 var target:=1.0
 if kind in ["HolsteinCow","BrownCow"]:target=2.15
 elif kind in ["Goat","Sheep","BighornSheep"]:target=1.25
 elif kind in ["GrayWolf","ArcticWolf","RedFox","ArcticFox","KitFox"]:target=1.45 if "Wolf" in kind else 1.0
 elif kind=="Deer":target=2.0
 elif kind in ["Rabbit","RedSquirrel"]:target=0.45
 elif kind in ["Bee","MonarchButterfly"]:target=0.22
 elif kind=="GreenFrog":target=0.22
 elif kind in ["Chicken","Turkey"]:target=0.70 if kind=="Chicken" else 0.95
 elif kind in ["PekinDuck","WildDuck"]:target=0.65
 elif kind in ["GroundedPigeon","GroundedCrow"]:target=0.45
 elif kind in ["Eagle","Condor","Vulture","Goose"]:target=1.4
 else:target=0.85
 var factor:=target/maxf(0.001,length)
 mesh_node.scale=Vector3.ONE*factor
 mesh_node.position=Vector3(-box.get_center().x*factor,-box.position.y*factor,-box.get_center().z*factor)
 rest_y=mesh_node.position.y
 if kind in FLIGHT and kind not in ["Bee","MonarchButterfly"]:
  small_legs=Node3D.new()
  add_child(small_legs)
  for side in [-1,1]:
   FarmVisuals.box(small_legs,Vector3(side*0.055,0.04,0),Vector3(0.018,0.08,0.018),Color("706049"))
   FarmVisuals.box(small_legs,Vector3(side*0.055,0.012,0.025),Vector3(0.06,0.018,0.08),Color("706049"))
func pose(time: float, moving: float=0.0, eat: float=0.0, fly: float=0.0, wings_folded: float=0.0) -> void:
 if material==null:return
 locomotion=clampf(moving,0,2)
 feeding=clampf(eat,0,1)
 flying=clampf(fly,0,1)
 fold=clampf(wings_folded,0,1)
 material.set_shader_parameter("clock",time*(1.0+maxf(0,locomotion-1.0)*0.7)+phase)
 material.set_shader_parameter("gait",minf(1,locomotion))
 material.set_shader_parameter("eating",feeding)
 material.set_shader_parameter("flight",flying)
 material.set_shader_parameter("folded",fold)
 if small_legs!=null:small_legs.visible=fold>0.5;mesh_node.position.y=rest_y+0.08*fold
func animate(delta: float, walking: bool, _ready: bool=false) -> void:
 elapsed+=delta
 pose(elapsed,0.5 if walking else 0.0,1.0 if not walking and sin(elapsed*0.25)>0.1 else 0.0)
