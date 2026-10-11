extends "res://Tests/delivery_integration.gd"
func run() -> void:
	use_legacy_fixture = false
	GameSettings.path = "user://harvest-opening-preview-settings.cfg"
	DisplayServer.window_set_size(Vector2i(1280, 800))
	root.size = Vector2i(1280, 800)
	main = load("res://Scenes/Game/main.tscn").instantiate()
	main.get_node("SaveManager").save_path = "user://harvest-opening-guide-preview.json"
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
	DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_WINDOWED)
	DisplayServer.window_set_size(Vector2i(1280, 800))
	await create_timer(0.3).timeout
	ui.opening_guide.refresh()
	await process_frame
	await process_frame
	get_root().get_texture().get_image().save_png("/Users/jamshedrashid/Documents/Codex/2026-10-09/implement-a-farmer-in-the-existing/outputs/opening-guide-desktop.png")
	DisplayServer.window_set_size(Vector2i(390, 844))
	await create_timer(0.3).timeout
	root.size = Vector2i(390, 844)
	ui.resize()
	ui.opening_guide.refresh()
	await process_frame
	await process_frame
	get_root().get_texture().get_image().save_png("/Users/jamshedrashid/Documents/Codex/2026-10-09/implement-a-farmer-in-the-existing/outputs/opening-guide-phone.png")
	save.opening_guide = {"version": 2, "step": 4}
	ui.opening_guide.refresh()
	await process_frame
	await process_frame
	check(ui.opening_guide.action.get_global_rect().end.y < root.size.y - 80, "phone guide keeps action above toolbar")
	get_root().get_texture().get_image().save_png("/Users/jamshedrashid/Documents/Codex/2026-10-09/implement-a-farmer-in-the-existing/outputs/opening-guide-phone-construction.png")
	main.queue_free()
	await process_frame
	quit()
