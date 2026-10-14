extends "res://Scripts/Crops/specialty_plant_visual.gd"
## Cultivated plots have neat spacing, coppice stools and low timber rails.
func _ready() -> void:
 set_process(false)
 var key := plant_kind+str(ripeness)
 if mesh_cache.has(key):
  var cached := MeshInstance3D.new()
  cached.mesh=mesh_cache[key]
  add_child(cached)
  return
 beam(Vector3(0,-0.06,0),Vector3(3.6,0.16,3.6),"688349")
 beam(Vector3(0,0.025,0),Vector3(3.2,0.1,3.2),"84674d")
 for x: float in [-1.65,1.65]:
  for z: float in [-1.65,1.65]:
   round_piece(Vector3(x,0.32,z),0.05,0.58,"987d55")
  beam(Vector3(x,0.35,0),Vector3(0.055,0.06,3.3),"b59a69")
 var growth := 0.2+ripeness*0.26
 for at: Vector3 in [Vector3(-0.8,0,-0.75),Vector3(0.85,0,-0.65),Vector3(0,0,0.9)]:
  round_piece(at+Vector3(0,0.07,0),0.22,0.12,"84674d")
  var height := (2.4 if plant_kind=="tree_farm" else 2.65 if plant_kind=="oak_tree_farm" else 3.05)*growth
  branch(at,at+Vector3(0,height,0),0.075*growth,"77543d")
  if plant_kind=="tree_farm":
   for tier in range(4):
    var canopy := CylinderMesh.new()
    canopy.radial_segments=24
    canopy.top_radius=0.09*growth
    canopy.bottom_radius=(0.62-tier*0.105)*growth
    canopy.height=0.65*growth
    mesh_at(canopy,at+Vector3(0,height*(0.45+tier*0.16),0),"44705b" if tier%2 else "547e58")
    for spray in range(10):
     var a := spray*TAU/10+tier*0.25
     blade(at+Vector3(sin(a)*(0.4-tier*0.07)*growth,height*(0.45+tier*0.16),cos(a)*(0.4-tier*0.07)*growth),a,0.18*growth,0.035*growth,"71936b")
  else:
   for limb in range(9 if plant_kind=="oak_tree_farm" else 7):
    var a := limb*2.399
    var start := at+Vector3(0,height*(0.45+limb*0.055),0)
    var end := start+Vector3(sin(a)*(0.75 if plant_kind=="oak_tree_farm" else 0.55)*growth,0.25*growth,cos(a)*(0.75 if plant_kind=="oak_tree_farm" else 0.55)*growth)
    branch(start,end,0.026*growth,"77543d")
    for leaf in range(6):
     var origin := start.lerp(end,0.3+leaf*0.12)
     blade(origin,a+(-0.7 if leaf%2 else 0.7),0.48*growth,0.15*growth,"9b663f" if plant_kind=="red_oak_tree_farm" and leaf%2 else "b77b48" if plant_kind=="red_oak_tree_farm" else "568051" if leaf%2 else "799855",true)
   for cluster in range(8):
    var a := cluster*TAU/8
    var center := at+Vector3(sin(a)*0.35*growth,height*(0.77+(cluster%2)*0.12),cos(a)*0.35*growth)
    for fan in range(7):
     blade(center,a+fan*TAU/7,0.52*growth,0.18*growth,"9b663f" if plant_kind=="red_oak_tree_farm" and fan%2 else "b77b48" if plant_kind=="red_oak_tree_farm" else "568051" if fan%2 else "799855",true)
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
 mesh_cache[key]=merged
 var model := MeshInstance3D.new()
 model.mesh=merged
 add_child(model)
