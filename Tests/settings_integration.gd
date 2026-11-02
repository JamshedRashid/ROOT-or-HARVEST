extends "res://Tests/delivery_integration.gd"

func run() -> void:
	GameSettings.path = "user://harvest-settings-test.cfg"
	DirAccess.remove_absolute(ProjectSettings.globalize_path(GameSettings.path))
	main = load("res://Scenes/Game/main.tscn").instantiate()
	main.get_node("SaveManager").save_path = "user://harvest-settings-town-test.json"
	DirAccess.remove_absolute(ProjectSettings.globalize_path(main.get_node("SaveManager").save_path))
	root.add_child(main)
	current_scene = main
	await process_frame
	await process_frame
	save = main.get_node("SaveManager")
	placement = main.get_node("BuildingPlacement")
	work = main.get_node("FarmWork")
	inventory = main.get_node("Inventory")
	ui = main.get_node("UI")
	freeze()
	var settings: InGameSettings = ui.gameplay_settings
	check(settings != null and settings.gear.visible, "settings is reachable during solo play")
	settings.open()
	check(paused and settings.opened(), "solo settings pauses the game")
	settings.music_slider.value = 0
	settings.sfx_slider.value = 0
	check(AudioServer.is_bus_mute(AudioServer.get_bus_index("Music")) and AudioServer.is_bus_mute(AudioServer.get_bus_index("SFX")), "zero sliders mute music and effects immediately")
	GameSettings.write("audio","master_volume",0)
	GameSettings.audio()
	check(not AudioServer.is_bus_mute(0) and is_zero_approx(AudioServer.get_bus_volume_db(0)), "legacy overall volume cannot reduce independent sliders")
	settings.music_slider.value = 65
	check(not AudioServer.is_bus_mute(AudioServer.get_bus_index("Music")) and float(GameSettings.read("audio", "music_volume", -1)) == 65, "volume settings persist and unmute correctly")
	check(AudioServer.is_bus_mute(AudioServer.get_bus_index("SFX")), "raising Music leaves Sound effects muted independently")
	settings.labels_toggle.button_pressed = false
	settings._process(0.0)
	check(not worker("farmer").status.visible, "worker label setting applies")
	settings.close()
	check(not paused, "resume restores gameplay processing")
	var balance_before: int = inventory.money
	var pending := place("crop", Vector2i(11, 12))
	check(pending != null and not placement.session_buildings.is_empty(), "unconfirmed placement exists before leaving")
	var path: String = save.save_path
	save.save_path = "user://missing-settings-folder/save.json"
	settings.open()
	check(not settings.return_to_menu() and is_instance_valid(main) and paused, "failed autosave keeps the current town open")
	check(placement.session_buildings.is_empty() and inventory.money == balance_before, "leaving safely cancels and refunds unconfirmed placement")
	save.save_path = path
	settings.close()
	inventory.money = 1234
	settings.open()
	check(settings.return_to_menu(), "main-menu return saves and changes scenes")
	await process_frame
	await process_frame
	check(not paused and current_scene.scene_file_path == "res://Scenes/UI/MainMenu.tscn", "main menu remains usable after paused settings")
	var data: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(path))
	check(int(data.money) == 1234, "current town balance is automatically saved before leaving")
	var menu_settings: InGameSettings = current_scene.gameplay_settings
	check(menu_settings.music_slider.value == 65 and not menu_settings.labels_toggle.button_pressed, "main menu uses the same saved settings")
	var valley: Node = load("res://Scenes/Multiplayer/FriendsValley.tscn").instantiate()
	current_scene.queue_free()
	root.add_child(valley)
	current_scene = valley
	await process_frame
	var client := valley.get_node("ClientUI") as ValleyClientUI
	client.start_local_test()
	for attempt in range(300):
		await create_timer(0.02).timeout
		if not valley.local_room.is_empty() and client.world != null: break
	check(not valley.local_room.is_empty() and client.world != null, "real Friends Valley test room opens for settings navigation")
	client.gameplay_settings.open()
	check(not paused and client.gameplay_settings.opened(), "Friends Valley settings do not pause networking")
	var room: Dictionary = client.local_server.rooms[valley.local_room]
	var room_save: Node = room.world.get_node("SaveManager")
	var room_path: String = room_save.save_path
	room_save.save_path = "user://missing-settings-folder/valley.json"
	check(not client.gameplay_settings.return_to_menu() and client.local_server != null, "failed test-valley save keeps server connected")
	room_save.save_path = room_path
	check(client.gameplay_settings.return_to_menu(), "Friends Valley can return to main menu without exiting")
	await process_frame
	await process_frame
	check(current_scene.scene_file_path == "res://Scenes/UI/MainMenu.tscn", "Friends Valley return reopens world selection")
	GameSettings.path = "user://settings.cfg"
	GameSettings.audio()
	current_scene.queue_free()
	await process_frame
	print("SETTINGS RESULT: %s failures" % failures)
	quit(1 if failures else 0)
