extends SceneTree
const OUT := "/Users/jamshedrashid/Documents/Codex/2026-10-09/implement-a-farmer-in-the-existing/outputs/"
func _initialize() -> void:
 run.call_deferred()
func shot(name: String) -> void:
 await create_timer(0.25).timeout
 await RenderingServer.frame_post_draw
 root.get_texture().get_image().save_png(OUT + name + ".png")
func run() -> void:
 root.size = Vector2i(390, 844)
 var valley: Node = load("res://Scenes/Multiplayer/FriendsValley.tscn").instantiate()
 root.add_child(valley)
 await process_frame
 await shot("valley-lobby-phone")
 var world: Node3D = load("res://Scenes/Game/main.tscn").instantiate()
 var save: Node = world.get_node("SaveManager")
 save.configure_world("friends_valley", "visual-test")
 save.save_path = "user://valley-visual-preview.json"
 DirAccess.remove_absolute(ProjectSettings.globalize_path(save.save_path))
 root.add_child(world)
 await process_frame
 await process_frame
 var economy := ValleyEconomy.new()
 economy.name = "ValleyEconomy"
 world.add_child(economy)
 economy.register("preview", "Amina")
 economy.choose_role("preview", "builder")
 var data: Dictionary = save.capture_state()
 data["valley"] = economy.public_state()
 valley.local_room = "visual-test"
 valley.latest = {"world": data, "players": {"1": {"identity": "preview", "name": "Amina", "role": "builder", "position": [0, 0]}}}
 valley.received_snapshots = 1
 var ui: Node = valley.get_node("ClientUI")
 ui.refresh_room()
 ui.set_process(false)
 world.hide()
 world.get_node("UI").hide()
 await shot("valley-village-phone")
 ui.open_actions()
 await shot("valley-vault-phone")
 var rect: Rect2 = ui.actions_panel.get_global_rect()
 var good := rect.position.x >= 0 and rect.end.x <= 390 and rect.end.y <= 844
 print("VALLEY VISUAL BOUNDS: " + str(good) + " · " + str(rect))
 if not good:
  for child: Control in ui.actions_body.get_children(): print(child.get_class(), " minimum: ", child.get_combined_minimum_size())
 root.size = Vector2i(1280, 800)
 ui.layout()
 await shot("valley-vault-desktop")
 valley.queue_free()
 world.queue_free()
 await process_frame
 print("VALLEY PREVIEW RESULT: " + ("PASS" if good else "FAIL"))
 quit(0 if good else 1)
