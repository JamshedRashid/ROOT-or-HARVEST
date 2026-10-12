extends SceneTree
const OUT := "/Users/jamshedrashid/Documents/Codex/2026-10-09/implement-a-farmer-in-the-existing/outputs/"
func _initialize() -> void:
	run.call_deferred()
func shot(name: String) -> void:
	await create_timer(0.3).timeout
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(OUT + name + ".png")
func run() -> void:
	GameSettings.path = "user://harvest-storage-preview-settings.cfg"
	DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_WINDOWED)
	DisplayServer.window_set_size(Vector2i(1280, 800))
	root.size = Vector2i(1280, 800)
	var world: Node = load("res://Scenes/Game/main.tscn").instantiate()
	world.get_node("SaveManager").save_path = "user://harvest-storage-preview.json"
	DirAccess.remove_absolute(ProjectSettings.globalize_path(world.get_node("SaveManager").save_path))
	root.add_child(world)
	await process_frame
	await process_frame
	var ui: Node = world.get_node("UI")
	ui.category = "Storage"
	ui.open_menu("shop")
	await shot("storage-shop-desktop")
	root.size = Vector2i(390, 844)
	ui.resize()
	await shot("storage-shop-phone")
	print("STORAGE SHOP PREVIEW RESULT: PASS")
	world.queue_free()
	await process_frame
	quit()
