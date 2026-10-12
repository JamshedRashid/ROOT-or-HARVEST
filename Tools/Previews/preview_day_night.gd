extends "res://Tests/delivery_integration.gd"
const OUTPUT := "/Users/jamshedrashid/Documents/Codex/2026-10-09/implement-a-farmer-in-the-existing/outputs/"
func run() -> void:
	use_legacy_fixture = false
	GameSettings.path = "user://harvest-day-preview-settings.cfg"
	DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_WINDOWED)
	DisplayServer.window_set_size(Vector2i(1280, 800))
	root.size = Vector2i(1280, 800)
	main = load("res://Scenes/Game/main.tscn").instantiate()
	main.get_node("SaveManager").save_path = "user://harvest-day-preview.json"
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
	save.opening_guide = {}
	var clock: DayNightCycle = main.get_node("DayNightCycle")
	clock.enabled = true
	var pivot: Node3D = main.get_node("CameraPivot")
	pivot.global_position = work.world(Vector2i(8, 8))
	pivot.camera.size = 42
	for moment: String in ["morning", "day", "evening", "night"]:
		clock.day_fraction = {"morning": 0.08, "day": 0.25, "evening": 0.42, "night": 0.75}[moment]
		clock.apply_lighting()
		placement.update_all_crop_speeds()
		await process_frame
		await process_frame
		root.get_texture().get_image().save_png(OUTPUT + "village-" + moment + ".png")
	quit()
