extends "res://Tests/boat_shop_integration.gd"

func pointer(button: int, point: Vector2, pressed: bool, control: bool = false) -> void:
	var event := InputEventMouseButton.new()
	event.position = point
	event.button_index = button
	event.pressed = pressed
	event.ctrl_pressed = control
	root.push_input(event, true)

func motion(point: Vector2, relative: Vector2, mask: int) -> void:
	var event := InputEventMouseMotion.new()
	event.position = point
	event.relative = relative
	event.button_mask = mask
	root.push_input(event, true)

func key(code: int) -> void:
	var event := InputEventKey.new()
	event.keycode = code
	event.pressed = true
	root.push_input(event, true)
	event = event.duplicate()
	event.pressed = false
	root.push_input(event, true)

func run() -> void:
	root.size = Vector2i(1280, 800)
	main = load("res://Scenes/Game/main.tscn").instantiate()
	main.get_node("SaveManager").save_path = "user://harvest-desktop-controls-integration.json"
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
	var crop: Crop = add("crop", Vector2i(1, 1), {"growth_progress": 0.4})
	pivot.global_position = work.world(crop.grid_position)
	pivot.global_position.y = 0
	camera.size = 24
	var point := camera.unproject_position(crop.global_position + Vector3(0, 0.2, 0))
	var focus: Vector3 = pivot.global_position
	pointer(MOUSE_BUTTON_LEFT, point, true)
	motion(point + Vector2(3, 0), Vector2(3, 0), MOUSE_BUTTON_MASK_LEFT)
	pointer(MOUSE_BUTTON_LEFT, point + Vector2(3, 0), false)
	await process_frame
	check(placement.inspected_building == crop and pivot.global_position.is_equal_approx(focus), "left click with small hand jitter selects without moving the camera")
	var old_money: int = inventory.money
	var old_yaw: float = pivot.rotation.y
	pointer(MOUSE_BUTTON_RIGHT, point, true)
	motion(point + Vector2(40, 0), Vector2(40, 0), MOUSE_BUTTON_MASK_RIGHT)
	pointer(MOUSE_BUTTON_RIGHT, point + Vector2(40, 0), false)
	await process_frame
	check(not is_equal_approx(pivot.rotation.y, old_yaw) and work.grid.get_building(crop.grid_position) == crop and inventory.money == old_money, "right drag rotates without deleting or refunding a building")
	point = camera.unproject_position(crop.global_position + Vector3(0, 0.2, 0))
	pointer(MOUSE_BUTTON_RIGHT, point, true)
	pointer(MOUSE_BUTTON_RIGHT, point, false)
	await process_frame
	check(work.grid.get_building(crop.grid_position) == crop, "a secondary click alone never removes a structure")
	placement.select_building(placement.catalog.building_for("crop"))
	point = camera.unproject_position(work.world(Vector2i(2, 1)))
	focus = pivot.global_position
	pointer(MOUSE_BUTTON_LEFT, point, true)
	motion(point + Vector2(30, 20), Vector2(30, 20), MOUSE_BUTTON_MASK_LEFT)
	pointer(MOUSE_BUTTON_LEFT, point + Vector2(30, 20), false)
	await process_frame
	check(not pivot.global_position.is_equal_approx(focus) and placement.session_buildings.is_empty() and inventory.money == old_money, "left drag pans while placement is active without buying a building")
	old_yaw = pivot.rotation.y
	pointer(MOUSE_BUTTON_LEFT, point, true, true)
	motion(point + Vector2(30, 0), Vector2(30, 0), MOUSE_BUTTON_MASK_LEFT)
	pointer(MOUSE_BUTTON_LEFT, point + Vector2(30, 0), false, true)
	await process_frame
	check(not is_equal_approx(pivot.rotation.y, old_yaw) and placement.session_buildings.is_empty(), "Mac Control-click drag orbits without placement")
	key(KEY_ESCAPE)
	check(not placement.placement_mode_active, "Escape cancels active placement")
	var pending: Crop = place("crop", Vector2i(2, 1))
	key(KEY_ENTER)
	check(pending.placement_confirmed and not placement.placement_mode_active, "Enter confirms pending placements")
	var committed_money: int = inventory.money
	place("crop", Vector2i(3, 1))
	key(KEY_ESCAPE)
	check(inventory.money == committed_money and work.grid.get_building(Vector2i(3, 1)) == null, "Escape refunds tentative purchase exactly once")
	var scroll := InputEventPanGesture.new()
	scroll.position = Vector2(640, 400)
	scroll.delta = Vector2(0, -1)
	var zoom: float = camera.size
	root.push_input(scroll, true)
	check(camera.size < zoom, "native trackpad vertical scroll zooms smoothly")
	var pinch := InputEventMagnifyGesture.new()
	pinch.position = Vector2(640, 400)
	pinch.factor = 1.2
	zoom = camera.size
	root.push_input(pinch, true)
	check(is_equal_approx(camera.size, zoom / 1.2), "native Mac magnification gesture controls pinch zoom")
	focus = pivot.global_position
	scroll = InputEventPanGesture.new()
	scroll.position = Vector2(640, 400)
	scroll.delta = Vector2(2, 0)
	scroll.shift_pressed = true
	root.push_input(scroll, true)
	check(not pivot.global_position.is_equal_approx(focus), "Shift-trackpad scroll pans")
	old_yaw = pivot.rotation.y
	scroll.shift_pressed = false
	scroll.alt_pressed = true
	root.push_input(scroll, true)
	check(not is_equal_approx(pivot.rotation.y, old_yaw), "Option-trackpad scroll orbits")
	ui.open_menu("shop")
	zoom = camera.size
	old_yaw = pivot.rotation.y
	root.push_input(scroll, true)
	root.push_input(pinch, true)
	check(camera.size == zoom and pivot.rotation.y == old_yaw and ui.overlay.visible, "shop consumes trackpad navigation without zooming or closing")
	key(KEY_ESCAPE)
	check(not ui.overlay.visible, "Escape closes the shop")
	pivot.left_down = true
	pivot.right_down = true
	placement.click_pending = true
	pivot._notification(Node.NOTIFICATION_WM_WINDOW_FOCUS_OUT)
	check(not pivot.left_down and not pivot.right_down and not placement.click_pending, "leaving the app clears drag and pending click state")
	ui.toggle_removal()
	point = camera.unproject_position(crop.global_position + Vector3(0, 0.2, 0))
	await mouse_click(point)
	check(work.grid.get_building(Vector2i(1, 1)) != null and placement.pending_removals.size() == 1, "Remove tool primary click only selects a building")
	key(KEY_ENTER)
	check(work.grid.get_building(Vector2i(1, 1)) == null, "Enter confirms removal of the selected building")
	print("DESKTOP CONTROLS RESULT: ", failures, " failures")
	main.queue_free()
	await process_frame
	quit(0 if failures == 0 else 1)
