extends "res://Tests/delivery_integration.gd"
const OUT := "/Users/jamshedrashid/Documents/Codex/2026-10-09/implement-a-farmer-in-the-existing/outputs/"
func shot(name: String) -> void:
	await create_timer(0.3).timeout
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(OUT + name + ".png")
func run() -> void:
	root.size = Vector2i(1280, 800)
	main = load("res://Scenes/Game/main.tscn").instantiate()
	main.get_node("SaveManager").save_path = "user://harvest-removal-preview.json"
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
	var pond := add("pond", Vector2i(7, 12))
	var crop := add("crop", Vector2i(8, 12))
	placement.inspected_building = pond
	placement.inspected_cell = pond.grid_position
	placement.has_inspection = true
	ui.inspector.refresh()
	await shot("building-sell-desktop")
	root.size = Vector2i(390, 844)
	ui.resize()
	ui.inspector.refresh()
	await shot("building-sell-phone")
	root.size = Vector2i(1280, 800)
	ui.resize()
	ui.toggle_removal()
	for item: Building in [pond, crop]:
		placement.current_grid_position = item.grid_position
		placement.mouse_is_on_ground = true
		placement.handle_left_click()
	await shot("removal-confirm-desktop")
	root.size = Vector2i(390, 844)
	ui.resize()
	await shot("removal-confirm-phone")
	var rect: Rect2 = ui.footer.get_global_rect()
	var good := rect.position.x >= 0 and rect.end.x <= 390 and rect.end.y <= 844
	print("REMOVAL PREVIEW RESULT: " + ("PASS" if good else "FAIL"))
	main.queue_free()
	await process_frame
	quit(0 if good else 1)
