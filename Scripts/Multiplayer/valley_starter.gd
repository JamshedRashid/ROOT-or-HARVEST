extends RefCounted
const HOMES := {"farmer": "farmer_home", "woodcutter": "woodcutter_home", "dairy": "dairy_home", "builder": "builder_yard"}
const STARTERS := [["farmer_home", Vector2i(14, 15)], ["woodcutter_home", Vector2i(10, 15)], ["dairy_home", Vector2i(21, 15)], ["builder_yard", Vector2i(13, 10)], ["large_building", Vector2i(17, 12)], ["woodshed", Vector2i(9, 11)], ["dairy_store", Vector2i(21, 12)]]

static func enabled(world: Node) -> bool:
	return world.get_node("SaveManager").world_kind == "friends_valley" and ValleyPersonalRules.enabled(world)

static func ensure(world: Node) -> bool:
	if not enabled(world): return true
	var save: Node = world.get_node("SaveManager")
	if int(save.room_metadata.get("starter_version", 0)) >= 1: return true
	var previous: Dictionary = save.capture_state()
	for entry: Array in STARTERS:
		var building: Building
		for item: Building in save.grid_manager.occupied_positions.values():
			if item.get_building_type() == entry[0]: building = item; break
		if building == null:
			var data: BuildingData = save.get_building_data(entry[0])
			var cell: Vector2i = save.find_space(entry[1], data.footprint)
			if cell.x < 0:
				save.load_data(previous)
				return false
			building = save.create_building(data, cell, {})
			if building == null:
				save.load_data(previous)
				return false
		# Existing buildings and construction progress are never reset by migration.
		if building.building_data.road_required and not save.grid_manager.has_adjacent_road(building.grid_position, building.building_data.footprint):
			var connected := false
			for occupied: Vector2i in save.grid_manager.get_footprint_cells(building.grid_position, building.building_data.footprint):
				for direction: Vector2i in FarmWork.STEPS:
					var cell := occupied + direction
					if connected or not save.grid_manager.can_place_footprint(cell): continue
					connected = save.create_building(save.get_building_data("mud-road"), cell, {}) != null
			if not connected:
				save.load_data(previous)
				return false
	# Seed facilities are shared profession workplaces, not paid player purchases.
	save.room_metadata["starter_version"] = 1
	if save.save_game(): return true
	save.load_data(previous)
	return false

static func spawn(world: Node, role: String, others: Array = []) -> Array:
	var work: FarmWork = world.get_node("FarmWork")
	var preferred := Vector2i(14, 17)
	for item: Building in world.get_node("GridManager").occupied_positions.values():
		if item.get_building_type() == HOMES.get(role, ""):
			preferred = item.door_cell() if item is FarmerHome else item.grid_position + Vector2i(0, item.building_data.footprint.y)
			break
	for radius in range(8):
		for x in range(-radius, radius + 1):
			for y in range(-radius, radius + 1):
				var cell := preferred + Vector2i(x, y)
				if not work.grid.is_inside_grid(cell): continue
				var point := work.world(cell)
				if not preload("res://Scripts/Multiplayer/valley_motion.gd").clear_at(work, point): continue
				var occupied := false
				for person: Dictionary in others:
					var position: Array = person.get("position", [])
					if position.size() == 2 and Vector2(float(position[0]), float(position[1])).distance_to(Vector2(point.x, point.z)) < 1.0: occupied = true
				if not occupied: return [point.x, point.z]
	var fallback := work.world(Vector2i(14, 17))
	return [fallback.x, fallback.z]
