extends "res://Scripts/Buildings/cafe_visual.gd"
## Independent architecture: curved glazed showroom and tiered copper pavilion roof.
func arc(radius: float,y: float,height: float,color: String) -> void:
 var surface := SurfaceTool.new()
 surface.begin(Mesh.PRIMITIVE_TRIANGLES)
 for i in range(48):
  var a := -PI/2+i*PI/48
  var b := -PI/2+(i+1)*PI/48
  var p0 := Vector3(sin(a)*radius,y,0.4+cos(a)*radius)
  var p1 := Vector3(sin(b)*radius,y,0.4+cos(b)*radius)
  for v in [p0,p1,p1+Vector3.UP*height,p0,p1+Vector3.UP*height,p0+Vector3.UP*height]:
   surface.set_uv(Vector2(v.x,v.y))
   surface.add_vertex(v)
 surface.generate_normals()
 surface.index()
 mesh_at(surface.commit(),Vector3.ZERO,color)
func _ready() -> void:
 set_process(false)
 beam(Vector3(0,0.1,0),Vector3(7.1,0.2,7.1),"af9a80")
 beam(Vector3(0,1.52,-1.15),Vector3(5.7,2.9,2.8),"e2d3b3")
 beam(Vector3(0,3.08,-1.15),Vector3(6.2,0.2,3.4),"477c79")
 beam(Vector3(0,3.35,-1.15),Vector3(5.6,0.28,2.85),"477c79")
 beam(Vector3(0,3.62,-1.15),Vector3(4.7,0.26,2.3),"477c79")
 # Wraparound display bay, with a brick plinth and carved copper cornice.
 arc(2.55,0.18,0.64,"9d684d")
 arc(2.55,0.82,1.7,"86b8b3")
 arc(2.6,2.52,0.32,"477c79")
 arc(2.67,2.84,0.12,"c09b62")
 var canopy := SurfaceTool.new()
 canopy.begin(Mesh.PRIMITIVE_TRIANGLES)
 for i in range(48):
  var a := -PI/2+i*PI/48
  var b := -PI/2+(i+1)*PI/48
  for v in [Vector3(0,3.08,0.4),Vector3(sin(a)*2.68,2.96,0.4+cos(a)*2.68),Vector3(sin(b)*2.68,2.96,0.4+cos(b)*2.68)]:
   canopy.set_uv(Vector2(v.x,v.z))
   canopy.add_vertex(v)
 canopy.generate_normals()
 canopy.index()
 mesh_at(canopy.commit(),Vector3.ZERO,"477c79")
 beam(Vector3(0,0.84,1.65),Vector3(4.5,0.12,1.1),"aa8654")
 for x: float in [-1.9,1.9]:
  round_piece(Vector3(x,0.52,1.65),0.08,0.55,"aa8654")
 var glass := material("86b8b3")
 glass.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA
 glass.albedo_color=Color(0.53,0.72,0.7,0.3)
 glass.albedo_texture=null
 glass.roughness=0.18
 for i in range(9):
  var a := -PI/2+i*PI/8
  round_piece(Vector3(sin(a)*2.58,1.66,0.4+cos(a)*2.58),0.045,1.78,"aa8654")
  round_piece(Vector3(sin(a)*2.65,2.94,0.4+cos(a)*2.65),0.065,0.08,"e4c79a")
 # Copper roof lantern: a different silhouette from the Café and Candy Shop.
 round_piece(Vector3(0,3.96,-1.05),0.61,0.66,"b7d5d0")
 var roof := CylinderMesh.new()
 roof.top_radius=0.08
 roof.bottom_radius=0.91
 roof.height=0.65
 roof.radial_segments=8
 mesh_at(roof,Vector3(0,4.57,-1.05),"477c79")
 round_piece(Vector3(0,4.99,-1.05),0.065,0.22,"c09b62")
 for i in range(8):
  var a := i*TAU/8
  round_piece(Vector3(sin(a)*0.62,3.95,-1.05+cos(a)*0.62),0.025,0.7,"aa8654")
 # Entry at the left end of the display, sheltered by its own rounded portico.
 beam(Vector3(-2.35,1.3,0.38),Vector3(0.85,2.25,0.14),"477c79")
 beam(Vector3(-2.35,1.5,0.5),Vector3(0.64,1.55,0.05),"b7d5d0")
 beam(Vector3(-2.4,0.23,1.0),Vector3(1.3,0.17,0.85),"af9a80")
 # Side lattice vents and banded masonry.
 for z: float in [-2.0,-1.65,-1.3,-0.95,-0.6]:
  beam(Vector3(2.9,1.9,z),Vector3(0.08,1.05,0.055),"aa8654")
 for y: float in [1.45,1.7,1.95,2.2,2.45]:
  beam(Vector3(2.9,y,-1.3),Vector3(0.08,0.055,1.55),"aa8654")
 beam(Vector3(0,3.23,2.4),Vector3(3.6,0.58,0.14),"477c79")
 var sign := Label3D.new()
 sign.text="ROOTS CAKE"
 sign.position=Vector3(0,3.23,2.5)
 sign.font_size=58
 sign.pixel_size=0.008
 sign.outline_size=0
 sign.modulate=Color("f6e6c4")
 add_child(sign)
 var local_sign := Label3D.new()
 var bangla_font := SystemFont.new()
 bangla_font.font_names=PackedStringArray(["Kohinoor Bangla","Nirmala UI","Noto Sans Bengali","Bangla MN"])
 local_sign.font=bangla_font
 local_sign.text="কেক ঘর"
 local_sign.position=Vector3(2.92,1.0,-1.3)
 local_sign.rotation.y=PI/2
 local_sign.font_size=48
 local_sign.pixel_size=0.007
 local_sign.outline_size=0
 local_sign.modulate=Color("477c79")
 add_child(local_sign)
 # Merge the architecture; the glass remains a separate material surface.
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
 var building := MeshInstance3D.new()
 building.mesh=merged
 add_child(building)
 # Actual sculpted products appear inside the display window.
 for i in range(3):
  var cake := load("res://Scenes/Buildings/"+["cake","fruit_pie","cheesecake"][i]+"_product.tscn").instantiate() as Node3D
  cake.position=Vector3(-1.4+i*1.35,0.9,1.65)
  cake.scale=Vector3.ONE*0.62
  add_child(cake)
