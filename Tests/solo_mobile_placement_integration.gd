extends SceneTree

var failures := 0

func _initialize() -> void:
	run.call_deferred()

func check(condition: bool, message: String) -> void:
	print(("PASS: " if condition else "FAIL: ") + message)
	if not condition:
		failures += 1

func run() -> void:
	root.size = Vector2i(844, 390)
	check(MobileRuntime.enabled(), "Mobile preview mode is active")
	var world: Node3D = load("res://Scenes/Game/main.tscn").instantiate()
	var save: Node = world.get_node("SaveManager")
	save.save_path = "user://solo-mobile-preview-test.json"
	root.add_child(world)
	await process_frame
	await process_frame
	var placement: VillagePlacement = world.get_node("BuildingPlacement")
	var ui: VillageUI = world.get_node("UI")
	ui.overlay.hide()
	var pivot: Node3D = world.get_node("CameraPivot")
	var camera: Camera3D = pivot.get_node("MainCamera")
	pivot.set_process(false)
	var grid: GridManager = world.get_node("GridManager")
	var cell := Vector2i(-1, -1)
	placement.select_crop()
	for x in range(4, 26):
		for z in range(4, 26):
			var candidate := Vector2i(x,z)
			if placement.placement_problem(candidate, placement.selected_building_data).is_empty():
				cell = candidate
				break
		if cell.x >= 0:
			break
	if cell.x < 0:
		check(false, "A clear crop tile exists")
		quit(1)
		return
	var at := grid.grid_to_world(cell)
	camera.global_position = at + Vector3(0,18,10)
	camera.look_at(at)
	var pointer := camera.unproject_position(at)
	var tap := InputEventScreenTouch.new()
	tap.position = pointer
	tap.index = 1
	tap.pressed = true
	root.push_input(tap, true)
	await process_frame
	tap.pressed = false
	root.push_input(tap, true)
	await process_frame
	check(placement.touch_preview == pointer and placement.current_grid_position == cell, "Touch moves the snapped crop preview")
	check(grid.get_building(cell) == null and placement.session_buildings.is_empty(), "Touch release neither places nor stages a crop")
	placement.rotate_preview()
	check(placement.preview_turn == 1, "Rotate changes the pending orientation")
	ui.confirm_placement()
	var item := grid.get_building(cell) as Building
	check(is_instance_valid(item) and item.placement_confirmed and item.orientation == 1, "Explicit confirm creates the rotated crop")
	check(save.load_game(), "Solo save reloads")
	item = grid.get_building(cell) as Building
	check(is_instance_valid(item) and item.orientation == 1, "Rotated crop persists after reload")
	print("SOLO MOBILE RESULT: %s failures" % failures)
	quit(1 if failures else 0)
