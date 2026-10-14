extends "res://Scripts/Buildings/chocolate_visual_tools.gd"
@export var product := "chocolate_bar"
static var chocolate_cache: Dictionary = {}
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
 if chocolate_cache.has(product):
  var cached := MeshInstance3D.new()
  cached.mesh=chocolate_cache[product]
  add_child(cached)
  return
 if product=="chocolate_bar":
  beam(Vector3(0,0.1,0),Vector3(1.45,0.16,1.0),"432a21")
  # Individually beveled chocolate squares, embossed cocoa motif and folded foil.
  for x in range(4):
   for z in range(3):
    var at := Vector3(-0.54+x*0.36,0.23,-0.32+z*0.32)
    beam(at,Vector3(0.32,0.15,0.28),"6f4936")
    ball(at+Vector3(0,0.09,0),0.035,"a47146",Vector3(0.6,0.35,1))
  beam(Vector3(0,0.05,0.36),Vector3(1.58,0.04,0.43),"b0b9b5")
  beam(Vector3(0,0.09,0.48),Vector3(1.5,0.08,0.22),"355f55")
 else:
  round_piece(Vector3(0,0.045,0),0.92,0.06,"b0b9b5")
  var tiers := 2 if product=="fancy_cake" else 3
  for tier in range(tiers):
   var radius := 0.75-tier*0.19
   var y := 0.29+tier*0.39
   round_piece(Vector3(0,y,0),radius,0.39,"6f4936")
   round_piece(Vector3(0,y+0.2,0),radius,0.04,"432a21")
   ring(Vector3(0,y-0.12,0),radius,0.023,"ecd8a1")
   piping(Vector3(0,y+0.23,0),radius-0.04,24-tier*6,"fff0dc")
   for i in range(12):
    var a := i*TAU/12
    ball(Vector3(sin(a)*radius,y+0.11,cos(a)*radius),0.05,"432a21",Vector3(0.8,1.8,0.6))
  if product=="fancy_cake":
   for i in range(6):
    var a := i*TAU/6
    var at := Vector3(sin(a)*0.33,0.96,cos(a)*0.33)
    ball(at,0.09,"af4850",Vector3(0.8,1.35,0.8))
    for j in range(5):
     ball(at+Vector3(sin(j)*0.075,0.02,cos(j)*0.075),0.009,"ecd8a1")
    leaf(at+Vector3(0,0.11,0),Vector3(0.13,0.035,0.12))
   for i in range(5):
    ring(Vector3(0,1.0+i*0.03,0),0.13,0.018,"a47146")
  else:
   for side in [-1,1]:
    for i in range(10):
     round_piece(Vector3(side*0.23,1.42+i*0.035,0),0.026,0.035,"af4850" if i%2==0 else "fff0dc")
    for i in range(10):
     var a := i*PI/10
     ball(Vector3(side*0.23+sin(a)*0.09,1.73+cos(a)*0.09,0),0.027,"af4850" if i%2==0 else "fff0dc")
   for i in range(8):
    var a := i*TAU/8
    beam(Vector3(sin(a)*0.21,1.35,cos(a)*0.21),Vector3(0.07,0.2,0.035),"a47146")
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
 chocolate_cache[product]=merged
 var model := MeshInstance3D.new()
 model.mesh=merged
 add_child(model)
