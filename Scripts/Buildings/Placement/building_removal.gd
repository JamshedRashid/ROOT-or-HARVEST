extends RefCounted
class_name BuildingRemoval

# Focused implementation; the scene node retains the public API and state.
var ctx: VillagePlacement

func _init(context: VillagePlacement) -> void:
	ctx = context

func removal_problem(building: Building) -> String:
	if building is YardCoop and not building.flock.is_empty():return "Move this coop instead; its birds must keep their home."
	if building is CowBarn and (building.cow_count>0 or not building.retired_products.is_empty() or not building.retired_cycles.is_empty()):return "Move this barn instead; its animals and saved production must stay with their shelter."
	if not is_instance_valid(building) or building.is_queued_for_deletion(): return "This building is no longer available"
	if building is ProductionBuilding and not building.manual_orders.is_empty() and not preload("res://Scripts/Multiplayer/valley_livestock.gd").enabled(building): return "Collect completed orders and cancel waiting orders before removing this workshop"
	if building is BuilderYard and (ctx.get_parent().get_node("SoloServices").busy() or ctx.get_parent().get_node("SoloServices").construction.busy()): return "Finish the builder project before removing the courtyard"
	if building is FarmerHome and is_instance_valid(building.worker) and (not building.worker.cargo.is_empty() or building.worker.state != "RESTING"):
		return "Wait for the worker to finish and return home before removing this building"
	if building.building_data.is_road and building.construction.is_empty():
		for dependent: Building in ctx.grid_manager.road_dependents(building):
			if not ctx.pending_removals.has(dependent): return "This road supports " + dependent.building_data.display_name + " · Keep another road or select that building too"
	return ""

func stage_removal() -> void:
	if not ctx.mouse_is_on_ground: return
	var building := ctx.grid_manager.get_building(ctx.current_grid_position) as Building
	if not is_instance_valid(building): return
	if ctx.pending_removals.has(building):
		ctx.pending_removals.erase(building)
	else:
		var problem := ctx.removal_problem(building)
		if not problem.is_empty():
			ctx.get_parent().get_node("UI").notify(problem)
			return
		ctx.pending_removals.append(building)
	ctx.inspected_building = building
	ctx.inspected_cell = building.grid_position
	ctx.has_inspection = true
	ctx.refresh_removal_markers()
	ctx.get_parent().get_node("UI").sync_placement()

func refresh_removal_markers() -> void:
	if is_instance_valid(ctx.removal_markers):
		ctx.remove_child(ctx.removal_markers)
		ctx.removal_markers.queue_free()
	ctx.removal_markers = Node3D.new()
	ctx.add_child(ctx.removal_markers)
	for building: Building in ctx.pending_removals:
		if not is_instance_valid(building) or building.is_queued_for_deletion(): continue
		var footprint := building.building_data.footprint
		var center: Vector3 = ctx.get_parent().get_node("FarmWork").world(building.grid_position)
		center += Vector3((footprint.x - 1) * ctx.grid_manager.cell_size / 2, 0.16, (footprint.y - 1) * ctx.grid_manager.cell_size / 2)
		var width := footprint.x * ctx.grid_manager.cell_size - 0.2
		var depth := footprint.y * ctx.grid_manager.cell_size - 0.2
		for side: float in [-1, 1]:
			FarmVisuals.box(ctx.removal_markers, center + Vector3(0, 0, side * depth / 2), Vector3(width, 0.12, 0.16), Color("dc714b"))
			FarmVisuals.box(ctx.removal_markers, center + Vector3(side * width / 2, 0, 0), Vector3(0.16, 0.12, depth), Color("dc714b"))

func cancel_removals() -> void:
	ctx.pending_removals.clear()
	ctx.removal_mode = false
	if is_instance_valid(ctx.removal_markers):
		ctx.remove_child(ctx.removal_markers)
		ctx.removal_markers.queue_free()
	ctx.removal_markers = null

func confirm_removals() -> bool:
	if ctx.pending_removals.is_empty(): return false
	# Validate again: a worker may have started a delivery after selection.
	for building: Building in ctx.pending_removals:
		var problem := ctx.removal_problem(building)
		if not problem.is_empty():
			ctx.get_parent().get_node("UI").notify(problem)
			return false
	var previous: Dictionary = ctx.save_manager.capture_state()
	if previous.is_empty(): return false
	var ordered := ctx.pending_removals.duplicate()
	ordered.sort_custom(func(a: Building, b: Building): return not a.building_data.is_road and b.building_data.is_road)
	for building: Building in ordered:
		ctx.current_grid_position = building.grid_position
		ctx.mouse_is_on_ground = true
		ctx.remove_building(false)
	if not ctx.save_manager.save_game():
		ctx.save_manager.load_data(previous)
		ctx.get_parent().get_node("UI").notify("Removal could not be saved · Buildings and goods restored")
		return false
	ctx.cancel_removals()
	ctx.clear_selection()
	ctx.get_parent().get_node("UI").notify("Removal confirmed · Refund returned to village funds")
	return true

func remove_building(save_after: bool = true) -> void:
	if not ctx.mouse_is_on_ground:
		return

	if not ctx.grid_manager.is_position_occupied(
		ctx.current_grid_position
	):
		print("There is no building here.")
		return

	var building: Node3D = ctx.grid_manager.get_building(
		ctx.current_grid_position
	)

	if building == null:
		return
	if building is BuilderYard and (ctx.get_parent().get_node("SoloServices").busy() or ctx.get_parent().get_node("SoloServices").construction.busy()):
		ctx.get_parent().get_node("UI").notify("Finish the builder project before removing the courtyard.")
		return
	if building is FarmerHome and is_instance_valid(building.worker) and (not building.worker.cargo.is_empty() or building.worker.feed_delivery.carried > 0):
		ctx.get_parent().get_node("UI").notify("This worker is carrying goods. Wait for delivery before removing the home.")
		return

	var building_type: String = building.get_meta(
		"building_type",
		"unknown"
	)

	if building.building_data.is_road and building.construction.is_empty():
		var dependents := ctx.grid_manager.road_dependents(building)
		if not dependents.is_empty():
			ctx.get_parent().get_node("UI").notify("This road supports " + dependents[0].building_data.display_name + " · Finish another adjacent road before removing")
			return
	if building is ProductionBuilding and preload("res://Scripts/Multiplayer/valley_livestock.gd").enabled(building):
		preload("res://Scripts/Multiplayer/valley_livestock.gd").settle_legacy_orders(building)
	if building.feed_stock > 0:
		ctx.inventory.add_resource("animal_feed", building.feed_stock)
	if building is ProductionBuilding:
		building.cancel_batch()
	if building is MilkCow and building.feed_reserved and not building.milk_ready:
		ctx.inventory.add_resource("animal_feed", 1)
	if building is Crop:
		ctx.remove_crop_reference(building)

	ctx.grid_manager.remove_building(
		ctx.current_grid_position
	)

	if not building.construction.is_empty():
		ctx.get_parent().get_node("SoloServices").construction.cancel(building)
	elif building.placement_confirmed and building is Building:
		ctx.inventory.add_money(int(building.building_data.build_cost / 2))
		ctx.inventory.refund_resources(building.building_data.resource_costs, 0.5)
	for entry: Dictionary in ctx.session_buildings.duplicate():
		if entry["building"] == building:
			ctx.inventory.add_money(int(entry["build_cost"]))
			ctx.inventory.refund_resources(entry.get("build_resources", {}))
			ctx.session_buildings.erase(entry)
	if ctx.inspected_building == building:
		ctx.clear_selection()
	building.queue_free()

	print(
		"Removed ",
		building_type,
		" from ",
		ctx.current_grid_position
	)

	ctx.update_all_crop_speeds()
	if save_after: ctx.save_manager.save_game()
	
	if save_after: print("Building removal autosaved.")

func remove_crop_reference(crop_node: Node3D) -> void:
	var crop_position_to_remove: Variant = null

	for crop_position: Vector2i in ctx.crops.keys():
		if ctx.crops[crop_position] == crop_node:
			crop_position_to_remove = crop_position
			break

	if crop_position_to_remove != null:
		ctx.crops.erase(crop_position_to_remove)


# --------------------------------------------------
# CROP HARVESTING
# --------------------------------------------------
