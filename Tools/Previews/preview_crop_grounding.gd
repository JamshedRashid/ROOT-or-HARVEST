extends "res://Tests/delivery_integration.gd"

func run() -> void:
	var output := "user://crop-grounding.png"
	for argument: String in OS.get_cmdline_user_args():
		if argument.begins_with("--output="): output = argument.trim_prefix("--output=")
	root.size = Vector2i(1280, 800)
	GameSettings.path = "user://crop-grounding-preview-settings.cfg"
	main = load("res://Scenes/Game/main.tscn").instantiate()
	main.get_node("SaveManager").save_path = "user://crop-grounding-preview-test.json"
	root.add_child(main)
	await process_frame
	save = main.get_node("SaveManager")
	placement = main.get_node("BuildingPlacement")
	work = main.get_node("FarmWork")
	inventory = main.get_node("Inventory")
	ui = main.get_node("UI")
	freeze()
	ui.hide()
	main.get_node("CameraPivot").navigation.hide()
	main.get_node("TownPlayer").hide()
	main.get_node("TownPlayer").controls.hide()
	var sun: DayNightCycle = main.get_node("DayNightCycle")
	sun.day_fraction = 0.25
	sun.apply_lighting()
	for i in range(3):
		var crop := add(["coffee_plant", "peppermint_field", "cocoa_tree"][i], Vector2i(23 + i, 24)) as Crop
		crop.growth_progress = 1.0
		crop.update_visual()
	var camera: Camera3D = placement.camera
	var center := work.world(Vector2i(24, 24))
	camera.projection = Camera3D.PROJECTION_ORTHOGONAL
	camera.global_position = center + Vector3(24, 9.6, 42)
	camera.look_at(center + Vector3.UP * 0.7)
	camera.size = 12.0
	await create_timer(0.8).timeout
	await RenderingServer.frame_post_draw
	var error := root.get_texture().get_image().save_png(output)
	check(error == OK, "Low-angle crop capture saved")
	main.queue_free()
	await process_frame
	print("CROP GROUNDING PREVIEW RESULT: %d failures" % failures)
	quit(1 if failures else 0)
