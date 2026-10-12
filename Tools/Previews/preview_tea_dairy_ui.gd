extends "res://Tests/delivery_integration.gd"
const OUTPUT := "/Users/jamshedrashid/Documents/Codex/2026-10-09/implement-a-farmer-in-the-existing/outputs/"
func shot(name: String) -> void:
 await create_timer(0.3).timeout
 await process_frame
 root.get_texture().get_image().save_png(OUTPUT + name + ".png")
func run() -> void:
 GameSettings.path = "user://harvest-tea-dairy-preview-settings.cfg"
 DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_WINDOWED)
 DisplayServer.window_set_size(Vector2i(1280, 800))
 root.size = Vector2i(1280, 800)
 main = load("res://Scenes/Game/main.tscn").instantiate()
 main.get_node("SaveManager").save_path = "user://harvest-tea-dairy-preview.json"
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
 var mill := add("tea_stall", Vector2i(16, 16)) as ProductionBuilding
 var salt_field := add("brine_field", Vector2i(19, 16)) as Crop
 salt_field.finish_growing()
 main.get_node("CameraPivot").global_position = work.world(mill.grid_position)
 main.get_node("CameraPivot").camera.size = 36
 placement.inspected_building = mill
 placement.inspected_cell = mill.grid_position
 placement.has_inspection = true
 ui.inspector.refresh()
 await shot("tea-stall-desktop")
 ui.selection_actions.open_recipes(mill)
 await shot("tea-craft-desktop")
 var dairy := add("dairy_workshop", Vector2i(22, 16)) as ProductionBuilding
 ui.selection_actions.open_recipes(dairy)
 await shot("dairy-craft-desktop")
 ui.selection_actions.close_recipes()
 inventory.resources = {"wheat": 6, "wood": 15, "corn": 8}
 ui.market_category = "Produce"
 ui.open_menu("market")
 await shot("tea-trade-desktop")
 DisplayServer.window_set_size(Vector2i(390, 844))
 root.size = Vector2i(390, 844)
 ui.trade_screen.refresh()
 await shot("tea-trade-phone")
 ui.trade_screen.close()
 ui.selection_actions.open_recipes(mill)
 await shot("tea-craft-phone")
 ui.selection_actions.open_recipes(dairy)
 await shot("dairy-craft-phone")
 quit()
