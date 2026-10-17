extends RefCounted

static func care(world: Node3D, person: Dictionary, cell: Vector2i) -> String:
	var wallet := ValleyPersonalRules.account(world, person.identity)
	var tool: String = wallet.get("equipped", "")
	if tool not in ["tool:pail", "tool:watering", "animal_feed"]: return "Equip watering equipment, an animal-care pail, or feed."
	if not preload("res://Scripts/Multiplayer/valley_loadout.gd").valid_item(wallet, tool): return "This equipment does not belong to your profession."
	var work: FarmWork = world.get_node("FarmWork")
	var building := work.grid.get_building(cell)
	if building == null or not ValleyPersonalRules.near(world, person, cell, building.building_data.footprint): return "Stand beside a well, crop or animal facility."
	var save: Node = world.get_node("SaveManager")
	var owner: String = save.room_metadata.get("owners", {}).get("%s,%s" % [building.grid_position.x, building.grid_position.y], "")
	if not owner.is_empty() and owner != str(person.identity) and not building.building_data.drinking_water_source: return "This facility belongs to another player."
	var previous: Dictionary = save.capture_state()
	var water := int(wallet.inventory.get("well_water", 0))
	var message := ""
	if building.building_data.drinking_water_source and tool != "animal_feed":
		if water >= 16: return "Your water stack is full."
		wallet.inventory["well_water"] = water + 1
		message = "Filled one pail of well water."
	elif building is Crop and tool == "tool:watering":
		if str(wallet.role) != "farmer" or water < 1: return "Fill your watering equipment at a well first."
		var key := "%s,%s" % [building.grid_position.x, building.grid_position.y]
		if not save.room_metadata.has("watered_crops"): save.room_metadata["watered_crops"] = {}
		if float(save.room_metadata.watered_crops.get(key, 0)) > Time.get_unix_time_from_system(): return "This field is already watered."
		wallet.inventory.well_water = water - 1
		save.room_metadata.watered_crops[key] = Time.get_unix_time_from_system() + 60.0
		message = "Watered the field for one minute."
	elif building.building_data.needs_drinking_water and str(wallet.role) == "dairy":
		if tool == "animal_feed":
			if int(wallet.inventory.get("animal_feed", 0)) < 1: return "Your backpack needs animal feed."
			if building.feed_stock > 0: return "This facility already has feed."
			wallet.inventory.animal_feed = int(wallet.inventory.animal_feed) - 1
			building.feed_stock += 1
			message = "Delivered animal feed."
		else:
			if water < 1: return "Fill your pail at the drinking well first."
			if building.drinking_water > 0: return "The animals already have drinking water."
			wallet.inventory.well_water = water - 1
			building.drinking_water = 1
			message = "Delivered drinking water to the animals."
	else: return "This tool cannot be used on that object."
	if building.building_data.needs_drinking_water:
		wallet.missions["care:" + str(wallet.role)] = int(wallet.missions.get("care:" + str(wallet.role), 0)) + 1
	if not ValleyPersonalRules.commit(world, previous): return "Could not save care action; resources were restored."
	return message

static func water_tick(world: Node3D, delta: float) -> void:
	var save: Node = world.get_node("SaveManager")
	var watered: Dictionary = save.room_metadata.get("watered_crops", {})
	for key: String in watered.keys():
		if float(watered[key]) <= Time.get_unix_time_from_system(): watered.erase(key); continue
		var parts := key.split(",")
		if parts.size() != 2: continue
		var crop: Node = world.get_node("GridManager").get_building(Vector2i(int(parts[0]), int(parts[1])))
		if crop is Crop and crop.placement_confirmed and not crop.is_finished and not crop.environment_paused:
			crop.growth_progress = minf(1, crop.growth_progress + delta * 0.25 / maxf(1, crop.crop_data.growth_time))
			if crop.growth_progress >= 1: crop.finish_growing()
