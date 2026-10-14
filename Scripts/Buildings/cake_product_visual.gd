extends "res://Scripts/Buildings/cafe_visual.gd"
static var model_cache: Dictionary = {}
@export var product := "cake"
func round_piece(at: Vector3,radius: float,height: float,color: String) -> MeshInstance3D:
 var node := super.round_piece(at,radius,height,color)
 (node.mesh as CylinderMesh).radial_segments=64
 return node

func material(color: String) -> StandardMaterial3D:
 var m := super.material(color)
 m.albedo_texture=null
 m.roughness=0.55
 if color=="b0b9b5":
  m.metallic=0.65
  m.roughness=0.25
 if color in ["6f4936","a47146","c99358"]: m.albedo_texture=surface_texture
 return m
func ball(at: Vector3,radius: float,color: String,stretch: Vector3=Vector3.ONE) -> void:
 var mesh := SphereMesh.new()
 mesh.radius=radius
 mesh.height=radius*2
 mesh.radial_segments=16
 mesh.rings=8
 var n := mesh_at(mesh,at,color)
 n.scale=stretch
func ring(at: Vector3,radius: float,thickness: float,color: String) -> void:
 var mesh := TorusMesh.new()
 mesh.inner_radius=radius-thickness
 mesh.outer_radius=radius+thickness
 mesh.rings=48
 mesh.ring_segments=10
 mesh_at(mesh,at,color)
func piping(at: Vector3,radius: float,count: int,color: String) -> void:
 for i in range(count):
  var a := i*TAU/count
  var center := at+Vector3(sin(a)*radius,0,cos(a)*radius)
  for petal in range(5):
   var t := petal*TAU/5
   ball(center+Vector3(sin(t)*0.04,0,cos(t)*0.04),0.04,color)
  ball(center+Vector3(0,0.04,0),0.035,color)
func _ready() -> void:
 set_process(false)
 if model_cache.has(product):
  var cached := MeshInstance3D.new()
  cached.mesh=model_cache[product]
  add_child(cached)
  return
 if product=="batter":
  round_piece(Vector3(0,0.22,0),0.66,0.38,"628d91")
  ring(Vector3(0,0.43,0),0.65,0.045,"b7d5d0")
  round_piece(Vector3(0,0.42,0),0.58,0.035,"ecd8a1")
  for i in range(10):
   var a := i*0.45
   ball(Vector3(sin(a)*i*0.025,0.45,cos(a)*i*0.025),0.035,"f6e5bc")
  var whisk := round_piece(Vector3(0.45,0.84,0),0.035,0.85,"b0b9b5")
  whisk.rotation.z=-0.45
  for i in range(4):
   var wire := TorusMesh.new()
   wire.inner_radius=0.11
   wire.outer_radius=0.122
   var n := mesh_at(wire,Vector3(0.27,0.53,0),"b0b9b5")
   n.rotation=Vector3(PI/2,0,i*PI/4)
 elif product=="cake":
  round_piece(Vector3(0,0.045,0),0.91,0.06,"b7d5d0")
  for tier in range(2):
   var r := 0.77-tier*0.27
   var y := 0.33+tier*0.46
   round_piece(Vector3(0,y,0),r,0.46,"f1dec1")
   ring(Vector3(0,y-0.17,0),r,0.035,"d8a995")
   piping(Vector3(0,y+0.24,0),r-0.05,28 if tier==0 else 18,"fff0dc")
  for i in range(5):
   var a := i*TAU/5
   ball(Vector3(sin(a)*0.25,1.08,cos(a)*0.25),0.07,"af4850",Vector3(0.8,1.2,0.8))
 elif product=="cheesecake":
  round_piece(Vector3(0,0.1,0),0.78,0.16,"a47146")
  round_piece(Vector3(0,0.38,0),0.77,0.43,"f3e1ae")
  round_piece(Vector3(0,0.61,0),0.75,0.05,"b14f58")
  piping(Vector3(0,0.66,0),0.65,18,"fff0dc")
  for i in range(7):
   ball(Vector3(sin(i*2.4)*0.25,0.7,cos(i*2.4)*0.25),0.06,"6f485e")
 else:
  var filling := {"pumpkin_pie":"ce8941","chocolate_pie":"6f4936","apple_pie":"d4ab68","fruit_pie":"8f5063"}
  round_piece(Vector3(0,0.12,0),0.86,0.2,"c99358")
  round_piece(Vector3(0,0.25,0),0.78,0.12,filling[product])
  ring(Vector3(0,0.28,0),0.83,0.075,"deb274")
  for i in range(40):
   var a := i*TAU/40
   ball(Vector3(sin(a)*0.84,0.34,cos(a)*0.84),0.065,"deb274",Vector3(0.8,1.1,1))
  if product=="apple_pie":
   for i in range(7):
    var offset := -0.6+i*0.2
    var length := sqrt(0.78*0.78-offset*offset)*2
    beam(Vector3(offset,0.34,0),Vector3(0.085,0.055,length),"deb274")
    beam(Vector3(0,0.39,offset),Vector3(length,0.055,0.085),"deb274")
  elif product=="fruit_pie":
   for i in range(30):
    var a := i*2.399
    var r := sqrt(i/30.0)*0.61
    ball(Vector3(sin(a)*r,0.35,cos(a)*r),0.07,"af4850" if i%3==0 else "6f485e")
  else:
   piping(Vector3(0,0.38,0),0.62,8,"fff0dc")
   if product=="chocolate_pie":
    for i in range(6):
     var curl := beam(Vector3(sin(i)*0.22,0.39,cos(i)*0.22),Vector3(0.17,0.035,0.09),"4f342b")
     curl.rotation.y=i
 # Batch decorative geometry by material for reuse in the shop display.
 var merged := ArrayMesh.new()
 for color: String in materials:
  var surface := SurfaceTool.new()
  surface.begin(Mesh.PRIMITIVE_TRIANGLES)
  for child in get_children():
   if child is MeshInstance3D and child.material_override==materials[color]: surface.append_from(child.mesh,0,child.transform)
  surface.set_material(materials[color])
  surface.commit(merged)
 for child in get_children():
  if child is MeshInstance3D: child.free()
 model_cache[product]=merged
 var model := MeshInstance3D.new()
 model.mesh=merged
 add_child(model)
