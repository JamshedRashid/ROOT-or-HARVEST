extends Node3D
## Original village café: clay roof, timber joinery, veranda and planted terrace.
var materials: Dictionary = {}
var steam: Array[MeshInstance3D] = []
var phase := 0.0
var surface_texture: NoiseTexture2D

func material(color: String) -> StandardMaterial3D:
 if not materials.has(color):
  var m := StandardMaterial3D.new()
  m.albedo_color = Color(color)
  m.roughness = 0.78
  m.cull_mode = BaseMaterial3D.CULL_DISABLED
  if surface_texture == null:
   surface_texture = NoiseTexture2D.new()
   surface_texture.width = 128
   surface_texture.height = 128
   var noise := FastNoiseLite.new()
   noise.frequency = 0.1
   surface_texture.noise = noise
   var ramp := Gradient.new()
   ramp.set_color(0,Color(0.87,0.87,0.87))
   ramp.set_color(1,Color.WHITE)
   surface_texture.color_ramp = ramp
  m.albedo_texture = surface_texture
  if color == "8eb5b2":
   m.roughness = 0.23
   m.metallic = 0.2
  materials[color] = m
 return materials[color]

func mesh_at(mesh: Mesh, at: Vector3, color: String) -> MeshInstance3D:
 var n := MeshInstance3D.new()
 n.mesh = mesh
 n.material_override = material(color)
 n.position = at
 add_child(n)
 return n

func beam(at: Vector3, size: Vector3, color: String) -> MeshInstance3D:
 var surface := SurfaceTool.new()
 surface.begin(Mesh.PRIMITIVE_TRIANGLES)
 var b := minf(0.06, minf(size.x, minf(size.y,size.z))*0.16)
 var rings: Array = []
 for row in range(4):
  var inset := b if row == 0 or row == 3 else 0.0
  var y := -size.y/2 if row == 0 else -size.y/2+b if row == 1 else size.y/2-b if row == 2 else size.y/2
  var x := size.x/2-inset
  var z := size.z/2-inset
  rings.append([Vector3(-x+b,y,-z),Vector3(x-b,y,-z),Vector3(x,y,-z+b),Vector3(x,y,z-b),Vector3(x-b,y,z),Vector3(-x+b,y,z),Vector3(-x,y,z-b),Vector3(-x,y,-z+b)])
 for row in range(3):
  for i in range(8):
   var j := (i+1)%8
   for v in [rings[row][i],rings[row+1][i],rings[row+1][j],rings[row][i],rings[row+1][j],rings[row][j]]:
    surface.set_uv(Vector2(v.x,v.z))
    surface.add_vertex(v)
 for i in range(8):
  var j := (i+1)%8
  for v in [Vector3(0,-size.y/2,0),rings[0][i],rings[0][j],Vector3(0,size.y/2,0),rings[3][j],rings[3][i]]:
   surface.set_uv(Vector2(v.x,v.z))
   surface.add_vertex(v)
 surface.generate_normals()
 surface.index()
 return mesh_at(surface.commit(),at,color)

func round_piece(at: Vector3, radius: float, height: float, color: String) -> MeshInstance3D:
 var mesh := CylinderMesh.new()
 mesh.top_radius = radius
 mesh.bottom_radius = radius
 mesh.height = height
 mesh.radial_segments = 16
 return mesh_at(mesh, at, color)

func leaf(at: Vector3, size: Vector3) -> void:
 var mesh := SphereMesh.new()
 mesh.radius = 0.5
 mesh.height = 1.0
 mesh.radial_segments = 12
 mesh.rings = 6
 var n := mesh_at(mesh, at, "527e49")
 n.scale = size
 n.rotation.z = at.x * 0.7

func _ready() -> void:
 beam(Vector3(0,0.12,0), Vector3(7,0.24,7), "b8a18a")
 beam(Vector3(0,0.32,-0.7), Vector3(5.8,0.4,4.8), "ae7050")
 beam(Vector3(0,1.9,-0.7), Vector3(5.4,2.8,4.4), "e6d6b5")
 # Raised brick courses and decorative timber cornice.
 for y: float in [0.36,0.5,0.64]:
  for x in range(18):
   beam(Vector3(-2.6+x*0.3,y,1.52), Vector3(0.28,0.1,0.06), "975d42")
 for y: float in [0.78,3.17]:
  beam(Vector3(0,y,1.55), Vector3(5.6,0.12,0.14), "75533b")
 # Recessed door and glazed windows with timber mullions.
 beam(Vector3(-1.55,1.62,1.53),Vector3(1.0,2.15,0.1),"355f55")
 beam(Vector3(-1.55,1.92,1.6),Vector3(0.72,1.12,0.06),"89b7b2")
 round_piece(Vector3(-1.2,1.4,1.69),0.055,0.12,"c9a154").rotation.x=PI/2
 for x: float in [0.1,1.65]:
  beam(Vector3(x,1.98,1.56),Vector3(1.22,1.6,0.12),"75533b")
  beam(Vector3(x,1.98,1.65),Vector3(1.02,1.38,0.04),"8eb5b2")
  for dx: float in [-0.36,0,0.36]:
   beam(Vector3(x+dx,1.98,1.7),Vector3(0.055,1.42,0.07),"d3b98e")
  beam(Vector3(x,1.98,1.7),Vector3(1.05,0.055,0.07),"d3b98e")
  beam(Vector3(x,1.12,1.7),Vector3(1.45,0.12,0.34),"75533b")
 # Side window, carved fascia and veranda entry step.
 beam(Vector3(2.73,1.95,-0.4),Vector3(0.12,1.5,2.0),"75533b")
 beam(Vector3(2.81,1.95,-0.4),Vector3(0.05,1.28,1.78),"8eb5b2")
 for z: float in [-1.0,-0.4,0.2]:
  beam(Vector3(2.85,1.95,z),Vector3(0.08,1.3,0.055),"d3b98e")
 beam(Vector3(2.85,1.95,-0.4),Vector3(0.08,0.055,1.78),"d3b98e")
 beam(Vector3(-1.55,0.28,1.98),Vector3(1.6,0.2,0.65),"b8a18a")
 for side: float in [-1,1]:
  var roof := beam(Vector3(0,3.72,-0.7+side*1.2),Vector3(6.6,0.14,2.7),"87523d")
  roof.rotation.x=side*0.41
 # Individual rounded terracotta roof tiles; ridge caps.
 for side: float in [-1,1]:
  for row in range(7):
   for col in range(15):
    var tile := round_piece(Vector3(-3.05+col*0.435,4.22-row*0.17,-0.7+side*row*0.39),0.25,0.48,"a55d43" if (row+col)%3 else "b87350")
    tile.rotation.x=PI/2+side*0.4
    tile.scale.y=1.0
 for col in range(15):
  var cap := round_piece(Vector3(-3.05+col*0.435,4.28,-0.7),0.19,0.46,"87523d")
  cap.rotation.z=PI/2
 # Curved striped veranda awning with scalloped edge.
 for stripe in range(16):
  var color := "426c5b" if stripe%2==0 else "ede0bd"
  for segment in range(7):
   var canopy := beam(Vector3(-2.82+stripe*0.375,3.3-segment*0.075,1.65+segment*0.23),Vector3(0.38,0.07,0.3),color)
   canopy.rotation.x=0.3
  round_piece(Vector3(-2.82+stripe*0.375,2.82,3.06),0.19,0.16,color).rotation.x=PI/2
 for x: float in [-2.85,2.85]:
  round_piece(Vector3(x,1.5,2.8),0.075,2.6,"a98c52")
  for y: float in [0.65,1.3,1.95,2.5]:
   round_piece(Vector3(x,y,2.8),0.087,0.045,"c5ac74")
 beam(Vector3(0,3.02,3.02),Vector3(3.6,0.55,0.12),"355f55")
 var sign := Label3D.new()
 sign.text = "ROOTS CAFÉ"
 sign.position=Vector3(0,3.02,3.12)
 sign.font_size=64
 sign.pixel_size=0.008
 sign.modulate=Color("f5e5bd")
 sign.outline_size=0
 add_child(sign)
 var local_sign := Label3D.new()
 var bangla_font := SystemFont.new()
 bangla_font.font_names=PackedStringArray(["Kohinoor Bangla","Nirmala UI","Noto Sans Bengali","Bangla MN"])
 local_sign.font=bangla_font
 local_sign.text="কফি ঘর"
 local_sign.font_size=48
 local_sign.pixel_size=0.007
 local_sign.outline_size=0
 local_sign.modulate=Color("355f55")
 local_sign.position=Vector3(2.89,0.96,-0.4)
 local_sign.rotation.y=PI/2
 add_child(local_sign)
 # Terrace furniture and planters.
 for x: float in [-2.3,2.3]:
  round_piece(Vector3(x,0.5,3.02),0.38,0.62,"b77652")
  round_piece(Vector3(x,0.83,3.02),0.42,0.12,"c59168")
  for i in range(9):
   leaf(Vector3(x+sin(i*2.4)*0.28,1.0+i*0.075,3.02+cos(i*2.4)*0.24),Vector3(0.45,0.26,0.36))
 round_piece(Vector3(0.65,0.95,2.8),0.62,0.12,"75533b")
 round_piece(Vector3(0.65,0.57,2.8),0.085,0.7,"355f55")
 round_piece(Vector3(0.65,0.25,2.8),0.35,0.06,"355f55")
 for x: float in [-0.25,1.55]:
  round_piece(Vector3(x,0.62,2.95),0.3,0.09,"a88c60")
  for dx: float in [-0.2,0.2]:
   round_piece(Vector3(x+dx,0.4,2.95),0.04,0.45,"355f55")
 round_piece(Vector3(0.6,1.11,2.8),0.09,0.2,"eee2cc")
 # Merge static geometry by material to avoid hundreds of draw calls.
 var merged := ArrayMesh.new()
 for color: String in materials:
  var surface := SurfaceTool.new()
  surface.begin(Mesh.PRIMITIVE_TRIANGLES)
  for child in get_children():
   if child is MeshInstance3D and child.material_override == materials[color]:
    surface.append_from(child.mesh,0,child.transform)
  surface.set_material(materials[color])
  surface.commit(merged)
 for child in get_children():
  if child is MeshInstance3D: child.free()
 var finished := MeshInstance3D.new()
 finished.mesh=merged
 add_child(finished)

 # Small steam wisps animate only while the café is brewing.
 var mist := StandardMaterial3D.new()
 mist.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA
 mist.albedo_color=Color(0.95,0.94,0.89,0.14)
 mist.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
 for i in range(3):
  var puff := MeshInstance3D.new()
  var sphere := SphereMesh.new()
  sphere.radius=0.075
  sphere.height=0.15
  sphere.radial_segments=8
  sphere.rings=4
  puff.mesh=sphere
  puff.material_override=mist
  puff.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
  add_child(puff)
  steam.append(puff)

func _process(delta: float) -> void:
 var owner_building := get_parent() as ProductionBuilding
 if owner_building == null: return
 var brewing := owner_building.is_operational() and not owner_building.batch.is_empty()
 phase=fmod(phase+delta*0.25,1.0)
 for i in range(steam.size()):
  var puff := steam[i]
  puff.visible=brewing
  if brewing:
   var t := fmod(phase+i/3.0,1.0)
   puff.position=Vector3(0.6+sin(t*TAU)*0.03,1.23+t*0.35,2.8)
   puff.scale=Vector3.ONE*(0.5+sin(t*PI))
