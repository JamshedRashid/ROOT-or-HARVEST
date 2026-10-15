extends "res://Scripts/Visuals/village_model_tools.gd"
@export var item := "cotton"
func _ready() -> void:
 set_process(false)
 if item=="irrigation_water":
  round_piece(Vector3(0,0.3,0),0.35,0.55,"527b7e")
  round_piece(Vector3(0,0.59,0),0.3,0.015,"88bcc4")
  var handle := ring(Vector3(0,0.65,0),0.32,0.025,"b6bbaa")
  handle.rotation.x=PI/2
 elif item in ["honey","wax","ceramic_bowl"]:
  round_piece(Vector3(0,0.22,0),0.52,0.35,"b49466" if item=="ceramic_bowl" else "bd9a56")
  ring(Vector3(0,0.4,0),0.51,0.04,"e7d1a1")
  if item!="ceramic_bowl": round_piece(Vector3(0,0.41,0),0.45,0.03,"dfb746" if item=="honey" else "e8d58c")
 elif item=="lumber" or item=="clay_lump":
  for i in range(5): beam(Vector3(0,0.1+i*0.12,0),Vector3(1.15,0.1,0.5),"b58b54" if item=="lumber" else "ae754b")
 elif item=="honeycomb":
  for i in range(7):
   var a := i*TAU/6
   var at := Vector3(sin(a)*0.32,0.16,cos(a)*0.32) if i<6 else Vector3(0,0.16,0)
   var n := round_piece(at,0.2,0.2,"d8b456")
   (n.mesh as CylinderMesh).radial_segments=6
   var top := round_piece(at+Vector3.UP*0.11,0.12,0.02,"a98039")
   (top.mesh as CylinderMesh).radial_segments=6
 elif item=="wool" or item=="cotton":
  for i in range(16): ball(Vector3(sin(i*2.4)*0.26,0.2+(i%3)*0.12,cos(i*2.4)*0.26),0.18,"ece5d1")
  if item=="wool": beam(Vector3(0,0.3,0),Vector3(0.17,0.7,0.75),"9b8154")
 elif item=="turkey_meat":
  ball(Vector3(0,0.3,0),0.4,"c0927d",Vector3(1,0.7,1.3))
  for x: float in [-0.35,0.35]:
   ball(Vector3(x,0.2,0.3),0.15,"c0927d",Vector3(0.8,0.8,1.6))
   ball(Vector3(x,0.2,0.56),0.08,"e7dbc0")
 elif item in ["bananas","garlic","soybeans","blueberries","mushrooms","vanilla_beans","lettuce","chardonnay_grapes","cabernet_grapes","pinot_noir_grapes","bamboo_shoots","nectar"]:
  for i in range(9):
   var at := Vector3(sin(i*2.4)*0.28,0.13+(i%3)*0.1,cos(i*2.4)*0.25)
   if item=="mushrooms":
    round_piece(at,0.04,0.15,"e4d8bc")
    ball(at+Vector3.UP*0.12,0.15,"a78662",Vector3(1,0.5,1))
   elif item=="bananas":
    var points: Array[Vector3]=[]
    for j in range(9): points.append(at+Vector3(0,sin(j/8.0*PI)*0.12,-j*0.045))
    curved_tube(points,0.04,"d7bd58")
   elif item in ["vanilla_beans","bamboo_shoots"]:
    rod(at,at+Vector3(0.05,0.4,0),0.025 if item=="vanilla_beans" else 0.09,"886a44" if item=="vanilla_beans" else "a8b078")
   elif item=="lettuce":
    for j in range(6): petal(at,0.28,0.2,j,"71964e")
   elif item=="nectar":
    for j in range(6): petal(at,0.19,0.1,j*TAU/6,"c985a1")
   else:
    var color := "e3d5b9" if item=="garlic" else "aca572" if item=="soybeans" else "586e92" if item=="blueberries" else "c2bc6c" if item=="chardonnay_grapes" else "57486c"
    ball(at,0.09,color)
 else:
  for i in range(6): ball(Vector3(sin(i)*0.3,0.2,cos(i)*0.3),0.18,"9a8f62")
 merge_static()
