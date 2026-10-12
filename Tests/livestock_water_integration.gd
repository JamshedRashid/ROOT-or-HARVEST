extends "res://Tests/delivery_integration.gd"

func run() -> void:
	fixture_water = false
	main = load("res://Scenes/Game/main.tscn").instantiate()
	main.get_node("SaveManager").save_path = "user://harvest-water-test.json"
	DirAccess.remove_absolute(ProjectSettings.globalize_path(main.get_node("SaveManager").save_path))
	root.add_child(main)
	await process_frame
	save = main.get_node("SaveManager")
	work = main.get_node("FarmWork")
	placement = main.get_node("BuildingPlacement")
	inventory = main.get_node("Inventory")
	freeze()
	var cow := add("cow_shed", Vector2i(20, 20), {"feed_exempt": true}) as MilkCow
	cow._process(2.0)
	check(cow.milk_progress == 0, "cow cannot produce milk without drinking water")
	var pond := add("pond", Vector2i(22, 20))
	check(not LivestockWater.supplied(cow), "pond cannot supply livestock drinking water")
	work.grid.remove_building(pond.grid_position)
	pond.queue_free()
	var nearby := add("drinking_well", Vector2i(22, 20))
	cow._process(2.0)
	check(cow.milk_progress == 2.0, "adjacent well supplies cow immediately")
	work.grid.remove_building(nearby.grid_position)
	nearby.queue_free()
	var goat := add("goat_shed", Vector2i(24, 20)) as MilkCow
	goat._process(2.0)
	check(goat.milk_progress == 0, "goats also need drinking water")
	var coop := add("chicken_coop", Vector2i(24, 24)) as ProductionBuilding
	check(coop.context().contains("drinking water"), "chickens pause without drinking water")
	add("drinking_well", Vector2i(26, 24))
	check(coop.context().is_empty(), "adjacent well supplies chickens")
	var keeper := worker("dairy")
	check(keeper.water_delivery.begin(), "dairy keeper claims a distant water delivery")
	var recipient: Building = keeper.water_delivery.animal
	var start := keeper.global_position
	for i in range(1800):
		keeper._process(0.1)
		if recipient.drinking_water == 1: break
	check(recipient.drinking_water == 1 and keeper.global_position.distance_to(start) > 2.0, "keeper physically fetches and delivers water")
	var animal_cell := recipient.grid_position
	check(save.save_game() and save.load_game(), "delivered water saves and reloads")
	freeze()
	var restored := work.grid.get_building(animal_cell) as MilkCow
	check(restored.drinking_water == 1, "saved bucket is preserved once")
	restored._process(restored.milk_interval + 1.0)
	check(restored.milk_ready and restored.drinking_water == 0, "one delivered bucket supplies one milk batch")
	restored.try_collect_milk()
	restored._process(5.0)
	check(restored.milk_progress == 0, "next batch waits for another delivery")
	keeper = worker("dairy")
	check(keeper.water_delivery.begin(), "keeper begins next water delivery")
	for i in range(1800):
		keeper._process(0.1)
		if keeper.water_delivery.phase == "TO_ANIMALS": break
	var saved_recipient: Vector2i = keeper.water_delivery.animal.grid_position
	check(keeper.water_delivery.phase == "TO_ANIMALS", "bucket is carried from the well, not credited remotely")
	check(save.save_game() and save.load_game(), "water trip can save while carrying")
	freeze()
	keeper = worker("dairy")
	check(keeper.water_delivery.active(), "unfinished water delivery resumes after reload")
	var farm := work.grid.get_building(saved_recipient) as Building
	var good_path: String = save.save_path
	save.save_path = "user://missing-water-test-folder/save.json"
	for i in range(1800):
		keeper._process(0.1)
		if keeper.water_delivery.phase == "POURING" and keeper.water_delivery.remaining <= 0.1: break
	keeper._process(2.0)
	check(farm.drinking_water == 0 and keeper.water_delivery.phase == "POURING", "failed save preserves bucket for delivery retry")
	save.save_path = good_path
	keeper._process(2.0)
	check(farm.drinking_water == 1 and keeper.water_delivery.animal != farm, "retried water delivery credits once")
	var amount := farm.drinking_water
	keeper._process(0.1)
	check(farm.drinking_water == amount, "completed bucket cannot be credited twice")
	add("drinking_well", Vector2i(22, 20))
	add("drinking_well", Vector2i(26, 20))
	var coop_well := work.grid.remove_building(Vector2i(26, 24))
	coop_well.queue_free()
	add("drinking_well", Vector2i(26, 26))
	coop = work.grid.get_building(Vector2i(24, 24)) as ProductionBuilding
	check(not LivestockWater.supplied(coop), "diagonal well requires a courier")
	check(keeper.water_delivery.begin() and keeper.water_delivery.animal == coop, "dairy keeper also serves chicken coops")
	for i in range(1800):
		keeper._process(0.1)
		if coop.drinking_water == 1: break
	check(coop.drinking_water == 1, "chicken water is delivered physically")
	inventory.add_resource("animal_feed", 1)
	coop._process(0.0)
	var eggs_before: int = inventory.get_resource_amount("eggs")
	save.save_path = "user://missing-water-test-folder/save.json"
	coop._process(40.0)
	check(coop.drinking_water == 1 and inventory.get_resource_amount("eggs") == eggs_before, "failed egg completion restores its water and output")
	save.save_path = good_path
	coop._process(0.0)
	check(coop.drinking_water == 0 and inventory.get_resource_amount("eggs") == eggs_before + 2, "successful egg batch consumes exactly one bucket")
	main.queue_free()
	await process_frame
	print("LIVESTOCK WATER RESULT: %s failures" % failures)
	quit(1 if failures else 0)
