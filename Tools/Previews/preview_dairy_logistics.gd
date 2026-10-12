extends "res://Tests/delivery_integration.gd"
const OUTPUT := "/Users/jamshedrashid/Documents/Codex/2026-10-09/implement-a-farmer-in-the-existing/outputs/"
func shot(name: String) -> void:
	await process_frame
	await process_frame
	root.get_texture().get_image().save_png(OUTPUT + name + ".png")
func run() -> void:
	GameSettings.path = "user://harvest-dairy-preview-settings.cfg"
	DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_WINDOWED)
	DisplayServer.window_set_size(Vector2i(1280, 800))
	root.size = Vector2i(1280, 800)
	main = load("res://Scenes/Game/main.tscn").instantiate()
	main.get_node("SaveManager").save_path = "user://harvest-dairy-preview.json"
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
	var keeper := worker("dairy")
	var cow := by_type("cow_shed") as MilkCow
	cow.feed_exempt = false
	cow.milk_ready = false
	add("feed_mill", Vector2i(14, 8))
	inventory.resources = {"animal_feed": 2}
	keeper.scan_remaining = 0
	for i in range(1200):
		tick(keeper, 1)
		if keeper.feed_delivery.carried == 1: break
	keeper.feed_delivery.update_visual(0)
	var pivot: Node3D = main.get_node("CameraPivot")
	pivot.global_position = keeper.global_position
	pivot.camera.size = 25
	placement.inspected_worker = keeper
	ui.inspector.refresh()
	await shot("dairy-feed-desktop")
	DisplayServer.window_set_size(Vector2i(390, 844))
	await create_timer(0.3).timeout
	root.size = Vector2i(390, 844)
	ui.resize()
	var camera: Camera3D = pivot.camera
	var anchor := keeper.global_position + Vector3(0, 3.2, 0)
	var depth := (anchor - camera.global_position).dot(-camera.global_basis.z)
	pivot.global_position += anchor - camera.project_position(Vector2(195, 630), depth)
	ui.inspector.refresh()
	await shot("dairy-feed-phone")
	check(ui.inspector.visible and ui.inspector.detail.text.contains("animal feed"), "selected keeper shows carried feed")
	check(ui.inspector.get_global_rect().position.y >= 0 and ui.inspector.get_global_rect().end.y < 750, "feed card fits phone above controls")
	main.queue_free()
	await process_frame
	quit(1 if failures else 0)
