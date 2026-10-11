extends "res://Tests/production_roads_integration.gd"

func run() -> void:
	main = load("res://Scenes/Game/main.tscn").instantiate()
	var test_path := "user://harvest-recipe-safety-test.json"
	main.get_node("SaveManager").save_path = test_path
	DirAccess.remove_absolute(ProjectSettings.globalize_path(test_path))
	root.add_child(main)
	await process_frame
	await process_frame
	save = main.get_node("SaveManager")
	placement = main.get_node("BuildingPlacement")
	work = main.get_node("FarmWork")
	inventory = main.get_node("Inventory")
	ui = main.get_node("UI")
	boat = main.get_node("TradeBoat")
	freeze()
	boat.set_process(false)
	var oil := add("oil_mill", Vector2i(15, 15)) as ProductionBuilding
	var other := add("oil_mill", Vector2i(18, 15)) as ProductionBuilding
	oil._process(100)
	check(oil.batch.is_empty() and oil.production_status().to_lower().contains("mustard"), "missing ingredient stops timer and names required crop")
	inventory.add_resource("mustard", 2)
	# A failed durable write returns every reserved input.
	save.save_path = "user://missing-recipe-test-directory/farm.json"
	oil._process(0)
	check(oil.batch.is_empty() and inventory.get_resource_amount("mustard") == 2, "failed start save rolls back recipe reservation")
	save.save_path = test_path
	oil._process(0)
	other._process(0)
	check(not oil.batch.is_empty() and other.batch.is_empty() and inventory.get_resource_amount("mustard") == 0, "competing workshops cannot reserve the same stock")
	oil._process(24)
	check(save.save_game(), "pre-completion multi-output batch saves")
	await boat_reload()
	oil = work.grid.get_building(Vector2i(15, 15)) as ProductionBuilding
	save.save_path = "user://missing-recipe-test-directory/farm.json"
	oil._process(1)
	check(not oil.batch.is_empty() and inventory.get_resource_amount("mustard_oil") == 0 and inventory.get_resource_amount("oil_cake") == 0, "failed completion retracts both oil and cake and retains batch")
	save.save_path = test_path
	oil._process(0)
	check(oil.batch.is_empty() and inventory.get_resource_amount("mustard_oil") == 1 and inventory.get_resource_amount("oil_cake") == 1, "retry completes both outputs exactly once")
	await boat_reload()
	check(inventory.get_resource_amount("mustard_oil") == 1 and inventory.get_resource_amount("oil_cake") == 1, "multi-output retry survives reload")
	oil = work.grid.get_building(Vector2i(15, 15)) as ProductionBuilding
	inventory.add_resource("mustard", 2)
	oil._process(0)
	oil._process(8)
	remove_at(oil.grid_position)
	check(inventory.get_resource_amount("mustard") == 2 and inventory.get_resource_amount("mustard_oil") == 1 and inventory.get_resource_amount("oil_cake") == 1, "removing unfinished recipe refunds inputs without granting byproducts")
	await boat_reload()
	check(inventory.get_resource_amount("mustard") == 2, "removed recipe refund survives reload")
	var cow := add("cow_shed", Vector2i(15, 10)) as MilkCow
	cow._process(50)
	check(not cow.feed_reserved and not cow.milk_ready and cow.milk_progress == 0 and cow.milk_label.text.contains("feed"), "new cow cannot make milk without feed")
	inventory.add_resource("animal_feed", 1)
	save.save_path = "user://missing-recipe-test-directory/farm.json"
	cow._process(0)
	check(not cow.feed_reserved and inventory.get_resource_amount("animal_feed") == 1, "cow feed reservation rolls back if save fails")
	save.save_path = test_path
	cow._process(0)
	cow._process(15)
	remove_at(cow.grid_position)
	check(inventory.get_resource_amount("animal_feed") == 1, "removing unfinished fed cow refunds its one reservation")
	await boat_reload()
	check(inventory.get_resource_amount("animal_feed") == 1, "cow feed refund persists once")
	# Version-five factory batches have no outputs dictionary or recipe id.
	var legacy := {"version": 5, "road_rules_version": 1, "money": 2222, "resources": {"wood": 30, "wheat": 3, "flour": 0, "bread": 0, "milk": 2}, "buildings": [
		{"building_type": "farmer_home", "grid_x": 6, "grid_y": 9, "legacy_road_exempt": true},
		{"building_type": "cow_shed", "grid_x": 8, "grid_y": 7, "legacy_road_exempt": true, "milk_progress": 12},
		{"building_type": "mill", "grid_x": 15, "grid_y": 15, "legacy_road_exempt": true, "production": {"enabled": true, "batch": {"inputs": {"wheat": 2}, "output": "flour", "quantity": 1, "duration": 20, "elapsed": 7}}},
		{"building_type": "bakery", "grid_x": 18, "grid_y": 15, "legacy_road_exempt": true, "production": {"enabled": false, "batch": {"inputs": {"flour": 2}, "output": "bread", "quantity": 1, "duration": 30, "elapsed": 12}}}]}
	var file := FileAccess.open(test_path, FileAccess.WRITE)
	file.store_string(JSON.stringify(legacy))
	file.close()
	await reload()
	boat.set_process(false)
	cow = by_type("cow_shed") as MilkCow
	check(cow.feed_exempt and cow.milk_progress == 12 and inventory.money == 2222, "version-five cow preserves grazing, progress and money")
	add("drinking_well", Vector2i(10, 7))
	cow._process(1)
	check(cow.milk_progress == 13 and inventory.get_resource_amount("animal_feed") == 0, "legacy cow keeps producing without new feed cost")
	var mill := factory("mill")
	check(int(mill.batch.outputs.get("flour", 0)) == 1 and float(mill.batch.elapsed) == 7, "old single-output mill batch migrates")
	mill._process(13)
	check(inventory.get_resource_amount("flour") == 1 and inventory.get_resource_amount("wheat") == 3, "legacy reserved wheat is not charged again")
	var bakery := factory("bakery")
	check(not bakery.enabled and float(bakery.batch.elapsed) == 12, "old paused bakery progress remains paused")
	bakery.set_enabled(true)
	bakery._process(18)
	check(inventory.get_resource_amount("bread") == 1 and inventory.get_resource_amount("flour") == 1, "old bread batch completes without charging flour twice")
	check(FileAccess.file_exists(test_path + ".production-backup"), "pre-expansion save receives a migration backup")
	await boat_reload()
	check(inventory.get_resource_amount("bread") == 1 and by_type("cow_shed").feed_exempt, "migration output and grazing exemption remain stable")
	print("RECIPE SAFETY RESULT: ", failures, " failures (three intentional write failures exercised)")
	main.queue_free()
	await process_frame
	quit(0 if failures == 0 else 1)
