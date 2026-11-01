extends Node3D
## Rare, non-interactive wildlife outside the village's unchanged building grid.
const PERIOD := 190.0
var animals: Array[Node3D]=[]
var players: Array[AnimationPlayer]=[]
var surfaces: Array[Array]=[]
var trunks: Array[Vector2]=[]
var current_clip := ""
var epoch := -1
var plan: Dictionary={}

static func window(time: float, seed_value: int) -> Dictionary:
 var index:=floori(maxf(0,time)/PERIOD)
 var rng:=RandomNumberGenerator.new()
 rng.seed=seed_value+index*5987+447
 var start:=index*PERIOD+rng.randf_range(30,75)
 return {"epoch":index,"start":start,"duration":27.0,"species":rng.randi_range(0,2)}

func configure() -> void:
 for species: String in ["Wolf1","Deer","Fox"]:
  var wrapper:=Node3D.new()
  wrapper.name=species
  add_child(wrapper)
  var model: Node3D=load("res://Assets/Models/ForestWildlife/"+species+".glb").instantiate()
  wrapper.add_child(model)
  var player: AnimationPlayer=model.find_children("*","AnimationPlayer",true,false)[0]
  player.speed_scale=0
  players.append(player)
  var meshes: Array=[]
  for mesh: MeshInstance3D in model.find_children("*","MeshInstance3D",true,false):
   mesh.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
   meshes.append(mesh)
  var shadow:=MeshInstance3D.new()
  var plane:=PlaneMesh.new()
  plane.size=Vector2(0.8,1.8) if species!="Fox" else Vector2(0.5,1.1)
  shadow.mesh=plane
  var shadow_material:=ShaderMaterial.new()
  shadow_material.shader=preload("res://Assets/Shaders/wildlife_contact_shadow.gdshader")
  shadow.material_override=shadow_material
  shadow.position.y=0.015
  shadow.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
  wrapper.add_child(shadow)
  meshes.append(shadow)
  surfaces.append(meshes)
  animals.append(wrapper)
  wrapper.hide()

func safe(terrain: Node3D, at: Vector3) -> bool:
 if terrain.village.grow(16).has_point(Vector2(at.x,at.z)):return false
 if not terrain.walkable_point(at) or at.y>terrain.base_y+14:return false
 for trunk: Vector2 in trunks:
  if trunk.distance_to(Vector2(at.x,at.z))<1.3:return false
 return true

func choose_route(atmosphere: Node3D, value: Dictionary) -> Dictionary:
 var terrain: Node3D=atmosphere.terrain
 if trunks.is_empty():
  for perch: Vector3 in terrain.perches:
   var height: float=perch.y-terrain.height_at(perch.x,perch.z)
   trunks.append(Vector2(perch.x-height/1.08*0.1,perch.z))
 var rng:=RandomNumberGenerator.new()
 rng.seed=atmosphere.seed_value+int(value.epoch)*5987+919
 for attempt in range(80):
  var a:=Vector3(rng.randf_range(terrain.center.x-224,terrain.village.end.x-15),0,rng.randf_range(terrain.center.z-220,terrain.center.z+220))
  var angle:=rng.randf_range(0,TAU)
  var b:=a+Vector3(cos(angle)*20,0,sin(angle)*20)
  var valid:=true
  var last_height: float=terrain.height_at(a.x,a.z)
  for step in range(15):
   var at:=a.lerp(b,step/14.0)
   at.y=terrain.height_at(at.x,at.z)
   if not safe(terrain,at) or absf(at.y-last_height)>0.8:valid=false;break
   last_height=at.y
  if valid:
   var near_tree:=false
   for trunk: Vector2 in trunks:
    if trunk.distance_to(Vector2(b.x,b.z))<7.0:near_tree=true;break
   if near_tree:return {"a":a,"b":b}
 return {}

func tick(atmosphere: Node3D) -> void:
 for animal: Node3D in animals:animal.hide()
 if not atmosphere.get_parent().visible:return
 var event:=window(atmosphere.elapsed,atmosphere.seed_value)
 if int(event.epoch)!=epoch:
  epoch=event.epoch
  plan=choose_route(atmosphere,event)
  current_clip=""
 var age: float=atmosphere.elapsed-float(event.start)
 if plan.is_empty() or age<0 or age>=27 or atmosphere.rain>0.8:return
 var index:=int(event.species)
 var animal: Node3D=animals[index]
 animal.show()
 var fraction: float=age/9.0*0.35 if age<9 else 0.35 if age<17 else 0.35+(age-17)/10.0*0.65
 var at: Vector3=plan.a.lerp(plan.b,clampf(fraction,0,1))
 at.y=atmosphere.terrain.height_at(at.x,at.z)
 animal.global_position=at
 var direction: Vector3=plan.b-plan.a
 animal.rotation.y=atan2(direction.x,direction.z)
 var clip: String="Walk" if age<9 else "Idle" if age<17 else "Run"
 var player: AnimationPlayer=players[index]
 if player.has_animation(clip):
  if current_clip!=clip:player.play(clip);current_clip=clip
  player.seek(fposmod(age,maxf(0.01,player.get_animation(clip).length)),true)
 var alpha:=minf(smoothstep(0,2,age),1-smoothstep(24,27,age))
 for mesh: MeshInstance3D in surfaces[index]:mesh.transparency=1-alpha
