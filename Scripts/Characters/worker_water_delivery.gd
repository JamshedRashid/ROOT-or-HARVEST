extends RefCounted
class_name WorkerWaterDelivery

var worker: Node3D
var animal: Building
var well: Building
var phase := ""
var remaining := 0.0
var path: Array[Vector2i] = []
var bucket: MeshInstance3D

func _init(owner: Node3D) -> void:
	worker = owner

func active() -> bool:
	return not phase.is_empty()

func begin() -> bool:
	if worker.role != "dairy" or not worker.cargo.is_empty(): return false
	animal = null
	well = null
	var work: FarmWork = worker.work()
	var shortest := INF
	var checked := {}
	for farm: Building in work.grid.occupied_positions.values():
		if checked.has(farm.get_instance_id()): continue
		checked[farm.get_instance_id()] = true
		if not LivestockWater.needs_delivery(farm): continue
		if work.claims.has(farm.get_instance_id()) and is_instance_valid(work.claims[farm.get_instance_id()]): continue
		for source: Building in work.grid.occupied_positions.values():
			if not LivestockWater.valid_well(source): continue
			var to_well := work.route(worker.global_position, work.access_cells(source))
			if to_well.is_empty(): continue
			var to_farm := work.route(work.world(to_well[-1]), work.access_cells(farm))
			if to_farm.is_empty(): continue
			if to_well.size() + to_farm.size() < shortest:
				shortest = to_well.size() + to_farm.size()
				animal = farm
				well = source
				path = to_well
	if not is_instance_valid(animal): return false
	work.claims[animal.get_instance_id()] = worker
	phase = "TO_WELL"
	worker.state = "WATER_DELIVERY"
	worker.at_home = false
	return true

func stop() -> void:
	worker.work().release(worker)
	phase = ""
	animal = null
	well = null
	path.clear()
	if is_instance_valid(bucket): bucket.hide()
	worker.continue_work()

func save_state() -> Dictionary:
	if not active() or not is_instance_valid(animal): return {}
	return {"animal": [animal.grid_position.x, animal.grid_position.y], "well": [well.grid_position.x, well.grid_position.y] if is_instance_valid(well) else [], "phase": phase, "remaining": remaining}

func restore(data: Dictionary) -> void:
	if data.is_empty() or worker.role != "dairy": return
	var farm: Array = data.get("animal", [])
	var source: Array = data.get("well", [])
	if farm.size() != 2: return
	animal = worker.work().grid.get_building(Vector2i(int(farm[0]), int(farm[1]))) as Building
	if source.size() == 2: well = worker.work().grid.get_building(Vector2i(int(source[0]), int(source[1]))) as Building
	if not LivestockWater.needs_delivery(animal):
		animal = null
		return
	phase = str(data.get("phase", ""))
	if phase not in ["TO_WELL", "FILLING", "TO_ANIMALS", "POURING"]: phase = ""
	if phase in ["TO_WELL", "FILLING"] and not LivestockWater.valid_well(well): phase = ""
	if not active(): return
	var holder: Variant = worker.work().claims.get(animal.get_instance_id())
	if is_instance_valid(holder) and holder != worker:
		phase = ""
		return
	worker.work().claims[animal.get_instance_id()] = worker
	remaining = clampf(float(data.get("remaining", 0.0)), 0.0, 1.5)
	worker.state = "WATER_DELIVERY"
	worker.at_home = false
	var destination: Building = well if phase in ["TO_WELL", "FILLING"] else animal
	path = worker.work().route(worker.global_position, worker.work().access_cells(destination))
	if path.size() > 1:
		phase = "TO_WELL" if destination == well else "TO_ANIMALS"

func step(delta: float) -> void:
	if not LivestockWater.needs_delivery(animal):
		stop()
		return
	if phase in ["TO_WELL", "FILLING"] and not LivestockWater.valid_well(well):
		stop()
		return
	var carrying := phase in ["TO_ANIMALS", "POURING"]
	worker.avatar.pose("CARRYING" if carrying else "WALKING", delta, 0.0, {})
	worker.status.text = "Carrying drinking water to animals" if carrying else "Fetching drinking water from well"
	worker.home.home_label.text = "Dairy keeper · Delivering drinking water"
	if not is_instance_valid(bucket):
		bucket = FarmVisuals.box(worker, Vector3(0.6, 0.85, 0.5), Vector3(0.4, 0.45, 0.4), Color("568aa0"))
	bucket.visible = carrying
	if phase in ["TO_WELL", "TO_ANIMALS"]:
		var destination: Building = animal if carrying else well
		if path.is_empty() or not worker.work().walkable(path[0]):
			path = worker.work().route(worker.global_position, worker.work().access_cells(destination))
			if path.is_empty():
				worker.status.text = "Water delivery route blocked"
				return
		var at: Vector3 = worker.work().world(path[0])
		var direction: Vector3 = at - worker.global_position
		if direction.length() < 0.06:
			worker.global_position = at
			path.pop_front()
			if path.is_empty():
				phase = "POURING" if carrying else "FILLING"
				remaining = 1.5
		else:
			worker.rotation.y = lerp_angle(worker.rotation.y, atan2(direction.x, direction.z), minf(1.0, delta * 10.0))
			worker.global_position = worker.global_position.move_toward(at, worker.move_speed * delta)
		return
	remaining -= delta
	if remaining > 0: return
	if phase == "FILLING":
		phase = "TO_ANIMALS"
		path = worker.work().route(worker.global_position, worker.work().access_cells(animal))
	else:
		# Save the delivered bucket and cleared job together, or retry both.
		var recipient := animal
		var previous := recipient.drinking_water
		recipient.drinking_water = 1
		phase = ""
		if not worker.get_parent().get_node("SaveManager").save_game():
			recipient.drinking_water = previous
			phase = "POURING"
			remaining = 1.5
			return
		stop()
