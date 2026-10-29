extends "res://Scripts/Visuals/village_model_tools.gd"
@export var kind := "pantry"
static var models: Dictionary = {}
static var captions: Dictionary = {}
var moving: Array[Node3D] = []
var livestock: Array[Node3D] = []
var phase := 0.0
func pitched(at: Vector3,width: float,depth: float,color: String,steepness: float=0.45) -> void:
 for side in [-1,1]:
  var n := beam(at+Vector3(side*width*0.25,0,0),Vector3(width*0.59,0.1,depth),color)
  n.rotation.z=-side*steepness
  for i in range(8):
   var seam := beam(at+Vector3(side*width*0.25,0.08,-depth/2+0.1+i*depth/8),Vector3(width*0.59,0.025,0.035),"b1a17b")
   seam.rotation.z=-side*steepness
func fence(width: float,depth: float) -> void:
 for side in [-1,1]:
  for i in range(7): rod(Vector3(side*width/2,0,-depth/2+i*depth/6),Vector3(side*width/2,0.9,-depth/2+i*depth/6),0.045,"a58b5c")
  for y: float in [0.35,0.7]: rod(Vector3(side*width/2,y,-depth/2),Vector3(side*width/2,y,depth/2),0.033,"b49d6b")
 for i in range(8): rod(Vector3(-width/2+i*width/7,0,-depth/2),Vector3(-width/2+i*width/7,0.9,-depth/2),0.04,"a58b5c")
func jar(at: Vector3,color: String) -> void:
 ball(at+Vector3.UP*0.3,0.25,color,Vector3(1,1.3,1))
 round_piece(at+Vector3.UP*0.6,0.14,0.13,color)
 ring(at+Vector3.UP*0.68,0.15,0.025,"dbc69a")
func paint_sign(text: String,at: Vector3,width: float) -> void:
 beam(at,Vector3(width,0.42,0.1),"355f55")
 var label := Label3D.new()
 label.text=text
 label.position=at+Vector3(0,0,0.065)
 label.font_size=42
 label.pixel_size=0.006
 label.outline_size=0
 label.modulate=Color("f0dfb6")
 add_child(label)
func vehicle(at: Vector3,type: String) -> void:
 var tractor := type=="tractor"
 beam(at+Vector3(0,0.47,0),Vector3(1.15,0.24,2.0 if tractor else 1.6),"355f55")
 beam(at+Vector3(0,0.79,-0.4),Vector3(0.85,0.56,0.9),"b44e43" if tractor else "54847a")
 beam(at+Vector3(0,0.78,0.45),Vector3(0.6,0.13,0.55),"544b3f")
 for x: float in [-0.65,0.65]:
  for z: float in [-0.65,0.65]:
   var tire := round_piece(at+Vector3(x,0.4,z),0.41 if tractor and z>0 else 0.3,0.25,"393d37")
   tire.rotation.z=PI/2
   var hub := round_piece(at+Vector3(x+signf(x)*0.14,0.4,z),0.18,0.04,"b5a272")
   hub.rotation.z=PI/2
   for j in range(12):
    var a := j*TAU/12
    var tread := beam(at+Vector3(x,0.4+sin(a)*0.31,z+cos(a)*0.31),Vector3(0.29,0.055,0.09),"4b4c41")
    tread.rotation.x=a
 if tractor:
  for x: float in [-0.45,0.45]: rod(at+Vector3(x,0.7,0.8),at+Vector3(x,1.65,0.8),0.035,"b6aa80")
  beam(at+Vector3(0,1.7,0.4),Vector3(1.4,0.1,1.3),"dcc995")
  round_piece(at+Vector3(0.38,1.15,-0.75),0.045,0.8,"5b635c")
 for x: float in [-0.29,0.29]: ball(at+Vector3(x,0.88,-0.91 if tractor else -0.81),0.09,"f2d895",Vector3(1,1,0.35))
func animal(at: Vector3,type: String) -> void:
 if type=="sheep":
  for i in range(20):
   var a := i*2.399
   ball(at+Vector3(sin(a)*0.28,0.6+(i%3)*0.07,cos(a)*0.4),0.15,"e9e0c7")
  ball(at+Vector3(0,0.78,-0.48),0.17,"5c574a",Vector3(0.8,0.9,1.25))
  for x: float in [-0.2,0.2]:
   for z: float in [-0.28,0.28]: rod(at+Vector3(x,0,z),at+Vector3(x,0.5,z),0.035,"5c574a")
 else:
  ball(at+Vector3.UP*0.47,0.3,"6b5142",Vector3(1,1.2,1.3))
  ball(at+Vector3(0,0.8,-0.24),0.1,"779596")
  ball(at+Vector3(0,0.76,-0.33),0.045,"b75742",Vector3(0.6,1.8,0.7))
  ball(at+Vector3(0,0.82,-0.37),0.035,"c99d53",Vector3(0.7,0.5,1.6))
  for x: float in [-0.075,0.075]: ball(at+Vector3(x,0.84,-0.28),0.018,"383d35")
  for i in range(9):
   var a := -1.2+i*0.3
   var feather := ball(at+Vector3(sin(a)*0.31,0.62+cos(a)*0.35,0.3),0.12,"a5744a" if i%2 else "77533e",Vector3(0.6,2,0.3))
   feather.rotation.z=-a
  for x: float in [-0.09,0.09]: rod(at+Vector3(x,0,0),at+Vector3(x,0.35,0),0.015,"b39b62")
func friends_visual() -> bool:
 var ancestor: Node = self
 while ancestor != null and not ancestor is Building: ancestor = ancestor.get_parent()
 return ancestor is Building and preload("res://Scripts/Multiplayer/valley_livestock.gd").enabled(ancestor)
func visual_key() -> String:
 return kind+":friends" if friends_visual() and kind in ["sheep_pen","turkey_ranch"] else kind
func _ready() -> void:
 set_process(false)
 # Static models are cached; only pump sails animate independently.
 if models.has(visual_key()) and kind!="wind_pump":
  var cached := MeshInstance3D.new()
  cached.mesh=models[visual_key()]
  add_child(cached)
  for info: Dictionary in captions.get(visual_key(),[]):
   var label := Label3D.new()
   label.text=info.text
   label.position=info.position
   label.font_size=42
   label.pixel_size=0.006
   label.outline_size=0
   label.modulate=Color("f0dfb6")
   add_child(label)
  spawn_livestock()
  return
 var width := 6.6 if kind in ["turkey_ranch","sheep_pen","lumber_yard","farm_tractor","atv","artisan_bakery","lumber_mill","pottery_shop","compost_yard","beehive"] else 3.5
 beam(Vector3(0,-0.03,0),Vector3(width,0.14,width),"a89b76" if kind not in ["turkey_ranch","sheep_pen","beehive"] else "7d9153")
 if kind in ["turkey_ranch","sheep_pen"]:
  fence(6,6)
  if kind=="sheep_pen":
   beam(Vector3(-1.55,0.2,-1.9),Vector3(2.5,0.4,1.8),"ae9670")
   beam(Vector3(-1.55,1.18,-2.75),Vector3(2.5,1.65,0.1),"b7a076")
   for x: float in [-2.8,-0.3]:
    for z: float in [-2.7,-1.0]: rod(Vector3(x,0,z),Vector3(x,2.25,z),0.065,"a58c61")
   var shelter := beam(Vector3(-1.55,2.32,-1.85),Vector3(3.1,0.1,2.4),"668579")
   shelter.rotation.z=-0.14
   beam(Vector3(1.6,0.32,-1.8),Vector3(2,0.35,1.5),"b6a075")
   for i in range(3):
    if friends_visual():
     beam(Vector3(1+i*0.5,0.65,-1.8),Vector3(0.43,0.35,0.5),"d4b96d")
     beam(Vector3(1+i*0.5,0.83,-1.8),Vector3(0.045,0.025,0.51),"886d46")
    else: ball(Vector3(1+i*0.5,0.65,-1.8),0.24,"e6ddc8",Vector3(1.0,0.8,1.2))
  else:
   for x: float in [-2.5,0,2.5]: rod(Vector3(x,0,-1.8),Vector3(x,2,-1.8),0.07,"a38b62")
   for x: float in [-2.5,2.5]: beam(Vector3(x,0.9,-2.3),Vector3(0.12,1.8,1.2),"a58d65")
   pitched(Vector3(0,2.4,-1.9),5.7,2.1,"54796f" if kind=="sheep_pen" else "aa7351",0.35)
   for x in range(21): beam(Vector3(-2.5+x*0.25,1,-2.8),Vector3(0.12,1.8,0.08),"a58d65")
  # Living animals are instanced after the cached architecture.
  beam(Vector3(0,0.3,2.3),Vector3(2.3,0.3,0.55),"9c8156")
  paint_sign("VILLAGE WOOL" if kind=="sheep_pen" else "TURKEY RANCH",Vector3(0,2.3,-0.8),3.7)
 elif kind=="beehive":
  for i in range(4):
   var at := Vector3(-1.5+(i%2)*2.6,0,-1.2+(i/2)*2.4)
   for x: float in [-0.4,0.4]: rod(at+Vector3(x,0,0),at+Vector3(x,0.6,0),0.055,"8b7150")
   for tier in range(3):
    beam(at+Vector3(0,0.65+tier*0.28,0),Vector3(1,0.25,0.9),"d0ad64" if tier%2 else "e4c889")
    beam(at+Vector3(0,0.72+tier*0.28,0.46),Vector3(0.35,0.035,0.05),"5b563b")
   pitched(at+Vector3(0,1.55,0),1.3,1.2,"55766a",0.25)
   for j in range(3):
    ball(at+Vector3(sin(j)*0.6,1.2+j*0.13,0.7),0.055,"ddbb57",Vector3(1,0.7,1.6))
    petal(at+Vector3(sin(j)*0.6,1.25+j*0.13,0.7),0.16,0.1,j,"d4ded2")
 elif kind=="wind_pump":
  for x: float in [-1,1]:
   for z: float in [-1,1]: rod(Vector3(x,0,z),Vector3(x*0.25,4.6,z*0.25),0.045,"8e9e90")
  for y in range(4):
   for side in [-1,1]: rod(Vector3(-1+y*0.16,y,side*(1-y*0.16)),Vector3(0.84-y*0.16,y+1,side*(0.84-y*0.16)),0.025,"a7b6a7")
  round_piece(Vector3(0,0.4,0),0.75,0.65,"b2a181")
  var rotor := Node3D.new()
  rotor.position=Vector3(0,4.6,0.2)
  add_child(rotor)
  for i in range(12):
   var a := i*TAU/12
   var blade := beam(Vector3(sin(a)*0.95,4.6+cos(a)*0.95,0.2),Vector3(0.33,0.8,0.065),"c9c7a8")
   var transform_before := blade.transform
   remove_child(blade)
   rotor.add_child(blade)
   blade.position=transform_before.origin-rotor.position
   blade.rotation.z=-a
  moving.append(rotor)
  set_process(true)
 elif kind=="beekeeper_house":
  var wall := CylinderMesh.new()
  wall.radial_segments=12
  wall.top_radius=1.35
  wall.bottom_radius=1.4
  wall.height=2.1
  mesh_at(wall,Vector3(0,1.03,0),"c9b888")
  for i in range(34):
   var a := i*TAU/34
   rod(Vector3(sin(a)*1.4,2.1,cos(a)*1.4),Vector3(sin(a)*0.12,3.2,cos(a)*0.12),0.075,"bda265" if i%2 else "cbb67b")
  beam(Vector3(0,0.85,1.35),Vector3(0.8,1.7,0.1),"355f55")
  for x: float in [-0.85,0.85]:
   beam(Vector3(x,1.25,1.15),Vector3(0.4,0.6,0.1),"6a9b8b")
   jar(Vector3(x,0,1.6),"b78d5b")
  paint_sign("MADHU GHOR",Vector3(0,2.15,1.45),2.4)
 elif kind=="trough":
  for side in [-1,1]: beam(Vector3(0,0.45,side*0.45),Vector3(2.8,0.55,0.1),"a58d61")
  for side in [-1,1]: beam(Vector3(side*1.35,0.45,0),Vector3(0.1,0.55,0.9),"a58d61")
  beam(Vector3(0,0.17,0),Vector3(2.7,0.15,0.9),"806b4e")
  for i in range(30): ball(Vector3(sin(i*2.4)*1.1,0.3,cos(i*2.4)*0.3),0.07,"c1af69")
 elif kind in ["lumber_yard","lumber_mill"]:
  for x: float in [-2.6,0,2.6]:
   for z: float in [-2.0,1.5]: rod(Vector3(x,0,z),Vector3(x,2.8,z),0.08,"7c8c7b")
  pitched(Vector3(0,3.1,-0.2),6.2,4.3,"6d8f87",0.18)
  for tier in range(4):
   for i in range(9): beam(Vector3(-2.3+i*0.55,0.3+tier*0.45,-0.5),Vector3(0.45,0.3,2.8),"b38d59" if tier%2 else "9e784c")
  if kind=="lumber_mill":
   var saw := round_piece(Vector3(1.1,1.25,2),0.55,0.06,"adb8aa")
   saw.rotation.x=PI/2
   beam(Vector3(0,0.8,2),Vector3(4.5,0.15,1),"8a7251")
   for i in range(24):
    var a := i*TAU/24
    ball(Vector3(1.1+sin(a)*0.56,1.25+cos(a)*0.56,2),0.045,"adb8aa")
  paint_sign("WOOD WORKS" if kind=="lumber_mill" else "TIMBER YARD",Vector3(0,2.85,2),3.4)
 elif kind=="pantry":
  for x: float in [-1.2,1.2]:
   for z: float in [-1.2,1.2]: rod(Vector3(x,0,z),Vector3(x,2.3,z),0.07,"947b53")
  beam(Vector3(0,1.45,-0.6),Vector3(2.6,1.55,1.4),"d9c99a")
  for x: float in [-1.1,-0.7,0.7,1.1]:
   for y: float in [1.1,1.5,1.9]: beam(Vector3(x,y,0.15),Vector3(0.3,0.045,0.08),"698978")
  pitched(Vector3(0,2.75,0),3.2,3.4,"987452",0.65)
  beam(Vector3(0,0.58,0),Vector3(2.9,0.18,2.9),"ac9061")
  for i in range(4): jar(Vector3(-0.95+i*0.6,0.65,0.65),"bb9865")
  paint_sign("VILLAGE PANTRY",Vector3(0,2.2,1.35),2.6)
 elif kind=="atv":
  beam(Vector3(0,1.1,-1.8),Vector3(5.2,2.2,0.18),"ad8664")
  beam(Vector3(-2.5,1.1,-0.3),Vector3(0.18,2.2,3),"ad8664")
  for row in range(8):
   for col in range(16): beam(Vector3(-2.4+col*0.3+(row%2)*0.1,0.2+row*0.25,-1.68),Vector3(0.28,0.22,0.045),"bb9974")
  beam(Vector3(0,2.3,-0.5),Vector3(5.8,0.16,3.7),"658b83")
  for x: float in [-2.5,2.5]: rod(Vector3(x,0,1.2),Vector3(x,2.3,1.2),0.07,"d0be91")
  for i in range(3): beam(Vector3(-1.8+i*0.5,0.65,-1.3),Vector3(0.4,1.2,0.65),"477b6d")
  vehicle(Vector3(0.75,0,1.1),"atv")
  paint_sign("RANCH RIDERS",Vector3(0,2.42,1.45),3.6)
 elif kind=="farm_tractor":
  for x: float in [-2.6,2.6]:
   for z: float in [-2,2]: rod(Vector3(x,0,z),Vector3(x,2.5,z),0.075,"a28b61")
  pitched(Vector3(0,3.1,0),6,5.2,"557e75",0.3)
  vehicle(Vector3(0,0,0),"tractor")
  for i in range(5): beam(Vector3(-2.4+i*0.4,0.3,-2.2),Vector3(0.3,0.5,0.3),"c5af75")
  paint_sign("TRACTOR COURT",Vector3(0,2.6,2.55),4)
 elif kind=="logger_house":
  for row in range(8):
   for x: float in [-1.2,1.2]: rod(Vector3(x,0.2+row*0.24,-1.2),Vector3(x,0.2+row*0.24,1.2),0.13,"8e6a44" if row%2 else "a48050")
   rod(Vector3(-1.2,0.2+row*0.24,-1.2),Vector3(1.2,0.2+row*0.24,-1.2),0.13,"8e6a44")
  pitched(Vector3(0,2.8,0),3.4,3.6,"55756c",0.65)
  beam(Vector3(0,0.95,1.2),Vector3(0.85,1.9,0.08),"4f6152")
  for i in range(5): rod(Vector3(-1.6,0.18+i*0.18,0),Vector3(-1.6,0.18+i*0.18,1.4),0.09,"bb945d")
  paint_sign("LOGGER LODGE",Vector3(0,2.05,1.85),2.4)
 elif kind=="pottery_shop":
  round_piece(Vector3(1.25,0.9,-1.0),1.35,1.8,"a66e4c")
  ball(Vector3(1.25,1.7,-1.0),1.36,"b68154",Vector3(1,0.8,1))
  for row in range(7):
   for i in range(18):
    var a := (i+(row%2)*0.5)*TAU/18
    var brick := beam(Vector3(1.25+sin(a)*1.36,0.2+row*0.23,-1.0+cos(a)*1.36),Vector3(0.42,0.2,0.06),"a9744e" if i%3 else "bf9061")
    brick.rotation.y=a
  round_piece(Vector3(1.25,3.0,-1),0.25,1.1,"946b49")
  ring(Vector3(1.25,3.58,-1),0.27,0.04,"d0b282")
  beam(Vector3(1.25,0.6,0.38),Vector3(0.95,1.1,0.08),"4d3e2e")
  round_piece(Vector3(-1.6,0.55,0),0.2,1.1,"9f8156")
  round_piece(Vector3(-1.6,1.15,0),0.55,0.12,"beaa7c")
  jar(Vector3(-1.6,1.22,0),"bd9763")
  beam(Vector3(-0.3,0.7,2),Vector3(4.2,0.13,0.85),"a58b5c")
  for i in range(5): jar(Vector3(-1.8+i*0.72,0.8,2),"bd9763")
  for z: float in [-1.6,2.5]: rod(Vector3(-2.7,0,z),Vector3(-2.7,2.6,z),0.06,"b5a06e")
  var canopy := beam(Vector3(-1.4,2.8,0.4),Vector3(3.1,0.08,4.5),"7b9380")
  canopy.rotation.z=0.15
  paint_sign("MATIR KARIGOR",Vector3(-1.2,2.55,2.7),2.8)
 elif kind=="artisan_bakery":
  for x: float in [-1.5,1.5]:
   round_piece(Vector3(x,0.65,-0.8),1.05,1.2,"ad7650")
   ball(Vector3(x,1.2,-0.8),1.05,"bb8857",Vector3(1,0.9,1))
   beam(Vector3(x,0.48,0.24),Vector3(0.95,0.75,0.08),"503e2b")
   round_piece(Vector3(x,2.25,-0.8),0.24,0.8,"97704b")
   ring(Vector3(x,2.7,-0.8),0.26,0.04,"c4aa79")
  beam(Vector3(0,0.8,1.7),Vector3(4.7,0.15,1),"9d7f51")
  for i in range(6):
   if kind=="pottery_shop": jar(Vector3(-1.8+i*0.72,0.9,1.7),"c29b68")
   else:
    var loaf := ball(Vector3(-1.8+i*0.72,1.0,1.7),0.2,"c9a167",Vector3(0.6,0.6,2))
    loaf.rotation.y=0.2
  for x: float in [-2.8,2.8]: rod(Vector3(x,0,2.4),Vector3(x,2.25,2.4),0.07,"a18b5c")
  pitched(Vector3(0,2.7,1.65),6.2,2.2,"698272",0.15)
  paint_sign("MATIR KARIGOR" if kind=="pottery_shop" else "CLAY OVEN BREAD",Vector3(0,2.3,2.8),4.5)
 elif kind=="compost_yard":
  for i in range(3):
   var x := -2+i*2
   for z: float in [-1,1]:
    for row in range(5): beam(Vector3(x,0.2+row*0.2,z),Vector3(1.65,0.14,0.08),"a08859")
   for row in range(5): beam(Vector3(x-0.85,0.2+row*0.2,0),Vector3(0.08,0.14,2),"a08859")
   ball(Vector3(x,0.4,0),0.85,"6d6344",Vector3(1,0.45,1))
  for i in range(4): jar(Vector3(-1.8+i*0.7,0,2.1),"9f986a")
  paint_sign("COWPOST YARD",Vector3(0,1.65,2.8),3.8)
 var model := merge_static()
 spawn_livestock()
 if kind!="wind_pump":
  models[visual_key()]=model
  captions[visual_key()]=[]
  for child in get_children():
   if child is Label3D: captions[visual_key()].append({"text":child.text,"position":child.position})
func spawn_livestock() -> void:
 if kind not in ["turkey_ranch","sheep_pen"]: return
 for i in range(4):
  var creature := Node3D.new()
  creature.set_script(load("res://Scripts/Visuals/friends_pen_animal.gd" if friends_visual() else "res://Scripts/Visuals/village_pen_animal.gd"))
  creature.species="sheep" if kind=="sheep_pen" else "turkey"
  add_child(creature)
  creature.position=Vector3(-1.5+(i%2)*3.0,0,-0.35+floori(i/2.0)*1.5) if friends_visual() else Vector3(-1.6+(i%2)*2.5,0,(i/2)*1.4)
  livestock.append(creature)
 set_process(true)
func _process(delta: float) -> void:
 phase=fmod(phase+delta,TAU*30)
 for i in range(livestock.size()):
  var creature := livestock[i]
  if friends_visual():
   if creature.eating_remaining <= 0:
    creature.position.x=-1.5+(i%2)*3.0+sin(phase*0.7+i)*0.35
    creature.rotation.y=lerp_angle(creature.rotation.y,-PI/2 if cos(phase*0.7+i)>0 else PI/2,minf(1,delta*4))
  else:
   creature.position.x=-1.6+(i%2)*2.5+sin(phase*0.35+i)*0.2
   creature.rotation.y=sin(phase*0.18+i)*0.45
  creature.rotation.x=sin(phase*0.7+i)*0.035
  if creature.has_method("animate"): creature.animate(delta,absf(cos(phase*0.7+i))>0.4)
 for rotor in moving: rotor.rotation.z=fmod(rotor.rotation.z+delta*0.5,TAU)
