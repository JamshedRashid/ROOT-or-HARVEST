extends RefCounted
class_name WorkerFeedDelivery

var worker: Node3D
var animal: Building
var source: Building
var phase := ""
var carried := 0
var remaining := 0.0
var path: Array[Vector2i] = []
var sack: MeshInstance3D

func _init(owner: Node3D) -> void:
	worker = owner

func active() -> bool:
	return not phase.is_empty()

func needs_feed(farm: Building) -> bool:
	if not is_instance_valid(farm) or farm.is_queued_for_deletion() or not farm.is_operational() or not farm.road_access_active() or farm.feed_stock > 0: return false
	if farm is MilkCow: return not farm.milk_ready and not farm.feed_reserved and not farm.feed_exempt
	return farm is ProductionBuilding and farm.get_building_type() == "chicken_coop" and farm.enabled and farm.batch.is_empty()

func valid_source(building: Building) -> bool:
	if not is_instance_valid(building) or building.is_queued_for_deletion() or not building.is_operational() or not building.road_access_active(): return false
	return building is StorageBuilding and building.building_data.storage_category == "dairy" if worker.work().storage_deliveries else building.get_building_type() == "feed_mill"

func begin() -> bool:
	if worker.role != "dairy" or not worker.cargo.is_empty() or worker.get_parent().get_node("Inventory").get_resource_amount("animal_feed") < 1: return false
	var work: FarmWork = worker.work()
	var shortest := INF
	animal = null
	source = null
	for farm: Building in work.grid.occupied_positions.values():
		if not needs_feed(farm) or work.claims.has(farm.get_instance_id()): continue
		for mill: Building in work.grid.occupied_positions.values():
			if not valid_source(mill): continue
			var route := work.route(worker.global_position, work.access_cells(mill))
			if route.is_empty(): continue
			var onward := work.route(work.world(route[-1]), work.access_cells(farm))
			if onward.is_empty(): continue
			if route.size() + onward.size() < shortest:
				shortest = route.size() + onward.size()
				animal = farm
				source = mill
				path = route
	if not is_instance_valid(animal): return false
	work.claims[animal.get_instance_id()] = worker
	phase = "TO_FEED"
	worker.state = "FEED_DELIVERY"
	worker.at_home = false
	return true

func stop() -> void:
	worker.work().release(worker)
	phase = ""
	animal = null
	source = null
	path.clear()
	if is_instance_valid(sack): sack.hide()
	worker.continue_work()

func refund_goals() -> Array[Vector2i]:
	var goals: Array[Vector2i] = []
	if worker.work().storage_deliveries:
		source = worker.storage_for("dairy")
		if is_instance_valid(source): goals.assign(worker.work().access_cells(source))
	else: goals.append(worker.home.door_cell())
	return goals

func return_feed() -> void:
	worker.work().release(worker)
	if carried == 0:
		stop()
		return
	phase = "RETURN_FEED"
	path = worker.work().route(worker.global_position, refund_goals())

func save_state() -> Dictionary:
	if not active(): return {}
	return {"animal": [animal.grid_position.x, animal.grid_position.y] if is_instance_valid(animal) else [], "source": [source.grid_position.x, source.grid_position.y] if is_instance_valid(source) else [], "phase": phase, "carried": carried, "remaining": remaining}

func restore(data: Dictionary) -> void:
	phase = ""
	carried = 0
	path.clear()
	if is_instance_valid(sack): sack.hide()
	if data.is_empty() or worker.role != "dairy": return
	carried = clampi(int(data.get("carried", 0)), 0, 1)
	phase = str(data.get("phase", ""))
	var farm: Array = data.get("animal", [])
	var mill: Array = data.get("source", [])
	if farm.size() == 2: animal = worker.work().grid.get_building(Vector2i(int(farm[0]), int(farm[1])))
	if mill.size() == 2: source = worker.work().grid.get_building(Vector2i(int(mill[0]), int(mill[1])))
	if phase not in ["TO_FEED", "LOADING", "TO_ANIMALS", "SERVING", "RETURN_FEED", "REFUNDING"]: phase = "RETURN_FEED" if carried > 0 else ""
	if not active(): return
	worker.state = "FEED_DELIVERY"
	worker.at_home = false
	remaining = clampf(float(data.get("remaining", 0)), 0, 1.5)
	if not needs_feed(animal) or (carried == 0 and not valid_source(source)) or (is_instance_valid(animal) and worker.work().claims.has(animal.get_instance_id())):
		return_feed()
		return
	if phase in ["RETURN_FEED", "REFUNDING"]:
		return_feed()
		return
	worker.work().claims[animal.get_instance_id()] = worker
	path = worker.work().route(worker.global_position, worker.work().access_cells(animal if carried > 0 else source))
	if path.size() > 1: phase = "TO_ANIMALS" if carried > 0 else "TO_FEED"

func step(delta: float) -> void:
	if phase not in ["RETURN_FEED", "REFUNDING"] and (not needs_feed(animal) or (carried == 0 and not valid_source(source))): return_feed()
	if not active(): return
	update_visual(delta)
	if phase in ["TO_FEED", "TO_ANIMALS", "RETURN_FEED"]:
		var goals: Array[Vector2i] = []
		if phase == "RETURN_FEED": goals = refund_goals()
		else: goals = worker.work().access_cells(animal if carried > 0 else source)
		if path.is_empty() or not worker.work().walkable(path[0]): path = worker.work().route(worker.global_position, goals)
		if path.is_empty():
			worker.status.text = "Feed delivery route blocked"
			return
		var destination: Vector3 = worker.work().world(path[0])
		var direction: Vector3 = destination - worker.global_position
		if direction.length() < 0.06:
			worker.global_position = destination
			path.pop_front()
			if path.is_empty():
				phase = "REFUNDING" if phase == "RETURN_FEED" else "SERVING" if carried > 0 else "LOADING"
				remaining = 1.5
		else:
			worker.rotation.y = lerp_angle(worker.rotation.y, atan2(direction.x, direction.z), minf(1, delta * 10))
			worker.global_position = worker.global_position.move_toward(destination, worker.move_speed * delta)
		return
	remaining -= delta
	if remaining > 0: return
	var inventory: Node = worker.get_parent().get_node("Inventory")
	var save: Node = worker.get_parent().get_node("SaveManager")
	if phase == "LOADING":
		if inventory.get_resource_amount("animal_feed") < 1:
			stop()
			return
		inventory.remove_resource("animal_feed", 1)
		carried = 1
		phase = "TO_ANIMALS"
		path = worker.work().route(worker.global_position, worker.work().access_cells(animal))
		if not save.save_game():
			inventory.add_resource("animal_feed", 1)
			carried = 0
			phase = "LOADING"
			remaining = 1.5
	elif phase == "SERVING":
		animal.feed_stock += carried
		carried = 0
		phase = ""
		if not save.save_game():
			animal.feed_stock -= 1
			carried = 1
			phase = "SERVING"
			remaining = 1.5
			return
		stop()
	elif phase == "REFUNDING":
		inventory.add_resource("animal_feed", carried)
		carried = 0
		phase = ""
		if not save.save_game():
			inventory.remove_resource("animal_feed", 1)
			carried = 1
			phase = "RETURN_FEED"
			return
		stop()

func update_visual(delta: float) -> void:
	worker.avatar.pose("CARRYING" if carried > 0 else "WALKING", delta, 0, {"animal_feed": carried})
	worker.status.text = "Returning unused feed to Storehouse" if worker.work().storage_deliveries else "Returning unused feed home" if phase == "RETURN_FEED" else "Carrying animal feed to shed" if carried > 0 else "Fetching animal feed from Storehouse" if worker.work().storage_deliveries else "Fetching animal feed from Feed Mill"
	if not is_instance_valid(sack): sack = FarmVisuals.box(worker, Vector3(0.6, 0.85, 0.5), Vector3(0.5, 0.65, 0.4), Color("bca171"))
	sack.visible = carried > 0
