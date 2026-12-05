extends Node
class_name FarmWork

# A claim lives only for the current job; restored workers reacquire after load.
var storage_deliveries := true
var claims: Dictionary = {}
# A synchronous job scan shares one BFS. Nothing is cached across world changes.
var search_worker: Node3D
var search_origin := Vector2i(-1, -1)
var search_previous: Dictionary = {}
var search_order: Dictionary = {}
var search_eligibility: Dictionary = {}
var search_stores: Dictionary = {}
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
	return building == null or building.is_queued_for_deletion() or building.get_building_type() in ["mud-road", "mud_road"] or (building.building_data != null and building.building_data.walkable_ground_cover and building.construction.is_empty())

# Player-sized collision for small props; grid reservation still protects placement.
func player_walkable(point: Vector3, radius: float = 0.0) -> bool:
	return preload("res://Scripts/Characters/model_walk_collision.gd").clear(self,point,radius)

static func prop_bounds(building: Building) -> AABB:
	var stamp:=int(Time.get_ticks_msec()/1000)
	if building.has_meta("prop_collision_bounds") and int(building.get_meta("prop_bounds_stamp",-1))==stamp:return building.get_meta("prop_collision_bounds")
	var bounds:=AABB()
	var found:=false
	for mesh: MeshInstance3D in building.find_children("*","MeshInstance3D",true,false):
		if mesh.mesh==null or not preload("res://Scripts/Characters/model_walk_collision.gd").visible_mesh(mesh,building):continue
		var box: AABB=(building.global_transform.affine_inverse()*mesh.global_transform)*mesh.get_aabb()
		bounds=box if not found else bounds.merge(box)
		found=true
	building.set_meta("prop_collision_bounds",bounds)
	building.set_meta("prop_bounds_stamp",stamp)
	return bounds

func ready(building: Variant) -> bool:
	if not is_instance_valid(building) or building.is_queued_for_deletion() or not building.is_operational() or not building.road_access_active():
		return false
	return (building is ProductionBuilding and (not building.building_data.harvest_worker_role.is_empty() or ValleyPersonalRules.enabled(get_parent())) and not building.pending_outputs.is_empty()) or (building is Crop and building.is_finished) or (building is MilkCow and (building.milk_ready or (building is CowBarn and not building.retired_products.is_empty()))) or (building is WoodTree and building.ready_for_wood()) or (building is FishingPond and building.fish_ready())

func access_cells(building: Variant) -> Array[Vector2i]:
	var cells: Array[Vector2i] = []
	if not is_instance_valid(building) or building.is_queued_for_deletion(): return cells
	if building is MilkCow:
		# Milk stays at a fixed roadside pickup beside the shed, never on the cow.
		var pickup: Vector2i = building.entrance_cell()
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
	if is_instance_valid(search_worker) and start == search_origin:
		return search_route(goals)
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

func advance_path(actor: Node3D, path: Array[Vector2i], speed: float, delta: float) -> bool:
	var remaining := speed * delta
	while not path.is_empty():
		if not walkable(path[0]): return false
		var destination := world(path[0])
		var direction := destination - actor.global_position
		var distance := direction.length()
		if distance > 0.001:
			actor.rotation.y = lerp_angle(actor.rotation.y, atan2(direction.x, direction.z), minf(1.0, delta * 10.0))
		if distance <= remaining or distance < 0.001:
			actor.global_position = destination
			remaining = maxf(0.0, remaining - distance)
			path.pop_front()
		else:
			actor.global_position = actor.global_position.move_toward(destination, remaining)
			return false
	return true

func search_route(goals: Array[Vector2i]) -> Array[Vector2i]:
	var path: Array[Vector2i] = []
	if goals.is_empty() or not grid.is_inside_grid(search_origin): return path
	if search_previous.is_empty():
		search_previous[search_origin] = search_origin
		search_order[search_origin] = 0
		var frontier: Array[Vector2i] = [search_origin]
		var index := 0
		while index < frontier.size():
			var cell := frontier[index]
			index += 1
			for step: Vector2i in STEPS:
				var next := cell + step
				if walkable(next) and not search_previous.has(next):
					search_previous[next] = cell
					search_order[next] = frontier.size()
					frontier.append(next)
	var found := Vector2i(-1, -1)
	var earliest := 2147483647
	for goal: Vector2i in goals:
		if search_order.has(goal) and int(search_order[goal]) < earliest:
			earliest = int(search_order[goal])
			found = goal
	if found.x < 0: return path
	path.append(found)
	while found != search_origin:
		found = search_previous[found]
		path.push_front(found)
	return path

func end_search() -> void:
	search_worker = null
	search_previous.clear()
	search_order.clear()
	search_eligibility.clear()
	search_stores.clear()

func nearest_storage(from: Vector3, kind: String, item_id: String = "") -> Building:
	var store_key := kind+":"+item_id
	var scanning := is_instance_valid(search_worker) and grid.world_to_grid(from) == search_origin
	if scanning and search_stores.has(store_key): return search_stores[store_key]
	var nearest: Building
	var distance := 2147483647
	var seen: Dictionary = {}
	for building: Building in grid.occupied_positions.values():
		if seen.has(building.get_instance_id()): continue
		seen[building.get_instance_id()] = true
		if building.building_data.storage_category != kind: continue
		if not building.building_data.storage_allowed_items.is_empty() and item_id not in building.building_data.storage_allowed_items: continue
		if building.is_queued_for_deletion() or not building.is_operational() or not building.road_access_active(): continue
		var path := route(from, access_cells(building))
		if not path.is_empty() and path.size() < distance:
			nearest = building
			distance = path.size()
	if scanning: search_stores[store_key] = nearest
	return nearest

func release(worker: Node) -> void:
	for id: int in claims.keys():
		if not is_instance_valid(claims[id]) or claims[id] == worker:
			claims.erase(id)

func claim_nearest(worker: Node3D) -> Dictionary:
	release(worker)
	end_search()
	search_worker = worker
	search_origin = grid.world_to_grid(worker.global_position)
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
		if not ready(building) or claims.has(id) or not eligible(worker, building):
			continue
		var path := route(worker.global_position, access_cells(building))
		if not path.is_empty() and path.size() < shortest:
			shortest = path.size()
			best = building
			best_path = path
	end_search()
	if best == null:
		return {}
	claims[best.get_instance_id()] = worker
	return {"target": best, "path": best_path}

func placement_problem(origin: Vector2i, footprint: Vector2i, type: String, placing_player: Node3D = null) -> String:
	if type == "tidal_mill":
		if origin.x + footprint.x != grid.grid_dimensions.x:
			return "Build the Tidal Mill on the ocean-facing edge."
		var terrain: Node3D = get_parent().get_node("WorldAtmosphere").terrain
		if absf(grid.grid_to_world(origin).z - terrain.dock_z) < 5.0:
			return "Leave room beside the Trade Depot dock."
	# Roads keep these cells walkable; they do not seal entrances or trap workers.
	if type in ["mud-road", "mud_road"]:
		return ""
	var new_cells := grid.get_footprint_cells(origin, footprint)
	for player: Node3D in get_tree().get_nodes_in_group("town_player"):
		if player == placing_player or player.get_parent() != get_parent(): continue
		if player.walk_mode and preload("res://Scripts/Multiplayer/valley_motion.gd").overlaps_placement(grid,origin,footprint,player.global_position):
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
	if ValleyPersonalRules.enabled(get_parent()): return false
	var matches: bool = (building is ProductionBuilding and building.building_data.harvest_worker_role==worker.role) or (worker.role == "farmer" and building is Crop and building.crop_data.harvest_by_farmer) or (worker.role == "woodcutter" and building is WoodTree) or (worker.role == "dairy" and building is MilkCow) or (worker.role == "fisherman" and building is FishingPond)
	if not matches: return false
	var inventory := get_parent().get_node("Inventory")
	var goods: Dictionary = inventory.harvest_goods(building)
	var scanning := search_worker == worker
	if scanning and search_eligibility.has(goods): return search_eligibility[goods]
	var result: bool = inventory.can_store(goods, worker, goods if building is ProductionBuilding else {})
	# Full storage cannot accept a job, so avoid route searches until space exists.
	if result and (storage_deliveries or worker.role == "dairy") and not goods.is_empty():
		result = worker.storage_for(inventory.storage_kind(str(goods.keys()[0])),str(goods.keys()[0])) != null
	if scanning: search_eligibility[goods] = result
	return result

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

func forget_building(building: Building) -> void:
	# Called after grid removal but before destruction, while references are still valid.
	claims.erase(building.get_instance_id())
	end_search()
	for worker: Node in get_tree().get_nodes_in_group("farmers"):
		if worker.get_parent()!=get_parent() or worker.is_queued_for_deletion(): continue
		if worker.preferred_job==building: worker.preferred_job=null
		if worker.target==building:
			worker.release_job()
			worker.path.clear()
			worker.action_remaining=0
			worker.state="CARRYING" if not worker.cargo.is_empty() else "RETURNING"
			worker.scan_remaining=0
		if worker.delivery_target==building:
			worker.delivery_target=null
			worker.path.clear()
			worker.state="BLOCKED"
			worker.scan_remaining=0
		if worker.water_delivery.animal==building: worker.water_delivery.animal=null
		if worker.water_delivery.well==building: worker.water_delivery.well=null
		if worker.feed_delivery.animal==building: worker.feed_delivery.animal=null
		if worker.feed_delivery.source==building: worker.feed_delivery.source=null
	for runner: Node in get_tree().get_nodes_in_group("production_runners"):
		if runner.get_parent()!=get_parent() or runner.is_queued_for_deletion(): continue
		if runner.source==building: runner.source=null
