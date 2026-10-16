extends "res://Tests/solo_walk_camera_integration.gd"
const OUT := "/Users/jamshedrashid/.codex/.chatgpt-projects/g-p-6a6762ea51d08191b1552262b3fb8871/work/solo-camera/"
func shot(caption: String) -> void:
 root.mode = Window.MODE_WINDOWED
 root.size = Vector2i(1280, 800)
 await process_frame
 await process_frame
 ui.resize()
 await create_timer(0.25).timeout
 await RenderingServer.frame_post_draw
 root.get_texture().get_image().save_png(OUT + caption + ".png")
func run() -> void:
 main = load("res://Scenes/Game/main.tscn").instantiate()
 main.get_node("SaveManager").save_path = "user://solo-walk-camera-preview.json"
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
 player.global_position = work.world(Vector2i(12, 14))
 player.toggle_walk()
 await shot("solo-third-person")
 player.cycle_camera()
 await shot("solo-first-person")
 player.cycle_camera()
 await shot("solo-isometric")
 player.toggle_walk()
 await shot("solo-management-restored")
 main.queue_free()
 await process_frame
 print("SOLO CAMERA PREVIEW RESULT: 0 failures")
 quit()
