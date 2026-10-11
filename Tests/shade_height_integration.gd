extends "res://Tests/delivery_integration.gd"

func run() -> void:
	main = load("res://Scenes/Game/main.tscn").instantiate()
	main.get_node("SaveManager").save_path = "user://harvest-shade-height-test.json"
	DirAccess.remove_absolute(ProjectSettings.globalize_path(main.get_node("SaveManager").save_path))
	root.add_child(main)
	await process_frame
	save = main.get_node("SaveManager")
	placement = main.get_node("BuildingPlacement")
	work = main.get_node("FarmWork")
	inventory = main.get_node("Inventory")
	ui = main.get_node("UI")
	freeze()
	var home := add("farmer_home", Vector2i(20, 20))
	check(placement.calculate_crop_growth_speed(Vector2i(21, 20)) == 0.75 and placement.calculate_crop_growth_speed(Vector2i(22, 20)) == 0.9 and placement.calculate_crop_growth_speed(Vector2i(23, 20)) == 1.0, "small home shade fades across two tiles")
	var tall := add("rain_tree", Vector2i(20, 24))
	check(placement.calculate_crop_growth_speed(Vector2i(21, 24)) == 0.5 and placement.calculate_crop_growth_speed(Vector2i(22, 24)) == 0.75 and placement.calculate_crop_growth_speed(Vector2i(23, 24)) == 0.9, "tall tree shade fades across three tiles")
	var pond := add("pond", Vector2i(25, 25)) as FishingPond
	await process_frame
	check(pond.get_node("PondVisuals/EditablePond/pond").visible, "original pond asset is visible")
	var editable := pond.get_node("PondVisuals/EditablePond") as Node3D
	editable.position = Vector3(0.1, 0.05, 0.2)
	var authored_transform := editable.transform
	pond.align_water()
	check(editable.transform == authored_transform, "pond alignment preserves editable X Y and Z transforms")
	check(save.save_game() and save.load_game(), "shade buildings and level ponds reload")
	freeze()
	check(placement.calculate_crop_growth_speed(Vector2i(21, 20)) == 0.75 and placement.calculate_crop_growth_speed(Vector2i(21, 24)) == 0.5, "height-based shade persists after reload")
	main.queue_free()
	await process_frame
	print("SHADE HEIGHT RESULT: %s failures" % failures)
	quit(1 if failures else 0)
