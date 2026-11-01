extends Node3D
## Cosmetic robin visits use the already saved/synchronized environment clock.
const PERIOD := 110.0
const COUNT := 4
var models: Array[Node3D]=[]
var players: Array[AnimationPlayer]=[]
var clips: Array[String]=[]
var meshes: Array[Array]=[]
var plans: Array[Dictionary]=[]
var last_epoch := -1
var forward_yaw := 0.0

static func window(time: float, seed_value: int) -> Dictionary:
 var epoch:=floori(maxf(0,time)/PERIOD)
 var rng:=RandomNumberGenerator.new()
 rng.seed=seed_value+epoch*1009+833
 return {"epoch":epoch,"start":epoch*PERIOD+rng.randf_range(10,24)}

func configure(atmosphere: Node3D) -> void:
 for index in range(COUNT):
  var bird:=Node3D.new()
  bird.name="Robin"+str(index+1)
  add_child(bird)
  var model: Node3D=load("res://Assets/Models/AmericanRobin/American_Robin_Mesh.glb").instantiate()
  bird.add_child(model)
  model.scale=Vector3.ONE*1.8
  var player: AnimationPlayer=model.find_children("*","AnimationPlayer",true,false)[0]
  player.speed_scale=0
  players.append(player)
  var surfaces: Array=[]
  for mesh: MeshInstance3D in model.find_children("*","MeshInstance3D",true,false):
   mesh.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
   surfaces.append(mesh)
  meshes.append(surfaces)
  var skeletons:=model.find_children("*","Skeleton3D",true,false)
  if not skeletons.is_empty():
   var rig: Skeleton3D=skeletons[0]
   var beak:=rig.find_bone("Beak")
   var head:=rig.find_bone("Head")
   if beak>=0 and head>=0:
    var front: Vector3=rig.get_bone_global_rest(beak).origin-rig.get_bone_global_rest(head).origin
    forward_yaw=atan2(-front.z,front.x)
  models.append(bird)
  clips.append("")
  atmosphere.birds.append(bird)
  bird.hide()

func surface_point(building: Building) -> Vector3:
 var at:=building.global_position
 var nearest: float=-INF
 for mesh: MeshInstance3D in building.find_children("*","MeshInstance3D",true,false):
  if not mesh.is_visible_in_tree() or mesh.mesh==null:continue
  var inverse:=mesh.global_transform.affine_inverse()
  var origin:=inverse*(at+Vector3.UP*150)
  var direction:=inverse.basis*Vector3.DOWN
  if not mesh.get_aabb().intersects_ray(origin,direction) is Vector3:continue
  var faces:=mesh.mesh.get_faces()
  for i in range(0,faces.size(),3):
   var hit: Variant=Geometry3D.ray_intersects_triangle(origin,direction,faces[i],faces[i+1],faces[i+2])
   if hit is Vector3:nearest=maxf(nearest,(mesh.global_transform*hit).y)
 if is_inf(nearest):nearest=building.get_parent().get_node("FarmWork").height()+float(building.get_meta("visual_height",3))
 return Vector3(at.x,nearest+0.02,at.z)

func destination(atmosphere: Node3D, index: int, epoch: int) -> Dictionary:
 var rng:=RandomNumberGenerator.new()
 rng.seed=atmosphere.seed_value+epoch*7919+index*1543
 var habitat:=posmod(index+epoch,4)
 var world:=atmosphere.get_parent()
 var terrain: Node3D=atmosphere.terrain
 var grid: GridManager=world.get_node("GridManager")
 var candidates: Array[Building]=[]
 for value: Variant in grid.occupied_positions.values():
  if not is_instance_valid(value) or candidates.has(value) or not value.construction.is_empty():continue
  if habitat==0 and value is WoodTree and value.growth_progress>0.8:candidates.append(value)
  elif habitat==1 and value.has_meta("visual_height") and not value is WoodTree and not value is Crop and value.building_data.menu_category!="Livestock" and not value.building_data.is_road and value.building_data.building_type not in ["mill","windmill","campfire","fire_torch","fire_oven","fire_forge"]:candidates.append(value)
  elif habitat==3 and value is Crop:candidates.append(value)
 candidates.sort_custom(func(a: Building,b: Building):return a.grid_position.x<b.grid_position.x if a.grid_position.x!=b.grid_position.x else a.grid_position.y<b.grid_position.y)
 if habitat==0 and not terrain.perches.is_empty() and (candidates.is_empty() or rng.randf()<0.6):return {"at":terrain.perches[rng.randi_range(0,terrain.perches.size()-1)],"habitat":0}
 if not candidates.is_empty():
  var building: Building=candidates[rng.randi_range(0,candidates.size()-1)]
  var at:=surface_point(building)
  if habitat==3:
   at=grid.grid_to_world(building.grid_position)+Vector3(grid.cell_size*0.25,0,grid.cell_size*0.25)
   at.y=terrain.height_at(at.x,at.z)+0.03
  return {"at":at,"habitat":habitat,"building":building,"anchor":building.global_transform}
 if habitat==0 and not terrain.perches.is_empty():return {"at":terrain.perches[rng.randi_range(0,terrain.perches.size()-1)],"habitat":0}
 for attempt in range(60):
  var at:=Vector3(rng.randf_range(terrain.village.position.x+2,terrain.village.end.x-2),terrain.base_y,rng.randf_range(terrain.village.position.y+2,terrain.village.end.y-2))
  if grid.get_building(grid.world_to_grid(at))==null:
   at.y=terrain.height_at(at.x,at.z)+0.03
   return {"at":at,"habitat":2}
 var fallback:=Vector3(terrain.village.position.x-8,terrain.base_y,terrain.center.z+rng.randf_range(-30,30))
 fallback.y=terrain.height_at(fallback.x,fallback.z)+0.03
 return {"at":fallback,"habitat":2}

func flying_height(atmosphere: Node3D, at: Vector3) -> float:
 var terrain: Node3D=atmosphere.terrain
 var height: float=terrain.height_at(at.x,at.z)
 var grid: GridManager=atmosphere.get_parent().get_node("GridManager")
 var building: Building=grid.get_building(grid.world_to_grid(at))
 if building!=null:height=maxf(height,terrain.base_y+float(building.get_meta("visual_height",2)))
 return height+3.0

func tick(atmosphere: Node3D) -> void:
 if not atmosphere.get_parent().visible:
  for bird: Node3D in models:bird.hide()
  return
 var period:=window(atmosphere.elapsed,atmosphere.seed_value)
 var epoch:=int(period.epoch)
 if epoch!=last_epoch:
  last_epoch=epoch
  plans.clear()
  for index in range(COUNT):plans.append(destination(atmosphere,index,epoch))
 var cycle: DayNightCycle=atmosphere.get_parent().get_node("DayNightCycle")
 for index in range(COUNT):
  var bird: Node3D=models[index]
  var age: float=atmosphere.elapsed-float(period.start)-index*2.0
  var plan: Dictionary=plans[index]
  var valid: bool=not plan.has("building") or (is_instance_valid(plan.building) and not plan.building.is_queued_for_deletion())
  bird.visible=valid and age>=0 and age<42 and cycle.sunlight()>0.12 and atmosphere.rain<0.6 and index<(2 if atmosphere.quality==0 else COUNT)
  if plan.has("building") and valid:
   valid=plan.building.global_transform.is_equal_approx(plan.anchor) and (not plan.building is WoodTree or plan.building.growth_progress>0.8)
   bird.visible=bird.visible and valid
  if not bird.visible:continue
  var target: Vector3=plan.at
  var angle: float=(epoch*0.73+index*1.8)
  var air:=target+Vector3(cos(angle)*34,15+index*2,sin(angle)*34)
  air.y=maxf(air.y,flying_height(atmosphere,air)+5.0)
  var flight:=age<10 or age>32
  var clip: String
  if flight:
   var t: float=clampf(age/10.0,0,1) if age<10 else clampf((age-32)/10.0,0,1)
   var a: Vector3=air if age<10 else target
   var b: Vector3=target if age<10 else air+Vector3(15,4,-12)
   var at: Vector3=a.lerp(b,smoothstep(0,1,t))
   at.y+=sin(t*PI)*9
   if t>0.08 and t<0.92:at.y=maxf(at.y,flying_height(atmosphere,at))
   bird.global_position=at
   var velocity:=b-a
   bird.rotation.y=atan2(-velocity.z,velocity.x)-forward_yaw
   clip="A_Flutter" if age>9 and age<10 else "A_Fly_01"
  else:
   bird.global_position=target
   bird.rotation.y=angle
   var choice:=posmod(floori((age-10)/5.0)+index,3)
   clip=["A_PeckGround_01","A_Idle_02","A_ScratchGround_01"][choice] if int(plan.habitat) in [2,3] else ["A_Idle_01","A_Preen_01","A_Call_01"][choice]
  var player: AnimationPlayer=players[index]
  if player.has_animation(clip):
   if clips[index]!=clip:player.play(clip);clips[index]=clip
   player.seek(fposmod(age,maxf(0.01,player.get_animation(clip).length)),true)
  var alpha:=minf(smoothstep(0,1,age),1.0-smoothstep(40,42,age))
  for mesh: MeshInstance3D in meshes[index]:mesh.transparency=1.0-alpha
