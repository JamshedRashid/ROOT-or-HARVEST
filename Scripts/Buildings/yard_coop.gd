extends ProductionBuilding
class_name YardCoop
const LIMIT:=8
var flock: Array=[]
var flock_seed:=0
var cycle_serial:=0
var next_bird:=1
var flock_sprites: Dictionary={}
var route_cache: Dictionary={}
var route_trunks: Array[Vector2]=[]
var last_render_positions: Dictionary={}
var last_render_time:=-1.0
var render_home:=Vector3(INF,INF,INF)
var render_turn:=-1
func _ready() -> void:
 super._ready()
 get_parent().get_node("GridManager").occupancy_changed.connect(func(_cells):route_cache.clear())

func flock_state() -> Dictionary:return {"version":1,"birds":flock.duplicate(true),"seed":flock_seed,"serial":cycle_serial,"next":next_bird}
func restore_flock(data: Dictionary) -> void:
 flock=data.get("birds",[]).duplicate(true)
 if flock.size()>LIMIT:flock.resize(LIMIT)
 flock_seed=int(data.get("seed",0))
 if flock_seed==0:flock_seed=abs(Crypto.new().generate_random_bytes(4).hex_encode().hash())
 cycle_serial=maxi(0,int(data.get("serial",0)))
 next_bird=maxi(1,int(data.get("next",1)))
 for bird: Dictionary in flock:
  if str(bird.get("kind","")) not in ["hen","rooster","chick","pigeon","turkey"]:bird.kind="hen"
  bird.age=clampf(float(bird.get("age",0)),0,600)
func count_kind(kind: String) -> int:
 var total:=0
 for bird: Dictionary in flock:
  if str(bird.kind)==kind:total+=1
 return total
func add_bird(kind: String) -> void:
 flock.append({"id":next_bird,"kind":kind,"age":0.0,"joined":float(get_parent().get_node("WorldAtmosphere").elapsed)})
 next_bird+=1
func needed() -> int:return int(not flock.is_empty())
func producing_count() -> int:return count_kind("hen")
func active_recipe() -> Dictionary:
 return {"id":"yard_eggs","inputs":{"animal_feed":needed(),"well_water":needed()},"outputs":{"eggs":count_kind("hen")*2},"duration":40.0,"alternatives":{}}
func build_workshop_visual() -> void:
 var appearance:=Node3D.new()
 appearance.name="CoopAppearance"
 add_child(appearance)
 var model:=Node3D.new()
 model.name="Model"
 appearance.add_child(model)
 FarmVisuals.hut(model,Vector3(0,0,-0.7),4.7,Color("dac39a"),Color("a68050"))
 preload("res://Scripts/Buildings/building_style_visual.gd").new().configure(appearance,"coop")
func production_status() -> String:
 return "%s hens / %s roosters / %s chicks · %s/%s birds · %s" % [count_kind("hen"),count_kind("rooster"),count_kind("chick"),flock.size(),LIMIT,"Eggs ready" if not pending_outputs.is_empty() else "Producing eggs" if not batch.is_empty() else "Buy hens from Store" if flock.is_empty() else "Deliver feed and water"]
func _process(delta: float) -> void:
 render_flock()
 var save: Node=get_parent().get_node("SaveManager")
 if not save.authoritative or save.loading or not is_operational():return
 if preload("res://Scripts/Multiplayer/valley_livestock.gd").enabled(self) and not preload("res://Scripts/Multiplayer/valley_livestock.gd").migrate_orders(self):return
 for bird: Dictionary in flock:
  if str(bird.kind)=="chick":
   bird.age=minf(600,float(bird.age)+delta)
   if float(bird.age)>=600:
    bird.kind="rooster" if (flock_seed+int(bird.id)*7919)%100<5 else "hen"
    if not save.save_game():bird.kind="chick";bird.age=599.0
 if not road_access_active() or not get_parent().get_node("BuildingPlacement").session_buildings.is_empty():return
 if not pending_outputs.is_empty():return
 if batch.is_empty():
  var required:=needed()
  if required<=0 or producing_count()==0:return
  if preload("res://Scripts/Multiplayer/valley_livestock.gd").enabled(self):
   livestock_scan_clock-=delta
   if livestock_scan_clock<=0:
    preload("res://Scripts/Multiplayer/valley_livestock.gd").supply(self)
    livestock_scan_clock=0.25
  if feed_stock<required or drinking_water<required:return
  batch=active_recipe().duplicate(true)
  batch.merge({"elapsed":0.0,"output":str(batch.outputs.keys()[0]),"quantity":int(batch.outputs.values()[0]),"livestock_cycle":true,"breeding":count_kind("rooster")>0})
  feed_stock-=required;drinking_water-=required
  if not save.save_game():feed_stock+=required;drinking_water+=required;batch.clear()
  else:preload("res://Scripts/Multiplayer/valley_livestock.gd").publish_soon(self)
  return
 batch.elapsed=minf(float(batch.duration),float(batch.get("elapsed",0))+environmental_delta(delta))
 if float(batch.elapsed)<float(batch.duration):return
 var old_batch:=batch.duplicate(true)
 var old_flock:=flock_state()
 pending_outputs=batch.get("outputs",{"eggs":2}).duplicate(true)
 cycle_serial+=1
 if bool(batch.get("breeding",false)) and flock.size()<LIMIT and hatch_roll(flock_seed,cycle_serial):add_bird("chick")
 batch.clear()
 if not save.save_game():restore_flock(old_flock);batch=old_batch;pending_outputs.clear()
 else:preload("res://Scripts/Multiplayer/valley_livestock.gd").publish_soon(self)
static func hatch_roll(seed_value: int, serial: int) -> bool:
 var rng:=RandomNumberGenerator.new()
 rng.seed=seed_value+serial*7919
 return rng.randi_range(0,99)==0

func home_point(id: int) -> Vector3:
 var work: FarmWork=get_parent().get_node("FarmWork")
 # Spread birds around clear sides instead of hiding every bird behind one wall.
 var angle:=posmod(id-1,4)*PI/2.0
 for distance: float in [4.5,5.5,6.5,7.5]:
  for offset: float in [0.0,0.35,-0.35,PI/2,-PI/2,PI]:
   var direction:=Vector3(sin(angle+offset),0,cos(angle+offset))
   var at:=global_position+global_basis*direction*(distance+((id-1)/4)*0.7)
   at.y=work.height()
   var clear:=true
   for edge: Vector3 in [Vector3.ZERO,Vector3(0.35,0,0),Vector3(-0.35,0,0),Vector3(0,0,0.35),Vector3(0,0,-0.35)]:
    if not work.player_walkable(at+edge):clear=false;break
   if clear:return at
 var cells:=work.access_cells(self)
 return work.world(cells[0]) if not cells.is_empty() else global_position
func bird_route(id: int, epoch: int) -> Array[Vector3]:
 var key:=str(grid_position)+":"+str(orientation)+":"+str(id)+":"+str(epoch)
 if route_cache.has(key):return route_cache[key]
 if route_cache.size()>LIMIT*3:route_cache.clear()
 var work: FarmWork=get_parent().get_node("FarmWork")
 var terrain: Node3D=get_parent().get_node("WorldAtmosphere").terrain
 if route_trunks.is_empty():
  for perch: Vector3 in terrain.perches:
   var height: float=perch.y-terrain.height_at(perch.x,perch.z)
   route_trunks.append(Vector2(perch.x-height/1.08*0.1,perch.z))
 var rng:=RandomNumberGenerator.new()
 rng.seed=flock_seed+id*103+epoch*379
 var path: Array[Vector3]=[home_point(id)]
 for segment in range(7):
  var from: Vector3=path[-1]
  for attempt in range(18):
   var angle:=rng.randf_range(0,TAU)
   var target:=from+Vector3(sin(angle),0,cos(angle))*rng.randf_range(2,4)
   if Vector2(target.x-path[0].x,target.z-path[0].z).length()>12:continue
   var valid:=true
   for sample in range(1,13):
    var at:=from.lerp(target,sample/12.0)
    if not work.player_walkable(at):valid=false;break
    for trunk: Vector2 in route_trunks:
     if trunk.distance_squared_to(Vector2(at.x,at.z))<0.49:valid=false;break
    if not valid:break
    at.y=terrain.height_at(at.x,at.z) if not work.grid.is_inside_grid(work.grid.world_to_grid(at)) else work.height()
    if absf(at.y-from.y)>1.5:valid=false;break
   if valid:
    target.y=terrain.height_at(target.x,target.z) if not work.grid.is_inside_grid(work.grid.world_to_grid(target)) else work.height()
    path.append(target);break
 route_cache[key]=path
 return path
func render_flock() -> void:
 if not global_position.is_equal_approx(render_home) or orientation!=render_turn:
  render_home=global_position
  render_turn=orientation
  route_cache.clear()
  last_render_positions.clear()
  last_render_time=-1.0
 var atmosphere: Node3D=get_parent().get_node("WorldAtmosphere")
 if not is_instance_valid(atmosphere.terrain):return
 var time: float=atmosphere.elapsed
 var visual_delta:=clampf(time-last_render_time,0.0,0.1) if last_render_time>=0 else 0.0
 last_render_time=time
 var work: FarmWork=get_parent().get_node("FarmWork")
 var day: float=get_parent().get_node("DayNightCycle").day_fraction
 var day_out:=smoothstep(0.01,0.04,day)*(1-smoothstep(0.40,0.46,day)) if day<0.5 else 0.0
 var alive: Dictionary={}
 for bird: Dictionary in flock:
  var id:=str(bird.id)
  alive[id]=true
  var kind:=str(bird.kind)
  var style:=str(bird.get("style",""))
  var appearance:=kind+style
  if not str(bird.get("library_model","")).is_empty():
   render_library_member(bird,time,day_out)
   continue
  if flock_sprites.has(id) and str(flock_sprites[id].get_meta("kind",""))!=appearance:
   flock_sprites[id].queue_free();flock_sprites.erase(id)
  if not flock_sprites.has(id):
   var sprite:=AnimatedSprite3D.new()
   sprite.sprite_frames=load("res://Assets/Models/YardFlock/Rocky/rocky.tres" if style=="rocky" else "res://Assets/Models/YardFlock/"+kind+".tres")
   sprite.pixel_size=0.025 if kind=="pigeon" else 0.009 if style=="rocky" else 0.027 if kind=="rooster" else 0.023 if kind=="hen" else 0.022
   sprite.billboard=BaseMaterial3D.BILLBOARD_ENABLED
   sprite.texture_filter=BaseMaterial3D.TEXTURE_FILTER_NEAREST
   sprite.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
   sprite.set_meta("kind",appearance)
   add_child(sprite)
   flock_sprites[id]=sprite
  var sprite: AnimatedSprite3D=flock_sprites[id]
  sprite.visible=is_operational() and day_out>0.01
  if not sprite.visible:continue
  var epoch:=floori(time/100.0)
  var path:=bird_route(int(bird.id),epoch)
  var phase:=fmod(time,100.0)/100.0
  var progress: float=(1-absf(phase*2-1))*day_out*(path.size()-1)
  var index:=mini(path.size()-1,floori(progress))
  var target: Vector3=path[index].lerp(path[mini(index+1,path.size()-1)],fmod(progress,1.0))
  var last: Vector3=last_render_positions.get(id,path[0])
  target=last.move_toward(target,visual_delta*1.1)
  var clear:=true
  for offset: Vector3 in [Vector3.ZERO,Vector3(0.35,0,0),Vector3(-0.35,0,0),Vector3(0,0,0.35),Vector3(0,0,-0.35)]:
   if not work.player_walkable(target+offset):clear=false;break
  if not clear:target=last if work.player_walkable(last) else path[0]
  for other_id: String in last_render_positions:
   if other_id==id or not flock_sprites.has(other_id):continue
   var other: Vector3=last_render_positions[other_id]
   if Vector2(target.x-other.x,target.z-other.z).length()<0.45 and Vector2(last.x-other.x,last.z-other.z).length()>=0.45:target=last

  var movement:=target-last
  var camera:=get_viewport().get_camera_3d()
  var view:=camera.global_basis.inverse()*movement if camera!=null else movement
  var direction: String=str(sprite.get_meta("direction","south"))
  if movement.length()>0.002:
   direction=("east" if view.x>0 else "west") if absf(view.x)>absf(view.z) else ("south" if view.z>0 else "north")
   sprite.set_meta("direction",direction)
  var animation: String=("walk_" if movement.length()>0.002 else "eat_" if kind=="hen" and fmod(time+int(bird.id),12)<3 else "idle_")+direction
  if style=="rocky":
   sprite.flip_h=view.x<0
   if animation.begins_with("walk_") and fmod(time+int(bird.id)*3,20)<5:animation=animation.replace("walk_","run_")
  if not sprite.sprite_frames.has_animation(animation):animation="idle_south"
  if sprite.animation!=animation:sprite.play(animation)
  sprite.visible=sprite.visible and work.player_walkable(target)
  sprite.global_position=target+Vector3.UP*(0.35 if kind=="pigeon" else sprite.pixel_size*34.5+0.02)
  sprite.modulate.a=day_out
  last_render_positions[id]=target
 for id: String in flock_sprites.keys():
  if not alive.has(id):flock_sprites[id].queue_free();flock_sprites.erase(id)

func render_library_member(member: Dictionary, time: float, day_out: float) -> void:
 var id:=str(member.id)
 var model:=str(member.library_model)
 if flock_sprites.has(id) and str(flock_sprites[id].get_meta("library_model",""))!=model:
  flock_sprites[id].queue_free()
  flock_sprites.erase(id)
 if not flock_sprites.has(id):
  var value:=preload("res://Scripts/Visuals/library_animal.gd").new()
  add_child(value)
  value.set_meta("free_roaming_animal",true)
  value.configure(model,int(member.id))
  value.set_meta("library_model",model)
  flock_sprites[id]=value
 var value: Node3D=flock_sprites[id]
 value.visible=is_operational() and day_out>0.01
 if not value.visible:return
 var path:=bird_route(int(member.id),floori(time/100.0))
 if path.size()<2:path.append(path[0])
 var t:=fmod(time+int(member.id)*3,24.0)
 var rest:=t>9 and t<15
 var travel:=minf(t,9.0) if t<15 else t-6
 var progress: float=(1-absf(travel/18.0*2-1))*day_out*(path.size()-1)
 var index:=mini(path.size()-2,maxi(0,floori(progress)))
 var at:=path[index].lerp(path[index+1],fmod(progress,1.0))
 var direction:=path[index+1]-path[index]
 if get_building_type()=="turkey_home":at=to_global(Vector3(0,0,-0.7)).lerp(at,day_out)
 elif get_parent().get_node("FarmWork").player_walkable(at):
  var previous: Vector3=last_render_positions.get(id,path[0])
  for offset in [Vector3(0.3,0,0),Vector3(-0.3,0,0),Vector3(0,0,0.3),Vector3(0,0,-0.3)]:
   if not get_parent().get_node("FarmWork").player_walkable(at+offset):at=previous;break
  for other_id: String in last_render_positions:
   if other_id!=id and last_render_positions[other_id].distance_to(at)<0.5:at=previous;break
 else:at=last_render_positions.get(id,path[0])
 value.global_position=at
 value.rotation.y=atan2(direction.x,direction.z)+(PI if travel>9 else 0)
 value.pose(time,0.0 if rest else 1.2 if t>19 else 0.6,1.0 if rest else 0.0)
 last_render_positions[id]=at
