extends "res://Tests/boat_shop_integration.gd"

func check(ok: bool, description: String) -> void:
	if not ok:
		failures += 1
		push_error("FAIL: " + description)

func perimeter(origin: Vector2i, footprint: Vector2i) -> Array[Vector2i]:
	var cells: Array[Vector2i] = []
	for y in range(footprint.y):
		cells.append(origin + Vector2i(-1, y))
		cells.append(origin + Vector2i(footprint.x, y))
	for x in range(footprint.x):
		cells.append(origin + Vector2i(x, -1))
		cells.append(origin + Vector2i(x, footprint.y))
	return cells

func run() -> void:
	root.size = Vector2i(1280, 800)
	main = load("res://Scenes/Game/main.tscn").instantiate()
	main.get_node("SaveManager").save_path = "user://harvest-tree-placement-test.json"
	DirAccess.remove_absolute(ProjectSettings.globalize_path(main.get_node("SaveManager").save_path))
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
	var pivot: Node3D = main.get_node("CameraPivot")
	var camera: Camera3D = pivot.camera
	var origin := Vector2i(20, 20)
	var reproduced_roof_intersections := 0
	var valid_checks := 0
	var reserved_checks := 0
	for type: String in ["farmer_home", "woodcutter_home", "dairy_home", "cow_shed", "goat_shed", "large_building", "mill", "bakery"]:
		var data: BuildingData = placement.catalog.building_for(type)
		var fixture: Building = save.create_building(data, origin, {"legacy_road_exempt": true})
		fixture.set_process(false)
		pivot.global_position = work.world(origin) + Vector3((data.footprint.x - 1) * 2, 0, (data.footprint.y - 1) * 2)
		pivot.global_position.y = 0
		camera.size = 28
		for angle in range(8):
			pivot.rotation.y = angle * PI / 4
			for tree_type: String in ["bamboo", "mango_tree", "rain_tree"]:
				var tree_data: BuildingData = placement.catalog.building_for(tree_type)
				for cell: Vector2i in perimeter(origin, data.footprint):
					ui.overlay.hide()
					placement.select_building(tree_data)
					var screen := camera.unproject_position(work.world(cell))
					placement.update_preview(screen)
					var reserved: bool = (fixture is FarmerHome or fixture is MilkCow) and cell == origin + Vector2i(0, 1)
					if not reserved and placement.pick_building(screen) == fixture:
						reproduced_roof_intersections += 1
					var before_money: int = inventory.money
					await mouse_click(screen)
					var placed := work.grid.get_building(cell)
					if reserved:
						reserved_checks += 1
						check(placed == null and inventory.money == before_money and not placement.current_position_is_valid, "reserved entrance/pickup preserved: %s %s yaw%s" % [type, tree_type, angle])
						check(placement.placement_reason.to_lower().contains("entrance") or placement.placement_reason.to_lower().contains("pickup"), "preview explains the reserved access tile")
					else:
						valid_checks += 1
						check((placed is WoodTree or placed is Crop) and placement.session_buildings.size() == 1, "tree placed on clear perimeter: %s %s %s yaw%s" % [type, tree_type, cell, angle])
					placement.cancel_placement_session()
					check(inventory.money == before_money, "tree session refund remains exact")
		work.grid.remove_building(origin)
		fixture.queue_free()
		await process_frame
	check(reproduced_roof_intersections > 0, "test exercises clear ground hidden behind visible roofs")
	print("TREE PERIMETER COUNTS: ", valid_checks, " valid, ", reserved_checks, " reserved, ", reproduced_roof_intersections, " roof intersections")
	# Roads are walkable and should be allowed on an empty reserved doorway,
	# including beneath the worker already standing there.
	var home: FarmerHome = by_type("farmer_home")
	var existing_road: Building = work.grid.get_building(home.door_cell())
	work.grid.remove_building(existing_road.grid_position)
	existing_road.queue_free()
	check(place("mud-road", home.door_cell()) != null, "walkable road can be added to a doorway with a worker standing on it")
	placement.cancel_placement_session()
	ui.overlay.hide()
	camera.size = pivot.max_zoom
	pivot.global_position = work.world(Vector2i(31, 31))
	pivot.global_position.y = 0
	var point := camera.unproject_position(work.world(Vector2i(1, 1)))
	check(placement.get_ground_position(point).has("position"), "ground targeting does not depend on a short physics ray")
	check(save.save_game(), "tree placement checks keep a valid save")
	await boat_reload()
	check(work.grid.grid_dimensions == Vector2i(32, 32), "tree placement changes preserve map and saved layout")
	print("TREE PLACEMENT RESULT: ", failures, " failures")
	main.queue_free()
	await process_frame
	quit(0 if failures == 0 else 1)
