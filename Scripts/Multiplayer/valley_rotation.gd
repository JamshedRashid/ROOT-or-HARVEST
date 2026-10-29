extends RefCounted
static func rotate(world: Node3D,person: Dictionary,cell: Vector2i,expected_turn: int,expected_token: String,players: Array) -> String:
 var item: Building = world.get_node("GridManager").get_building(cell)
 if item == null: return "This building is unavailable."
 if expected_token != str(item.get_instance_id()) or expected_turn != item.orientation: return "This building changed. Aim at it again before rotating."
 var wallet := ValleyPersonalRules.account(world,str(person.identity))
 var permission := ValleyPersonalRules.removal_profession_problem(item.building_data,str(wallet.get("role","")))
 if not permission.is_empty(): return permission.replace("Removal", "Rotation")
 if not ValleyPersonalRules.near(world,person,cell,item.building_data.footprint): return "Walk closer before rotating."
 var placement: VillagePlacement = world.get_node("BuildingPlacement")
 var issue := placement.transform_actions.busy_problem(item)
 if not issue.is_empty(): return issue
 var turn := (item.orientation+1)%4
 var footprint := Vector2i(item.base_footprint.y,item.base_footprint.x) if turn%2 else item.base_footprint
 if not item.building_data.is_road and not item.building_data.walkable_ground_cover:
  for actor: Dictionary in players:
   var at: Array = actor.get("position",[])
   if at.size() == 2:
    var point := Vector3(at[0],0,at[1])
    var motion = preload("res://Scripts/Multiplayer/valley_motion.gd")
    if motion.overlaps_placement(placement.grid_manager,cell,footprint,point) and not motion.overlaps_placement(placement.grid_manager,item.grid_position,item.building_data.footprint,point): return "A villager is too close to the rotated footprint."
 placement.transform_actions.relocating = item
 issue = placement.transform_actions.problem(cell,turn)
 placement.transform_actions.cancel()
 if not issue.is_empty(): return issue
 return "Building rotated 90 degrees." if placement.transform_actions.rotate(item) else "Rotation could not be saved. Building restored."
