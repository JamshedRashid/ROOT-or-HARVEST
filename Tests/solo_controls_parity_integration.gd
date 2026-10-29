extends "res://Tests/delivery_integration.gd"
const OUT := "user://solo-parity-previews/"

func shot(name: String) -> void:
 await create_timer(0.25).timeout
 await RenderingServer.frame_post_draw
 var output := OS.get_environment("HARVEST_PREVIEW_OUTPUT")
 if output.is_empty(): output = ProjectSettings.globalize_path(OUT)
 DirAccess.make_dir_recursive_absolute(output)
 root.get_texture().get_image().save_png(output.path_join(name + ".png"))

func run() -> void:
 var original := GameSettings.path
 GameSettings.path = "user://solo-parity-controls-test.cfg"
 DirAccess.remove_absolute(ProjectSettings.globalize_path(GameSettings.path))
 root.size = Vector2i(1280, 800)
 main = load("res://Scenes/Game/main.tscn").instantiate()
 main.get_node("SaveManager").save_path = "user://solo-parity-controls-test.json"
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
 var atmosphere: Node = main.get_node("WorldAtmosphere")
 var camera: Camera3D = main.get_node("CameraPivot/MainCamera")
 check(ui.solo_retro and ui.root_control.theme.default_font == preload("res://Scripts/Multiplayer/Client/valley_retro.gd").FONT, "Solo uses the same existing pixel font and theme")
 var density: float = atmosphere.atmospheric_density(0.0012)
 check(density < 0.00015, "distant management camera no longer accumulates opaque near-camera fog")
 if "--visual" in OS.get_cmdline_user_args():
  main.get_node("DayNightCycle").day_fraction = 0.25
  atmosphere.rain = 0
  main.get_node("CameraPivot").fit_town()
  await shot("solo-management")
 player.toggle_walk()
 player.global_position = work.world(Vector2i(20, 20))
 var start := player.global_position
 player.move_screen(Vector2.ZERO, 0.02, false, false, true)
 check(player.global_position.y > start.y and not bool(player.motion.grounded), "Space command initiates a real Solo jump")
 var maximum := player.global_position.y
 for index in range(80):
  player.move_screen(Vector2.ZERO, 0.02, false, false, true)
  maximum = maxf(maximum, player.global_position.y)
 check(maximum - start.y > 1.0 and maximum - start.y < 1.5 and bool(player.motion.grounded), "Solo jump has consistent height and lands without auto-repeating while held")
 player.move_screen(Vector2.ZERO, 0.02)
 player.move_screen(Vector2.ZERO, 0.02, false, false, true)
 check(not bool(player.motion.grounded), "releasing jump permits the next jump")
 for index in range(80): player.move_screen(Vector2.ZERO, 0.02)
 player.move_screen(Vector2.ZERO, 0.2, false, true)
 check(bool(player.motion.sneak) and player.camera_height < 1.8 and player.avatar.rig.position.y < -0.25, "Shift crouches the avatar and smoothly lowers the camera")
 player.move_screen(Vector2.ZERO, 0.2)
 check(player.camera_height > 2.0 and player.avatar.rig.rotation.x == 0, "releasing crouch restores standing pose and camera")
 player.global_position = start
 player.motion.clear()
 player.move_screen(Vector2.RIGHT, 0.6)
 var walk_distance := player.global_position.distance_to(start)
 player.global_position = start
 player.motion.clear()
 player.move_screen(Vector2.RIGHT, 0.6, true)
 check(player.global_position.distance_to(start) > walk_distance * 1.3 and bool(player.motion.running) and player.camera_fov > 74, "Ctrl sprint increases movement speed and adjusts field of view")
 var settings: InGameSettings = ui.gameplay_settings
 settings.open()
 settings.camera_follow_toggle.button_pressed = false
 settings.mouse_lock_toggle.button_pressed = true
 settings.close()
 check(not player.camera_follow and player.mouse_look_lock and player.wants_mouse_lock(), "Solo settings expose and apply free-orbit and no-button mouse-look options")
 player.cursor_released = true
 player.apply_mouse_mode()
 check(Input.mouse_mode == Input.MOUSE_MODE_VISIBLE, "cursor can be released while keeping mouse-look preference")
 # Release input must preserve facing while residual velocity slows to zero.
 var old_position := player.global_position
 var old_rotation := player.rotation
 var old_view := player.view
 player.set_process(false)
 player.camera_follow = false
 player.mouse_look_lock = false
 for mode in [TownPlayer.View.THIRD_PERSON, TownPlayer.View.ISOMETRIC]:
  player.view = mode
  player.update_walk_camera()
  for direction: Vector2 in [Vector2.LEFT, Vector2.RIGHT, Vector2.UP, Vector2.DOWN, Vector2(-1,-1).normalized(), Vector2(1,-1).normalized(), Vector2(-1,1).normalized(), Vector2(1,1).normalized()]:
   player.global_position = work.world(Vector2i(20,20))
   player.motion.clear()
   for frame in range(8): player.move_screen(direction, 1.0/60.0)
   var facing := player.rotation.y
   var retained := true
   for frame in range(20):
    player.move_screen(Vector2.ZERO, 1.0/60.0)
    retained = retained and absf(angle_difference(facing, player.rotation.y)) < 0.0001
   check(retained, "Released movement preserves facing in view %s, direction %s" % [mode,direction])
   check(Vector2(float(player.motion.velocity[0]),float(player.motion.velocity[1])).is_zero_approx(), "Released character finishes slowing to a stop")
 player.global_position = old_position
 player.rotation = old_rotation
 player.motion.clear()
 player.view = old_view
 player.mouse_look_lock = true
 player.set_process(true)
 player.view = TownPlayer.View.THIRD_PERSON
 player.mouse_look_lock = true
 player.cursor_released = false
 var tab := InputEventKey.new()
 tab.keycode = KEY_TAB
 tab.pressed = true
 player._input(tab)
 check(player.cursor_released and Input.mouse_mode == Input.MOUSE_MODE_VISIBLE, "Solo Tab releases mouse")
 player.inventory_view.open()
 check(Input.mouse_mode == Input.MOUSE_MODE_VISIBLE, "Solo backpack frees mouse automatically")
 player.inventory_view.close()
 check(player.cursor_released, "Solo menu close retains manually released cursor")
 player._input(tab)
 check(not player.cursor_released and player.mouse_look_lock, "Solo Tab restores capture without changing preference")
 settings.open()
 check(Input.mouse_mode == Input.MOUSE_MODE_VISIBLE, "Solo settings free mouse automatically")
 settings.close()
 check(not player.cursor_released, "Solo settings preserve capture intent")
 var view: Node = player.inventory_view
 inventory.add_resource("wood", 80)
 await process_frame
 await process_frame
 check(view.bar.get_child_count() == 9, "Solo has nine slots backed by existing inventory")
 var stock: Dictionary = inventory.resources.duplicate(true)
 var before_money: int = inventory.money
 view.open()
 await process_frame
 check(not ui.sheet.visible and not ui.trade_screen.visible and view.panel.visible, "inventory is the only primary menu, with no store behind it")
 view.swap_slots(0, 8)
 await process_frame
 view.select_slot(8)
 await process_frame
 check(inventory.resources == stock and inventory.money == before_money, "inventory click/drag only reorders presentation and never duplicates or spends stock")
 check(view.selected_item() == "wood" and is_instance_valid(player.held_resource), "selected existing resource appears in the Solo player's hand")
 var saved_layout: Dictionary = player.save_state()
 view.swap_slots(0, 8)
 player.restore(saved_layout)
 await process_frame
 check(view.selected == 8 and view.order[8].get("id") == "wood", "hotbar layout restores through existing Solo player save state")
 for index in range(15):
  view.open()
  await process_frame
  view.select_slot(index % 9)
  view.close()
  ui.open_menu("shop")
  ui.overlay.hide()
 check(not ui.overlay.visible, "repeated inventory/store navigation returns to gameplay")
 player.cycle_camera()
 check(camera.fov >= 70 and player.first_person_arm.scale.y > 1.0, "first-person uses corrected Friends Valley arm proportions")
 check(is_equal_approx(atmosphere.atmospheric_density(0.0012), 0.0012), "close-up perspective retains normal atmosphere")
 if "--visual" in OS.get_cmdline_user_args():
  player.view = TownPlayer.View.THIRD_PERSON
  player.update_walk_camera()
  await shot("solo-walk")
  view.open()
  await shot("solo-inventory")
  view.close()
 root.size = Vector2i(390, 844)
 await process_frame
 view.layout()
 await process_frame
 await process_frame
 check(view.bar.get_global_rect().position.x >= 0 and view.bar.get_global_rect().end.x <= 390, "all nine hotbar slots fit a narrow viewport")
 main.queue_free()
 await process_frame
 GameSettings.path = original
 for path: String in ["user://solo-parity-controls-test.cfg", "user://solo-parity-controls-test.json", "user://solo-parity-controls-test.json.bak", "user://solo-parity-controls-test.json.bak2"]:
  DirAccess.remove_absolute(ProjectSettings.globalize_path(path))
 print("SOLO PARITY RESULT: %d failures" % failures)
 quit(1 if failures else 0)
