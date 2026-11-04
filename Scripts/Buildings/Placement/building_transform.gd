extends RefCounted
class_name BuildingTransform

var ctx: VillagePlacement
var relocating: Building
var destination := Vector2i.ZERO
var staged := false

func _init(owner: VillagePlacement) -> void:
	ctx = owner

func fee(item: Building) -> int:
	return maxi(10, ceili(item.building_data.build_cost * 0.1))

func busy_problem(item: Building) -> String:
	if not is_instance_valid(item) or item.is_queued_for_deletion(): return "Select a building first"
	if not item.is_operational(): return "Finish construction first"
	if not ctx.session_buildings.is_empty(): return "Confirm or cancel current placement first"
	var save: Node = ctx.get_parent().get_node("SaveManager")
	if not save.authoritative: return "Building changes require the valley server"
	var work: FarmWork = ctx.get_parent().get_node("FarmWork")
	if work.claims.has(item.get_instance_id()): return "Finish the worker's current collection first"
	if item is FarmerHome and is_instance_valid(item.worker) and item.worker.state != "RESTING": return "Wait for this worker to return home"
	if item is ProductionBuilding and not item.manual_orders.is_empty() and not preload("res://Scripts/Multiplayer/valley_livestock.gd").enabled(item): return "Finish or cancel queued workshop orders first"
	if item is ProductionBuilding and is_instance_valid(item.supply_runner) and item.supply_runner.state != "RESTING": return "Wait for the ingredient delivery to finish"
	var services: SoloServices = ctx.get_parent().get_node("SoloServices")
	if item is BuilderYard and (services.busy() or services.construction.busy()): return "Finish the builder's project first"
	if services.construction.target == item or services.construction.supply == item: return "The builder is using this building"
	for worker: Node in ctx.get_tree().get_nodes_in_group("farmers"):
		if worker.get_parent() != ctx.get_parent(): continue
		if worker.delivery_target == item and not worker.cargo.is_empty(): return "Finish the milk delivery first"
		if worker.water_delivery.well == item and worker.water_delivery.active(): return "Finish the water delivery first"
		if worker.feed_delivery.source == item and worker.feed_delivery.active(): return "Finish the feed delivery first"
	for runner: Node in ctx.get_tree().get_nodes_in_group("production_runners"):
		if runner.get_parent() == ctx.get_parent() and runner.source == item and runner.state in ["FETCHING", "LOADING", "OUTPUT_CARRYING", "OUTPUT_UNLOADING"]: return "Finish the ingredient pickup first"
	if item.building_data.is_road and not ctx.grid_manager.road_dependents(item).is_empty(): return "This road supports buildings; keep their access connected"
	return ""

func begin(item: Building) -> bool:
	var problem := busy_problem(item)
	if not problem.is_empty(): ctx.get_parent().get_node("UI").notify(problem); return false
	if ctx.inventory.money < fee(item): ctx.get_parent().get_node("UI").notify("Not enough coins to relocate"); return false
	ctx.select_building(item.building_data)
	relocating = item
	staged = false
	ctx.get_parent().get_node("UI").notify("Choose a destination · Relocate for $%s · Confirm or Cancel" % fee(item))
	return true

func cancel() -> void:
	relocating = null
	staged = false

func problem(cell: Vector2i, turn: int = -1) -> String:
	if not is_instance_valid(relocating): return "Select a building"
	var item := relocating
	var old_cell := item.grid_position
	var old_turn := item.orientation
	ctx.grid_manager.remove_building(old_cell)
	item.grid_position = cell
	item.apply_orientation(old_turn if turn < 0 else turn)
	var issue := ""
	if not ctx.grid_manager.can_place_footprint(cell, item.building_data.footprint): issue = "Needs clear space inside the farm"
	elif item.building_data.road_required and not item.legacy_road_exempt and not ctx.grid_manager.has_adjacent_road(cell, item.building_data.footprint): issue = "Needs a road beside it"
	else:
		var work: FarmWork = ctx.get_parent().get_node("FarmWork")
		issue = work.placement_problem(cell, item.building_data.footprint, item.get_building_type() if item.building_data.is_road or item.get_building_type() == "tidal_mill" else "")
		if issue.is_empty() and (item is FarmerHome or item is MilkCow or item is BuilderYard) and not work.walkable(item.entrance_cell()): issue = "Keep the entrance clear"
	item.grid_position = old_cell
	item.apply_orientation(old_turn)
	ctx.grid_manager.add_building_footprint(old_cell, item.building_data.footprint, item)
	return issue

func stage() -> void:
	var issue := problem(ctx.current_grid_position)
	if not issue.is_empty(): ctx.get_parent().get_node("UI").notify(issue); return
	destination = ctx.current_grid_position
	staged = true
	ctx.get_parent().get_node("UI").notify("Destination selected · Confirm move for $%s or Cancel" % fee(relocating))

func rotate(item: Building) -> bool:
	var issue := busy_problem(item)
	if not issue.is_empty(): ctx.get_parent().get_node("UI").notify(issue); return false
	relocating = item
	issue = problem(item.grid_position, (item.orientation + 1) % 4)
	if not issue.is_empty(): cancel(); ctx.get_parent().get_node("UI").notify(issue); return false
	var result := apply_change(item.grid_position, (item.orientation + 1) % 4, 0)
	cancel()
	return result

func confirm() -> bool:
	if not staged or not is_instance_valid(relocating): ctx.get_parent().get_node("UI").notify("Choose a destination first"); return false
	var issue := busy_problem(relocating)
	if issue.is_empty(): issue = problem(destination)
	if not issue.is_empty(): ctx.get_parent().get_node("UI").notify(issue); return false
	if ctx.inventory.money < fee(relocating): ctx.get_parent().get_node("UI").notify("Not enough coins to relocate"); return false
	var result := apply_change(destination, relocating.orientation, fee(relocating))
	if result: cancel(); ctx.stop_placement()
	return result

func apply_change(cell: Vector2i, turn: int, price: int) -> bool:
	var item := relocating
	var save: Node = ctx.get_parent().get_node("SaveManager")
	var snapshot: Dictionary = save.capture_state()
	if snapshot.is_empty(): return false
	var old_cell := item.grid_position
	ctx.grid_manager.remove_building(old_cell)
	item.grid_position = cell
	item.apply_orientation(turn)
	var base := ctx.grid_manager.grid_to_world(cell)
	item.global_position.x = base.x + (item.building_data.footprint.x - 1) * ctx.grid_manager.cell_size / 2
	item.global_position.z = base.z + (item.building_data.footprint.y - 1) * ctx.grid_manager.cell_size / 2
	ctx.grid_manager.add_building_footprint(cell, item.building_data.footprint, item)
	if item is Crop: ctx.crops.erase(old_cell); ctx.crops[cell] = item
	var work: FarmWork = ctx.get_parent().get_node("FarmWork")
	if item is FarmerHome and is_instance_valid(item.worker): item.worker.global_position = work.world(item.door_cell()); item.worker.path.clear()
	if item is ProductionBuilding and is_instance_valid(item.supply_runner):
		var doors := work.access_cells(item)
		if not doors.is_empty(): item.supply_runner.global_position = work.world(doors[0]); item.supply_runner.path.clear()
	ctx.inventory.spend_money(price)
	ctx.update_all_crop_speeds()
	for node: Node in ctx.get_parent().get_children():
		if node is MudRoad: node.refresh_connections()
	if not save.save_game():
		cancel()
		ctx.clear_selection()
		save.load_data(snapshot)
		ctx.get_parent().get_node("UI").notify("Could not save change · Building and coins restored")
		return false
	ctx.inspected_building = item
	ctx.inspected_cell = cell
	ctx.has_inspection = true
	ctx.update_selection_outline()
	ctx.get_parent().get_node("UI").notify("Building relocated" if price > 0 else "Building rotated")
	return true
