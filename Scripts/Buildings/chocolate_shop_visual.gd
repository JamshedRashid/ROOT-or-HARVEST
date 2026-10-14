extends "res://Scripts/Buildings/chocolate_visual_tools.gd"
# Original brick atelier: copper barrel vault, arched frontage and octagonal roaster tower.
func arch(at: Vector3,width: float,height: float,color: String) -> void:
 for side in [-1,1]: beam(at+Vector3(side*width,0,0),Vector3(0.1,height,0.12),color)
 for i in range(24):
  var a := i*PI/24
  var b := (i+1)*PI/24
  var v1 := at+Vector3(cos(a)*width,height/2+sin(a)*width,0)
  var v2 := at+Vector3(cos(b)*width,height/2+sin(b)*width,0)
  var n := beam((v1+v2)/2,Vector3(v1.distance_to(v2)+0.04,0.1,0.12),color)
  n.rotation.z=atan2(v2.y-v1.y,v2.x-v1.x)
func _ready() -> void:
 set_process(false)
 beam(Vector3(0,0.1,0),Vector3(7.1,0.2,7.1),"b8a18a")
 beam(Vector3(-0.45,1.55,-0.35),Vector3(4.6,2.9,4.4),"975d42")
 # Brick courses and offset mortar joints give the atelier its masonry identity.
 for row in range(12):
  for col in range(16):
   beam(Vector3(-2.6+col*0.28+(row%2)*0.14,0.3+row*0.22,1.89),Vector3(0.265,0.195,0.055),"ae7050" if (row+col)%3 else "9d684d")
 # Barrel roof with standing copper seams; no tiled pitched roof or striped awning.
 var roof := SurfaceTool.new()
 roof.begin(Mesh.PRIMITIVE_TRIANGLES)
 for i in range(48):
  var a := i*PI/48
  var b := (i+1)*PI/48
  var l := Vector3(-0.45+cos(a)*2.55,3.0+sin(a)*1.45,-2.9)
  var r := Vector3(-0.45+cos(b)*2.55,3.0+sin(b)*1.45,-2.9)
  for v in [l,r,r+Vector3(0,0,5.65),l,r+Vector3(0,0,5.65),l+Vector3(0,0,5.65)]:
   roof.set_uv(Vector2(v.x,v.z))
   roof.add_vertex(v)
 roof.generate_normals()
 roof.index()
 mesh_at(roof.commit(),Vector3.ZERO,"477c79")
 for i in range(17):
  var a := i*PI/16
  beam(Vector3(-0.45+cos(a)*2.57,3.02+sin(a)*1.45,-0.075),Vector3(0.045,0.05,5.75),"aa8654")
 # Closed semicircular gables and a radial timber grille beneath the barrel vault.
 for z: float in [-2.85,2.7]:
  var gable := SurfaceTool.new()
  gable.begin(Mesh.PRIMITIVE_TRIANGLES)
  for i in range(48):
   for v in [Vector3(-0.45,3.0,z),Vector3(-0.45+cos(i*PI/48)*2.54,3.0+sin(i*PI/48)*1.43,z),Vector3(-0.45+cos((i+1)*PI/48)*2.54,3.0+sin((i+1)*PI/48)*1.43,z)]:
    gable.set_uv(Vector2(v.x,v.y))
    gable.add_vertex(v)
  gable.generate_normals()
  gable.index()
  mesh_at(gable.commit(),Vector3.ZERO,"975d42")
 for i in range(13):
  var a := i*PI/12
  var end := Vector3(-0.45+cos(a)*0.95,3.1+sin(a)*0.95,2.73)
  var start := Vector3(-0.45,3.1,2.73)
  var spoke := beam((end+start)/2,Vector3(start.distance_to(end),0.045,0.05),"aa8654")
  spoke.rotation.z=a
 # Three recessed arched window bays, warm timber and clear display glass.
 for x: float in [-1.95,-0.5,0.95]:
  beam(Vector3(x,1.6,1.98),Vector3(1.15,1.95,0.08),"355f55")
  beam(Vector3(x,1.67,2.04),Vector3(0.95,1.55,0.05),"8eb5b2")
  arch(Vector3(x,1.65,2.12),0.6,1.65,"ecd8a1")
  for offset: float in [-0.27,0,0.27]: beam(Vector3(x+offset,1.67,2.13),Vector3(0.035,1.55,0.06),"aa8654")
  beam(Vector3(x,0.67,2.2),Vector3(1.34,0.13,0.43),"aa8654")
 # Separate octagonal roasting turret with copper cap and carved bands.
 var tower := CylinderMesh.new()
 tower.radial_segments=8
 tower.top_radius=0.9
 tower.bottom_radius=0.9
 tower.height=3.7
 mesh_at(tower,Vector3(2.45,1.98,-1.35),"e6d6b5")
 for y: float in [0.35,1.0,3.45,3.8]: round_piece(Vector3(2.45,y,-1.35),0.98,0.13,"aa8654")
 var cap := CylinderMesh.new()
 cap.radial_segments=8
 cap.top_radius=0.22
 cap.bottom_radius=1.13
 cap.height=0.8
 mesh_at(cap,Vector3(2.45,4.28,-1.35),"477c79")
 round_piece(Vector3(2.45,4.85,-1.35),0.21,0.35,"aa8654")
 for i in range(8):
  var a := i*TAU/8
  var vent := beam(Vector3(2.45+sin(a)*0.88,2.75,-1.35+cos(a)*0.88),Vector3(0.28,0.65,0.07),"355f55")
  vent.rotation.y=a
 beam(Vector3(-0.5,3.1,2.82),Vector3(3.6,0.57,0.16),"432a21")
 var sign := Label3D.new()
 sign.text="ROOTS CHOCOLATE"
 sign.position=Vector3(-0.5,3.1,2.94)
 sign.font_size=48
 sign.pixel_size=0.007
 sign.outline_size=0
 sign.modulate=Color("ecd8a1")
 add_child(sign)
 # Raised entry terrace, carved railings and cocoa planters.
 for step in range(3): beam(Vector3(-0.5,0.16+step*0.09,2.7-step*0.22),Vector3(4.5,0.12,0.8),"b8a18a")
 for x: float in [-2.85,2.05]:
  round_piece(Vector3(x,0.39,2.8),0.3,0.5,"9d684d")
  for i in range(7): leaf(Vector3(x+sin(i)*0.2,0.8+i*0.065,2.8+cos(i)*0.18),Vector3(0.38,0.16,0.26))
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
 var architecture := MeshInstance3D.new()
 architecture.mesh=merged
 add_child(architecture)
 for i in range(3):
  var goods := load("res://Scenes/Buildings/"+["chocolate_bar","fancy_cake","decorated_cake"][i]+"_product.tscn").instantiate() as Node3D
  goods.position=Vector3(-1.95+i*1.45,0.75,2.15)
  goods.scale=Vector3.ONE*0.38
  add_child(goods)
