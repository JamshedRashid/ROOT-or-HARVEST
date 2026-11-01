extends SceneTree
var failures := 0

func _initialize() -> void:
	call_deferred("run")

func check(ok: bool, message: String) -> void:
	print(("PASS: " if ok else "FAIL: ") + message)
	if not ok: failures += 1

func run() -> void:
	GameSettings.path = "user://harvest-main-menu-test.cfg"
	root.size = Vector2i(1280, 800)
	var menu: Control = load("res://Scenes/UI/MainMenu.tscn").instantiate()
	menu.save_path = "user://harvest-main-menu-test-town.json"
	DirAccess.remove_absolute(ProjectSettings.globalize_path(menu.save_path))
	root.add_child(menu)
	current_scene = menu
	await process_frame
	await process_frame
	check(menu.continue_button.disabled and menu.continue_button.visible and menu.new_game_button.visible, "Continue stays visible but disabled for a fresh player")
	check(menu.presentation.actions.get_child_count() == 4 and menu.new_game_button.text == "New Town" and menu.continue_button.text == "Continue Your Town" and menu.friends_button.text == "Friends’ Valley" and menu.settings_button.text == "Settings", "opening menu has exactly the four requested actions")
	check(menu.presentation.brand.get_child_count() == 1 and menu.presentation.emblem.texture != null, "approved stone logo is a separate transparent overlay")
	check(menu.new_game_button.pressed.is_connected(menu._on_new_game_pressed) and menu.continue_button.pressed.is_connected(menu._on_continue_pressed), "new and continue actions retain their gameplay navigation")
	check(ResourceLoader.exists(menu.GAME_SCENE_PATH), "town destination is loadable")
	menu.settings_button.pressed.emit()
	check(menu.gameplay_settings.opened() and not paused, "menu settings open without pausing navigation")
	menu.gameplay_settings.close()
	var file := FileAccess.open(menu.save_path, FileAccess.WRITE)
	file.store_string("saved-town-checkpoint")
	file.close()
	menu.queue_free()
	await process_frame
	menu = load("res://Scenes/UI/MainMenu.tscn").instantiate()
	menu.save_path = "user://harvest-main-menu-test-town.json"
	root.add_child(menu)
	current_scene = menu
	await process_frame
	await process_frame
	check(menu.continue_button.visible and not menu.continue_button.disabled and menu.continue_button.has_focus(), "returning players get a focused continue action")
	check(menu.new_game_button.find_next_valid_focus() == menu.continue_button, "keyboard navigation follows the displayed button order")
	menu.new_game_button.pressed.emit()
	check(menu.new_game_confirmation.visible, "a new town still requires confirmation when progress exists")
	menu.new_game_confirmation.get_cancel_button().pressed.emit()
	await process_frame
	check(not menu.new_game_confirmation.visible, "the confirmation cancel control closes the dialog")
	check(FileAccess.get_file_as_string(menu.save_path) == "saved-town-checkpoint", "cancelling preserves saved town bytes")
	for dimensions: Vector2i in [Vector2i(1920, 1080), Vector2i(1024, 768), Vector2i(900, 600), Vector2i(390, 844), Vector2i(844, 390)]:
		root.size = dimensions
		await process_frame
		await process_frame
		var view: Control = menu.presentation.scroll
		check(view.position.x >= 0 and view.position.y >= 0 and view.position.x + view.size.x <= dimensions.x and view.position.y + view.size.y <= dimensions.y, "menu fits %s with scrolling for short screens" % dimensions)
		if dimensions.y >= 768 or dimensions == Vector2i(844, 390):
			check(menu.settings_button.get_global_rect().end.y <= dimensions.y - 20, "desktop actions stay visible without scrolling at %s" % dimensions)
		check(menu.presentation.content.size.x <= view.size.x + 1, "menu controls do not overflow horizontally at %s" % dimensions)
	root.size = Vector2i(1672,941)
	await create_timer(0.2).timeout
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("res://Docs/wooden-main-menu.png")
	menu.friends_button.pressed.emit()
	await process_frame
	await process_frame
	check(current_scene.scene_file_path == "res://Scenes/Multiplayer/FriendsValley.tscn", "Friends Valley action opens the existing lobby")
	check(FileAccess.get_file_as_string("user://harvest-main-menu-test-town.json") == "saved-town-checkpoint", "switching modes leaves the town save unchanged")
	current_scene.queue_free()
	DirAccess.remove_absolute(ProjectSettings.globalize_path("user://harvest-main-menu-test-town.json"))
	await process_frame
	print("MAIN MENU RESULT: %s failures" % failures)
	quit(1 if failures else 0)
