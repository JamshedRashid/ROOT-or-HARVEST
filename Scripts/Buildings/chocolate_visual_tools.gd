extends Node3D
## Shared static modelling helpers for the chocolate atelier and its products.
var materials: Dictionary = {}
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
