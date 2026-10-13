extends "res://Tests/delivery_integration.gd"
func click(position: Vector2, right: bool = false) -> void:
	var event := InputEventMouseButton.new()
	event.position = position
	event.global_position = position
	event.button_index = MOUSE_BUTTON_RIGHT if right else MOUSE_BUTTON_LEFT
	event.pressed = true
	root.push_input(event, true)
	event = event.duplicate()
	event.pressed = false
	root.push_input(event, true)
	await process_frame
func run() -> void:
	root.size = Vector2i(1280, 800)
	main = load("res://Scenes/Game/main.tscn").instantiate()
	main.get_node("SaveManager").save_path = "user://harvest-selection-test.json"
	DirAccess.remove_absolute(ProjectSettings.globalize_path(main.get_node("SaveManager").save_path))
	root.add_child(main)
	await process_frame
	await physics_frame
	save = main.get_node("SaveManager")
	work = main.get_node("FarmWork")
	inventory = main.get_node("Inventory")
	placement = main.get_node("BuildingPlacement")
	ui = main.get_node("UI")
	freeze()
	var camera: Camera3D = main.get_node("CameraPivot/MainCamera")
	var center := work.world(Vector2i(7, 9))
	camera.global_position = center + Vector3(25, 25, 25)
	camera.look_at(center)
	camera.size = 48
	ui.overlay.hide()
	for i in range(4):
		await process_frame
	var crop: Crop = add("crop", Vector2i(7, 11))
	var home: FarmerHome = by_type("farmer_home")
	var home_point := camera.unproject_position(home.global_position + Vector3(0, 2.7, 0))
	check(placement.pick_building(home_point) == home, "roof mesh picks its home rather than ground behind it")
	placement.current_grid_position = Vector2i(0, 0)
	await click(home_point)
	check(placement.inspected_building == home and placement.selection_outline.visible, "real viewport click selects and highlights home despite stale pointer")
	check(placement.selection_description().begins_with("Farmer home"), "home selection has readable status")
	var crop_point := camera.unproject_position(crop.global_position)
	await click(crop_point)
	check(placement.inspected_building == crop and placement.selection_description().contains("Growing"), "growing crop click shows progress instead of silently ignoring it")
	crop.finish_growing()
	var before: int = inventory.get_resource_amount("wheat")
	await click(camera.unproject_position(crop.global_position + Vector3(0, 0.5, 0)))
	check(placement.inspected_building == crop and inventory.get_resource_amount("wheat") == before and crop.is_finished, "ripe crop click selects without instant harvest or inventory credit")
	check(ui.notification_text.contains("farmer") or ui.notification_text.contains("Farmers"), "harvest request has accurate worker feedback")
	ui.open_menu("shop")
	await click(home_point)
	check(placement.inspected_building == crop, "shop overlay prevents clicks reaching world")
	ui.overlay.hide()
	placement.clear_selection()
	ui.inspector.refresh()
	var tree: WoodTree = by_type("rain_tree")
	await click(camera.unproject_position(tree.global_position + Vector3(0, 1, 0)))
	check(placement.inspected_building == tree, "natural trees are selectable")
	var cow: MilkCow = by_type("cow_shed")
	var second_cell := work.world(cow.grid_position + Vector2i(1, 0))
	await click(camera.unproject_position(second_cell))
	check(placement.inspected_building == cow, "shed yard cell selects the complete two-cell structure")
	# The inspector now floats over the map; choose unobscured ground below it.
	var empty_point := camera.unproject_position(work.world(Vector2i(9, 14)))
	check(not ui.inspector.get_global_rect().has_point(empty_point), "empty-ground fixture is outside the floating card")
	await click(empty_point)
	check(placement.inspected_building == null, "empty-ground click clears selection")
	var pond := add("pond", Vector2i(9, 12))
	placement.removal_mode = true
	await click(camera.unproject_position(pond.global_position))
	check(work.grid.get_building(Vector2i(9, 12)) == pond and placement.pending_removals.has(pond), "removal click selects the footprint without deleting it")
	var touch := InputEventScreenTouch.new()
	touch.index = 0
	touch.position = camera.unproject_position(pond.global_position)
	touch.pressed = true
	placement._unhandled_input(touch)
	touch.pressed = false
	placement._unhandled_input(touch)
	check(not placement.pending_removals.has(pond) and work.grid.get_building(Vector2i(9, 12)) == pond, "touch tap deselects a removal target without deleting it")
	touch.pressed = true
	placement._unhandled_input(touch)
	touch.pressed = false
	placement._unhandled_input(touch)
	check(placement.pending_removals.has(pond) and work.grid.get_building(Vector2i(9, 12)) == pond, "touch tap selects a removal target without deleting it")
	ui.confirm_placement()
	check(work.grid.get_building(Vector2i(9, 12)) == null, "explicit confirmation removes the selected footprint")
	placement.removal_mode = false
	var tree_position := camera.unproject_position(tree.global_position + Vector3(0, 1, 0))
	var tree_cell: Vector2i = tree.grid_position
	await click(tree_position, true)
	check(work.grid.get_building(tree_cell) == tree, "right click preserves the visible tree for camera orbit")
	if DisplayServer.get_name() != "headless":
		placement.inspected_building = crop
		placement.update_selection_outline()
		ui.notification_remaining = 0
		ui._process(0.3)
		ui.sync_placement()
		for i in range(12):
			await process_frame
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png("/Users/jamshedrashid/Documents/Codex/2026-10-09/implement-a-farmer-in-the-existing/outputs/selection-desktop.png")
		root.size = Vector2i(390, 844)
		camera.size = 34
		camera.global_position = crop.global_position + Vector3(20, 20, 20)
		camera.look_at(crop.global_position)
		ui.resize()
		for i in range(30):
			await process_frame
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png("/Users/jamshedrashid/Documents/Codex/2026-10-09/implement-a-farmer-in-the-existing/outputs/selection-phone.png")
	print("SELECTION RESULT: %s failures" % failures)
	main.queue_free()
	await process_frame
	quit(1 if failures else 0)
