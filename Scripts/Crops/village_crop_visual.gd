extends "res://Scripts/Visuals/village_model_tools.gd"
@export var baked_mesh: ArrayMesh
@export var kind := "cotton_field"
@export var stage := 3
static var stages: Dictionary = {}
func fruit(at: Vector3,scale_value: float=1.0) -> void:
 var color := "e7bd54"
 if kind=="cotton_field":
  for i in range(4): ball(at+Vector3(sin(i*2)*0.06,0.04,cos(i*2)*0.06),0.1*scale_value,"f1ead5")
 elif kind=="pumpkin_patch":
  for i in range(10):
   var a := i*TAU/10
   ball(at+Vector3(sin(a)*0.11,0,cos(a)*0.11),0.18*scale_value,"ce752e" if i%2 else "df8c37",Vector3(0.8,1.1,0.8))
  rod(at+Vector3.UP*0.12,at+Vector3(0.04,0.3,0),0.025,"6b7839")
 elif kind=="banana_tree":
  for i in range(7):
   var points: Array[Vector3]=[]
   var a := i*TAU/7
   for j in range(9):
    var t := j/8.0
    points.append(at+Vector3(sin(a)*(0.05+sin(t*PI)*0.12),-t*0.34,cos(a)*(0.05+sin(t*PI)*0.12)))
   curved_tube(points,0.035,"d8bd58" if stage==3 else "83964c")
 elif kind=="apple_tree":
  ball(at,0.11*scale_value,"b64d3c" if stage==3 else "759247",Vector3(1,0.95,1))
  rod(at,at+Vector3.UP*0.16,0.013,"6f5638")
 elif kind=="mushroom_farm":
  round_piece(at,0.045,0.16,"e2d3b4")
  ball(at+Vector3.UP*0.11,0.13,"a78361",Vector3(1,0.5,1))
 elif kind.contains("vines"):
  color="bbbf63" if kind=="chardonnay_vines" else "474463" if kind=="cabernet_vines" else "75517f"
  for i in range(8): ball(at+Vector3(sin(i*2.4)*0.07,-i*0.022,cos(i*2.4)*0.05),0.055,color)
 elif kind=="blueberry_field" or kind=="strawberry_field":
  ball(at,0.055 if kind=="blueberry_field" else 0.075,"4b6486" if kind=="blueberry_field" else "c34b43",Vector3(1,1 if kind=="blueberry_field" else 1.3,1))
 else: ball(at,0.06,"ecdfac")
func _ready() -> void:
 set_process(false)
 if baked_mesh != null:
  var model := MeshInstance3D.new()
  model.mesh = baked_mesh
  add_child(model)
  return
 var key := kind+str(stage)
 if stages.has(key):
  var model := MeshInstance3D.new()
  model.mesh=stages[key]
  add_child(model)
  return
 var growth := 0.24+stage*0.25
 beam(Vector3(0,-0.02,0),Vector3(3.65,0.1,3.65),"6d884b")
 if kind=="clay_field":
  beam(Vector3(0,0.02,0),Vector3(3.35,0.12,3.35),"ac754b")
  for i in range(8):
   ball(Vector3(sin(i*2.4)*1.15,0.12,cos(i*2.4)*1.1),0.25*growth,"be8959",Vector3(1.5,0.3,1))
  for i in range(3): beam(Vector3(-1.1+i*0.42,0.14,-1.25),Vector3(0.38,0.18,0.24),"9f6745")
 elif kind in ["meadow","clover_field"]:
  for i in range(45):
   var at := Vector3(sin(i*2.399)*sqrt(i/45.0)*1.5,0.05,cos(i*2.399)*sqrt(i/45.0)*1.5)
   for leaf_index in range(3): petal(at,0.18*growth,0.13,i+leaf_index*TAU/3,"568346")
   if stage>1 and i%3==0:
    rod(at,at+Vector3.UP*0.14,0.008,"588548")
    for j in range(6): ball(at+Vector3(sin(j)*0.03,0.17,cos(j)*0.03),0.025,"cb7b99" if kind=="clover_field" else "f4e7b7")
 elif kind in ["apple_tree","banana_tree"]:
  for at: Vector3 in [Vector3(-0.65,0,-0.5),Vector3(0.7,0,0.55)]:
   rod(at,at+Vector3.UP*2.1,0.075,"8b7250" if kind=="banana_tree" else "79543c")
   for i in range(7):
    var a := i*2.399
    var branch_end := at+Vector3(sin(a)*0.65,1.5+(i%3)*0.35,cos(a)*0.65)
    if kind!="banana_tree": rod(at+Vector3.UP*1.3,branch_end,0.027,"79543c")
    if kind=="banana_tree":
     petal(at+Vector3.UP*1.9,1.3,0.6,a,"4f8050")
    else:
     for j in range(9): petal(branch_end+Vector3(sin(j)*0.23,0,cos(j)*0.23),0.35,0.18,a+j,"527b47" if j%2 else "6c934f")
    if stage>0 and kind=="apple_tree": fruit(branch_end+Vector3(0,-0.1,0),0.4+0.2*stage)
   if kind=="banana_tree" and stage>0:
    fruit(at+Vector3(0.22,1.45,0.2))
    fruit(at+Vector3(0.22,1.2,0.2))
 elif kind.contains("vines") or kind=="vanilla_field":
  for z: float in [-0.85,0.85]:
   for x: float in [-1.25,0,1.25]:
    rod(Vector3(x,0,z),Vector3(x,1.6,z),0.038,"a38b5b")
   for y: float in [0.75,1.45]: rod(Vector3(-1.4,y,z),Vector3(1.4,y,z),0.018,"b2a67b")
   for i in range(12):
    var x := -1.25+i*0.23
    var at := Vector3(x,0.3+growth*0.9,z)
    rod(Vector3(x,0,z),at,0.018,"6f7042")
    petal(at,0.36,0.25,i*1.5,"527a48")
    if stage>0:
     if kind=="vanilla_field":
      rod(at,at+Vector3(0,-0.24,0),0.02,"9f7a48")
      for j in range(5): petal(at+Vector3(0,0.1,0),0.13,0.06,j*TAU/5,"eee0ac")
     else: fruit(at+Vector3(0,-0.17,0.12))
 else:
  beam(Vector3(0,0.02,0),Vector3(3.3,0.1,3.3),"80664b")
  for row in range(3):
   var z := -1.0+row
   beam(Vector3(0,0.08,z),Vector3(3.1,0.12,0.68),"96754f")
   for col in range(4):
    var at := Vector3(-1.15+col*0.77,0.12,z)
    if kind=="mushroom_farm":
     pass
    elif kind=="lettuce_field":
     for j in range(10): petal(at,0.35*growth,0.3*growth,j*2.4,"6b934f" if j%2 else "7a9d57")
     ball(at+Vector3.UP*0.07,0.15*growth,"7a9d57")
    elif kind=="garlic_farm":
     if stage>0:
      for j in range(5): ball(at+Vector3(sin(j)*0.03,0.06,cos(j)*0.03),0.055,"e4d6b5")
     for j in range(5): petal(at,0.68*growth,0.055,j*2.4,"6c8b48")
    elif kind=="bamboo_shoot_patch":
     for j in range(3):
      var shoot := CylinderMesh.new()
      shoot.top_radius=0.01
      shoot.bottom_radius=0.13*(1-j*0.18)*growth
      shoot.height=0.4*growth
      mesh_at(shoot,at+Vector3(0,0.2*growth+j*0.14*growth,0),"adb17c" if j%2 else "89955b")
    else:
     var height := (0.75 if kind in ["cotton_field","soybeans_farm"] else 0.4)*growth
     rod(at,at+Vector3.UP*height,0.018,"65834b")
     for j in range(7):
      var location := at+Vector3(0,0.07+j*height/9,0)
      petal(location,0.26*growth,0.15,j*2.4,"5b8248" if j%2 else "70964f")
      if stage>0 and j%2==0:
       if kind=="soybeans_farm": ball(location+Vector3(0.13,0,0),0.045,"91a45b",Vector3(0.6,0.7,2))
       else: fruit(location+Vector3(sin(j)*0.14,0.04,cos(j)*0.14),growth)
  if kind=="mushroom_farm":
   for x: float in [-1.55,1.55]:
    for z: float in [-1.3,1.3]: rod(Vector3(x,0,z),Vector3(x,1.8,z),0.045,"977a52")
   for tier in range(2):
    for row in range(3):
     var z := -0.9+row*0.9
     beam(Vector3(0,0.35+tier*0.65,z),Vector3(2.85,0.12,0.6),"a08054")
     rod(Vector3(-1.3,0.49+tier*0.65,z),Vector3(1.3,0.49+tier*0.65,z),0.13,"775b3e")
     for col in range(5): fruit(Vector3(-1.05+col*0.52,0.67+tier*0.65,z),growth)
   var shade := beam(Vector3(0,1.85,0),Vector3(3.5,0.07,3.1),"56726a")
   shade.rotation.z=0.08
   for i in range(15): rod(Vector3(-1.5+i*0.21,1.9+(-1.5+i*0.21)*0.08,-1.5),Vector3(-1.5+i*0.21,1.9+(-1.5+i*0.21)*0.08,1.5),0.012,"a9946c")
 stages[key]=merge_static()
