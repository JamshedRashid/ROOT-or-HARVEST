extends Node3D
class_name ProductionSupplyRunner

var factory: ProductionBuilding
var source: Building
var cargo: Dictionary = {}
var path: Array[Vector2i] = []
var state := "RESTING"
var output_delivery := false
var item_id := ""
var amount := 0
var remaining := 0.0
var avatar: VoxelFarmer
var scan_remaining := 0.0
var restored: Dictionary = {}
var nectar_bees: Node3D

func _ready() -> void:
	add_to_group("production_runners")
	avatar = VoxelFarmer.new()
	avatar.role = factory.building_data.worker_role if not factory.building_data.worker_role.is_empty() else "farmer"
	add_child(avatar)
	if factory.building_data.worker_role=="beekeeper":
		nectar_bees=Node3D.new()
		nectar_bees.set_script(load("res://Scripts/Visuals/village_bee_flight.gd"))
		add_child(nectar_bees)
		nectar_bees.hide()
		var veil := FarmVisuals.box(avatar,Vector3(0,2.16,0),Vector3(0.72,0.68,0.64),Color(0.86,0.86,0.72,0.25))
		var net := StandardMaterial3D.new()
		net.albedo_color=Color(0.86,0.86,0.72,0.25)
		net.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA
		veil.material_override=net

func work() -> FarmWork:
	return factory.get_parent().get_node("FarmWork")

func inventory() -> Node:
	return factory.get_parent().get_node("Inventory")

func source_for(id: String) -> Building:
	var nearest: Building
	var distance := INF
	var seen: Dictionary = {}
	for building: Building in work().grid.occupied_positions.values():
		if seen.has(building): continue
		seen[building] = true
		if id == "nectar":
			if not building is Crop or building.crop_data.produced_item.item_id != "nectar" or not building.is_finished: continue
		elif id == "well_water":
			if building.get_building_type() != "drinking_well" or not building.building_data.drinking_water_source: continue
		else:
			if not building is StorageBuilding: continue
			if building.building_data.storage_category != inventory().storage_kind(id): continue
			if not building.building_data.storage_allowed_items.is_empty() and id not in building.building_data.storage_allowed_items: continue
		if building.is_queued_for_deletion() or not building.is_operational() or not building.road_access_active(): continue
		var route := work().route(global_position, work().access_cells(building))
		if not route.is_empty() and route.size() < distance:
			nearest = building
			distance = route.size()
	return nearest

func choose_supply() -> bool:
	if not factory.pending_outputs.is_empty(): return begin_output_delivery()
	if not factory.enabled or not factory.batch.is_empty(): return false
	var recipe := factory.supply_recipe()
	for id: String in factory.inventory_inputs(recipe):
		var needed := int(recipe.inputs[id]) - int(factory.supplies.get(id, 0))
		if needed <= 0 or (id not in ["well_water","nectar"] and inventory().get_resource_amount(id) <= 0): continue
		if id == "energy":
			var supplied := mini(needed, int(inventory().get_resource_amount(id)))
			inventory().remove_resource(id, supplied)
			factory.supplies[id] = int(factory.supplies.get(id, 0)) + supplied
			continue
		var store := source_for(id)
		if store == null: continue
		item_id = id
		amount = 1 if id == "nectar" else mini(3, needed) if id == "well_water" else mini(3, mini(needed, inventory().get_resource_amount(id)))
		source = store
		path = work().route(global_position, work().access_cells(source))
		state = "FETCHING"
		visible = true
		return true
	return false

func begin_output_delivery() -> bool:
	if ValleyPersonalRules.enabled(factory.get_parent()): return false
	if not factory.building_data.harvest_worker_role.is_empty(): return false
	if factory.pending_outputs.is_empty(): return false
	var store := source_for(str(factory.pending_outputs.keys()[0]))
	if store == null: return false
	var save: Node = factory.get_parent().get_node("SaveManager")
	cargo = factory.pending_outputs.duplicate(true)
	factory.pending_outputs.clear()
	source = store
	output_delivery = true
	state = "OUTPUT_CARRYING"
	path = work().route(global_position, work().access_cells(source))
	show()
	if not save.save_game():
		factory.pending_outputs = cargo.duplicate(true)
		cargo.clear()
		output_delivery = false
		state = "RESTING"
		return false
	return true

func return_to_factory() -> void:
	path = work().route(global_position, work().access_cells(factory))
	state = "CARRYING" if not cargo.is_empty() else "RETURNING"

func save_state() -> Dictionary:
	return {"output_delivery": output_delivery, "state": state, "position": [global_position.x, global_position.z], "cargo": cargo.duplicate(true), "item": item_id, "amount": amount, "remaining": remaining, "source": [source.grid_position.x, source.grid_position.y] if is_instance_valid(source) else []}

func restore(data: Dictionary) -> void:
	output_delivery = bool(data.get("output_delivery", false))
	cargo = data.get("cargo", {}).duplicate(true)
	item_id = str(data.get("item", ""))
	amount = maxi(0, int(data.get("amount", 0)))
	remaining = clampf(float(data.get("remaining", 0)), 0, 1)
	var at: Array = data.get("position", [])
	if at.size() == 2:
		var position := Vector3(float(at[0]), work().height(), float(at[1]))
		if work().walkable(work().grid.world_to_grid(position)): global_position = position
	var cell: Array = data.get("source", [])
	source = work().grid.get_building(Vector2i(int(cell[0]), int(cell[1]))) if cell.size() == 2 else null
	state = str(data.get("state", "RESTING"))
	if output_delivery and not cargo.is_empty():
		source = source_for(str(cargo.keys()[0]))
		state = "OUTPUT_CARRYING"
		path = work().route(global_position, work().access_cells(source)) if is_instance_valid(source) else []
	elif not cargo.is_empty():
		return_to_factory()
	elif state in ["FETCHING", "LOADING"] and is_instance_valid(source):
		path = work().route(global_position, work().access_cells(source))
		state = "FETCHING"
	else:
		return_to_factory()
	visible = state != "RESTING"

func tick(delta: float) -> void:
	if not is_instance_valid(factory) or factory.is_queued_for_deletion(): return
	if not factory.is_operational() or not factory.road_access_active(): hide(); return
	if state == "RESTING":
		scan_remaining -= delta
		if scan_remaining <= 0:
			scan_remaining = 0.8
			if not choose_supply(): hide()
		return
	show()
	if is_instance_valid(nectar_bees):
		var collecting_nectar := (item_id=="nectar" and state in ["FETCHING","LOADING"]) or cargo.has("nectar")
		nectar_bees.visible=collecting_nectar
		avatar.visible=not collecting_nectar
		if collecting_nectar: nectar_bees.animate(delta)
	avatar.pose("CARRYING" if not cargo.is_empty() else "WALKING", delta, 0, cargo)
	if state in ["FETCHING", "LOADING"] and (not is_instance_valid(source) or source.is_queued_for_deletion() or not source.is_operational() or not source.road_access_active() or not factory.enabled): return_to_factory()
	if state == "OUTPUT_CARRYING" and (not is_instance_valid(source) or source.is_queued_for_deletion() or not source.is_operational() or not source.road_access_active()):
		source = source_for(str(cargo.keys()[0]))
		path = work().route(global_position, work().access_cells(source)) if is_instance_valid(source) else []
		if source == null: return
	if state in ["FETCHING", "CARRYING", "RETURNING", "OUTPUT_CARRYING"]:
		var goal := source if state in ["FETCHING", "OUTPUT_CARRYING"] else factory
		if path.is_empty() or not work().walkable(path[0]): path = work().route(global_position, work().access_cells(goal))
		if path.is_empty(): return
		if work().advance_path(self, path, 3.2, delta):
			if state == "RETURNING":
				state = "RESTING"
				hide()
			else:
				state = "OUTPUT_UNLOADING" if state == "OUTPUT_CARRYING" else "LOADING" if state == "FETCHING" else "UNLOADING"
				remaining = 1
		return
	remaining -= delta
	if remaining > 0: return
	var save: Node = factory.get_parent().get_node("SaveManager")
	if state == "OUTPUT_UNLOADING":
		if not is_instance_valid(source) or source.is_queued_for_deletion() or not source.road_access_active(): state = "OUTPUT_CARRYING"; return
		if not inventory().can_store(cargo, factory): remaining = 1; return
		var delivered := cargo.duplicate(true)
		for id: String in delivered: inventory().add_resource(id, int(delivered[id]))
		cargo.clear()
		output_delivery = false
		return_to_factory()
		if not save.save_game():
			for id: String in delivered: inventory().remove_resource(id, int(delivered[id]))
			cargo = delivered
			output_delivery = true
			state = "OUTPUT_UNLOADING"
			remaining = 1
			return
		if factory.enabled: choose_supply()
		return
	if state == "LOADING":
		if item_id == "nectar":
			if not is_instance_valid(source) or not source is Crop or not source.try_harvest(): return_to_factory(); return
			amount=1
		elif item_id != "well_water": amount = mini(amount, inventory().get_resource_amount(item_id))
		if amount <= 0: return_to_factory(); return
		if item_id not in ["well_water","nectar"]: inventory().remove_resource(item_id, amount)
		cargo = {item_id: amount}
		return_to_factory()
		if not save.save_game():
			if item_id == "nectar" and is_instance_valid(source):
				source.growth_progress=1.0
				source.is_finished=true
				source.update_visual()
			elif item_id != "well_water": inventory().add_resource(item_id, amount)
			cargo.clear()
			state = "LOADING"
			remaining = 1
	elif state == "UNLOADING":
		var delivered := cargo.duplicate(true)
		for id: String in cargo: factory.supplies[id] = int(factory.supplies.get(id, 0)) + int(cargo[id])
		cargo.clear()
		state = "RESTING"
		if not save.save_game():
			for id: String in delivered: factory.supplies[id] -= int(delivered[id])
			cargo = delivered
			state = "UNLOADING"
			remaining = 1
			return
		if not choose_supply(): hide()
