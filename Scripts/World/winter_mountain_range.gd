extends RefCounted
## Cached, identical mountain geometry and height samples for Solo, host and clients.
const HEIGHT_MULTIPLIER := 1.35
static var cache: Dictionary = {}
var samples: Dictionary = {}
var peaks: Array[Dictionary] = []
var old_peak := 0.0
var target_peak := 0.0

func configure(terrain: Node3D) -> void:
 var key := str(terrain.village)+str(terrain.base_y)
 if cache.has(key):
  var entry: Dictionary=cache[key]
  samples=entry.samples;peaks.assign(entry.peaks);old_peak=entry.old_peak;target_peak=entry.target_peak
  return
 for x in range(int(terrain.center.x)-190,int(terrain.village.end.x),4):
  for z in range(int(terrain.center.z)-190,int(terrain.village.position.y),4):
   old_peak=maxf(old_peak,terrain.base_height_at(x,z)-terrain.base_y)
 target_peak=old_peak*HEIGHT_MULTIPLIER
 var specs := [[1,-133.0,-70.0,102.0,0.90],[3,-55.0,-73.0,102.0,1.0],[5,21.0,-70.0,86.0,0.87],[7,-105.0,-133.0,110.0,0.94],[9,-12.0,-135.0,106.0,0.92]]
 for spec: Array in specs:
  var scene: Node3D=load("res://Assets/Models/WinterMountains/Fbx/Mountain_winter_%03d.fbx" % int(spec[0])).instantiate()
  var faces: Array[Vector3]=[]
  collect(scene,Transform3D.IDENTITY,faces)
  scene.free()
  var bounds:=AABB(faces[0],Vector3.ZERO)
  for vertex: Vector3 in faces: bounds=bounds.expand(vertex)
  var scale:=Vector3(float(spec[3])/bounds.size.x,target_peak*float(spec[4])/bounds.size.y,100.0/bounds.size.z)
  var origin:=Vector3(terrain.center.x+float(spec[1]),terrain.base_y-0.1,terrain.village.position.y+float(spec[2]))
  var center:=Vector3(bounds.get_center().x,bounds.position.y,bounds.get_center().z)
  var geometry:=PackedVector3Array()
  for v: Vector3 in faces:geometry.append((v-center)*scale+origin)
  # Keep the authored UVs/materials in the visual scene; geometry is used for collision and height.
  peaks.append({"id":int(spec[0]),"origin":origin,"center":center,"scale":scale,"faces":geometry})
  rasterize(geometry)
 cache[key]={"samples":samples,"peaks":peaks,"old_peak":old_peak,"target_peak":target_peak}

func collect(node: Node3D, parent_transform: Transform3D, faces: Array[Vector3]) -> void:
 var transform:=parent_transform*node.transform
 if node is MeshInstance3D:
  for vertex: Vector3 in node.mesh.get_faces():faces.append(transform*vertex)
 for child in node.get_children():
  if child is Node3D:collect(child,transform,faces)

func rasterize(faces: PackedVector3Array) -> void:
 for i in range(0,faces.size(),3):
  var a:=faces[i];var b:=faces[i+1];var c:=faces[i+2]
  var denom: float=(b.z-c.z)*(a.x-c.x)+(c.x-b.x)*(a.z-c.z)
  if absf(denom)<0.00001:continue
  for x in range(floori(minf(a.x,minf(b.x,c.x))),ceili(maxf(a.x,maxf(b.x,c.x)))+1):
   for z in range(floori(minf(a.z,minf(b.z,c.z))),ceili(maxf(a.z,maxf(b.z,c.z)))+1):
    var u: float=((b.z-c.z)*(x-c.x)+(c.x-b.x)*(z-c.z))/denom
    var v: float=((c.z-a.z)*(x-c.x)+(a.x-c.x)*(z-c.z))/denom
    if u>=-0.001 and v>=-0.001 and u+v<=1.001:
     var at:=Vector2i(x,z)
     samples[at]=maxf(float(samples.get(at,-10000)),u*a.y+v*b.y+(1-u-v)*c.y)

func height(x: float,z: float, fallback: float) -> float:
 var cell:=Vector2i(floori(x),floori(z))
 var a:=float(samples.get(cell,fallback))
 var b:=float(samples.get(cell+Vector2i(1,0),fallback))
 var c:=float(samples.get(cell+Vector2i(0,1),fallback))
 var d:=float(samples.get(cell+Vector2i.ONE,fallback))
 return maxf(fallback,lerpf(lerpf(a,b,x-floorf(x)),lerpf(c,d,x-floorf(x)),z-floorf(z)))

func build(terrain: Node3D) -> void:
 var root:=Node3D.new()
 root.name="WinterMountainRange"
 terrain.add_child(root)
 for peak: Dictionary in peaks:
  var body:=StaticBody3D.new()
  body.add_to_group("exploration_ground")
  var shape:=CollisionShape3D.new()
  var triangles:=ConcavePolygonShape3D.new()
  triangles.set_faces(peak.faces)
  triangles.backface_collision=true
  shape.shape=triangles
  body.add_child(shape)
  root.add_child(body)
  if DisplayServer.get_name() != "headless":
   var visual: Node3D=load("res://Assets/Models/WinterMountains/Fbx/Mountain_winter_%03d.fbx" % int(peak.id)).instantiate()
   var wrapper:=Node3D.new()
   root.add_child(wrapper)
   wrapper.position=peak.origin
   wrapper.scale=peak.scale
   wrapper.add_child(visual)
   visual.position-=peak.center
   for mesh: MeshInstance3D in visual.find_children("*","MeshInstance3D",true,false):
    var material:=ShaderMaterial.new()
    material.shader=preload("res://Assets/Shaders/mossy_mountains.gdshader")
    material.set_shader_parameter("base_height",terrain.base_y)
    material.set_shader_parameter("summit_height",target_peak)
    mesh.material_override=material
    mesh.visibility_range_end=650
    mesh.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
