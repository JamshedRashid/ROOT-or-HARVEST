extends RefCounted
# Shared manual delivery for every prepaid construction site, including roads.
static func deliver(world: Node3D,person: Dictionary,cell: Vector2i) -> String:
 if not ValleyPersonalRules.enabled(world): return "Manual construction delivery is available in Friends Valley."
 var item: Building = world.get_node("GridManager").get_building(cell)
 if item == null or item.construction.is_empty(): return "This building is already complete or unavailable."
 if not ValleyPersonalRules.near(world,person,cell,item.building_data.footprint): return "Walk closer to the unfinished building."
 if not str(item.construction.get("task","")).is_empty(): return "The contracted builder is handling this construction."
 if bool(item.construction.get("manual_assembly",false)): return "Building · %ss remaining." % ceili(maxf(0,float(item.construction.duration)-float(item.construction.elapsed)))
 var construction: BuildingConstruction = world.get_node("SoloServices").construction
 var costs: Dictionary = item.construction.get("costs",{})
 for id: String in costs:
  var expected := int(costs[id])
  var delivered := int(item.construction.get("delivered",{}).get(id,0))
  var reserved := int(item.construction.get("reserved",{}).get(id,0))
  var carried := int(construction.cargo.get(id,0)) if construction.target == item else 0
  if expected > delivered+reserved+carried: return "The builder is finishing this delivery. Try again shortly."
 var previous: Dictionary = world.get_node("SaveManager").capture_state()
 # Placement already charged these materials. Delivery must never debit the backpack again.
 for id: String in costs:
  var missing := maxi(0,int(costs[id])-int(item.construction.delivered.get(id,0)))
  var reserved := mini(missing,int(item.construction.reserved.get(id,0)))
  item.construction.reserved[id] = int(item.construction.reserved.get(id,0))-reserved
  missing -= reserved
  if missing > 0 and construction.target == item:
   var remaining := int(construction.cargo.get(id,0))-missing
   if remaining <= 0: construction.cargo.erase(id)
   else: construction.cargo[id] = remaining
  item.construction.delivered[id] = int(costs[id])
 if construction.target == item and construction.cargo.is_empty(): construction.reset()
 item.construction["manual_assembly"] = true
 item.construction["duration"] = 5.0
 item.construction["elapsed"] = 0.0
 item.refresh_construction_visual()
 if not ValleyPersonalRules.commit(world,previous): return "Could not save delivery; reserved materials were restored."
 if not item.building_data.is_road:
  preload("res://Scripts/Multiplayer/valley_motion.gd").start_work(person, "Fixing_Kneeling", item.global_position, 5.0)
 return "Reserved materials delivered · Building %s for %ss. No extra materials charged." % [item.building_data.display_name,ceili(float(item.construction.duration))]
