extends "res://Tests/delivery_integration.gd"
const OUTPUT := "/Users/jamshedrashid/Documents/Codex/2026-10-09/implement-a-farmer-in-the-existing/outputs/"
func run() -> void:
 GameSettings.path = "user://harvest-proximity-preview-settings.cfg"
 DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_WINDOWED)
 DisplayServer.window_set_size(Vector2i(1280, 800))
 root.size = Vector2i(1280, 800)
 main = load("res://Scenes/Game/main.tscn").instantiate()
 main.get_node("SaveManager").save_path = "user://harvest-proximity-preview-isolated.json"
 DirAccess.remove_absolute(ProjectSettings.globalize_path(main.get_node("SaveManager").save_path))
 root.add_child(main)
 await process_frame
 save = main.get_node("SaveManager")
 placement = main.get_node("BuildingPlacement")
 work = main.get_node("FarmWork")
 inventory = main.get_node("Inventory")
 ui = main.get_node("UI")
 freeze()
 save.opening_guide = {"completed": true, "step": 7}
 ui.opening_guide.refresh()
 main.get_node("CameraPivot").navigation.hide()
 main.get_node("TownPlayer").controls.hide()
 var farm := add("oak_tree_farm", Vector2i(16, 16))
 add("pond", Vector2i(17, 16))
 placement.inspected_building = farm
 placement.inspected_cell = Vector2i(16, 16)
 placement.has_inspection = true
 ui.inspector.refresh()
 await create_timer(0.3).timeout
 await RenderingServer.frame_post_draw
 root.get_texture().get_image().save_png(OUTPUT + "proximity-inspector-desktop.png")
 DisplayServer.window_set_size(Vector2i(390, 844))
 root.size = Vector2i(390, 844)
 ui.inspector.refresh()
 await create_timer(0.3).timeout
 await RenderingServer.frame_post_draw
 root.get_texture().get_image().save_png(OUTPUT + "proximity-inspector-phone.png")
 quit()
