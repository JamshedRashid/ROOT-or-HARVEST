extends Node
class_name FarmWork

# A claim lives only for the current job; restored workers reacquire after load.
var storage_deliveries := true
var claims: Dictionary = {}
const STEPS: Array[Vector2i] = [Vector2i(0, 1), Vector2i(1, 0), Vector2i(0, -1), Vector2i(-1, 0)]
@onready var grid: GridManager = $"../GridManager"

func height() -> float:
	var y := grid.ground.global_position.y
	if grid.ground.mesh is BoxMesh:
		y += grid.ground.mesh.size.y / 2.0
	return y

func world(cell: Vector2i) -> Vector3:
	var result := grid.grid_to_world(cell)
	result.y = height()
	return result

func walkable(cell: Vector2i) -> bool:
	if not grid.is_inside_grid(cell):
		return false
	var building := grid.get_building(cell)
	return building == null or building.is_queued_for_deletion() or building.get_building_type() in ["mud-road", "mud_road"]

func ready(building: Building) -> bool:
	if not is_instance_valid(building) or building.is_queued_for_deletion() or not building.is_operational() or not building.road_access_active():
		return false
	return (building is Crop and building.is_finished) or (building is MilkCow and building.milk_ready) or (building is WoodTree and building.ready_for_wood()) or (building is FishingPond and building.fish_ready())

func access_cells(building: Building) -> Array[Vector2i]:
	var cells: Array[Vector2i] = []
	if building is MilkCow:
		# Milk stays at a fixed roadside pickup beside the shed, never on the cow.
		var pickup := building.entrance_cell()
		if walkable(pickup):
			cells.append(pickup)
		return cells
	for cell: Vector2i in grid.get_footprint_cells(building.grid_position, building.building_data.footprint):
		for step: Vector2i in STEPS:
			var neighbor := cell + step
			if walkable(neighbor) and not cells.has(neighbor):
				cells.append(neighbor)
	return cells

func route(from: Vector3, goals: Array[Vector2i]) -> Array[Vector2i]:
	var empty: Array[Vector2i] = []
	var start := grid.world_to_grid(from)
	if goals.is_empty() or not grid.is_inside_grid(start):
		return empty
	var frontier: Array[Vector2i] = [start]
	var previous: Dictionary = {start: start}
	var index := 0
	var found := Vector2i(-1, -1)
	while index < frontier.size():
		var cell := frontier[index]
		index += 1
		if goals.has(cell):
			found = cell
			break
		for step: Vector2i in STEPS:
			var next := cell + step
			if walkable(next) and not previous.has(next):
				previous[next] = cell
				frontier.append(next)
	if found.x < 0:
		return empty
	var path: Array[Vector2i] = [found]
	while found != start:
		found = previous[found]
		path.push_front(found)
	return path

func release(worker: Node) -> void:
	for id: int in claims.keys():
		if not is_instance_valid(claims[id]) or claims[id] == worker:
			claims.erase(id)

func claim_nearest(worker: Node3D) -> Dictionary:
	release(worker)
	var best: Building
	var best_path: Array[Vector2i] = []
	var shortest := INF
	var checked: Dictionary = {}
	for building: Building in grid.occupied_positions.values():
		var id := building.get_instance_id()
		if checked.has(id):
			continue
		checked[id] = true
		if claims.has(id) and not is_instance_valid(claims[id]):
			claims.erase(id)
		if not eligible(worker, building) or not ready(building) or claims.has(id):
			continue
		var path := route(worker.global_position, access_cells(building))
		if not path.is_empty() and path.size() < shortest:
			shortest = path.size()
			best = building
			best_path = path
	if best == null:
		return {}
	claims[best.get_instance_id()] = worker
	return {"target": best, "path": best_path}

func placement_problem(origin: Vector2i, footprint: Vector2i, type: String) -> String:
	# Roads keep these cells walkable; they do not seal entrances or trap workers.
	if type in ["mud-road", "mud_road"]:
		return ""
	var new_cells := grid.get_footprint_cells(origin, footprint)
	for player: Node3D in get_tree().get_nodes_in_group("town_player"):
		if player.get_parent() != get_parent(): continue
		if player.walk_mode and new_cells.has(grid.world_to_grid(player.global_position)):
			return "You are standing here · Move before building"
	for building: Building in grid.occupied_positions.values():
		if building is FarmerHome or building is MilkCow or building is BuilderYard:
			var doorway := building.entrance_cell()
			if new_cells.has(doorway):
				return "Keep " + building.building_data.display_name + (" milk pickup clear" if building is MilkCow else " entrance clear")
	for worker: Node3D in get_tree().get_nodes_in_group("farmers"):
		if worker.get_parent() != get_parent(): continue
		if worker.visible and new_cells.has(grid.world_to_grid(worker.global_position)):
			return "A worker is here · Wait for them to move"
	for runner: Node3D in get_tree().get_nodes_in_group("production_runners"):
		if runner.get_parent() == get_parent() and runner.visible and new_cells.has(grid.world_to_grid(runner.global_position)):
			return "An ingredient carrier is here · Wait for them to move"
	if type in ["farmer_home", "woodcutter_home", "dairy_home", "fisherman_home", "cow_shed", "goat_shed"] and not walkable(origin + Vector2i(0, 1)):
		return "Keep the new entrance or milk pickup clear"
	if type == "builder_yard" and not walkable(origin + Vector2i(0, 2)):
		return "Keep the builder courtyard entrance clear"
	var services := get_parent().get_node_or_null("SoloServices")
	if services != null and (services.builder.visible) and new_cells.has(grid.world_to_grid(services.global_position)):
		return "The builder is working here"
	return ""

func placement_accessible(origin: Vector2i, footprint: Vector2i, type: String) -> bool:
	return placement_problem(origin, footprint, type).is_empty()

func eligible(worker: Node, building: Building) -> bool:
	var matches: bool = (worker.role == "farmer" and building is Crop) or (worker.role == "woodcutter" and building is WoodTree) or (worker.role == "dairy" and building is MilkCow) or (worker.role == "fisherman" and building is FishingPond)
	if matches and worker.role == "dairy" and not is_instance_valid(worker.dairy_store()): return false
	var inventory := get_parent().get_node("Inventory")
	if matches and storage_deliveries:
		var goods: Dictionary = inventory.harvest_goods(building)
		if not goods.is_empty() and worker.storage_for(inventory.storage_kind(str(goods.keys()[0]))) == null: return false
	return matches and inventory.can_store(inventory.harvest_goods(building), worker)

func claim_specific(worker: Node3D, building: Building) -> Dictionary:
	if not ready(building) or not eligible(worker, building):
		return {}
	var id := building.get_instance_id()
	if claims.has(id) and is_instance_valid(claims[id]) and claims[id] != worker:
		return {}
	var path := route(worker.global_position, access_cells(building))
	if path.is_empty():
		return {}
	release(worker)
	claims[id] = worker
	return {"target": building, "path": path}

func offer_crop(crop: Crop) -> String:
	var inventory := get_parent().get_node("Inventory")
	if not inventory.can_store(inventory.harvest_goods(crop)):
		return "Crop storage needs space · Sell or process stored goods first"
	if claims.has(crop.get_instance_id()) and is_instance_valid(claims[crop.get_instance_id()]):
		return "This crop already has a farmer assigned · Goods arrive after home delivery"
	var has_farmer := false
	for worker: Node in get_tree().get_nodes_in_group("farmers"):
		if worker.get_parent() != get_parent(): continue
		if worker.is_queued_for_deletion() or worker.role != "farmer":
			continue
		has_farmer = true
		if worker.cargo.is_empty() and worker.state in ["RESTING", "RETURNING"] and not route(worker.global_position, access_cells(crop)).is_empty():
			worker.preferred_job = crop
			worker.scan_remaining = 0.0
			return "Harvest requested · A farmer will cut this crop and deliver it home"
	return "Farmers busy or path blocked · Crop remains ready" if has_farmer else "Build a farmer home to harvest this crop"
