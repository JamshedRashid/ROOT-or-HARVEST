extends "res://Tests/boat_shop_integration.gd"

func inspect(item: Building, cell: Vector2i) -> void:
	if is_instance_valid(item):
		var camera: Camera3D = placement.camera
		var center := item.global_position
		camera.global_position = center + Vector3(12, 12, 12)
		camera.look_at(center)
	placement.inspected_building = item
	placement.inspected_cell = cell
	placement.has_inspection = true
	placement.update_selection_outline()
	ui.inspector.refresh()

func run() -> void:
	root.size = Vector2i(1280, 800)
	main = load("res://Scenes/Game/main.tscn").instantiate()
	main.get_node("SaveManager").save_path = "user://harvest-inspector-integration.json"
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
	var camera: Camera3D = main.get_node("CameraPivot/MainCamera")
	var cell := Vector2i(1, 1)
	var center := work.world(cell)
	camera.global_position = center + Vector3(10, 10, 10)
	camera.look_at(center)
	camera.size = 16
	ui.overlay.hide()
	for data: BuildingData in placement.catalog.buildings:
		var item := add(data.building_type, cell)
		await mouse_click(camera.unproject_position(item.global_position + Vector3(0, 0.15, 0)))
		check(placement.inspected_building == item and ui.inspector.readings()["title"] == data.display_name, "click/select " + data.building_type)
		check(float(ui.inspector.readings()["progress"]) >= 0 if item is Crop or item is MilkCow or item is WoodTree or item is ProductionBuilding or item is FishingPond else float(ui.inspector.readings()["progress"]) < 0, "only actual production has progress: " + data.building_type)
		placement.clear_selection()
		work.grid.remove_building(cell)
		item.queue_free()
		await process_frame
	var crop: Crop = add("crop", cell, {"growth_progress": 0.35})
	var pond := place("pond", Vector2i(1, 2))
	inspect(crop, cell)
	check(ui.inspector.readings()["water"] == 1.0, "tentative pond excluded from cell water reading")
	placement.finish_placement()
	inspect(crop, cell)
	check(ui.inspector.readings()["water"] == 2.0 and ui.inspector.progress.value == 35, "crop bar and adjacent water match gameplay")
	crop._process(6)
	ui.inspector.refresh()
	check(is_equal_approx(ui.inspector.progress.value, 55), "crop progress refreshes from actual growth")
	add("large_building", Vector2i(2, 1))
	placement.update_all_crop_speeds()
	inspect(crop, cell)
	check(ui.inspector.readings()["shade"] == 0.5 and ui.inspector.readings()["speed"] == crop.growth_speed and crop.growth_speed == 1.0, "shade and combined speed display use actual formula")
	inspect(null, Vector2i(3, 2))
	check(ui.inspector.readings().is_empty() and not ui.inspector.visible, "empty land has no selection panel")
	var cow: MilkCow = by_type("cow_shed")
	cow.milk_ready = false
	cow.milk_progress = 22.5
	inspect(cow, cow.grid_position)
	check(ui.inspector.progress.value == 50, "cow milk bar shows actual production percentage")
	cow._process(22.5)
	ui.inspector.refresh()
	check(ui.inspector.progress.value == 100 and ui.inspector.status.text.contains("ready"), "milk readiness updates to 100 percent")
	var goat: MilkCow = add("goat_shed", Vector2i(11, 6))
	goat.milk_progress = 10
	inspect(goat, goat.grid_position)
	check(ui.inspector.progress.value == 20, "goat has its own 50-second milk progress")
	var tree: WoodTree = by_type("rain_tree")
	tree.growth_progress = 0.4
	inspect(tree, tree.grid_position)
	check(ui.inspector.progress.value == 40, "tree regrowth bar reflects actual renewable state")
	ui.open_menu("shop")
	ui.inspector.refresh()
	check(not ui.inspector.visible, "modal hides and blocks the map inspector")
	ui.overlay.hide()
	ui.inspector.refresh()
	check(ui.inspector.visible, "closing modal restores selection inspector")
	check(save.save_game(), "selected farm saves")
	await reload()
	inspect(work.grid.get_building(cell), cell)
	check(ui.inspector.readings()["water"] == 2.0 and ui.inspector.readings()["shade"] == 0.5, "inspector readings recompute after farm reload")
	placement.mouse_is_on_ground = true
	placement.current_grid_position = Vector2i(1, 2)
	placement.remove_building()
	ui.inspector.refresh()
	check(ui.inspector.readings()["water"] == 1.0, "pond removal immediately changes inspector reading")
	var tap := InputEventScreenTouch.new()
	tap.index = 0
	tap.position = camera.unproject_position(work.world(Vector2i(3, 3)))
	tap.pressed = true
	placement._unhandled_input(tap)
	tap.pressed = false
	placement._unhandled_input(tap)
	check(not placement.has_inspection, "touch tap on empty land clears selection")
	placement.select_building(placement.catalog.building_for("crop"))
	var before: int = inventory.money
	var down := InputEventMouseButton.new()
	down.position = camera.unproject_position(work.world(Vector2i(4, 4)))
	down.button_index = MOUSE_BUTTON_LEFT
	down.pressed = true
	placement._unhandled_input(down)
	var motion := InputEventMouseMotion.new()
	motion.position = down.position + Vector2(20, 0)
	placement._unhandled_input(motion)
	down.position = motion.position
	down.pressed = false
	placement._unhandled_input(down)
	check(inventory.money == before and placement.session_buildings.is_empty(), "camera drag does not accidentally purchase/place")
	placement.stop_placement()
	print("INSPECTOR RESULT: %s failures" % failures)
	main.queue_free()
	await process_frame
	quit(1 if failures else 0)
