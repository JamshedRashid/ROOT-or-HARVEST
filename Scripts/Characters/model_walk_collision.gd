extends RefCounted
## Model-sized player obstacles; placement/save grid remains unchanged.
static func low_crop(item: Building) -> bool:
 if not item is Crop:return false
 var kind:=item.get_building_type()
 if "tree" in kind or "bamboo" in kind:return false
 var data:=item.building_data as CropData
 return data==null or data.visual_profile==null or data.visual_profile.plant_kind not in ["lemon","bamboo"]

static func visible_mesh(mesh: MeshInstance3D, item: Building) -> bool:
 var parent: Node=mesh
 while parent!=item and parent!=null:
  if parent is VoxelFarmer or bool(parent.get_meta("free_roaming_animal",false)):return false
  if parent is Node3D and not parent.visible:return false
  parent=parent.get_parent()
 return true

static func shapes(item: Building, ground: float) -> Array[Rect2]:
 # Block the stock woodshed's open bay up to its outer posts.
 if item.get_building_type() == "woodshed" and item.construction.is_empty():
  return [Rect2(-1.4,-1.375,2.8,2.555)]
 var stamp:=int(Time.get_ticks_msec()/1000)
 var key:=str(stamp)+":"+str(item.orientation)+":"+str(item.construction.is_empty())
 if str(item.get_meta("walk_shape_key",""))==key:return item.get_meta("walk_shapes")
 var result: Array[Rect2]=[]
 var inverse:=item.global_transform.affine_inverse()
 for mesh: MeshInstance3D in item.find_children("*","MeshInstance3D",true,false):
  if mesh.mesh==null or not visible_mesh(mesh,item):continue
  var box: AABB=(inverse*mesh.global_transform)*mesh.get_aabb()
  var bottom:=item.global_position.y+box.position.y
  var top:=item.global_position.y+box.end.y
  # Ground slabs and overhead roofs/canopies do not block walking beneath them.
  if top<ground+0.22 or bottom>ground+2.15:continue
  if box.size.x<0.02 or box.size.z<0.02:continue
  result.append(Rect2(Vector2(box.position.x,box.position.z),Vector2(box.size.x,box.size.z)))
 # Unfinished/meshless structures retain a safe conservative footprint.
 if result.is_empty() and not item.construction.is_empty():
  var size:=Vector2(item.building_data.footprint)*4.0
  result.append(Rect2(-size/2,size))
 item.set_meta("walk_shape_key",key)
 item.set_meta("walk_shapes",result)
 return result

static func clear(work: FarmWork, point: Vector3, radius: float = 0.0) -> bool:
 var terrain: Node3D=work.get_parent().get_node("WorldAtmosphere").terrain
 if not terrain.natural_clear(point,radius):return false
 var cell:=work.grid.world_to_grid(point)
 if not work.grid.is_inside_grid(cell):return work.get_parent().get_node("WorldAtmosphere").terrain.walkable_point(point)
 var checked: Dictionary={}
 # Include adjacent reservations so overhanging art cannot be entered from an empty cell.
 for x in range(-1,2):
  for z in range(-1,2):
   var item:=work.grid.get_building(cell+Vector2i(x,z))
   if not is_instance_valid(item) or item.is_queued_for_deletion() or checked.has(item.get_instance_id()):continue
   checked[item.get_instance_id()]=true
   if item.building_data.is_road or ((item.building_data.walkable_ground_cover or low_crop(item)) and item.construction.is_empty()):continue
   var local:=item.to_local(point)
   for shape: Rect2 in shapes(item,work.height()):
    var center:=Vector2(local.x,local.z)
    if shape.has_point(center):return false
    if radius>0.0 and center.distance_squared_to(center.clamp(shape.position,shape.end))<radius*radius:return false
 return true
