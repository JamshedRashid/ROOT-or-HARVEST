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

func ball(at: Vector3,radius: float,color: String,stretch: Vector3=Vector3.ONE) -> MeshInstance3D:
 var mesh := SphereMesh.new()
 mesh.radius=radius
 mesh.height=radius*2
 mesh.radial_segments=16
 mesh.rings=8
 var n := mesh_at(mesh,at,color)
 n.scale=stretch
 return n
func rod(a: Vector3,b: Vector3,radius: float,color: String) -> MeshInstance3D:
 var n := round_piece((a+b)/2,radius,a.distance_to(b),color)
 if a.distance_to(b)>0.001: n.quaternion=Quaternion(Vector3.UP,(b-a).normalized())
 return n
func petal(at: Vector3,length: float,width: float,angle: float,color: String) -> void:
 var st := SurfaceTool.new()
 st.begin(Mesh.PRIMITIVE_TRIANGLES)
 var rows: Array[Vector3] = []
 for i in range(9):
  var t := float(i)/8
  var bend := sin(t*PI)*length*0.15
  for side in [-1,1]: rows.append(Vector3(side*sin(t*PI)*width*0.5,bend,t*length))
 for i in range(8):
  for idx in [i*2,i*2+1,i*2+2,i*2+1,i*2+3,i*2+2]:
   st.set_uv(Vector2(rows[idx].x,rows[idx].z))
   st.add_vertex(rows[idx])
 st.generate_normals()
 st.index()
 var n := mesh_at(st.commit(),at,color)
 n.rotation.y=angle
func ring(at: Vector3,radius: float,thickness: float,color: String) -> MeshInstance3D:
 var mesh := TorusMesh.new()
 mesh.inner_radius=maxf(0.001,radius-thickness)
 mesh.outer_radius=radius+thickness
 mesh.rings=32
 mesh.ring_segments=8
 return mesh_at(mesh,at,color)
func merge_static(exclude: Array[Node]=[]) -> ArrayMesh:
 var merged := ArrayMesh.new()
 for color: String in materials:
  var surface := SurfaceTool.new()
  surface.begin(Mesh.PRIMITIVE_TRIANGLES)
  var count := 0
  for child in get_children():
   if child is MeshInstance3D and child not in exclude and child.material_override==materials[color]:
    surface.append_from(child.mesh,0,child.transform)
    count+=1
  if count==0: continue
  surface.set_material(materials[color])
  surface.commit(merged)
 for child in get_children():
  if child is MeshInstance3D and child not in exclude: child.free()
 var model := MeshInstance3D.new()
 model.mesh=merged
 add_child(model)
 return merged

func curved_tube(points: Array[Vector3],radius: float,color: String) -> void:
 var mesh := SurfaceTool.new()
 mesh.begin(Mesh.PRIMITIVE_TRIANGLES)
 var vertices: Array[Vector3] = []
 for i in range(points.size()):
  var tangent: Vector3 = (points[mini(i+1,points.size()-1)]-points[maxi(0,i-1)]).normalized()
  var side := tangent.cross(Vector3.RIGHT).normalized()
  if side.length_squared()<0.1: side=tangent.cross(Vector3.UP).normalized()
  var up := tangent.cross(side).normalized()
  var taper := pow(sin((float(i)+0.3)/(points.size()-0.4)*PI),0.4)
  for j in range(10): vertices.append(points[i]+(side*cos(j*TAU/10)+up*sin(j*TAU/10))*radius*maxf(0.12,taper))
 for i in range(points.size()-1):
  for j in range(10):
   var k := (j+1)%10
   for idx in [i*10+j,(i+1)*10+j,(i+1)*10+k,i*10+j,(i+1)*10+k,i*10+k]:
    mesh.set_uv(Vector2(vertices[idx].x,vertices[idx].y))
    mesh.add_vertex(vertices[idx])
 mesh.generate_normals()
 mesh.index()
 mesh_at(mesh.commit(),Vector3.ZERO,color)
