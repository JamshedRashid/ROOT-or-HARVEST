extends "res://Tests/delivery_integration.gd"

func run() -> void:
	main = load("res://Scenes/Game/main.tscn").instantiate()
	main.get_node("SaveManager").save_path = "user://harvest-dairy-logistics-test.json"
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
	var keeper := worker("dairy")
	var cow := by_type("cow_shed") as MilkCow
	cow.feed_exempt = false
	cow.milk_ready = false
	inventory.resources = {}
	keeper.global_position = work.world(Vector2i(14, 12)) + Vector3(0.6, 0, 0.7)
	keeper.begin_return()
	until_home(keeper)
	var resting: Vector3 = keeper.global_position
	tick(keeper, 100)
	check(keeper.at_home and keeper.global_position.is_equal_approx(resting) and resting.is_equal_approx(work.world(keeper.home.door_cell())), "idle keeper finishes return and stays at home without oscillating")
	var mill := add("feed_mill", Vector2i(15, 14)) as ProductionBuilding
	inventory.add_resource("corn", 2)
	mill._process(0)
	mill._process(20)
	check(inventory.get_resource_amount("animal_feed") == 2, "Feed Mill produces available feed")
	cow._process(1)
	check(cow.milk_progress == 0 and not cow.feed_reserved, "shared feed alone cannot start milk before physical delivery")
	keeper.scan_remaining = 0
	for i in range(1500):
		tick(keeper, 1)
		if keeper.feed_delivery.carried > 0: break
	check(keeper.feed_delivery.carried == 1 and inventory.get_resource_amount("animal_feed") == 1 and cow.feed_stock == 0, "keeper picks up one feed at mill before serving animals")
	check(save.save_game(), "in-transit feed saves")
	await reload()
	keeper = worker("dairy")
	cow = by_type("cow_shed") as MilkCow
	check(keeper.feed_delivery.carried == 1, "feed cargo survives reload")
	for i in range(1500):
		tick(keeper, 1)
		if cow.feed_stock == 1: break
	check(cow.feed_stock == 1 and keeper.feed_delivery.carried == 0 and inventory.get_resource_amount("animal_feed") == 1, "physical feeding completes once after reload")
	until_home(keeper)
	cow._process(0)
	cow._process(45)
	check(cow.milk_ready and cow.feed_stock == 0 and cow.feed_reserved, "served meal produces one milk batch")
	assign(keeper, cow)
	until_cargo(keeper)
	check(inventory.get_resource_amount("milk") == 0, "milk is not credited at animal pickup")
	check(save.save_game(), "milk transit saves")
	await reload()
	keeper = worker("dairy")
	cow = by_type("cow_shed") as MilkCow
	var store := by_type("dairy_store")
	for i in range(1500):
		tick(keeper, 1)
		if inventory.get_resource_amount("milk") == 1: break
	check(inventory.get_resource_amount("milk") == 1 and work.grid.world_to_grid(keeper.global_position) in work.access_cells(store) and not keeper.at_home, "milk is credited at Dairy Store rather than home")
	until_home(keeper)
	check(keeper.global_position.is_equal_approx(work.world(keeper.home.door_cell())), "keeper returns home after storage delivery")
	var goat := add("goat_shed", Vector2i(20, 15)) as MilkCow
	goat.feed_stock = 0
	inventory.add_resource("animal_feed", 1)
	keeper.scan_remaining = 0
	for i in range(2000):
		tick(keeper, 1)
		if goat.feed_stock == 1: break
	check(goat.feed_stock == 1, "keeper also delivers feed to goat shed")
	until_home(keeper)
	cow.feed_reserved = true
	cow.milk_ready = false
	var chicken := add("chicken_coop", Vector2i(24, 20)) as ProductionBuilding
	chicken.feed_stock = 0
	inventory.add_resource("animal_feed", 1)
	keeper.scan_remaining = 0
	for i in range(2000):
		tick(keeper, 1)
		if keeper.feed_delivery.carried == 1: break
	check(keeper.feed_delivery.carried == 1, "keeper fetches chicken feed too")
	var valid_path: String = save.save_path
	save.save_path = "user://missing-dairy-directory/farm.json"
	for i in range(2000):
		tick(keeper, 1)
		if keeper.feed_delivery.phase == "SERVING" and keeper.feed_delivery.remaining < 1.5: break
	keeper.feed_delivery.remaining = 0
	tick(keeper, 1)
	check(chicken.feed_stock == 0 and keeper.feed_delivery.carried == 1, "failed delivery save keeps feed in keeper cargo")
	save.save_path = valid_path
	for i in range(100):
		tick(keeper, 1)
		if chicken.feed_stock == 1: break
	check(chicken.feed_stock == 1 and keeper.feed_delivery.carried == 0, "feed delivery retries exactly once")
	chicken._process(0)
	chicken._process(40)
	check(inventory.get_resource_amount("eggs") == 2 and chicken.feed_stock == 0, "chickens produce eggs from physically served feed")
	chicken.enabled = false
	until_home(keeper)
	var abandoned := add("cow_shed", Vector2i(25, 12)) as MilkCow
	inventory.add_resource("animal_feed", 1)
	keeper.scan_remaining = 0
	for i in range(2000):
		tick(keeper, 1)
		if keeper.feed_delivery.carried == 1: break
	check(keeper.feed_delivery.carried == 1, "delivery reserves one feed for another shed")
	work.grid.remove_building(abandoned.grid_position)
	abandoned.queue_free()
	for i in range(2000):
		tick(keeper, 1)
		if keeper.state == "RESTING" and not keeper.feed_delivery.active(): break
	check(inventory.get_resource_amount("animal_feed") == 1 and keeper.feed_delivery.carried == 0, "removed shed returns unused feed safely to home")
	var removed_store := by_type("dairy_store")
	work.grid.remove_building(removed_store.grid_position)
	removed_store.queue_free()
	cow.milk_ready = true
	keeper.scan_remaining = 0
	tick(keeper, 50)
	check(keeper.at_home and keeper.cargo.is_empty() and cow.milk_ready, "missing Dairy Store leaves ready milk safely at shed")
	print("DAIRY LOGISTICS RESULT: ", failures, " failures")
	main.queue_free()
	await process_frame
	quit(0 if failures == 0 else 1)
