extends RefCounted

static func move(world: Node3D, person: Dictionary, source: Vector2i, destination: Vector2i, turn: int, token: String, players: Array, origin_authorized: bool = false) -> String:
	var save: Node = world.get_node("SaveManager")
	if not save.authoritative: return "Building changes require the village host."
	var grid: GridManager = world.get_node("GridManager")
	var item: Building = grid.get_building(source)
	if item == null or item.grid_position != source or token != str(item.get_instance_id()) or item.orientation != turn: return "This building changed. Select it again."
	if source == destination: return "Choose a new location."
	var wallet := ValleyPersonalRules.account(world,str(person.identity))
	var permission := ValleyPersonalRules.removal_profession_problem(item.building_data,str(wallet.get("role","")))
	if not permission.is_empty(): return permission.replace("Removal","Moving")
	if (not origin_authorized and not ValleyPersonalRules.near(world,person,source,item.building_data.footprint)) or not ValleyPersonalRules.near(world,person,destination,item.building_data.footprint): return "Walk closer to the building and its destination."
	var placement: VillagePlacement = world.get_node("BuildingPlacement")
	var actions := placement.transform_actions
	var issue := actions.busy_problem(item)
	if not issue.is_empty(): return issue
	if not item.building_data.is_road and not item.building_data.walkable_ground_cover:
		for actor: Dictionary in players:
			var at: Array = actor.get("position",[])
			if at.size() == 2 and preload("res://Scripts/Multiplayer/valley_motion.gd").overlaps_placement(grid,destination,item.building_data.footprint,Vector3(at[0],0,at[1])): return "A villager is standing at the destination."
	actions.relocating = item
	issue = actions.problem(destination,turn)
	actions.cancel()
	if not issue.is_empty(): return issue
	var price := actions.fee(item)
	if int(wallet.money) < price: return "Not enough personal coins to move this building ($%s)." % price
	var previous: Dictionary = save.capture_state()
	if previous.is_empty(): return "Finish the current transaction first."
	if item.livestock_source_key.is_empty() and (item.building_data.drinking_water_source or item.get_building_type() == "feed_mill"):
		item.livestock_source_key = "%s:%s,%s" % ["water" if item.building_data.drinking_water_source else "feed",source.x,source.y]
	wallet.money = int(wallet.money)-price
	var old_key := "%s,%s" % [source.x,source.y]
	var new_key := "%s,%s" % [destination.x,destination.y]
	for field: String in ["owners","watered_crops"]:
		var records: Dictionary = save.room_metadata.get(field,{})
		if records.has(old_key): records[new_key] = records[old_key]; records.erase(old_key)
	actions.relocating = item
	var success := actions.apply_change(destination,turn,0)
	actions.cancel()
	if not success:
		save.load_data(previous)
		return "Move could not be saved. Building and personal coins restored."
	return "Building moved · $%s personal relocation fee." % price
