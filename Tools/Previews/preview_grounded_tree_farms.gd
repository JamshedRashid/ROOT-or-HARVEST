extends "res://Tests/delivery_integration.gd"
const OUTPUT := "/Users/jamshedrashid/Documents/Codex/2026-10-09/implement-a-farmer-in-the-existing/outputs/"
func run() -> void:
 GameSettings.path = "user://harvest-chocolate_shop-preview-settings.cfg"
 DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_WINDOWED)
 DisplayServer.window_set_size(Vector2i(1280, 800))
 root.size = Vector2i(1280, 800)
 main = load("res://Scenes/Game/main.tscn").instantiate()
 main.get_node("SaveManager").save_path = "user://harvest-chocolate_shop-preview-isolated.json"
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
 for i in range(3):
  var farm := add(["tree_farm","oak_tree_farm","red_oak_tree_farm"][i],Vector2i(14+i,16)) as Crop
  farm.growth_progress=1.0
  farm.update_visual()
 ui.hide()
 var camera: Camera3D=placement.camera
 var center: Vector3=work.grid.grid_to_world(Vector2i(15,16))
 camera.global_position=center+Vector3(12,12,15)
 camera.look_at(center+Vector3.UP)
 camera.size=16
 await create_timer(0.8).timeout
 await RenderingServer.frame_post_draw
 root.get_texture().get_image().save_png(OUTPUT+"tree-farms-grounded.png")
 quit()
