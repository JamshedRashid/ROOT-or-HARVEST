extends "res://Tests/friends_lobby_input_integration.gd"

func run() -> void:
	var original_path := GameSettings.path
	GameSettings.path = "user://camera-follow-regression.cfg"
	DirAccess.remove_absolute(ProjectSettings.globalize_path(GameSettings.path))
	var host: ValleyNetwork = load("res://Scenes/Multiplayer/FriendsValley.tscn").instantiate()
	root.add_child(host)
	var ui: ValleyClientUI = host.get_node("ClientUI")
	ui.host_port = 24846
	ui.start_lan_host()
	for attempt in range(250):
		await create_timer(0.02).timeout
		if host.received_snapshots > 0 and not host.local_room.is_empty(): break
	host.select_profession.rpc_id(1, "farmer")
	for attempt in range(250):
		await create_timer(0.02).timeout
		if ui.session_active() and host.received_snapshots > 0: break
	check(ui.session_active(), "Camera test joins real local session")
	if not ui.session_active(): quit(1); return
	var settings: InGameSettings = ui.gameplay_settings
	var controller: RefCounted = ui.controller
	check(settings.camera_follow_toggle != null and controller.camera_follow, "Settings exposes default-on camera follow")
	settings.open()
	settings.camera_follow_toggle.button_pressed = false
	check(not controller.camera_follow and not bool(GameSettings.read("camera", "follow_character", true)), "Turning follow off applies and saves preference")
	settings.close()
	ui.camera_mode = 0
	ui.camera_yaw = 0.0
	await create_timer(0.15).timeout
	var prior_yaw: float = controller.predicted.get("yaw", 0.0)
	var press := InputEventMouseButton.new()
	press.button_index = MOUSE_BUTTON_RIGHT
	press.pressed = true
	check(controller.handle(press) and ui.camera_drag, "Right button starts third-person orbit")
	var motion := InputEventMouseMotion.new()
	motion.relative = Vector2(350, 20)
	controller.handle(motion)
	check(absf(ui.camera_yaw) > 0.5, "Mouse controls camera angle")
	check(is_equal_approx(controller.movement_yaw(Vector3.ZERO), prior_yaw), "Free orbit keeps idle character facing independent")
	await create_timer(0.2).timeout
	var person: Dictionary = ui.local_server.rooms[host.local_room].players[host.multiplayer.get_unique_id()]
	check(absf(angle_difference(float(person.yaw), prior_yaw)) < 0.05, "Host receives independent character facing while camera orbits")
	check(is_equal_approx(controller.movement_yaw(Vector3.RIGHT), -PI / 2), "Free-mode movement faces travel direction")
	press.pressed = false
	controller.handle(press)
	check(not ui.camera_drag and Input.mouse_mode == Input.MOUSE_MODE_VISIBLE, "Releasing right mouse ends orbit and keeps cursor free")
	ui.camera_mode = 1
	check(is_equal_approx(controller.movement_yaw(Vector3.ZERO), ui.camera_yaw), "First person retains view-aligned facing with follow off")
	ui.camera_mode = 0
	for repeat in range(100): settings.camera_follow_toggle.button_pressed = repeat % 2 == 0
	settings.camera_follow_toggle.button_pressed = true
	check(controller.camera_follow and is_equal_approx(controller.movement_yaw(Vector3.ZERO), ui.camera_yaw), "Follow on restores view-aligned character after repeated toggles")
	settings.camera_follow_toggle.button_pressed = false
	var replacement: RefCounted = load("res://Scripts/Multiplayer/Client/valley_controller.gd").new(ui)
	check(not replacement.camera_follow, "New controller restores saved preference")
	settings.open()
	settings.mouse_lock_toggle.button_pressed = true
	check(controller.mouse_look_lock and bool(GameSettings.read("camera", "mouse_look_lock", false)), "Mouse-lock preference applies and saves")
	check(Input.mouse_mode == Input.MOUSE_MODE_VISIBLE, "Changing lock in settings leaves menu cursor free")
	settings.close()
	check(controller.wants_mouse_lock(), "Third person requests saved mouse capture")
	if DisplayServer.get_name() != "headless":
		check(Input.mouse_mode == Input.MOUSE_MODE_CAPTURED, "Resume captures third-person mouse without holding a button")
	var old_camera_yaw: float = ui.camera_yaw
	motion.relative = Vector2(70, 0)
	controller.handle(motion)
	if DisplayServer.get_name() != "headless":
		check(not ui.camera_drag and absf(ui.camera_yaw - old_camera_yaw) > 0.1, "Locked mouse rotates camera with no button held")
	else: print("SKIP: native cursor capture and button-free motion require the rendered test")
	check(is_equal_approx(controller.movement_yaw(Vector3.ZERO), float(controller.predicted.get("yaw", 0))), "Locked mouse and independent character facing work together")
	settings.open()
	check(Input.mouse_mode == Input.MOUSE_MODE_VISIBLE, "Menu releases locked mouse")
	settings.mouse_lock_toggle.button_pressed = false
	settings.close()
	check(Input.mouse_mode == Input.MOUSE_MODE_VISIBLE and not controller.wants_mouse_lock(), "Turning lock off restores free cursor")
	settings.mouse_lock_toggle.button_pressed = true
	ui.camera_mode = 2
	controller.apply_mouse_mode()
	check(Input.mouse_mode == Input.MOUSE_MODE_VISIBLE, "Isometric management keeps cursor free")
	ui.camera_mode = 1
	settings.mouse_lock_toggle.button_pressed = false
	controller.apply_mouse_mode()
	check(controller.wants_mouse_lock(), "First-person requests mouse-look regardless of third-person toggle")
	if DisplayServer.get_name() != "headless":
		check(Input.mouse_mode == Input.MOUSE_MODE_CAPTURED, "First-person mouse-look is preserved")
	ui.camera_mode = 0
	controller.apply_mouse_mode()
	ui.camera_drag = true
	settings.open()
	check(not ui.camera_drag, "Opening settings cancels active camera drag")
	settings.close()
	for mode in range(3):
		ui.camera_mode = mode
		await process_frame
	check(ui.session_active(), "All three camera options remain available")
	# Isolate walking animation from actual terrain/jump height and camera collisions.
	var avatar: VoxelFarmer = ui.actors[str(host.multiplayer.get_unique_id())]
	var original_position := avatar.global_position
	avatar.global_position = Vector3(0, 100, 0)
	var camera: Camera3D = ui.world.get_node("CameraPivot/MainCamera")
	var walking := {"velocity": [7.0, 0.0], "grounded": true, "sneak": false, "running": false}
	controller.camera_height = 2.1
	for mode in range(3):
		ui.camera_mode = mode
		controller.update_camera(avatar, walking, 1.0 / 60.0, "")
		var initial_height := camera.global_position.y
		var min_height := initial_height
		var max_height := initial_height
		for frame in range(180):
			controller.update_camera(avatar, walking, 1.0 / 60.0, "")
			min_height = minf(min_height, camera.global_position.y)
			max_height = maxf(max_height, camera.global_position.y)
		check(max_height - min_height < 0.0001, "Camera %s stays vertically steady through walking animation" % mode)
	ui.camera_mode = 1
	controller.update_camera(avatar, walking, 1.0 / 60.0, "")
	var standing_height := camera.global_position.y
	avatar.global_position.y += 1.0
	controller.update_camera(avatar, walking, 1.0 / 60.0, "")
	check(absf(camera.global_position.y - standing_height - 1.0) < 0.001, "Camera still follows actual jump and terrain height")
	walking.sneak = true
	for frame in range(60): controller.update_camera(avatar, walking, 1.0 / 60.0, "")
	check(absf(controller.camera_height - 1.7) < 0.001, "Sneaking still lowers camera smoothly")
	avatar.global_position = original_position
	ui.camera_mode = 0
	controller.mouse_look_lock = true
	controller.cursor_released = false
	check(controller.toggle_cursor() and controller.cursor_released, "Tab releases locked mouse without changing preference")
	check(Input.mouse_mode == Input.MOUSE_MODE_VISIBLE and controller.mouse_look_lock, "Released cursor is visible and preference stays enabled")
	for menu_name: String in ["Store", "Backpack", "Profession", "Missions"]:
		ui.game_interface.open_menu(menu_name)
		check(Input.mouse_mode == Input.MOUSE_MODE_VISIBLE, menu_name + " automatically releases cursor")
		check(not controller.toggle_cursor(), "Tab cannot capture the mouse inside " + menu_name)
		ui.game_interface.close_menu()
		check(controller.cursor_released and Input.mouse_mode == Input.MOUSE_MODE_VISIBLE, "Closing " + menu_name + " preserves manually released cursor")
	check(controller.toggle_cursor() and not controller.cursor_released, "Tab recaptures gameplay mouse")
	settings.open()
	check(Input.mouse_mode == Input.MOUSE_MODE_VISIBLE, "Settings automatically frees cursor")
	settings.close()
	check(not controller.cursor_released, "Closing settings preserves prior capture intent")
	controller.mouse_look_lock = false
	controller.temporary_mouse_lock = false
	check(controller.toggle_cursor() and controller.temporary_mouse_lock and not controller.mouse_look_lock, "Tab can capture temporarily without changing disabled preference")
	controller.toggle_cursor()
	check(controller.cursor_released, "Tab releases temporary capture")
	host.close()
	ui.stop_local_test()
	host.queue_free()
	await process_frame
	DirAccess.remove_absolute(ProjectSettings.globalize_path(GameSettings.path))
	GameSettings.path = original_path
	print("CAMERA FOLLOW RESULT: %s failures" % failures)
	quit(1 if failures else 0)
