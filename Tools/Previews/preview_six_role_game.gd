extends "res://Tests/six_role_integration.gd"
const OUT := "/Users/jamshedrashid/Documents/Codex/2026-10-09/implement-a-farmer-in-the-existing/outputs/"
func shot(name: String) -> void:
 await create_timer(0.3).timeout
 ui.resize()
 await RenderingServer.frame_post_draw
 root.get_texture().get_image().save_png(OUT + name + ".png")
func run() -> void:
 root.size = Vector2i(1280, 800)
 main = load("res://Scenes/Game/main.tscn").instantiate()
 main.get_node("SaveManager").save_path = "user://harvest-six-role-preview.json"
 DirAccess.remove_absolute(ProjectSettings.globalize_path(main.get_node("SaveManager").save_path))
 root.add_child(main)
 await process_frame
 await process_frame
 save = main.get_node("SaveManager")
 placement = main.get_node("BuildingPlacement")
 work = main.get_node("FarmWork")
 inventory = main.get_node("Inventory")
 ui = main.get_node("UI")
 boat = main.get_node("TradeBoat")
 freeze()
 inventory.resources["wood"] = 200
 inventory.resources["rope"] = 20
 place("mud-road", Vector2i(15, 14))
 place("fisherman_home", Vector2i(15, 13))
 place("pond", Vector2i(17, 13))
 place("mud-road", Vector2i(20, 12))
 place("fish_kitchen", Vector2i(20, 13))
 place("mud-road", Vector2i(23, 12))
 place("builder_yard", Vector2i(23, 13))
 placement.finish_placement()
 ui.sync_placement()
 freeze()
 var services: SoloServices = main.get_node("SoloServices")
 services.job = {"id": "dock", "elapsed": 6.0, "duration": 18.0}
 services.global_position = work.world(Vector2i(24, 15))
 services.builder.visible = true
 services.builder.pose("CHOPPING", 0.1, 0.5, {})
 var pivot: Node3D = main.get_node("CameraPivot")
 pivot.global_position = work.world(Vector2i(19, 14))
 pivot.global_position.y = 0
 pivot.camera.size = 36
 await shot("six-role-village-desktop")
 services.job.clear()
 services.open_projects()
 await shot("six-role-projects-desktop")
 root.size = Vector2i(390, 844)
 await process_frame
 await process_frame
 services.refresh_panel()
 await shot("six-role-projects-phone")
 services.panel.hide()
 ui.trade_offer = "demand"
 ui.trade_offer_picker.select(1)
 ui.open_menu("market")
 await shot("six-role-market-phone")
 root.size = Vector2i(1280, 800)
 await process_frame
 services.panel.hide()
 ui.overlay.hide()
 boat.dock_level = 3
 boat.update_visual(0)
 pivot.global_position = boat.home_position - Vector3(7, 0, 0)
 pivot.global_position.y = 0
 pivot.camera.size = 27
 await shot("six-role-expanded-dock")
 main.queue_free()
 await process_frame
 quit()
