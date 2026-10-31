extends RefCounted
class_name BuildingConstruction

const CARGO_LIMIT := 3
var services: SoloServices
var target: Building
var cargo: Dictionary = {}
var phase := "IDLE"
var message := "Builder resting"
var sequence := 0
var path: Array[Vector2i] = []
var at_home := false
var positioned := false
var route_check_remaining := 0.0
var site_reachable := false
var supply: Building
var supply_kind := ""

func _init(owner: SoloServices) -> void:
	services = owner

func sites() -> Array[Building]:
	var result: Array[Building] = []
	for item: Node in services.get_parent().get_children():
		if item is Building and not item.is_queued_for_deletion() and item.placement_confirmed and not item.construction.is_empty(): result.append(item)
	result.sort_custom(func(a: Building, b: Building):
		if a.building_data.is_road != b.building_data.is_road: return a.building_data.is_road
		return int(a.construction.order) < int(b.construction.order))
	return result

func needs_builder(item: Building) -> bool:
	if item.building_data != null and item.building_data.menu_category == "Decoration": return false
	if item is Crop or item is WoodTree or item is FishingPond: return false
	# Explicit bootstrap exceptions prevent circular construction dependencies.
	if item is BuilderYard or item is StorageBuilding:
		for other: Node in services.get_parent().get_children():
			if other == item or not other is Building or not other.is_operational(): continue
			if item is BuilderYard and other is BuilderYard: return true
			if item is StorageBuilding and other is StorageBuilding and other.building_data.storage_category == item.building_data.storage_category: return true
		return false

	return true

func enqueue(item: Building, task: String = "") -> void:
	if not needs_builder(item): return
	sequence += 1
	item.set_construction({"order": sequence, "money": item.building_data.build_cost, "costs": item.building_data.resource_costs.duplicate(true), "reserved": item.building_data.resource_costs.duplicate(true), "delivered": {}, "elapsed": 0.0, "duration": item.building_data.construction_seconds, "task": task})

func pending_road_access(item: Building) -> bool:
	# Builders can bootstrap a lane beside an already-open hut or store.
	# Other workers still require a completed road.
	var grid: GridManager = services.work.grid
	for cell: Vector2i in grid.get_footprint_cells(item.grid_position, item.building_data.footprint):
		for direction: Vector2i in FarmWork.STEPS:
			var road := grid.get_building(cell + direction) as Building
			if is_instance_valid(road) and not road.is_queued_for_deletion() and road.placement_confirmed and road.building_data.is_road and not road.construction.is_empty(): return true
	return false

func storage_access(item: Building) -> bool:
	return item.road_access_active() or (is_instance_valid(target) and target.building_data.is_road and pending_road_access(item))

func source_for(kind: String) -> Building:
	var nearest: Building
	var distance := INF
	for item: Node in services.get_parent().get_children():
		if not item is StorageBuilding or not item.is_operational() or not storage_access(item) or item.building_data.storage_category != kind: continue
		var route := services.work.route(services.global_position, services.work.access_cells(item))
		if not route.is_empty() and route.size() < distance:
			nearest = item
			distance = route.size()
	return nearest

func busy() -> bool:
	return not sites().is_empty() or not cargo.is_empty()

func reserved_storage(kind: String) -> int:
	var amount := 0
	for item: Building in sites():
		for id: String in item.construction.reserved:
			if services.inventory.storage_kind(id) == kind: amount += int(item.construction.reserved[id])
	return amount

func refund_storage_reservation(kind: String) -> int:
	var amount := 0
	for item: Building in sites():
		for id: String in item.construction.delivered:
			if services.inventory.storage_kind(id) == kind: amount += int(item.construction.delivered[id])
	for id: String in cargo:
		if services.inventory.storage_kind(id) == kind: amount += int(cargo[id])
	return amount

func reset() -> void:
	target = null
	cargo.clear()
	path.clear()
	phase = "IDLE"
	at_home = false
	supply = null
	route_check_remaining = 0.0

func cancel(item: Building) -> void:
	if target == item: reset()
	var economy := services.get_parent().get_node_or_null("ValleyEconomy")
	if economy != null and not str(item.construction.get("task", "")).is_empty(): economy.cancel(str(item.construction.task))
	# The original prepaid cost covers reserved, deposited and carried materials.
	services.inventory.add_money(int(item.construction.get("money", item.building_data.build_cost)))
	services.inventory.refund_resources(item.construction.get("costs", item.building_data.resource_costs))
	item.set_construction({})

func advance_manual(delta: float) -> void:
	for item: Building in sites():
		if not bool(item.construction.get("manual_assembly",false)): continue
		var previous := item.construction.duplicate(true)
		item.construction.elapsed = minf(float(item.construction.duration),float(item.construction.elapsed)+delta)
		if float(item.construction.elapsed) < float(item.construction.duration): continue
		item.set_construction({})
		if not services.get_parent().get_node("SaveManager").save_game(): item.set_construction(previous); continue
		services.get_parent().get_node("BuildingPlacement").update_all_crop_speeds()
		services.ui.notify(item.building_data.display_name+" complete")

func advance(delta: float) -> void:
	var hut := services.yard()
	services.builder.visible = hut != null
	if hut == null:
		message = "Needs a roadside Builder Hut"
		return
	if not positioned or not services.work.walkable(services.work.grid.world_to_grid(services.global_position)):
		services.global_position = services.work.world(hut.entrance_cell())
		at_home = true
		positioned = true
	if not is_instance_valid(target) or target.is_queued_for_deletion() or target.construction.is_empty() or bool(target.construction.get("manual_assembly",false)):
		target = null
		var queue := sites().filter(func(item: Building): return not bool(item.construction.get("manual_assembly",false)))
		if not queue.is_empty():
			target = queue[0]
			route_check_remaining = 0.0
			supply = null
			path.clear()
			phase = "FETCHING" if not cargo.is_empty() else "IDLE"
	if target == null:
		var arrival := walk_to([hut.entrance_cell()], delta)
		at_home = arrival == 1
		message = "Builder resting" if at_home else "Builder returning home"
		services.builder.pose("WALKING" if arrival == 0 else "IDLE", delta, 0, {})
		return
	at_home = false
	if not target.road_access_active():
		if cargo.is_empty():
			for site: Building in sites():
				if site.building_data.is_road and site != target and not bool(site.construction.get("manual_assembly",false)):
					target = site
					path.clear()
					supply = null
					route_check_remaining = 0.0
					break
		message = "Construction needs road access"
		return
	route_check_remaining -= delta
	if route_check_remaining <= 0.0:
		route_check_remaining = 0.5
		site_reachable = not services.work.route(services.global_position, services.work.access_cells(target)).is_empty()
	if not site_reachable:
		message = "Construction site unreachable"
		return
	if not cargo.is_empty():
		phase = "DELIVERING"
		message = "Carrying materials to " + target.building_data.display_name
		services.builder.pose("CARRYING", delta, 0, cargo)
		var arrival := walk_to(services.work.access_cells(target), delta)
		if arrival != 1: return
		var previous := target.construction.duplicate(true)
		var old_cargo := cargo.duplicate(true)
		for id: String in cargo: target.construction.delivered[id] = int(target.construction.delivered.get(id, 0)) + int(cargo[id])
		cargo.clear()
		phase = "IDLE"
		if not services.get_parent().get_node("SaveManager").save_game():
			target.construction = previous
			cargo = old_cargo
			phase = "DELIVERING"
		else:
			target.refresh_construction_visual()
			message = "Materials delivered to " + target.building_data.display_name
		return
	for id: String in target.construction.reserved:
		if int(target.construction.reserved[id]) <= 0: continue
		phase = "FETCHING"
		var kind: String = services.inventory.storage_kind(id)
		if not is_instance_valid(supply) or not supply.is_operational() or not storage_access(supply) or supply_kind != kind:
			supply = source_for(kind)
			supply_kind = kind
		var source := supply
		if source == null:
			message = "Needs reachable " + services.inventory.storage_name(services.inventory.storage_kind(id))
			return
		message = "Collecting " + id.replace("_", " ") + " from " + source.building_data.display_name
		services.builder.pose("WALKING", delta, 0, {})
		var arrival := walk_to(services.work.access_cells(source), delta)
		if arrival == -1:
			supply = null
			message = "Storage route blocked"
		if arrival != 1: return
		var amount := mini(CARGO_LIMIT, int(target.construction.reserved[id]))
		target.construction.reserved[id] -= amount
		cargo = {id: amount}
		supply = null
		phase = "DELIVERING"
		if not services.get_parent().get_node("SaveManager").save_game():
			target.construction.reserved[id] += amount
			cargo.clear()
			phase = "FETCHING"
		return
	phase = "BUILDING"
	message = "Building " + target.building_data.display_name
	if walk_to(services.work.access_cells(target), delta) != 1: return
	services.builder.pose("CHOPPING", delta, fmod(float(target.construction.elapsed), 2.8) / 2.8, {})
	target.construction.elapsed = minf(float(target.construction.duration), float(target.construction.elapsed) + delta)
	if float(target.construction.elapsed) < float(target.construction.duration): return
	var previous := target.construction.duplicate(true)
	var economy := services.get_parent().get_node_or_null("ValleyEconomy")
	var old_economy: Dictionary = economy.data().duplicate(true) if economy != null else {}
	if economy != null and not str(previous.task).is_empty(): economy.complete(str(previous.task))
	target.set_construction({})
	if not services.get_parent().get_node("SaveManager").save_game():
		target.set_construction(previous)
		if economy != null: economy.save.room_metadata.economy = old_economy
		return
	services.get_parent().get_node("BuildingPlacement").update_all_crop_speeds()
	services.ui.notify(target.building_data.display_name + " complete")
	target = null
	phase = "IDLE"

# 1 arrived, 0 moving, -1 unreachable. Replan each step to respect new obstacles.
func walk_to(goals: Array[Vector2i], delta: float) -> int:
	if path.is_empty() or not goals.has(path.back()) or not services.work.walkable(path[0]):
		path = services.work.route(services.global_position, goals)
	if path.is_empty(): return -1
	return 1 if services.work.advance_path(services, path, 4.0, delta) else 0

func save_state() -> Dictionary:
	return {"sequence": sequence, "phase": phase, "cargo": cargo.duplicate(true), "target": [target.grid_position.x, target.grid_position.y] if is_instance_valid(target) else [], "position": [services.global_position.x, services.global_position.z]}

func restore(data: Dictionary) -> void:
	reset()
	positioned = false
	sequence = int(data.get("sequence", 0))
	for item: Building in sites(): sequence = maxi(sequence, int(item.construction.order))
	var cell: Array = data.get("target", [])
	if cell.size() == 2: target = services.work.grid.get_building(Vector2i(int(cell[0]), int(cell[1])))
	if not is_instance_valid(target) or target.construction.is_empty():
		target = null
		return
	cargo = data.get("cargo", {}).duplicate(true)
	for id: String in cargo: cargo[id] = maxi(0, int(cargo[id]))
	phase = str(data.get("phase", "IDLE"))
	var point: Array = data.get("position", [])
	positioned = point.size() == 2
	if point.size() == 2: services.global_position = Vector3(float(point[0]), services.work.height(), float(point[1]))
