extends Node3D

@export var move_speed: float = 3.2
var role: String = "farmer"
var valley_task := ""
var home: FarmerHome
var at_home: bool = true
var target: Building
var path: Array[Vector2i] = []
var cargo: Dictionary = {}
var state: String = "RESTING"
var action_remaining: float = 0.0
var scan_remaining: float = 0.0
var preferred_job: Building
var avatar: VoxelFarmer
var status: Label3D
var water_delivery: WorkerWaterDelivery
var feed_delivery: WorkerFeedDelivery
var delivery_target: Building
var text_refresh_remaining := 0.0
var text_state := ""
const DURATIONS := {"HARVESTING": 2.4, "CHOPPING": 2.8, "MILKING": 2.0, "FISHING": 4.0, "STANDING": 0.65, "DELIVERING": 1.2}

func _ready() -> void:
	water_delivery = WorkerWaterDelivery.new(self)
	feed_delivery = WorkerFeedDelivery.new(self)
	add_to_group("farmers")
	var services := get_parent().get_node_or_null("SoloServices")
	if services != null and int(services.worker_levels.get(role, 1)) > 1: move_speed = 4.0
	avatar = VoxelFarmer.new()
	avatar.role = role
	add_child(avatar)
	if role in ["farmer", "woodcutter", "dairy", "builder"]:
		avatar.enable_profession_visual(role, true)
	if not home.building_data.worker_vehicle.is_empty():
		var transport := Node3D.new()
		transport.set_script(load("res://Scripts/Visuals/village_worker_vehicle.gd"))
		transport.kind = home.building_data.worker_vehicle
		add_child(transport)
		avatar.hide()
	status = Label3D.new()
	status.visible = false
	status.position.y = 3.15
	status.pixel_size = 0.009
	status.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	status.font_size = 34
	add_child(status)

func work() -> FarmWork:
	return get_parent().get_node("FarmWork")

func release_job() -> void:
	if is_inside_tree() and get_parent().has_node("FarmWork"):
		work().release(self)
	if is_instance_valid(target) and (target is Crop or target is WoodTree):
		target.reset_cut_visual()
	target = null
	preferred_job = null

func _exit_tree() -> void:
	release_job()

func save_state() -> Dictionary:
	var data := {"position": [global_position.x, global_position.z], "at_home": at_home, "state": state, "cargo": cargo.duplicate(true), "action_remaining": action_remaining, "valley_task": valley_task}
	data["water_delivery"] = water_delivery.save_state()
	data["feed_delivery"] = feed_delivery.save_state()
	if is_instance_valid(preferred_job):
		data["preferred"] = [preferred_job.grid_position.x, preferred_job.grid_position.y]
	if is_instance_valid(target):
		data["target"] = [target.grid_position.x, target.grid_position.y]
	return data

func restore(data: Dictionary) -> void:
	valley_task = str(data.get("valley_task", ""))
	var requested: Variant = data.get("preferred", [])
	if requested is Array and requested.size() == 2:
		preferred_job = work().grid.get_building(Vector2i(int(requested[0]), int(requested[1])))
	var raw: Variant = data.get("cargo", {})
	cargo = raw.duplicate(true) if raw is Dictionary else {}
	for id: Variant in cargo.keys():
		var amount := maxi(0, int(cargo[id]))
		if amount == 0:
			cargo.erase(id)
		else:
			cargo[id] = amount
	at_home = bool(data.get("at_home", true)) and cargo.is_empty()
	state = "RESTING" if at_home else "RETURNING"
	if not cargo.is_empty():
		at_home = false
		state = "CARRYING"
		if str(data.get("state", "")) == "DELIVERING" and work().grid.world_to_grid(global_position) in delivery_cells():
			state = "DELIVERING"
			action_remaining = clampf(float(data.get("action_remaining", 1.2)), 0.01, 1.2)
		else:
			path = work().route(global_position, delivery_cells())
	elif data.get("target", []) is Array and data.get("target", []).size() == 2:
		var saved: Array = data["target"]
		var candidate := work().grid.get_building(Vector2i(int(saved[0]), int(saved[1]))) as Building
		if work().ready(candidate) and work().eligible(self, candidate) and not work().claims.has(candidate.get_instance_id()):
			var route := work().route(global_position, work().access_cells(candidate))
			if not route.is_empty():
				target = candidate
				work().claims[target.get_instance_id()] = self
				at_home = false
				state = "WALKING"
				path = route
				var saved_state := str(data.get("state", ""))
				if saved_state in ["HARVESTING", "MILKING", "CHOPPING", "FISHING"] and route.size() == 1:
					path.clear()
					state = saved_state
					action_remaining = clampf(float(data.get("action_remaining", DURATIONS[state])), 0.01, DURATIONS[state])
	if state == "RETURNING":
		path = work().route(global_position, delivery_cells())
	visible = true
	update_pose(0.0)
	water_delivery.restore(data.get("water_delivery", {}))
	feed_delivery.restore(data.get("feed_delivery", {}))
	if feed_delivery.active(): feed_delivery.update_visual(0)

func update_pose(delta: float) -> void:
	var progress: float = 1.0 - action_remaining / (float(DURATIONS.get(state, 1.0))*maxf(0.05,home.building_data.worker_action_multiplier)) if DURATIONS.has(state) else 0.0
	avatar.pose(state, delta, clampf(progress, 0.0, 1.0), cargo)
	text_refresh_remaining -= delta
	if delta > 0.0 and state == text_state and text_refresh_remaining > 0.0: return
	text_state = state
	text_refresh_remaining = 0.2
	match state:
		"RESTING":
			var inventory := get_parent().get_node("Inventory")
			var kind := "wood" if role == "woodcutter" else "dairy" if role in ["dairy", "fisherman"] else "crops"
			status.text = "Storage full · Resting at home" if inventory.storage_used(kind) + inventory.storage_reserved(kind, self) >= inventory.storage_capacity(kind) else "Resting at home"
		"WALKING": status.text = "To ripe crop" if target is Crop else "To tree" if target is WoodTree else "To pond" if target is FishingPond else "To milk pickup"
		"CHOPPING": status.text = "Chopping wood"
		"HARVESTING": status.text = "Cutting crop"
		"MILKING": status.text = "Collecting ranch products" if is_instance_valid(target) and target is ProductionBuilding else "Collecting milk"
		"FISHING": status.text = "Casting the pond net"
		"STANDING": status.text = "Packing harvest"
		"CARRYING": status.text = "Carrying %s to Storehouse" % str(cargo.keys()[0]).replace("_", " ") if role == "dairy" and not cargo.is_empty() else "Carrying %s to storage" % str(cargo.keys()[0]).replace("_", " ") if not cargo.is_empty() else "Returning home"
		"DELIVERING": status.text = "Delivering milk at Storehouse" if role == "dairy" else "Delivering at storage"
		"RETURNING": status.text = "Returning home"
		"BLOCKED": status.text = "Delivery route blocked" if not cargo.is_empty() else "Route blocked"
	home.home_label.text = "Home • resting" if at_home else "Home • awaiting delivery" if not cargo.is_empty() else "Home • %s working" % ("dairy keeper" if role == "dairy" else role)
	var inventory := get_parent().get_node("Inventory")
	var kind := "wood" if role == "woodcutter" else "dairy" if role in ["dairy", "fisherman"] else "crops"
	var title := "Woodshed" if kind == "wood" else "Storehouse" if kind == "dairy" else "Silo"
	home.home_label.text += "\n%s %s/%s" % [title, inventory.storage_used(kind), inventory.storage_capacity(kind)]

func dairy_store() -> Building:
	return storage_for("dairy", "milk")

func storage_for(kind: String, item_id: String = "") -> Building:
	return work().nearest_storage(global_position, kind, item_id)

func delivery_cells() -> Array[Vector2i]:
	if not cargo.is_empty() and (role == "dairy" or work().storage_deliveries):
		delivery_target = storage_for(get_parent().get_node("Inventory").storage_kind(str(cargo.keys()[0])),str(cargo.keys()[0]))
		var cells: Array[Vector2i] = []
		if is_instance_valid(delivery_target): cells.assign(work().access_cells(delivery_target))
		return cells
	return [home.door_cell()]

func continue_work() -> void:
	# Required goods are unloaded first. Empty workers can start at their current location.
	release_job()
	path.clear()
	if cargo.is_empty() and acquire_job():
		update_pose(0)
		return
	begin_return()

func begin_return() -> void:
	release_job()
	path = work().route(global_position, delivery_cells())
	state = "CARRYING" if not cargo.is_empty() else "RETURNING"
	if path.is_empty():
		state = "BLOCKED"
	scan_remaining = 0.8

func acquire_job() -> bool:
	var economy := get_parent().get_node_or_null("ValleyEconomy")
	if economy != null and not economy.holder(role).is_empty() and not is_instance_valid(preferred_job): return feed_delivery.begin() or water_delivery.begin()
	var job: Dictionary = {}
	if is_instance_valid(preferred_job):
		job = work().claim_specific(self, preferred_job)
	if job.is_empty():
		job = work().claim_nearest(self)
	preferred_job = null
	if job.is_empty():
		return feed_delivery.begin() or water_delivery.begin()
	target = job["target"]
	path = job["path"]
	state = "WALKING"
	at_home = false
	return true

func collect_into_cargo() -> void:
	if not is_instance_valid(target) or target.is_queued_for_deletion():
		begin_return()
		return
	var inventory := get_parent().get_node("Inventory")
	if is_instance_valid(target) and not inventory.can_store(inventory.harvest_goods(target), self, inventory.harvest_goods(target) if target is ProductionBuilding else {}):
		begin_return()
		return
	if target is MilkCow and not is_instance_valid(dairy_store()):
		begin_return()
		return
	if not work().ready(target):
		begin_return()
		return
	if target is ProductionBuilding:
		cargo.merge(target.collect_worker_output(),true)
	elif target is Crop:
		var data: CropData = target.get_crop_data()
		if data != null and data.produced_item != null and target.try_harvest():
			cargo[data.produced_item.item_id] = data.harvest_amount
	elif target is CowBarn:
		var goods: Dictionary=target.harvest_products()
		if target.try_collect_milk():cargo.merge(goods,true)
	elif target is MilkCow and target.try_collect_milk():
		cargo[target.milk_item_id] = target.milk_output() if target is CowBarn else 1
	elif target is FishingPond:
		var amount: int = target.catch_fish()
		if amount > 0: cargo["fish"] = amount
	elif target is WoodTree:
		var goods: Dictionary = target.harvest_goods()
		var amount: int = target.try_chop()
		if amount > 0:
			cargo.merge(goods, true)
	release_job()
	state = "STANDING"
	action_remaining = DURATIONS["STANDING"]
	# Source consumption and carried goods form one atomic saved state.
	get_parent().get_node("SaveManager").save_game()

func deliver() -> void:
	if (role == "dairy" or work().storage_deliveries) and work().grid.world_to_grid(global_position) not in delivery_cells():
		begin_return()
		return
	var destination_name := delivery_target.building_data.display_name if is_instance_valid(delivery_target) and (role == "dairy" or work().storage_deliveries) else home.building_data.display_name
	var inventory: Node = get_parent().get_node("Inventory")
	if not inventory.can_store(cargo, self):
		state = "DELIVERING"
		action_remaining = 1.2
		status.text = "Storage full · Keeping delivery safe at home"
		return
	var economy := get_parent().get_node_or_null("ValleyEconomy")
	var old_resources: Dictionary = inventory.resources.duplicate(true)
	var old_economy: Dictionary = economy.data().duplicate(true) if economy != null else {}
	var old_task := valley_task
	var save: Node = get_parent().get_node("SaveManager")
	var old_guide: Dictionary = save.opening_guide.duplicate(true)
	var old_cargo := cargo.duplicate(true)
	var delivered := cargo.duplicate(true)
	if work().storage_deliveries and is_instance_valid(delivery_target):
		for id: String in delivered.keys():
			if inventory.storage_kind(id) != delivery_target.building_data.storage_category: delivered.erase(id)
	if role == "farmer" and int(delivered.get("wheat", 0)) > 0 and not save.opening_guide.is_empty():
		save.opening_guide["wheat_delivered"] = true
	for id: String in delivered: cargo.erase(id)
	for id: Variant in delivered: inventory.add_resource(str(id), int(delivered[id]))
	if economy != null and not valley_task.is_empty() and cargo.is_empty():
		economy.complete(valley_task)
		valley_task = ""
	state = "RETURNING" if role == "dairy" or work().storage_deliveries else "RESTING"
	at_home = role != "dairy" and not work().storage_deliveries
	path.clear()
	if role == "dairy" or work().storage_deliveries: path = work().route(global_position, [home.door_cell()])
	scan_remaining = 1.5
	if not get_parent().get_node("SaveManager").save_game():
		inventory.resources = old_resources
		save.opening_guide = old_guide
		cargo = old_cargo
		valley_task = old_task
		if economy != null: economy.save.room_metadata.economy = old_economy
		state = "DELIVERING"
		at_home = false
		action_remaining = 1.2
		return
	var summary: Array[String] = []
	for id: Variant in delivered: summary.append("%s %s" % [int(delivered[id]), str(id).replace("_", " ")])
	get_parent().get_node("UI").notify("Delivered %s at %s" % [", ".join(summary), destination_name])
	continue_work()

func _process(delta: float) -> void:
	var save: Node = get_parent().get_node_or_null("SaveManager")
	if save != null and save.world_kind == "friends_valley" and ValleyPersonalRules.enabled(get_parent()):
		hide()
		if state == "RESTING" and cargo.is_empty(): return
	# Also tolerate external deletion paths that bypass the removal tool.
	if not is_instance_valid(target): target = null
	if not is_instance_valid(preferred_job): preferred_job = null
	if not is_instance_valid(delivery_target): delivery_target = null
	if not is_instance_valid(home) or home.is_queued_for_deletion():
		# Home removal is blocked while carrying; a deleted empty worker can retire safely.
		release_job()
		queue_free()
		return
	if not home.road_access_active():
		status.text = "Home needs road"
		return
	if not home.is_operational():
		return
	if get_parent().get_node("SaveManager").loading or not get_parent().get_node("BuildingPlacement").session_buildings.is_empty(): return
	if feed_delivery.active():
		feed_delivery.step(delta)
		return
	if water_delivery.active():
		water_delivery.step(delta)
		return
	if state in ["WALKING", "HARVESTING", "MILKING", "CHOPPING", "FISHING"] and not work().ready(target):
		begin_return()
	if DURATIONS.has(state):
		action_remaining -= delta
		update_pose(delta)
		if state in ["HARVESTING", "CHOPPING"] and is_instance_valid(target):
			target.show_cut_progress(1.0 - action_remaining / (DURATIONS[state]*maxf(0.05,home.building_data.worker_action_multiplier)))
		if action_remaining <= 0.0:
			if state in ["HARVESTING", "MILKING", "CHOPPING", "FISHING"]:
				collect_into_cargo()
			elif state == "STANDING":
				begin_return()
			elif state == "DELIVERING":
				deliver()
		return
	if state == "RETURNING" and cargo.is_empty():
		scan_remaining -= delta
		if scan_remaining <= 0:
			scan_remaining = 0.8
			# Failed searches leave the existing path intact, preventing backtracking.
			acquire_job()
	elif state in ["RESTING", "BLOCKED"] and cargo.is_empty():
		scan_remaining -= delta
		if scan_remaining <= 0.0:
			scan_remaining = 0.8
			if not acquire_job() and state != "RESTING":
				begin_return()
	elif state == "BLOCKED":
		scan_remaining -= delta
		if scan_remaining <= 0.0:
			begin_return()
	if state == "RESTING":
		update_pose(delta)
		return
	if not path.is_empty():
		if not work().walkable(path[0]):
			begin_return()
			return
		if not work().advance_path(self, path, move_speed, delta):
			update_pose(delta)
			return
	if state == "WALKING" and work().ready(target):
		var cell_center := work().world(work().grid.world_to_grid(global_position))
		var towards := target.global_position - cell_center
		towards.y = 0
		var stance := cell_center + towards.normalized() * 1.35
		if global_position.distance_to(stance) > 0.06:
			rotation.y = lerp_angle(rotation.y, atan2(towards.x, towards.z), minf(1.0, delta * 10.0))
			global_position = global_position.move_toward(stance, move_speed * delta)
			update_pose(delta)
			return
		var direction := target.global_position - global_position
		rotation.y = atan2(direction.x, direction.z)
		state = "HARVESTING" if target is Crop else "CHOPPING" if target is WoodTree else "FISHING" if target is FishingPond else "MILKING"
		var economy := get_parent().get_node_or_null("ValleyEconomy")
		action_remaining = (economy.action_duration(role, float(DURATIONS[state])) if economy != null else float(DURATIONS[state])) * maxf(0.05,home.building_data.worker_action_multiplier)
	elif state in ["CARRYING", "RETURNING"]:
		if work().grid.world_to_grid(global_position) not in delivery_cells():
			begin_return()
		elif not cargo.is_empty():
			state = "DELIVERING"
			action_remaining = DURATIONS["DELIVERING"]
		else:
			state = "RESTING"
			at_home = true
			get_parent().get_node("SaveManager").save_game()
	update_pose(delta)
