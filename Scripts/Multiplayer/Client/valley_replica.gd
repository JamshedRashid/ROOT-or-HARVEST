extends RefCounted
class_name ValleyReplica

# Focused implementation; the scene node retains the public API and state.
var ctx: ValleyClientUI

func _init(context: ValleyClientUI) -> void:
	ctx = context

func refresh_replica(data: Dictionary) -> void:
	var save: Node = ctx.world.get_node("SaveManager")
	save.load_inventory(data)
	save.room_metadata = data.get("room", {}).duplicate(true)
	ctx.world.get_node("TradeBoat").restore(data.get("boat", {}))
	var services: SoloServices = ctx.world.get_node("SoloServices")
	services.restore(data.get("solo", {}).get("services", {}))
	services.builder.visible = services.busy() and str(services.job.get("id", "")) != "repair"
	if services.builder.visible: services.builder.pose("CHOPPING", 0, 0.5, {})
	var work: FarmWork = ctx.world.get_node("FarmWork")
	work.claims.clear()
	for entry: Dictionary in data.get("buildings", []):
		var building := work.grid.get_building(Vector2i(int(entry.grid_x), int(entry.grid_y))) as Building
		if building == null: continue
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
		if building is ProductionBuilding:
			building.restore_production(entry.get("production", {}))
			building.production_label.text = building.production_status()
		if building is FarmerHome and is_instance_valid(building.worker):
			var worker: Node3D = building.worker
			var state: Dictionary = entry.get("worker", {})
			var position: Array = state.get("position", [])
			if position.size() == 2: worker.global_position = Vector3(float(position[0]), work.height(), float(position[1]))
			worker.restore(state)

