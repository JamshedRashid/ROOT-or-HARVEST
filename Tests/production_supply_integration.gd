extends "res://Tests/delivery_integration.gd"
func run() -> void:
	main = load("res://Scenes/Game/main.tscn").instantiate()
	main.get_node("SaveManager").save_path = "user://harvest-production-supply-test.json"
	DirAccess.remove_absolute(ProjectSettings.globalize_path(main.get_node("SaveManager").save_path))
	root.add_child(main)
	await process_frame
	await process_frame
	save = main.get_node("SaveManager")
	placement = main.get_node("BuildingPlacement")
	work = main.get_node("FarmWork")
	inventory = main.get_node("Inventory")
	ui = main.get_node("UI")
	freeze()
	add("large_building", Vector2i(15, 13))
	add("woodshed", Vector2i(19, 13))
	var mill := add("mill", Vector2i(17, 17)) as ProductionBuilding
	mill.supply_logistics = true
	mill.building_data = mill.building_data.duplicate(true)
	mill.building_data.recipes.clear()
	mill.building_data.production_seconds = 30.0
	mill.building_data.recipe_inputs = {"wheat": 2, "wood": 1}
	inventory.resources = {"wheat": 2, "wood": 0}
	check(mill.start_recipe("default"), "Make activates repeated recipe production")
	for i in range(3000):
		mill._process(0.1)
		if int(mill.supplies.get("wheat", 0)) == 2: break
	check(int(mill.supplies.get("wheat", 0)) == 2 and inventory.get_resource_amount("wheat") == 0 and mill.batch.is_empty(), "worker physically collects available wheat while waiting for wood")
	check(save.save_game(), "partial ingredients save")
	await reload()
	mill = work.grid.get_building(Vector2i(17, 17)) as ProductionBuilding
	mill.supply_logistics = true
	# Recipe fixture is data-only and restored alongside the saved ingredients.
	mill.building_data = mill.building_data.duplicate(true)
	mill.building_data.recipes.clear()
	mill.building_data.production_seconds = 30.0
	mill.building_data.recipe_inputs = {"wheat": 2, "wood": 1}
	check(int(mill.supplies.get("wheat", 0)) == 2 and inventory.get_resource_amount("wheat") == 0, "partial reservation survives reload without charging wheat twice")
	inventory.add_resource("wood", 1)
	for i in range(3000):
		mill._process(0.1)
		if not mill.batch.is_empty(): break
	check(not mill.batch.is_empty() and inventory.get_resource_amount("wood") == 0 and int(mill.batch.inputs.get("wheat", 0)) == 2, "new wood is fetched and full ingredient set starts batch")
	mill._process(float(mill.batch.duration))
	for i in range(3000):
		mill._process(0.1)
		if inventory.get_resource_amount("flour") == 1: break
	check(inventory.get_resource_amount("flour") == 1, "batch produces output once after all ingredients arrive")
	inventory.add_resource("wheat", 2)
	for i in range(3000):
		mill._process(0.1)
		if int(mill.supplies.get("wheat", 0)) == 2: break
	check(int(mill.supplies.get("wheat", 0)) == 2 and mill.batch.is_empty(), "chosen recipe repeats and collects next partial set automatically")
	mill.cancel_batch()
	check(inventory.get_resource_amount("wheat") == 2 and mill.supplies.is_empty(), "cancel refunds partial ingredients exactly once")
	var path: String = save.save_path
	for i in range(3000):
		mill._process(0.1)
		if mill.supply_runner.state == "LOADING": break
	save.save_path = "user://missing-production-supply-directory/farm.json"
	mill._process(1.1)
	check(inventory.get_resource_amount("wheat") == 2 and mill.supply_runner.cargo.is_empty(), "failed pickup save refunds stock and retains retry")
	save.save_path = path
	mill._process(1.1)
	check(int(mill.supply_runner.cargo.get("wheat", 0)) == 2 and inventory.get_resource_amount("wheat") == 0, "pickup retry charges ingredients once")
	for i in range(3000):
		mill._process(0.1)
		if mill.supply_runner.state == "UNLOADING": break
	save.save_path = "user://missing-production-supply-directory/farm.json"
	mill._process(1.1)
	check(int(mill.supply_runner.cargo.get("wheat", 0)) == 2 and int(mill.supplies.get("wheat", 0)) == 0, "failed unloading keeps carried ingredients without duplicating supplies")
	save.save_path = path
	mill._process(1.1)
	check(mill.supply_runner.cargo.is_empty() and int(mill.supplies.get("wheat", 0)) == 2, "unload retry delivers exactly once")
	print("PRODUCTION SUPPLY RESULT: ", failures, " failures")
	main.queue_free()
	await process_frame
	quit(1 if failures else 0)
