extends "res://Tests/delivery_integration.gd"

func run() -> void:
	main = load("res://Scenes/Game/main.tscn").instantiate()
	main.get_node("SaveManager").save_path = "user://harvest-continuous-jobs-test.json"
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
	inventory.resources = {}
	for item: Building in all_buildings():
		if item is WoodTree: item.growth_progress = 0
		if item is MilkCow: item.milk_ready = false
	var fisher_home := add("fisherman_home", Vector2i(20, 4)) as FarmerHome
	fisher_home.spawn_worker()
	fisher_home.worker.set_process(false)
	for role: String in ["farmer", "woodcutter", "dairy", "fisherman"]:
		var first: Building
		var second: Building
		var keeper := worker(role)
		match role:
			"farmer":
				first = add("crop", Vector2i(14, 12))
				second = add("crop", Vector2i(15, 12))
				first.finish_growing()
				second.finish_growing()
			"woodcutter":
				first = add("rain_tree", Vector2i(18, 12))
				second = add("rain_tree", Vector2i(19, 12))
			"dairy":
				first = add("cow_shed", Vector2i(22, 12))
				second = add("goat_shed", Vector2i(25, 12))
				first.milk_ready = true
				second.milk_ready = true
			"fisherman":
				first = add("pond", Vector2i(22, 17))
				second = add("pond", Vector2i(25, 17))
				first.fish_progress = FishingPond.FISH_INTERVAL
				second.fish_progress = FishingPond.FISH_INTERVAL
		assign(keeper, first)
		until_cargo(keeper)
		for i in range(2000):
			tick(keeper, 1)
			if keeper.cargo.is_empty(): break
		check(keeper.target == second and keeper.state == "WALKING" and not keeper.at_home, role + " starts next ready task directly after required delivery")
		if role == "dairy": check(work.grid.world_to_grid(keeper.global_position) in work.access_cells(by_type("dairy_store")), "dairy next job starts from store, without a home detour")
		until_home(keeper)
		check(keeper.at_home and keeper.state == "RESTING", role + " rests only once available jobs are exhausted")
	# New work interrupts a return without requiring arrival home first.
	var dairy := worker("dairy")
	dairy.global_position = work.world(Vector2i(20, 20)) + Vector3(0.7, 0, 0.4)
	dairy.begin_return()
	var cow := by_type("cow_shed") as MilkCow
	cow.milk_ready = true
	tick(dairy, 10)
	check(dairy.state == "WALKING" and dairy.target == cow, "returning worker responds to newly available work before reaching home")
	cow.milk_ready = false
	dairy.release_job()
	dairy.begin_return()
	until_home(dairy)
	var rest_position: Vector3 = dairy.global_position
	tick(dairy, 100)
	check(dairy.global_position.is_equal_approx(rest_position), "empty searches preserve a stable idle home position")
	# Feed deliveries chain from the first shed directly to the next supply trip.
	add("feed_mill", Vector2i(16, 18))
	var goat := by_type("goat_shed") as MilkCow
	for item: Building in all_buildings():
		if item is MilkCow: item.feed_reserved = true
	cow.feed_exempt = false
	cow.feed_reserved = false
	cow.feed_stock = 0
	goat.feed_stock = 0
	goat.feed_reserved = false
	inventory.resources["animal_feed"] = 2
	dairy.scan_remaining = 0
	for i in range(2000):
		tick(dairy, 1)
		if cow.feed_stock + goat.feed_stock > 0: break
	check(dairy.feed_delivery.active() and dairy.feed_delivery.phase == "TO_FEED" and not dairy.at_home, "feeding immediately chains another feed trip from the served shed")
	until_home(dairy)
	# Builders already chain sites; verify no route through their courtyard.
	var services: SoloServices = main.get_node("SoloServices")
	add("builder_yard", Vector2i(20, 23))
	add("woodshed", Vector2i(16, 23))
	var road_one := add("mud-road", Vector2i(22, 23))
	var road_two := add("mud-road", Vector2i(23, 23))
	services.construction.enqueue(road_one)
	services.construction.enqueue(road_two)
	for i in range(3000):
		services._process(0.1)
		if road_one.construction.is_empty(): break
	var completed_position: Vector3 = services.global_position
	services._process(0.1)
	check(services.construction.target == road_two and not services.construction.at_home and services.global_position.distance_to(completed_position) < 1, "builder takes next site at completed site without returning home")
	for i in range(3000):
		services._process(0.1)
		if not services.construction.busy() and services.construction.at_home: break
	check(services.construction.at_home and services.construction.message == "Builder resting", "builder rests at courtyard after all construction finishes")
	services.global_position = work.world(road_two.grid_position)
	var project_start: Vector3 = services.global_position
	inventory.resources["wood"] = 100
	inventory.resources["rope"] = 100
	inventory.money = 10000
	check(services.start_project("dock") and services.global_position.is_equal_approx(project_start), "builder starts an upgrade from current position without jumping home")
	var follow_up := add("mud-road", Vector2i(24, 23))
	services.construction.enqueue(follow_up)
	for i in range(4000):
		services._process(0.1)
		if not services.busy(): break
	var upgrade_end: Vector3 = services.global_position
	services._process(0.1)
	check(services.construction.target == follow_up and services.global_position.distance_to(upgrade_end) < 1, "builder switches from completed upgrade to queued construction without a home detour")
	print("CONTINUOUS JOBS RESULT: ", failures, " failures")
	main.queue_free()
	await process_frame
	quit(1 if failures else 0)
