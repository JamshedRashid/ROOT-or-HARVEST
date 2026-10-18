extends RefCounted
class_name ValleyReplica

# Focused implementation; the scene node retains the public API and state.
var ctx: ValleyClientUI

func _init(context: ValleyClientUI) -> void:
	ctx = context

func refresh_replica(data: Dictionary) -> void:
	var save: Node = ctx.world.get_node("SaveManager")
	save.load_inventory(data)
	ctx.world.get_node("DayNightCycle").restore(data.get("day_cycle", {}))
	ctx.world.get_node("WorldAtmosphere").restore(data.get("atmosphere", {}))
	ctx.world.get_node("BuildingPlacement").update_all_crop_speeds()
	save.room_metadata = data.get("room", {}).duplicate(true)
	ctx.world.get_node("TradeBoat").restore(data.get("boat", {}))
	var services: SoloServices = ctx.world.get_node("SoloServices")
	services.restore(data.get("solo", {}).get("services", {}))
	services.builder.visible = services.yard() != null and str(services.job.get("id", "")) != "repair"
	if services.builder.visible: services.builder.pose("CARRYING" if not services.construction.cargo.is_empty() else "CHOPPING" if services.busy() or services.construction.phase == "BUILDING" else "WALKING", 0.1, 0.5, services.construction.cargo)
	var work: FarmWork = ctx.world.get_node("FarmWork")
	work.claims.clear()
	for entry: Dictionary in data.get("buildings", []):
		var building := work.grid.get_building(Vector2i(int(entry.grid_x), int(entry.grid_y))) as Building
		if building == null: continue
		building.set_construction(entry.get("construction", {}))
		building.drinking_water = int(entry.get("drinking_water", 0))
		building.feed_stock = int(entry.get("feed_stock", 0))
		if building is Crop:
			building.growth_progress = float(entry.get("growth_progress", 0))
			building.is_finished = building.growth_progress >= 1
			building.update_visual()
		if building is WoodTree:
			building.growth_progress = float(entry.get("growth_progress", 1))
			building.update_visual()
		if building is FishingPond: building.fish_progress = float(entry.get("fish_progress", 0))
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
				building.worker.set_process(false)
			if not is_instance_valid(building.worker): continue
			var worker: Node3D = building.worker
			var state: Dictionary = entry.get("worker", {})
			var position: Array = state.get("position", [])
			if position.size() == 2: worker.global_position = Vector3(float(position[0]), work.height(), float(position[1]))
			worker.restore(state)
	# Client simulation is frozen; rebuild joins only after every site's new state is applied.
	for item: Node in ctx.world.get_children():
		if item is MudRoad: item.refresh_connections()
