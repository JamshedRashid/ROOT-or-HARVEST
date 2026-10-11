extends "res://Tests/boat_shop_integration.gd"

func run() -> void:
	root.size = Vector2i(1280, 800)
	main = load("res://Scenes/Game/main.tscn").instantiate()
	main.get_node("SaveManager").save_path = "user://harvest-map-camera-integration.json"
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
	check(work.grid.grid_dimensions == Vector2i(32, 32), "32 by 32 gives 1024 buildable cells")
	var original_center := Vector3(-0.3768406, -0.36441383, 0.21163559)
	for cell in [Vector2i.ZERO, Vector2i(6, 9), Vector2i(15, 15)]:
		var old_world := original_center + Vector3(-30 + cell.x * 4, 0, -30 + cell.y * 4)
		check(work.grid.grid_to_world(cell).distance_to(old_world) < 0.00001, "original world location preserved: " + str(cell))
	check(work.grid.can_place_footprint(Vector2i(31, 31), Vector2i.ONE) and not work.grid.can_place_footprint(Vector2i(31, 31), Vector2i(2, 2)), "expanded corner buildable; overflowing footprint rejected")
	check(camera.projection == Camera3D.PROJECTION_ORTHOGONAL and is_equal_approx(rad_to_deg(-camera.rotation.x), pivot.ISO_PITCH), "fixed true isometric orthographic pitch")
	var crop: Crop = add("crop", Vector2i(30, 30), {"growth_progress": 0.4})
	pivot.global_position = work.world(crop.grid_position)
	pivot.global_position.y = 0
	camera.size = 22
	var original_yaw: float = pivot.rotation.y
	for turn in range(4):
		pivot.rotate_stop(1)
		pivot._process(1)
		var point := camera.unproject_position(crop.global_position + Vector3(0, 0.5, 0))
		await mouse_click(point)
		check(placement.inspected_building == crop, "click crop after 90-degree turn " + str(turn + 1))
	check(absf(wrapf(pivot.rotation.y - original_yaw, -PI, PI)) < 0.00001, "four stops complete a full orbit")
	pivot.orbit(0.37)
	check(absf(wrapf(pivot.rotation.y - original_yaw, -PI, PI) - 0.37) < 0.00001, "free orbit supports intermediate angles")
	check(is_equal_approx(rad_to_deg(-camera.rotation.x), pivot.ISO_PITCH), "orbit never changes viewing pitch")
	for turn in range(4):
		pivot.rotate_stop(1)
		pivot._process(1)
		placement.select_building(placement.catalog.building_for("crop"))
		var cell := Vector2i(29, 30)
		var screen := camera.unproject_position(work.world(cell))
		await mouse_click(screen)
		check(work.grid.get_building(cell) is Crop, "place in expanded region after rotation " + str(turn + 1))
		placement.cancel_placement_session()
		placement.placement_mode_active = false
	pivot.zoom_by(1000)
	check(is_equal_approx(camera.size, pivot.max_zoom), "zoom out bounded")
	pivot.zoom_by(0.00001)
	check(camera.size == pivot.min_zoom, "zoom in bounded")
	pivot.pan_pixels(Vector2(100000, -100000))
	var ground: MeshInstance3D = work.grid.ground
	check(pivot.global_position.x <= ground.global_position.x + 78.001 and pivot.global_position.x >= ground.global_position.x - 70.001 and pivot.global_position.z >= ground.global_position.z - 70.001 and pivot.global_position.z <= ground.global_position.z + 70.001, "camera pan constrained to town and river")
	pivot.fit_town()
	check(camera.size > 100 and camera.size <= pivot.max_zoom, "fit town covers larger map")
	ui.open_menu("shop")
	var blocked_yaw: float = pivot.rotation.y
	var blocked_size: float = camera.size
	pivot.orbit(1)
	pivot.rotate_stop(1)
	pivot.zoom_by(0.5)
	check(pivot.rotation.y == blocked_yaw and camera.size == blocked_size and not pivot.snapping, "shop blocks camera shortcuts")
	ui.overlay.hide()
	var old_money: int = inventory.money
	var old_count := all_buildings().size()
	var old_cow: MilkCow = by_type("cow_shed")
	old_cow.milk_progress = 19
	inventory.add_resource("wheat", 8)
	boat.dispatch(placement.catalog.item_for("wheat"), 5)
	boat._process(2.1)
	boat._process(4)
	check(save.save_game(), "expanded farm and active boat saved")
	var saved: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(save.save_path))
	check(saved["map"]["columns"] == 32 and saved["map"]["rows"] == 32, "save records expanded dimensions")
	# Older saves have no map metadata. Their unchanged cell origin preserves layout.
	saved.erase("map")
	var file := FileAccess.open(save.save_path, FileAccess.WRITE)
	file.store_string(JSON.stringify(saved))
	file.close()
	await reload()
	boat.set_process(false)
	check(all_buildings().size() == old_count and work.grid.get_building(Vector2i(30, 30)) is Crop, "reload keeps old buildings and expanded-region buildings")
	check(inventory.money == old_money and inventory.get_resource_amount("wheat") == 3, "reload preserves money and reserved boat inventory")
	check(absf(by_type("cow_shed").milk_progress - 19) < 0.1, "milk progress survives older-format reload, allowing first-frame growth")
	check(boat.state == "OUTBOUND" and boat.quantity == 5 and boat.river_center.x > ground.global_position.x + 64, "in-progress boat resumes outside expanded map")
	root.size = Vector2i(390, 844)
	pivot._process(0)
	pivot.fit_town()
	check(camera.size <= pivot.max_zoom and pivot.navigation.position.x >= 250, "phone fit and controls stay usable beside money badge")
	var touch := InputEventScreenTouch.new()
	touch.pressed = true
	touch.index = 0
	touch.position = Vector2(140, 420)
	pivot._unhandled_input(touch)
	touch = touch.duplicate()
	touch.index = 1
	touch.position = Vector2(240, 420)
	pivot._unhandled_input(touch)
	var gesture := InputEventScreenDrag.new()
	gesture.index = 1
	gesture.position = Vector2(280, 440)
	gesture.relative = Vector2(40, 20)
	var gesture_zoom: float = camera.size
	var gesture_yaw: float = pivot.rotation.y
	pivot._unhandled_input(gesture)
	check(camera.size < gesture_zoom and not is_equal_approx(pivot.rotation.y, gesture_yaw), "two-finger gesture zooms and rotates at fixed pitch")
	pivot.touch_positions.clear()
	var wheel := InputEventMouseButton.new()
	wheel.button_index = MOUSE_BUTTON_WHEEL_UP
	wheel.pressed = true
	var wheel_size: float = camera.size
	pivot._unhandled_input(wheel)
	check(camera.size < wheel_size, "mouse wheel zoom control works")
	print("MAP + CAMERA RESULT: ", failures, " failures")
	main.queue_free()
	await process_frame
	quit(0 if failures == 0 else 1)
