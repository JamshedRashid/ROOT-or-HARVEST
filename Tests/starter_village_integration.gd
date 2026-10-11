extends "res://Tests/delivery_integration.gd"

func run() -> void:
	use_legacy_fixture = false
	main = load("res://Scenes/Game/main.tscn").instantiate()
	main.get_node("SaveManager").save_path = "user://harvest-starter-village-test.json"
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
	var counts := {}
	var unique := {}
	var sizes := {}
	for building: Building in work.grid.occupied_positions.values():
		if unique.has(building.get_instance_id()): continue
		unique[building.get_instance_id()] = true
		var type := building.get_building_type()
		counts[type] = int(counts.get(type, 0)) + 1
		if building is WoodTree: sizes[str(building.grid_position)] = building.visual_size
	check(counts.get("farmer_home", 0) == 1 and counts.get("crop", 0) == 3, "fresh town starts with one farmer home and three wheat fields")
	check(counts.get("large_building", 0) == 1 and counts.get("woodshed", 0) == 1 and counts.get("drinking_well", 0) == 1, "crop storage, wood storage and well are supplied")
	check(counts.get("pond", 0) == 3 and sizes.size() >= 15 and sizes.size() <= 24, "a few ponds and a modest scattering of rain trees populate the map")
	check(not counts.has("dairy_home") and not counts.has("cow_shed") and not counts.has("woodcutter_home"), "extra homes and livestock are not added")
	var home := work.grid.get_building(Vector2i(6, 9)) as FarmerHome
	home.spawn_worker() if not is_instance_valid(home.worker) else null
	check(is_instance_valid(home.worker) and home.road_access_active(), "starter farmer has an accessible home")
	check(inventory.money == 70000 and int(inventory.resources.get("wood", 0)) == 30, "playtest starting money and timber are supplied")
	check(save.save_game() and save.load_game(), "starter village saves and reloads")
	for building: Building in work.grid.occupied_positions.values():
		if building is WoodTree:
			check(is_equal_approx(building.visual_size, float(sizes[str(building.grid_position)])), "tree size and location survive reload")
	main.queue_free()
	await process_frame
	print("STARTER VILLAGE RESULT: %s failures" % failures)
	quit(1 if failures else 0)
