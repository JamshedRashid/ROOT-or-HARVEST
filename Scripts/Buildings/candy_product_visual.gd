extends "res://Scripts/Buildings/cafe_visual.gd"
@export var product := "candy_canes"
func material(color: String) -> StandardMaterial3D:
 var m := super.material(color)
 m.albedo_texture=null
 m.roughness=0.28 if color!="fff0db" else 0.82
 return m

func candy_cane(at: Vector3) -> void:
 var points: Array[Vector3] = []
 for i in range(29): points.append(at+Vector3(0,i*1.1/28,0))
 for i in range(1,37):
  var a := i*PI/36
  points.append(at+Vector3(0.24-0.24*cos(a),1.1+0.24*sin(a),0))
 var surface := SurfaceTool.new()
 surface.begin(Mesh.PRIMITIVE_TRIANGLES)
 for segment in range(points.size()-1):
  var tangent := (points[segment+1]-points[maxi(0,segment-1)]).normalized()
  var next_tangent := (points[mini(points.size()-1,segment+2)]-points[segment]).normalized()
  var side := Vector3(tangent.y,-tangent.x,0)
  var next_side := Vector3(next_tangent.y,-next_tangent.x,0)
  var color := Color("b94652") if int(segment/3)%2 else Color("fff0db")
  for ring in range(20):
   var a := ring*TAU/20
   var b := (ring+1)*TAU/20
   var na := side*cos(a)+Vector3.BACK*sin(a)
   var nb := side*cos(b)+Vector3.BACK*sin(b)
   var next_na := next_side*cos(a)+Vector3.BACK*sin(a)
   var next_nb := next_side*cos(b)+Vector3.BACK*sin(b)
   var verts := [points[segment]+na*0.085,points[segment+1]+next_na*0.085,points[segment+1]+next_nb*0.085,points[segment]+na*0.085,points[segment+1]+next_nb*0.085,points[segment]+nb*0.085]
   var normals := [na,next_na,next_nb,na,next_nb,nb]
   for i in range(6):
    surface.set_color(color)
    surface.set_normal(normals[i])
    surface.add_vertex(verts[i])
 surface.index()
 var m := StandardMaterial3D.new()
 m.vertex_color_use_as_albedo=true
 m.roughness=0.22
 m.cull_mode=BaseMaterial3D.CULL_DISABLED
 m.set_flag(BaseMaterial3D.FLAG_DONT_RECEIVE_SHADOWS,true)
 var mesh := MeshInstance3D.new()
 mesh.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
 mesh.mesh=surface.commit()
 mesh.material_override=m
 add_child(mesh)
 for tip: Vector3 in [points[0],points[-1]]:
  var cap := SphereMesh.new()
  cap.radius=0.085
  cap.height=0.17
  mesh_at(cap,tip,"fff0db")
func corn(at: Vector3) -> void:
 for i in range(3):
  var mesh := CylinderMesh.new()
  mesh.radial_segments=24
  mesh.bottom_radius=0.38-i*0.11
  mesh.top_radius=0.27-i*0.11
  mesh.height=0.32
  var sweet := mesh_at(mesh,at+Vector3(0,i*0.32,0),["e8c84a","e59a38","fff0db"][i])
  sweet.scale.z=0.5
func _ready() -> void:
 set_process(false)
 if product=="candy_canes":
  candy_cane(Vector3(-0.35,0,0))
  candy_cane(Vector3(0.25,0,0.12))
 elif product=="candy_corn":
  for at: Vector3 in [Vector3(-0.4,0,0.2),Vector3(0.4,0,0.2),Vector3(0,0,-0.35)]: corn(at)
 elif product=="chocolate_covered_strawberries":
  for x: float in [-0.42,0,0.42]:
   var fruit := SphereMesh.new()
   fruit.radius=0.26
   fruit.height=0.64
   mesh_at(fruit,Vector3(x,0.36,0),"ad433e")
   var chocolate := SphereMesh.new()
   chocolate.radius=0.265
   chocolate.height=0.43
   mesh_at(chocolate,Vector3(x,0.24,0),"59382e")
   for seed in range(14):
    var a := seed*2.399
    var y := 0.38+(seed%3)*0.075
    var dot := SphereMesh.new()
    dot.radius=0.012
    dot.height=0.036
    mesh_at(dot,Vector3(x+sin(a)*0.23,y,cos(a)*0.23),"efc999")
   for angle in range(5):
    var petal := SphereMesh.new()
    petal.radius=0.12
    petal.height=0.06
    mesh_at(petal,Vector3(x+sin(angle*TAU/5)*0.1,0.68,cos(angle*TAU/5)*0.1),"638650")
 elif product=="trick_or_treat_bag":
  beam(Vector3(0,0.08,0),Vector3(1.2,0.14,0.6),"a9633e")
  for z: float in [-0.28,0.28]:
   beam(Vector3(0,0.5,z),Vector3(1.2,0.95,0.075),"a9633e")
  for x: float in [-0.56,0.56]:
   beam(Vector3(x,0.5,0),Vector3(0.08,0.95,0.6),"a9633e")
  for i in range(9):
   beam(Vector3(-0.45+i*0.11,0.85,0.33),Vector3(0.035,0.06,0.015),"fff0db")
  for x: float in [-0.18,0.05,0.28]:
   beam(Vector3(x,0.95,-0.12),Vector3(0.19,0.15,0.3),"59382e")
  var handle := TorusMesh.new()
  handle.inner_radius=0.32
  handle.outer_radius=0.39
  var n := mesh_at(handle,Vector3(0,1.05,0),"71533b")
  n.rotation.x=PI/2
  corn(Vector3(-0.35,0.7,0))
  candy_cane(Vector3(0.3,0.65,0))
 else:
  for at: Vector3 in [Vector3(-0.4,0.28,0),Vector3(0.15,0.28,0.15),Vector3(-0.1,0.75,0.05)]:
   round_piece(at,0.28,0.34,"fff0db")
   for side: float in [-1,1]:
    var cap := SphereMesh.new()
    cap.radius=0.28
    cap.height=0.13
    mesh_at(cap,at+Vector3(0,side*0.17,0),"fff0db")
