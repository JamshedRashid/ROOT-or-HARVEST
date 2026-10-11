extends "res://Tests/delivery_integration.gd"

func run() -> void:
 root.size = Vector2i(1280, 800)
 main = load("res://Scenes/Game/main.tscn").instantiate()
 main.get_node("SaveManager").save_path = "user://harvest-solo-player-test.json"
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
 check(not player.walk_mode, "management controls remain the default")
 player.toggle_walk()
 check(player.walk_mode and player.visible, "walk mode shows the controllable villager")
 player.global_position = work.world(Vector2i(15, 15))
 var start := player.global_position
 player.move_screen(Vector2.RIGHT, 0.5)
 check(player.global_position.distance_to(start) > 3.0, "screen-relative walking moves the character")
 var obstacle := add("crop", Vector2i(16, 15))
 player.global_position = work.world(Vector2i(15, 15))
 var camera: Camera3D = main.get_node("CameraPivot/MainCamera")
 var east := Vector3.RIGHT
 var right := camera.global_basis.x
 right.y = 0
 var down := camera.global_basis.z
 down.y = 0
 var screen_east := Vector2(east.dot(right.normalized()), east.dot(down.normalized()))
 player.move_screen(screen_east, 2.0)
 check(work.grid.world_to_grid(player.global_position) == Vector2i(15, 15), "long movement steps cannot cross a crop obstacle")
 check(not work.placement_problem(Vector2i(15, 15), Vector2i.ONE, "crop").is_empty(), "building placement protects the walking player")
 obstacle.growth_progress = 1.0
 obstacle.is_finished = true
 obstacle.update_visual()
 player.global_position = work.world(Vector2i(15, 15))
 var stock: int = inventory.get_resource_amount("wheat")
 player.interact()
 check(obstacle.is_finished and inventory.get_resource_amount("wheat") == stock, "crop interaction requests an NPC instead of instant harvesting")
 check(worker("farmer").preferred_job == obstacle, "interaction sends the farmer to the ripe crop")
 player.global_position = work.world(Vector2i(20, 20))
 var saved := player.global_position
 check(save.save_game(), "player position saves with the solo town")
 player.global_position = work.world(Vector2i(15, 15))
 check(save.load_game(), "solo save reloads")
 check(player.global_position.is_equal_approx(saved), "saved character position restores exactly")
 freeze()
 player.global_position = work.world(Vector2i(6, 9))
 player.ensure_clear()
 check(work.walkable(work.grid.world_to_grid(player.global_position)), "legacy or blocked positions relocate safely")
 root.size = Vector2i(390, 844)
 await process_frame
 check(player.controls.get_global_rect().end.x <= 390, "touch movement controls fit a phone")
 player.toggle_walk()
 check(not player.visible and not player.walk_mode, "management mode returns without removing the player save")
 print("RESULT: %d failures" % failures)
 main.queue_free()
 await process_frame
 quit(1 if failures else 0)
