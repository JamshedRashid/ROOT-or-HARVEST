extends RefCounted
class_name ValleyReplica

# Focused implementation; the scene node retains the public API and state.
var ctx: ValleyClientUI

func _init(context: ValleyClientUI) -> void:
	ctx = context

func refresh_replica(data: Dictionary) -> void:
	var save: Node = ctx.world.get_node("SaveManager")
	save.load_inventory(data, false)
	ctx.world.get_node("DayNightCycle").restore(data.get("day_cycle", {}))
	ctx.world.get_node("WorldAtmosphere").restore(data.get("atmosphere", {}))
	ctx.world.get_node("BuildingPlacement").update_all_crop_speeds()
	save.room_metadata = data.get("room", {}).duplicate(true)
	ctx.world.get_node("TradeBoat").restore(data.get("boat", {}))
	var services: SoloServices = ctx.world.get_node("SoloServices")
	services.restore(data.get("solo", {}).get("services", {}))
	services.builder.visible = not bool(data.get("room", {}).get("personal_mode", false)) and services.yard() != null and str(services.job.get("id", "")) != "repair"
	if services.builder.visible: services.builder.pose("CARRYING" if not services.construction.cargo.is_empty() else "CHOPPING" if services.busy() or services.construction.phase == "BUILDING" else "WALKING", 0.1, 0.5, services.construction.cargo)
	var work: FarmWork = ctx.world.get_node("FarmWork")
	work.claims.clear()
	for entry: Dictionary in data.get("buildings", []):
		var building := work.grid.get_building(Vector2i(int(entry.grid_x), int(entry.grid_y))) as Building
		if building == null: continue
		if building.get_building_type() == "tidal_mill":
			building.elapsed = clampf(float(entry.get("energy_elapsed", 0)), 0, 9.99)
			building.stored_energy = clampi(int(entry.get("stored_energy", 0)), 0, 1000)
			building.refresh_visual(0.0)
		building.set_construction(entry.get("construction", {}))
		building.drinking_water = int(entry.get("drinking_water", 0))
		building.feed_stock = int(entry.get("feed_stock", 0))
		building.livestock_suppliers = entry.get("livestock_suppliers", {}).duplicate(true)
		building.livestock_source_key = str(entry.get("livestock_source_key",""))
		if building is Crop:
			building.growth_progress = float(entry.get("growth_progress", 0))
			building.is_finished = building.growth_progress >= 1
			building.update_visual()
		if building is WoodTree:
			building.growth_progress = float(entry.get("growth_progress", 1))
			building.update_visual()
		if building is FishingPond: building.fish_progress = float(entry.get("fish_progress", 0))
		if building is CowBarn: building.restore_barn(entry.get("barn",{}))
		if building is YardCoop: building.restore_flock(entry.get("flock",{}))
		if building is MilkCow:
			building.milk_progress = float(entry.get("milk_progress", 0))
			building.milk_ready = bool(entry.get("milk_ready", false))
			building.feed_reserved = bool(entry.get("feed_reserved", false))
			building.feed_exempt = bool(entry.get("feed_exempt", false))
		if building is ProductionBuilding:
			building.restore_production(entry.get("production", {}))
			if not building.restored_runner.is_empty(): building.ensure_runner()
			if is_instance_valid(building.supply_runner):
				building.supply_runner.visible = building.supply_runner.state != "RESTING"
				building.supply_runner.avatar.pose("CARRYING" if not building.supply_runner.cargo.is_empty() else "WALKING", 0, 0, building.supply_runner.cargo)
			building.production_label.text = building.production_status()

	# Apply every source and recipient before restoring their workers.
	for entry: Dictionary in data.get("buildings", []):
		var building := work.grid.get_building(Vector2i(int(entry.grid_x), int(entry.grid_y))) as Building
		if building == null: continue
		if building is FarmerHome and building.is_operational():
			if not is_instance_valid(building.worker) and not entry.get("worker", {}).is_empty():
				building.spawn_worker()
				if is_instance_valid(building.worker): building.worker.set_process(false)
			if not is_instance_valid(building.worker): continue
			var worker: Node3D = building.worker
			var state: Dictionary = entry.get("worker", {})
			var position: Array = state.get("position", [])
			if position.size() == 2: worker.global_position = Vector3(float(position[0]), work.height(), float(position[1]))
			worker.restore(state)
			worker.visible = not bool(data.get("room", {}).get("personal_mode", false))
	# Client simulation is frozen; rebuild joins only after every site's new state is applied.
	for item: Node in ctx.world.get_children():
		if item is MudRoad: item.refresh_connections()

func layout_key(entry: Dictionary) -> String:
	return "%s:%s:%s:%s" % [entry.get("building_type", ""), entry.get("grid_x", 0), entry.get("grid_y", 0), entry.get("orientation", 0)]

func reconcile_layout(data: Dictionary) -> bool:
	var save: Node = ctx.world.get_node("SaveManager")
	if str(data.get("world_kind", "")) != "friends_valley" or str(data.get("room_id", "")) != ctx.network.local_room: return false
	# The first snapshot still uses the complete, migration-aware loader.
	if ctx.applied_layout.is_empty(): return save.load_data(data)
	var grid: GridManager = ctx.world.get_node("GridManager")
	var placement: VillagePlacement = ctx.world.get_node("BuildingPlacement")
	var wanted: Dictionary = {}
	for entry: Dictionary in data.get("buildings", []): wanted[layout_key(entry)] = entry
	var existing: Dictionary = {}
	for item: Building in grid.occupied_positions.values():
		if not is_instance_valid(item) or item.is_queued_for_deletion(): continue
		var key := "%s:%s:%s:%s" % [item.get_building_type(), item.grid_position.x, item.grid_position.y, item.orientation]
		existing[key] = item
	save.loading = true
	for key: String in existing:
		if wanted.has(key): continue
		var item: Building = existing[key]
		if item is FarmerHome and is_instance_valid(item.worker):
			item.worker.release_job()
			item.worker.queue_free()
		if item is ProductionBuilding and is_instance_valid(item.supply_runner): item.supply_runner.queue_free()
		if item is Crop: placement.crops.erase(item.grid_position)
		grid.remove_building(item.grid_position)
		ctx.world.remove_child(item)
		item.queue_free()
	for entry: Dictionary in data.get("buildings", []):
		if existing.has(layout_key(entry)): continue
		var definition: BuildingData = save.get_building_data(str(entry.get("building_type", "")))
		if definition == null or save.create_building(definition, Vector2i(int(entry.grid_x), int(entry.grid_y)), entry) == null:
			save.loading = false
			# Unknown/legacy content retains the full loader's safe fallback behavior.
			return save.load_data(data)
	save.loading = false
	refresh_replica(data)
	return true
