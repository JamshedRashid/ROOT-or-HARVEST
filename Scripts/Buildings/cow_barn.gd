extends MilkCow
class_name CowBarn
var barn_level := 1
var cow_count := 0
var cycle_cows := 0
var visual_signature := ""
var barn_visual: Node3D
var herd: Array[Node3D]=[]
func capacity() -> int:return clampi(barn_level,1,3)*2
func milk_output() -> int:return cycle_cows
func barn_state() -> Dictionary:return {"level":barn_level,"cows":cow_count,"cycle_cows":cycle_cows}
func restore_barn(data: Dictionary) -> void:
 barn_level=clampi(int(data.get("level",1)),1,3)
 cow_count=clampi(int(data.get("cows",0)),0,capacity())
 cycle_cows=clampi(int(data.get("cycle_cows",cow_count)),0,capacity())
func _ready() -> void:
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
 var signature:=str(barn_level)+":"+str(cow_count)
 if visual_signature==signature:return
 visual_signature=signature
 if barn_visual!=null:remove_child(barn_visual);barn_visual.queue_free()
 barn_visual=Node3D.new()
 add_child(barn_visual)
 herd.clear()
 var model: Node3D=load("res://Assets/Models/QuaterniusFarm/"+str(["SmallBarn","Barn","BigBarn"][barn_level-1])+".fbx").instantiate()
 barn_visual.add_child(model)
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
  var cow:=VoxelLivestock.new()
  barn_visual.add_child(cow)
  cow.position=Vector3(-3+(i%3)*3,0,2.5+(i/3)*2.5)
  cow.rotation.y=0.3 if i%2 else -0.3
  herd.append(cow)
 set_meta("visual_height",8.0)
func _process(delta: float) -> void:
 refresh_barn()
 for i in range(herd.size()):
  # Separate fixed grazing patches keep bodies inside the yard and apart.
  var t:=Time.get_ticks_msec()/1000.0+i*2.1
  herd[i].position.x=-3+(i%3)*3+sin(t*0.2)*0.25
  herd[i].animate(delta,false,milk_ready)
 milk_label.text="Cow Barn L%s · %s/%s cows" % [barn_level,cow_count,capacity()]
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
