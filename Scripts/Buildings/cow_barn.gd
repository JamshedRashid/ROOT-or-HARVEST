extends MilkCow
class_name CowBarn
var barn_level := 1
var cow_count := 0
var cow_designs: Array=[]
var retired_products: Dictionary={}
var retired_cycles: Array=[]
var cycle_cows := 0
var visual_signature := ""
var barn_visual: Node3D
var herd: Array[Node3D]=[]
func capacity() -> int:return clampi(barn_level,1,3)*2
func milk_output() -> int:return cycle_cows
func harvest_products() -> Dictionary:
 var goods:=retired_products.duplicate(true)
 if milk_ready:goods[product()]=int(goods.get(product(),0))+cycle_cows
 return goods
func try_collect_milk() -> bool:
 if not is_operational() or not road_access_active() or (not milk_ready and retired_products.is_empty()):return false
 retired_products.clear()
 if milk_ready:return super.try_collect_milk()
 return true
func family() -> String:
 return "goat" if get_building_type()=="goat_barn" else "sheep" if get_building_type()=="sheep_barn" else "cow"
func product() -> String:return "wool" if family()=="sheep" else "milk"
func breeds() -> Array:
 return ["Goat"] if family()=="goat" else ["Sheep","BighornSheep"] if family()=="sheep" else ["HolsteinCow","BrownCow"]
func barn_state() -> Dictionary:return {"level":barn_level,"cows":cow_count,"cycle_cows":cycle_cows,"designs":cow_designs.duplicate(),"retired_products":retired_products.duplicate(true),"retired_cycles":retired_cycles.duplicate(true)}
func restore_barn(data: Dictionary) -> void:
 retired_products=data.get("retired_products",{}).duplicate(true)
 retired_cycles=data.get("retired_cycles",[]).duplicate(true)
 barn_level=clampi(int(data.get("level",1)),1,3)
 cow_count=clampi(int(data.get("cows",0)),0,capacity())
 cow_designs=data.get("designs",[]).duplicate()
 while cow_designs.size()<cow_count:cow_designs.append(breeds()[0])
 cow_designs.resize(cow_count)
 for i in range(cow_designs.size()):
  if cow_designs[i] not in breeds():cow_designs[i]=breeds()[0]
 cycle_cows=clampi(int(data.get("cycle_cows",cow_count)),0,capacity())
func _ready() -> void:
 milk_item_id=product()
 milk_interval=2160.0 if family()=="sheep" else 50.0 if family()=="goat" else 45.0
 milk_label=Label3D.new()
 milk_label.billboard=BaseMaterial3D.BILLBOARD_ENABLED
 milk_label.position=Vector3(0,8,0)
 milk_label.font_size=30
 milk_label.pixel_size=0.008
 add_child(milk_label)
 var indicator:=LivestockWaterMarker.new()
 add_child(indicator)
 indicator.position.y=7.3
 refresh_barn()
func refresh_barn() -> void:
 var signature:=str(barn_level)+":"+str(cow_count)+str(cow_designs)
 if visual_signature==signature:return
 visual_signature=signature
 if barn_visual!=null:remove_child(barn_visual);barn_visual.queue_free()
 barn_visual=Node3D.new()
 add_child(barn_visual)
 herd.clear()
 var model: Node3D=load("res://Assets/Models/QuaterniusFarm/"+str(["SmallBarn","Barn","BigBarn"][barn_level-1])+".fbx").instantiate()
 barn_visual.add_child(model)
 if family()!="cow":
  var color:=Color("789287") if family()=="goat" else Color("aa9b78")
  for mesh: MeshInstance3D in model.find_children("*","MeshInstance3D",true,false):
   if mesh.mesh==null:continue
   for surface in range(mesh.mesh.get_surface_count()):
    var material:=mesh.get_active_material(surface)
    if material is StandardMaterial3D:
     var copy: StandardMaterial3D=material.duplicate()
     copy.albedo_color*=color
     mesh.set_surface_override_material(surface,copy)

 var bounds:=AABB()
 var found:=false
 for mesh: MeshInstance3D in model.find_children("*","MeshInstance3D",true,false):
  var box: AABB=(barn_visual.global_transform.affine_inverse()*mesh.global_transform)*mesh.get_aabb()
  bounds=box if not found else bounds.merge(box)
  found=true
 var factor:=minf((6.5+barn_level)/maxf(0.01,bounds.size.x),6.0/maxf(0.01,bounds.size.z))
 model.scale=Vector3.ONE*factor
 model.position=Vector3(-bounds.get_center().x*factor,-bounds.position.y*factor,-3-bounds.get_center().z*factor)
 for x in [-5.5,5.5]:
  for z in [1.0,4.0,7.0]:FarmVisuals.box(barn_visual,Vector3(x,0.65,z),Vector3(0.12,1.3,0.12),Color("ae845c"))
  for y in [0.5,1.0]:FarmVisuals.box(barn_visual,Vector3(x,y,4),Vector3(0.1,0.1,6),Color("ae845c"))
 for y in [0.5,1.0]:FarmVisuals.box(barn_visual,Vector3(0,y,7),Vector3(11,0.1,0.1),Color("ae845c"))
 for i in range(cow_count):
  var cow:=preload("res://Scripts/Visuals/library_animal.gd").new()
  barn_visual.add_child(cow)
  cow.configure(str(cow_designs[i]) if i<cow_designs.size() else breeds()[0],i)
  cow.position=Vector3(-3+(i%3)*3,0,2.5+(i/3)*2.5)
  cow.rotation.y=0.3 if i%2 else -0.3
  herd.append(cow)
 set_meta("visual_height",8.0)
func _process(delta: float) -> void:
 refresh_barn()
 var clock: float=get_parent().get_node("WorldAtmosphere").elapsed
 var day: float=get_parent().get_node("DayNightCycle").day_fraction
 # Separate lanes prevent herd overlaps and keep every animal inside its fence.
 var outdoors:=smoothstep(0.015,0.06,day)*(1-smoothstep(0.39,0.46,day))
 for i in range(herd.size()):
  var t:=fmod(clock+i*6,24.0)
  var rest:=t>9 and t<15
  var distance:=minf(t,9.0) if t<15 else t-6
  var z:=2.0+sin(distance/18.0*TAU)*0.65
  var yard:=Vector3(-3+(i%3)*3,0,z+(i/3)*2.5)
  herd[i].position=Vector3(0,0,-3).lerp(yard,outdoors)
  herd[i].visible=outdoors>0.03
  herd[i].rotation.y=0 if cos(distance/18.0*TAU)>0 else PI
  herd[i].pose(clock,0.0 if rest else 0.55,1.0 if rest else 0.0)
 milk_label.text="%s Barn L%s · %s/%s · %s" % [family().capitalize(),barn_level,cow_count,capacity(),product()]
 tick_retired(delta)
 tick_barn(delta)
func tick_barn(delta: float) -> void:
 var save: Node=get_parent().get_node("SaveManager")
 if not save.authoritative or save.loading or not is_operational() or not road_access_active() or cow_count==0:return
 if not get_parent().get_node("BuildingPlacement").session_buildings.is_empty():return
 if preload("res://Scripts/Multiplayer/valley_livestock.gd").enabled(self):
  livestock_scan_clock-=delta
  if livestock_scan_clock<=0:
   preload("res://Scripts/Multiplayer/valley_livestock.gd").supply(self)
   livestock_scan_clock=0.25
 if milk_ready:return
 if not feed_reserved:
  if feed_stock<cow_count or drinking_water<cow_count:return
  feed_stock-=cow_count
  drinking_water-=cow_count
  feed_reserved=true
  var old:=cycle_cows
  cycle_cows=cow_count
  if not save.save_game():
   feed_stock+=cow_count;drinking_water+=cow_count;feed_reserved=false;cycle_cows=old
  else:preload("res://Scripts/Multiplayer/valley_livestock.gd").publish_soon(self)
  return
 milk_progress=minf(milk_interval,milk_progress+delta)
 if milk_progress>=milk_interval:
  milk_ready=true
  if not save.save_game():milk_ready=false
  else:preload("res://Scripts/Multiplayer/valley_livestock.gd").publish_soon(self)

func tick_retired(delta: float) -> void:
 var save: Node=get_parent().get_node("SaveManager")
 if not save.authoritative or save.loading or retired_cycles.is_empty():return
 var old:=barn_state()
 var finished:=false
 for cycle: Dictionary in retired_cycles:
  cycle.elapsed=minf(float(cycle.duration),float(cycle.get("elapsed",0))+delta)
  if float(cycle.elapsed)>=float(cycle.duration):
   for id: String in cycle.outputs:retired_products[id]=int(retired_products.get(id,0))+int(cycle.outputs[id])
   finished=true
 retired_cycles=retired_cycles.filter(func(cycle):return float(cycle.elapsed)<float(cycle.duration))
 if finished:
  if not save.save_game():restore_barn(old)
  else:preload("res://Scripts/Multiplayer/valley_livestock.gd").publish_soon(self)
