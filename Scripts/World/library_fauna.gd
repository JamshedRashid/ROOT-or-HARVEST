extends Node3D
## Sparse visitors derived from the saved world clock. No animal/resource RPC traffic.
const Creature=preload("res://Scripts/Visuals/library_animal.gd")
const GROUND=["RedFox","ArcticFox","KitFox","Rabbit","Deer","GrayWolf","ArcticWolf"]
const BIRDS=["Pigeon","Crow","Gull","Goose","Dove","SnowyOwl","ArcticTern","Condor","Eagle","Falcon","Grackle","Hummingbird","Mallard","Swallow","Vulture"]
var ground: Node3D
var squirrel: Node3D
var bird: Node3D
var perched: Node3D
var insects: Array[Node3D]=[]
var epoch:=-1
var ground_species:=""
var bird_species:=""
var route: Array[Vector3]=[]
var tree:=Vector3.ZERO
var tree_top:=Vector3.ZERO
var perch:=Vector3.ZERO
var trunks: Array[Vector2]=[]
func new_creature(kind: String, seed_value: int) -> Node3D:
 var value:=Creature.new()
 add_child(value)
 value.configure(kind,seed_value)
 value.hide()
 return value
func configure() -> void:
 squirrel=new_creature("RedSquirrel",43)
 for i in range(3):insects.append(new_creature("Bee" if i%2 else "MonarchButterfly",i))
func clear_point(context: Node3D, at: Vector3, radius: float=0.7) -> bool:
 var terrain: Node3D=context.terrain
 if terrain.village.grow(8).has_point(Vector2(at.x,at.z)) or not terrain.walkable_point(at):return false
 if at.y>terrain.base_y+16:return false
 for trunk: Vector2 in trunks:
  if trunk.distance_squared_to(Vector2(at.x,at.z))<radius*radius:return false
 return true
func plan(context: Node3D, index: int) -> void:
 epoch=index
 var rng:=RandomNumberGenerator.new()
 rng.seed=context.seed_value+index*5387+192
 var terrain: Node3D=context.terrain
 if trunks.is_empty():
  for at: Vector3 in terrain.perches:
   var h: float=at.y-terrain.height_at(at.x,at.z)
   trunks.append(Vector2(at.x-h/1.08*0.1,at.z))
 route.clear()
 var camera: Camera3D=context.get_parent().get_node("CameraPivot/MainCamera")
 var observer:=camera.global_position
 for attempt in range(120):
  var a:=Vector3(rng.randf_range(terrain.center.x-200,terrain.village.end.x-8),0,rng.randf_range(terrain.center.z-190,terrain.center.z+190))
  if attempt<75:
   var angle:=rng.randf_range(0,TAU)
   var offset:=Vector3(cos(angle),0,sin(angle))*rng.randf_range(18.0,62.0)
   a=observer+offset
  a.y=terrain.height_at(a.x,a.z)
  var b:=a+Vector3(rng.randf_range(-15,15),0,rng.randf_range(-15,15))
  var trial: Array[Vector3]=[]
  var valid:=true
  for step in range(21):
   var point:=a.lerp(b,step/20.0)
   point.y=terrain.height_at(point.x,point.z)
   if not clear_point(context,point) or (not trial.is_empty() and absf(trial[-1].y-point.y)>0.45):valid=false;break
   trial.append(point)
  if valid:route=trial;break
 ground_species=GROUND[posmod(index,GROUND.size())]
 if ground!=null:remove_child(ground);ground.queue_free()
 ground=new_creature(ground_species,index)
 bird_species=BIRDS[posmod(index*7,BIRDS.size())]
 if bird!=null:remove_child(bird);bird.queue_free()
 if perched!=null:remove_child(perched);perched.queue_free()
 bird=new_creature(bird_species,index)
 perched=new_creature("GroundedPigeon" if bird_species=="Pigeon" else "GroundedCrow" if bird_species=="Crow" else bird_species,index)
 if not terrain.perches.is_empty():
  var candidates: Array[Vector3]=[]
  for candidate: Vector3 in terrain.perches:
   if not terrain.village.grow(12).has_point(Vector2(candidate.x,candidate.z)):candidates.append(candidate)
  tree_top=candidates[rng.randi_range(0,candidates.size()-1)] if not candidates.is_empty() else Vector3.ZERO
  var height: float=tree_top.y-terrain.height_at(tree_top.x,tree_top.z)
  tree=Vector3(tree_top.x-height/1.08*0.1,terrain.height_at(tree_top.x,tree_top.z),tree_top.z)
  perch=terrain.perches[rng.randi_range(0,terrain.perches.size()-1)]
  for step in range(13):
   var at:=tree+Vector3(0.85,0,3.0*(1-step/12.0))
   at.y=terrain.height_at(at.x,at.z)
   if not clear_point(context,at,0.4):tree=Vector3.ZERO;break
 # Sometimes land on a real roof, avoiding large mountains/water.
 if index%3==0:
  var choices: Array[Building]=[]
  for item: Node in context.get_parent().get_children():
   if item is Building and item.is_operational() and not item is Crop:choices.append(item)
  if not choices.is_empty():
   var item:=choices[rng.randi_range(0,choices.size()-1)]
   var box:=FarmWork.prop_bounds(item)
   perch=item.to_global(Vector3(box.get_center().x,box.end.y+0.04,box.get_center().z))
func tick(context: Node3D) -> void:
 var time: float=context.elapsed
 var index:=floori(time/75.0)
 if index!=epoch:plan(context,index)
 var t:=fmod(time,75.0)
 var light: float=context.get_parent().get_node("DayNightCycle").sunlight()
 var fair: bool=context.rain<0.55
 # The new family replaces old large-animal visits, never doubles their density.
 if context.wildlife!=null:
  for old: Node3D in context.wildlife.animals:old.hide()
 if ground!=null:
  ground.visible=fair and not route.is_empty() and t>8 and t<48
  if ground.visible:
   var travel:=minf(t-8,16.0) if t<34 else t-18
   var progress:=clampf(travel/30.0,0,1)
   var u:=progress*(route.size()-1)
   var i:=mini(route.size()-2,floori(u))
   ground.global_position=route[i].lerp(route[i+1],fmod(u,1))
   var direction:=route[i+1]-route[i]
   ground.rotation.y=atan2(direction.x,direction.z)
   var rest:=t>28 and t<34
   ground.pose(time,0.0 if rest else 1.7 if t>39 else 0.6,1.0 if rest else 0.0)
   ground.scale=Vector3.ONE*smoothstep(12,15,t)*(1-smoothstep(45,48,t))
 squirrel.visible=fair and light>0.03 and t>48 and t<73 and tree!=Vector3.ZERO
 if squirrel.visible:
  var phase:=t-52
  if phase<7:
   var at:=tree+Vector3(0.85,0,3.0*(1-phase/7))
   at.y=context.terrain.height_at(at.x,at.z)
   squirrel.global_position=at
   if not clear_point(context,at,0.4):squirrel.hide()
   squirrel.rotation=Vector3(0,PI,0)
   squirrel.pose(time,1.0)
  else:
   var amount:=smoothstep(7,30,phase)
   squirrel.global_position=tree.lerp(tree_top,amount)+Vector3(0.55,0,0)
   squirrel.rotation=Vector3(-PI/2,0,0)
   squirrel.pose(time,0.7)
  squirrel.scale=Vector3.ONE*(1-smoothstep(26,32,phase))
 var daytime:=light<0.1 if bird_species=="SnowyOwl" else light>0.015
 var flying:=fair and daytime and t>3 and t<71
 bird.visible=flying and (t<25 or t>47)
 perched.visible=flying and not bird.visible
 if flying:
  var a:=perch+Vector3(-18,7,-8)
  var b:=perch+Vector3(20,8,10)
  if bird.visible:
   var u:=smoothstep(3,25,t) if t<25 else smoothstep(47,71,t)
   bird.global_position=a.lerp(perch,u) if t<25 else perch.lerp(b,u)
   var direction:=perch-a if t<25 else b-perch
   bird.rotation.y=atan2(direction.x,direction.z)
   bird.pose(time,0,0,1,0)
  else:
   perched.global_position=perch
   perched.pose(time,0,0.3 if fmod(t,7)<2 else 0.0,0,1)
 # At most three visible ambient birds across both existing and new systems.
 var budget:=3-(1 if flying else 0)
 if context.crow!=null and context.crow.bird.visible:
  if budget>0:budget-=1
  else:context.crow.bird.hide()
 if context.robins!=null:
  for robin: Node3D in context.robins.models:
   if robin.visible:
    if budget>0:budget-=1
    else:robin.hide()
 # Maximum three insects, with quiet gaps; grouped around outer forest foliage.
 for i in range(insects.size()):
  var insect: Node3D=insects[i]
  insect.visible=fair and light>0.08 and t>20+i*5 and t<58 and tree!=Vector3.ZERO
  if insect.visible:
   insect.global_position=tree+Vector3(sin(time*0.45+i)*2.0,1.0+sin(time*0.7+i)*0.45,cos(time*0.38+i)*2.0)
   insect.rotation.y=time*0.25+i
   insect.pose(time,0,0,1,0)
