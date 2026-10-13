extends SceneTree
var fixture_water: bool = true
var fixture_production := true
const TEST_SAVE := "user://harvest-delivery-integration-test.json"
var main: Node3D
var save: Node
var placement: Node
var work: FarmWork
var inventory: Node
var ui: Node
var failures: int = 0
var tested_states: Dictionary = {}
var use_legacy_fixture := true
var fixture_initialized := false

func _initialize() -> void:
	call_deferred("run")
func check(ok: bool, description: String) -> void:
	if ok:
		print("PASS: " + description)
	else:
		failures += 1
		push_error("FAIL: " + description)
func all_buildings() -> Array[Building]:
	var result: Array[Building] = []
	for item: Building in work.grid.occupied_positions.values():
		if not result.has(item):
			result.append(item)
	return result
func by_type(type: String) -> Building:
	for item: Building in all_buildings():
		if item.get_building_type() == type:
			return item
	return null
func worker(role: String) -> Node3D:
	for node: Node in get_nodes_in_group("farmers"):
		if node.role == role and not node.is_queued_for_deletion():
			return node
	return null
func freeze() -> void:
	# Legacy behavior fixtures retain their home-dropoff timing; storage routing has a dedicated suite.
	work.storage_deliveries = false
	# Existing behavior suites use a fixed fixture, independent of randomized new towns.
	if not fixture_initialized:
		fixture_initialized = true
		if use_legacy_fixture and save.world_kind == "your_town":
			save.load_data({"version": 6, "road_rules_version": 1, "money": 5000, "resources": {"wood": 30}, "buildings": [{"building_type": "farmer_home", "grid_x": 6, "grid_y": 9}, {"building_type": "cow_shed", "grid_x": 8, "grid_y": 7, "feed_exempt": true}, {"building_type": "drinking_well", "grid_x": 10, "grid_y": 7}]})
			save.ensure_bootstrap()
			save.add_starter_roads()
			main.get_node("BuildingPlacement").update_all_crop_speeds()
	if use_legacy_fixture and save.world_kind == "your_town" and by_type("dairy_store") == null:
		add("dairy_store", Vector2i(10, 5))
	if use_legacy_fixture:
		var fixture_store := work.grid.get_building(Vector2i(10, 5)) as Building
		if fixture_store != null and fixture_store.get_building_type() == "dairy_store":
			fixture_store.building_data = fixture_store.building_data.duplicate()
			fixture_store.building_data.storage_slots = 0
	main.get_node("DayNightCycle").enabled = false
	main.get_node("BuildingPlacement").update_all_crop_speeds()
	for node: Node in main.get_children():
		node.set_process(false)
		if fixture_production and node is ProductionBuilding: node.supply_logistics = false
	for home: Building in all_buildings():
		if home is FarmerHome and home.is_operational():
			if not is_instance_valid(home.worker):
				home.spawn_worker()
			home.worker.set_process(false)
func tick(node: Node3D, steps: int) -> void:
	for i in range(steps):
		node._process(0.1)
		tested_states[node.state] = true
		if not work.walkable(work.grid.world_to_grid(node.global_position)):
			failures += 1
			push_error("Worker entered a blocked cell")
func until_cargo(node: Node3D) -> void:
	for i in range(600):
		tick(node, 1)
		if not node.cargo.is_empty():
			return
	check(false, "job completes into cargo within deadline")
func until_home(node: Node3D) -> void:
	for i in range(4000):
		tick(node, 1)
		if node.state == "RESTING" and node.cargo.is_empty():
			return
	check(false, "worker delivers and returns home within deadline")
func add(type: String, cell: Vector2i, data: Dictionary = {}) -> Building:
	# Direct fixtures model pre-road buildings; actual purchases use place().
	var fixture := data.duplicate(true)
	fixture["legacy_road_exempt"] = true
	var item: Building = save.create_building(save.get_building_data(type), cell, fixture)
	if item != null:
		item.set_process(false)
		if fixture_production and item is ProductionBuilding:
			item.enabled = true
			item.supply_logistics = false
		if type in ["goat_shed", "chicken_coop"]: item.feed_stock = 1
		# Non-water suites model supplied farms; the dedicated water suite opts out.
		if fixture_water and item.building_data.needs_drinking_water and not LivestockWater.supplied(item):
			for occupied: Vector2i in work.grid.get_footprint_cells(cell, item.building_data.footprint):
				for step: Vector2i in FarmWork.STEPS:
					var candidate := occupied + step
					if candidate == cell + Vector2i(0, 1): continue
					if work.grid.can_place_footprint(candidate, Vector2i.ONE):
						var source: Building = save.create_building(save.get_building_data("drinking_well"), candidate, {})
						source.set_process(false)
						break
				if LivestockWater.supplied(item): break
	return item
func assign(node: Node3D, item: Building) -> void:
	node.preferred_job = item
	node.scan_remaining = 0
	node._process(0.1)
func place(type: String, cell: Vector2i) -> Building:
	var data: BuildingData = save.get_building_data(type)
	var previous := work.grid.get_building(cell)
	ui.buy_building(data)
	placement.current_grid_position = cell
	placement.current_world_position = work.world(cell) + Vector3((data.footprint.x - 1) * 2, data.preview_size.y / 2, (data.footprint.y - 1) * 2)
	placement.mouse_is_on_ground = true
	placement.current_position_is_valid = work.grid.can_place_footprint(cell, data.footprint) and work.placement_accessible(cell, data.footprint, type)
	placement.place_building()
	var created := work.grid.get_building(cell) as Building
	if fixture_production and created is ProductionBuilding:
		created.enabled = true
		created.supply_logistics = false
	return created if created != previous and created != null and created.get_building_type() == type else null
func complete_building_sites() -> void:
	var services: SoloServices = main.get_node("SoloServices")
	if not services.construction.busy(): return
	if services.yard() == null: add("builder_yard", Vector2i(13, 3))
	if services.construction.source_for("wood") == null: add("woodshed", Vector2i(10, 3))
	if services.construction.source_for("crops") == null: add("large_building", Vector2i(8, 3))
	for i in range(20000):
		services._process(0.1)
		if not services.construction.busy(): return
	check(false, "fixture builder completes ordinary construction")

func reload() -> void:
	check(save.load_game(), "saved farm reloads")
	freeze()
	await process_frame
	freeze()
func run() -> void:
	DirAccess.remove_absolute(ProjectSettings.globalize_path(TEST_SAVE))
	DirAccess.remove_absolute(ProjectSettings.globalize_path(TEST_SAVE + ".legacy-backup"))
	main = load("res://Scenes/Game/main.tscn").instantiate()
	main.get_node("SaveManager").save_path = TEST_SAVE
	root.add_child(main)
	await process_frame
	await process_frame
	save = main.get_node("SaveManager")
	placement = main.get_node("BuildingPlacement")
	work = main.get_node("FarmWork")
	inventory = main.get_node("Inventory")
	ui = main.get_node("UI")
	freeze()
	for node: Node in get_nodes_in_group("farmers"):
		node.release_job()
		node.state = "RESTING"
		node.at_home = true
		node.path.clear()
	check(inventory.get_resource_amount("wood") == 30 and worker("woodcutter") != null and by_type("bamboo") != null, "bootstrap supplies starting wood, woodcutter and renewable trees")
	var farmer := worker("farmer")
	var dairy := worker("dairy")
	var cutter := worker("woodcutter")
	var wheat: Crop = add("crop", Vector2i(7, 11))
	wheat.finish_growing()
	var cow: MilkCow = by_type("cow_shed")
	cow._process(45)
	check(work.claim_specific(farmer, cow).is_empty(), "farmer cannot collect milk")
	check(work.claim_specific(dairy, wheat).is_empty() and work.claim_specific(cutter, wheat).is_empty(), "dairy keeper and woodcutter cannot harvest crops")
	var second: FarmerHome = add("farmer_home", Vector2i(12, 9))
	second.spawn_worker()
	second.worker.set_process(false)
	assign(farmer, wheat)
	second.worker.scan_remaining = 0
	second.worker._process(0.1)
	check(farmer.target == wheat and second.worker.target == null, "multiple farmers reserve one ripe job once")
	until_cargo(farmer)
	check(farmer.cargo.get("wheat", 0) == 1 and inventory.get_resource_amount("wheat") == 0, "wheat enters carried cargo, never inventory at the field")
	check(not wheat.is_finished and not wheat.try_harvest(), "collected source is consumed exactly once")
	check(save.save_game(), "in-transit cargo and consumed source save atomically")
	await reload()
	farmer = worker("farmer")
	check(farmer.cargo.get("wheat", 0) == 1 and inventory.get_resource_amount("wheat") == 0, "cargo survives transit reload with inventory unchanged")
	var carrying_home: FarmerHome = farmer.home
	placement.current_grid_position = carrying_home.grid_position
	placement.mouse_is_on_ground = true
	placement.remove_building()
	check(work.grid.get_building(carrying_home.grid_position) == carrying_home, "cannot remove a home while its worker carries goods")
	until_home(farmer)
	check(inventory.get_resource_amount("wheat") == 1 and farmer.cargo.is_empty(), "wheat credited only after home delivery")
	tick(farmer, 20)
	check(inventory.get_resource_amount("wheat") == 1, "resting worker cannot deliver cargo twice")
	await reload()
	check(inventory.get_resource_amount("wheat") == 1 and worker("farmer").cargo.is_empty(), "reload after delivery cannot duplicate wheat")
	dairy = worker("dairy")
	cow = by_type("cow_shed")
	assign(dairy, cow)
	until_cargo(dairy)
	check(dairy.cargo.get("milk", 0) == 1 and inventory.get_resource_amount("milk") == 0 and not cow.milk_ready, "dairy keeper collects cow milk into cargo only")
	until_home(dairy)
	check(inventory.get_resource_amount("milk") == 1, "cow milk credited at Dairy Store")
	var goat: MilkCow = add("goat_shed", Vector2i(11, 6))
	goat._process(0)
	goat._process(50)
	assign(dairy, goat)
	until_cargo(dairy)
	check(dairy.cargo.get("goat_milk", 0) == 1 and inventory.get_resource_amount("goat_milk") == 0, "goat milk uses the same specialist delivery workflow")
	until_home(dairy)
	check(inventory.get_resource_amount("goat_milk") == 1, "goat milk arrives at Dairy Store")
	for animal: MilkCow in [cow, goat]:
		for i in range(400):
			animal._process(0.1)
			var at: Vector3 = animal.cow_visual.position
			if at.x < 1.25 or at.x > 2.75 or absf(at.z) > 0.45:
				failures += 1
	check(true, "cow and goat stay in their small fenced yards")
	var cane: Crop = add("sugarcane", Vector2i(8, 12))
	cane.finish_growing()
	farmer = worker("farmer")
	assign(farmer, cane)
	until_cargo(farmer)
	check(farmer.cargo.get("sugarcane", 0) == 1 and inventory.get_resource_amount("sugarcane") == 0, "farmer harvests sugarcane into carried produce")
	until_home(farmer)
	check(inventory.get_resource_amount("sugarcane") == 1, "sugarcane credited upon home delivery")
	cutter = worker("woodcutter")
	var tree: WoodTree = by_type("rain_tree")
	var initial_wood: int = inventory.get_resource_amount("wood")
	assign(cutter, tree)
	until_cargo(cutter)
	check(cutter.cargo.get("wood", 0) == tree.wood_yield and inventory.get_resource_amount("wood") == initial_wood, "woodcutter chops and carries wood before credit")
	check(not tree.ready_for_wood(), "chopped tree starts renewable growth cycle")
	for i in range(1200):
		tick(cutter, 1)
		if cutter.cargo.is_empty(): break
	check(inventory.get_resource_amount("wood") == initial_wood + tree.wood_yield, "first wood delivery is credited once before continuing other forestry jobs")
	until_home(cutter)
	tree._process(tree.regrowth_time)
	check(tree.ready_for_wood(), "timber tree regenerates after configured growth time")
	add("pond", Vector2i(8, 10))
	var route := work.route(work.world(Vector2i(6, 10)), [Vector2i(10, 10)])
	check(not route.is_empty() and not route.has(Vector2i(8, 10)), "worker route detours around ponds")
	check(not work.placement_accessible(worker("farmer").home.door_cell(), Vector2i.ONE, "crop"), "home access cannot be blocked by placement")
	add("mud-road", Vector2i(1, 12))
	var wood_before: int = inventory.get_resource_amount("wood")
	var money_before: int = inventory.money
	var bought: FarmerHome = place("farmer_home", Vector2i(1, 11))
	check(bought != null and inventory.money == money_before - 250 and inventory.get_resource_amount("wood") == wood_before - 8, "new home consumes both money and wood exactly once")
	bought._process(2)
	check(not is_instance_valid(bought.worker), "tentative home starts no worker")
	var before_save := FileAccess.get_file_as_string(TEST_SAVE)
	check(not save.save_game() and FileAccess.get_file_as_string(TEST_SAVE) == before_save, "tentative money and wood cannot enter autosave")
	placement.cancel_placement_session()
	check(inventory.money == money_before and inventory.get_resource_amount("wood") == wood_before, "cancellation fully refunds both costs")
	bought = place("farmer_home", Vector2i(1, 11))
	placement.finish_placement()
	complete_building_sites()
	bought._process(0)
	check(is_instance_valid(bought.worker), "confirmed worker home spawns its own worker")
	placement.mouse_is_on_ground = true
	placement.current_grid_position = Vector2i(1, 11)
	placement.remove_building()
	check(inventory.money == money_before - 125 and inventory.get_resource_amount("wood") == wood_before - 4, "confirmed removal refunds half money and half wood")
	inventory.resources["wood"] = 0
	var rejected := place("cow_shed", Vector2i(1, 11))
	check(rejected == null, "insufficient wood rejects building without spending money")
	inventory.resources["wood"] = wood_before - 4
	placement.stop_placement()
	ui.open_menu("shop")
	check(ui.purchase_buttons.size() == placement.catalog.buildings.size(), "all homes, fields, sheds, trees and infrastructure appear in shop")
	ui.open_menu("market")
	check(ui.produce_cards.size() == placement.catalog.produce.size(), "all seven goods appear in market")
	var sale_money: int = inventory.money
	check(ui.sell_produce(placement.catalog.item_for("sugarcane"), 1) and inventory.money == sale_money, "selected sale dispatches boat without instant payment")
	var boat: TradeBoat = main.get_node("TradeBoat")
	for stage in range(4):
		boat._process(boat.duration() + 0.01)
	check(inventory.money == sale_money + 12 and boat.state == "IDLE", "boat completes one selected-quantity sale at catalog price")
	check(not ui.sell_produce(placement.catalog.item_for("goat_milk"), 99), "oversized boat sale rejects without consuming stock")
	check(ui.sell_produce(placement.catalog.item_for("goat_milk"), 1), "goat milk can be loaded for boat sale")
	for stage in range(4):
		boat._process(boat.duration() + 0.01)
	var final_farmer := worker("farmer")
	var final_crop: Crop = add("crop", Vector2i(7, 12))
	final_crop.finish_growing()
	assign(final_farmer, final_crop)
	for step in range(600):
		tick(final_farmer, 1)
		if final_farmer.state == "HARVESTING":
			break
	tick(final_farmer, 5)
	check(save.save_game(), "mid-action checkpoint saves")
	await reload()
	final_farmer = worker("farmer")
	check(final_farmer.state == "HARVESTING" and final_farmer.cargo.is_empty(), "mid-cut reload resumes action before source consumption")
	until_cargo(final_farmer)
	var before_delivery: int = inventory.get_resource_amount("wheat")
	for step in range(800):
		tick(final_farmer, 1)
		if final_farmer.state == "DELIVERING":
			break
	tick(final_farmer, 4)
	check(save.save_game(), "mid-delivery checkpoint saves")
	await reload()
	final_farmer = worker("farmer")
	check(final_farmer.state == "DELIVERING" and final_farmer.cargo.get("wheat", 0) == 1, "mid-delivery reload preserves cargo and remaining handoff")
	until_home(final_farmer)
	check(inventory.get_resource_amount("wheat") == before_delivery + 1, "resumed handoff credits exactly one delivery")
	# Safe original save migration: preserve a neighboring old crop and the old cow's milk.
	var legacy := {"money": 1234, "resources": {"wheat": 9, "milk": 2}, "buildings": [{"building_type": "cow", "grid_x": 5, "grid_y": 5, "milk_progress": 12}, {"building_type": "crop", "grid_x": 6, "grid_y": 5, "growth_progress": 0.7}]}
	var file := FileAccess.open(TEST_SAVE, FileAccess.WRITE)
	file.store_string(JSON.stringify(legacy))
	file.close()
	await reload()
	check(inventory.money == 1234 and inventory.get_resource_amount("wheat") == 9 and inventory.get_resource_amount("milk") == 2, "legacy balances preserved")
	check(work.grid.get_building(Vector2i(6, 5)) is Crop and by_type("cow_shed") != null, "cow-to-shed migration keeps neighboring crop")
	check(worker("farmer") != null and worker("dairy") != null and worker("woodcutter") != null and inventory.get_resource_amount("wood") == 30, "legacy farm receives role homes and wood bootstrap")
	check(FileAccess.file_exists(TEST_SAVE + ".legacy-backup"), "legacy save is backed up before migration")
	check(save.save_game(), "migrated version three saves")
	var building_count := all_buildings().size()
	await reload()
	await reload()
	check(all_buildings().size() == building_count and get_nodes_in_group("farmers").size() == 3, "repeated load duplicates neither homes nor workers")
	check(tested_states.has("HARVESTING") and tested_states.has("MILKING") and tested_states.has("CHOPPING") and tested_states.has("STANDING") and tested_states.has("CARRYING") and tested_states.has("DELIVERING") and tested_states.has("RESTING"), "all essential action and delivery animation states exercised")
	print("RESULT: %s failures; states %s" % [failures, tested_states.keys()])
	main.queue_free()
	await process_frame
	await process_frame
	quit(1 if failures else 0)
