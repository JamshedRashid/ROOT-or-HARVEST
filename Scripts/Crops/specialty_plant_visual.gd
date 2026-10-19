extends Node3D
## Original specialty crops with curved leaves, ripening fruit and shared static meshes.
static var mesh_cache: Dictionary = {}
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

# Keep procedural geometry on the CPU until the final merged mesh is uploaded.
# Reading freshly uploaded ArrayMesh surfaces can block the D3D12 render thread.
func cpu_mesh(surface: SurfaceTool) -> ArrayMesh:
 var arrays := surface.commit_to_arrays()
 var mesh := ArrayMesh.new()
 mesh.set_meta("cpu_arrays", arrays)
 return mesh

static var primitive_cache: Dictionary = {}

func primitive_arrays(mesh: PrimitiveMesh) -> Array:
 # PrimitiveMesh.get_mesh_arrays also reads the RenderingServer. Build the
 # same cylinder/sphere shapes directly from their parameters before upload.
 var key := str([mesh.top_radius, mesh.bottom_radius, mesh.height, mesh.radial_segments]) if mesh is CylinderMesh else str([mesh.radius, mesh.height, mesh.radial_segments, mesh.rings])
 key = mesh.get_class() + key
 if primitive_cache.has(key): return primitive_cache[key]
 var surface := SurfaceTool.new()
 surface.begin(Mesh.PRIMITIVE_TRIANGLES)
 var segments: int = mesh.radial_segments
 var rows: int = 1 if mesh is CylinderMesh else mesh.rings + 1
 for row in range(rows):
  for column in range(segments):
   for corner: Vector2i in [Vector2i(0,0),Vector2i(1,0),Vector2i(1,1),Vector2i(0,0),Vector2i(1,1),Vector2i(0,1)]:
    var u := float(column + corner.x) / segments
    var v := float(row + corner.y) / rows
    var angle := u * TAU
    var radial := Vector3(sin(angle),0,cos(angle))
    var position: Vector3
    var normal: Vector3
    if mesh is CylinderMesh:
     var radius: float = lerpf(mesh.top_radius,mesh.bottom_radius,v)
     position = radial * radius + Vector3(0,(0.5-v)*mesh.height,0)
     normal = (radial + Vector3(0,(mesh.bottom_radius-mesh.top_radius)/mesh.height,0)).normalized()
    else:
     position = radial * sin(v*PI)*mesh.radius + Vector3(0,cos(v*PI)*mesh.height/2,0)
     normal = (radial * sin(v*PI)/mesh.radius + Vector3(0,cos(v*PI)*2/mesh.height,0)).normalized()
    surface.set_normal(normal)
    surface.set_uv(Vector2(u,v))
    surface.add_vertex(position)
 if mesh is CylinderMesh:
  for top: bool in [true,false]:
   var radius: float = mesh.top_radius if top else mesh.bottom_radius
   if radius <= 0: continue
   var y: float = mesh.height * (0.5 if top else -0.5)
   for column in range(segments):
    var a := float(column) * TAU / segments
    var b := float(column+1) * TAU / segments
    var first := Vector3(sin(a)*radius,y,cos(a)*radius)
    var second := Vector3(sin(b)*radius,y,cos(b)*radius)
    for position: Vector3 in [Vector3(0,y,0), second if top else first, first if top else second]:
     surface.set_normal(Vector3.UP if top else Vector3.DOWN)
     surface.set_uv(Vector2(position.x/radius,position.z/radius)*0.5+Vector2.ONE*0.5)
     surface.add_vertex(position)
 surface.index()
 var arrays := surface.commit_to_arrays()
 primitive_cache[key] = arrays
 return arrays

func merge_pieces() -> ArrayMesh:
 var merged := ArrayMesh.new()
 for color: String in materials:
  var surface := SurfaceTool.new()
  surface.begin(Mesh.PRIMITIVE_TRIANGLES)
  var count := 0
  for child in get_children():
   if not child is MeshInstance3D or child.material_override != materials[color]: continue
   var arrays: Array = primitive_arrays(child.get_meta("primitive")) if child.has_meta("primitive") else child.mesh.get_meta("cpu_arrays")
   var vertices: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
   var normals: PackedVector3Array = arrays[Mesh.ARRAY_NORMAL]
   var uv: PackedVector2Array = arrays[Mesh.ARRAY_TEX_UV]
   var indices: PackedInt32Array = arrays[Mesh.ARRAY_INDEX] if arrays[Mesh.ARRAY_INDEX] != null else PackedInt32Array()
   var normal_basis: Basis = child.transform.basis.inverse().transposed()
   for index in range(indices.size() if not indices.is_empty() else vertices.size()):
    var vertex := indices[index] if not indices.is_empty() else index
    surface.set_normal((normal_basis * normals[vertex]).normalized())
    surface.set_uv(uv[vertex] if not uv.is_empty() else Vector2.ZERO)
    surface.add_vertex(child.transform * vertices[vertex])
    count += 1
  if count > 0:
   surface.index()
   surface.set_material(materials[color])
   surface.commit(merged)
 for child in get_children():
  if child is MeshInstance3D: child.free()
 return merged

func mesh_at(mesh: Mesh, at: Vector3, color: String) -> MeshInstance3D:
 var n := MeshInstance3D.new()
 if mesh is PrimitiveMesh:
  n.set_meta("primitive", mesh)
  n.mesh = ArrayMesh.new()
 else:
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
 return mesh_at(cpu_mesh(surface),at,color)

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

@export var plant_kind := "cocoa_tree"
@export_range(0,3) var ripeness := 3

func branch(a: Vector3,b: Vector3,radius: float,color: String) -> void:
 var mesh := CylinderMesh.new()
 mesh.top_radius = radius*0.62
 mesh.bottom_radius = radius
 mesh.height = a.distance_to(b)
 mesh.radial_segments = 16
 var n := mesh_at(mesh,(a+b)/2,color)
 n.quaternion=Quaternion(Vector3.UP,(b-a).normalized())

func blade(at: Vector3,angle: float,length: float,width: float,color: String,serrated: bool=false) -> void:
 var surface := SurfaceTool.new()
 surface.begin(Mesh.PRIMITIVE_TRIANGLES)
 for segment in range(10):
  var t0 := segment/10.0
  var t1 := (segment+1)/10.0
  for side: float in [-1,1]:
   var w0 := sin(t0*PI)*width*(0.9 if serrated_edge(segment,serrated) else 1.0)
   var w1 := sin(t1*PI)*width*(0.9 if serrated_edge(segment+1,serrated) else 1.0)
   var c0 := Vector3(0,sin(t0*PI)*0.06,t0*length)
   var c1 := Vector3(0,sin(t1*PI)*0.06,t1*length)
   var e0 := Vector3(side*w0,-0.04,t0*length)
   var e1 := Vector3(side*w1,-0.04,t1*length)
   for v in [c0,e0,e1,c0,e1,c1]:
    surface.set_uv(Vector2(v.x/width,v.z/length))
    surface.add_vertex(v)
 surface.generate_normals()
 surface.index()
 var n := mesh_at(cpu_mesh(surface),at,color)
 n.rotation.y=angle
 branch(at,at+Vector3(sin(angle)*length,0,cos(angle)*length),0.009,"91a45d")

func serrated_edge(segment: int,enabled: bool) -> bool:
 return enabled and segment%2==0

func pod(at: Vector3,angle: float,color: String) -> void:
 var sphere := SphereMesh.new()
 sphere.radius=0.13
 sphere.height=0.55
 sphere.radial_segments=12
 sphere.rings=8
 var n := mesh_at(sphere,at,color)
 n.rotation.z=angle
 for rib in range(6):
  var a := rib*TAU/6
  var top := at+Vector3(0,0.21,0).rotated(Vector3.BACK,angle)
  var mid := at+Vector3(cos(a)*0.125,0,sin(a)*0.125).rotated(Vector3.BACK,angle)
  var bottom := at+Vector3(0,-0.21,0).rotated(Vector3.BACK,angle)
  branch(top,mid,0.008,"deac53")
  branch(mid,bottom,0.008,"deac53")

func _ready() -> void:
 set_process(false)
 var key := plant_kind+str(ripeness)
 if mesh_cache.has(key):
  var cached := MeshInstance3D.new()
  cached.mesh=mesh_cache[key]
  add_child(cached)
  return
 beam(Vector3(0,-0.09,0),Vector3(3.5,0.18,3.5),"667848")
 beam(Vector3(0,0.015,0),Vector3(3.2,0.1,3.2),"71543c")
 if plant_kind=="peppermint_field":
  for row in range(3):
   beam(Vector3(-1.0+row,0.1,0),Vector3(0.72,0.15,2.9),"8c6949")
   for col in range(4):
    var at := Vector3(-1.0+row,0.15,-1.1+col*0.72)
    for stalk in range(3):
     var stem := at+Vector3(sin(stalk*2.4)*0.12,0,cos(stalk*2.4)*0.12)
     var height := 0.18+ripeness*0.12
     branch(stem,stem+Vector3(0,height,0),0.018,"60824e")
     for tier in range(2+ripeness):
      for side in range(2):
       blade(stem+Vector3(0,0.12+tier*0.065,0),tier*1.5+side*PI,0.18+ripeness*0.025,0.08,"4e9057" if tier%2 else "74a866",true)
     if ripeness==3:
      round_piece(stem+Vector3(0,height+0.04,0),0.025,0.11,"beabc8")
 else:
  var positions := [Vector3.ZERO] if plant_kind=="cocoa_tree" else [Vector3(-0.85,0,-0.55),Vector3(0.8,0,-0.6),Vector3(0,0,0.85)]
  for at: Vector3 in positions:
   var cocoa := plant_kind=="cocoa_tree"
   var height := 2.2 if cocoa else 1.15
   branch(at,at+Vector3(0,height,0),0.105 if cocoa else 0.045,"75533b")
   for limb in range(7 if cocoa else 5):
    var angle := limb*2.399
    var start := at+Vector3(0,height*0.45+limb*0.12,0)
    var end := start+Vector3(sin(angle)*(0.8 if cocoa else 0.46),0.32,cos(angle)*(0.8 if cocoa else 0.46))
    branch(start,end,0.04 if cocoa else 0.02,"75533b")
    for i in range(8):
     var origin := start.lerp(end,0.22+i*0.105)
     blade(origin,angle+(-0.9 if i%2 else 0.9),0.68 if cocoa else 0.37,0.15 if cocoa else 0.095,"3e7751" if i%2 else "5c915e")
     if not cocoa and ripeness>0:
      var berry := SphereMesh.new()
      berry.radius=0.04
      berry.height=0.08
      berry.radial_segments=8
      berry.rings=4
      for offset in range(2):
       mesh_at(berry,origin+Vector3(0.04+offset*0.05,-0.04,0),"b53b35" if ripeness==3 else "719455")
   for crown in range(6):
    blade(at+Vector3(0,height,0),crown*TAU/6,0.55 if cocoa else 0.3,0.12 if cocoa else 0.07,"6a9862")
   round_piece(at+Vector3(0,0.06,0),0.38 if cocoa else 0.25,0.06,"8c6949")
   if cocoa and ripeness>0:
    for i in range(5):
     pod(at+Vector3(sin(i*2.1)*0.17,0.6+i*0.28,cos(i*2.1)*0.17),sin(i)*0.3,"c98733" if ripeness==3 else "74934d")
 # Merge each material into a static surface; no per-frame plant rebuilding.
 var merged := merge_pieces()
 mesh_cache[key]=merged
 var model := MeshInstance3D.new()
 model.mesh=merged
 add_child(model)
