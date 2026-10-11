extends "res://Tests/solo_player_integration.gd"
const OUT := "/Users/jamshedrashid/Documents/Codex/2026-10-09/implement-a-farmer-in-the-existing/outputs/"
func shot(name: String) -> void:
 await create_timer(0.3).timeout
 ui.resize()
 await RenderingServer.frame_post_draw
 root.get_texture().get_image().save_png(OUT + name + ".png")
func run() -> void:
 root.size = Vector2i(1280, 800)
 main = load("res://Scenes/Game/main.tscn").instantiate()
 main.get_node("SaveManager").save_path = "user://harvest-walk-preview.json"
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
 var player: TownPlayer = main.get_node("TownPlayer")
 player.toggle_walk()
 player.move_screen(Vector2.ZERO, 0)
 await shot("solo-walking-desktop")
 root.size = Vector2i(390, 844)
 await process_frame
 await process_frame
 await shot("solo-walking-phone")
 main.queue_free()
 await process_frame
 quit()
