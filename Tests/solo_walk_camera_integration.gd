extends "res://Tests/delivery_integration.gd"

func run() -> void:
 main = load("res://Scenes/Game/main.tscn").instantiate()
 main.get_node("SaveManager").save_path = "user://solo-walk-camera-test.json"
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
 var pivot: Node3D = main.get_node("CameraPivot")
 var camera: Camera3D = pivot.camera
 var old_pivot := pivot.transform
 var old_camera := camera.transform
 var old_size := camera.size
 check(not player.walk_mode and camera.projection == Camera3D.PROJECTION_ORTHOGONAL, "solo starts in the existing management camera")
 player.toggle_walk()
 check(player.avatar.role == "visitor" and player.walk_mode, "Walk village uses the existing visitor without a profession")
 check(player.view == TownPlayer.View.THIRD_PERSON and camera.projection == Camera3D.PROJECTION_PERSPECTIVE and player.avatar.visible, "walking defaults to third person with a visible character")
 var rotation_before := camera.global_basis
 player.look_around(Vector2(80, 25))
 check(not camera.global_basis.is_equal_approx(rotation_before), "mouse look rotates the camera around the visitor")
 var start := player.global_position
 player.move_screen(Vector2.UP, 0.2)
 player.update_walk_camera()
 check(player.global_position.distance_to(start) > 0.1, "visitor movement works in perspective mode")
 var key := InputEventKey.new()
 key.keycode = KEY_C
 key.pressed = true
 player._unhandled_input(key)
 check(player.view == TownPlayer.View.FIRST_PERSON and not player.avatar.visible and player.first_person_arm.visible, "C switches to first person with the existing visitor hand")
 check(camera.global_position.is_equal_approx(player.global_position + Vector3(0, 2.1, 0)), "first-person camera sits at the visitor's eye position")
 player._unhandled_input(key)
 check(player.view == TownPlayer.View.ISOMETRIC and camera.projection == Camera3D.PROJECTION_ORTHOGONAL and player.avatar.visible, "C returns to the same village in isometric view")
 check(camera.transform.is_equal_approx(old_camera), "isometric view reuses the original camera angle")
 player._unhandled_input(key)
 check(player.view == TownPlayer.View.THIRD_PERSON, "C completes the three-camera cycle")
 var crop: Crop = add("crop", Vector2i(15, 16))
 crop.finish_growing()
 player.global_position = work.world(Vector2i(15, 15))
 player.ensure_clear()
 var before: int = inventory.get_resource_amount("wheat")
 player.interact()
 check(crop.is_finished and inventory.get_resource_amount("wheat") == before, "visitor does not steal the farmer's profession or harvest instantly")
 var farmer: Node = worker("farmer")
 check(farmer.preferred_job == crop, "visitor interaction still asks the existing NPC farmer to work")
 player.global_position = work.world(Vector2i(20, 20))
 for step in range(2000):
  farmer._process(0.1)
  if inventory.get_resource_amount("wheat") > before: break
 check(inventory.get_resource_amount("wheat") > before and player.walk_mode, "NPC farmer collects and delivers while the visitor remains in walk mode")
 player.toggle_walk()
 check(not player.walk_mode and not player.visible and not player.first_person_arm.visible, "Manage village hides the visitor and first-person hand")
 check(pivot.transform.is_equal_approx(old_pivot) and camera.transform.is_equal_approx(old_camera) and is_equal_approx(camera.size, old_size) and camera.projection == Camera3D.PROJECTION_ORTHOGONAL, "Manage village restores the exact original planning view")
 player.toggle_walk()
 player.cycle_camera()
 player.cycle_camera()
 root.size = Vector2i(390, 844)
 await process_frame
 player.layout()
 check(player.controls.get_global_rect().end.x <= 390 and player.controls.get_global_rect().end.y <= 844, "walking and camera controls fit the phone layout")
 print("SOLO WALK CAMERA RESULT: %s failures" % failures)
 main.queue_free()
 await process_frame
 quit(1 if failures else 0)
