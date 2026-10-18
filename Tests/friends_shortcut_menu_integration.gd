extends "res://Tests/friends_lobby_input_integration.gd"

func capture(name: String) -> void:
	if not "--capture-shortcuts" in OS.get_cmdline_user_args(): return
	await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("user://friends-" + name + ".png")

func run() -> void:
	root.size = Vector2i(1280, 1000)
	var client: ValleyNetwork = load("res://Scenes/Multiplayer/FriendsValley.tscn").instantiate()
	root.add_child(client)
	var ui: ValleyClientUI = client.get_node("ClientUI")
	await process_frame
	await process_frame
	var titles: Array[String] = []
	for child: Node in ui.lobby_form.get_parent().get_children():
		if child is Button: titles.append(child.text)
	check(titles == ["CREATE NEW VILLAGE", "CONTINUE VILLAGE", "JOIN VILLAGE", "PREVIOUSLY JOINED VILLAGES", "BACK TO WORLD SELECTION"], "exactly five ordered main menu options")
	check(ui.continue_button.disabled, "Continue disabled with no previous village")
	await capture("clean-menu")
	for index in range(6):
		ui.Library.save_shortcut({"code": "menu-test-" + str(index), "name": "Friends' Valley " + str(index + 1), "address": "127.0.0.1", "port": 24859, "joined_at": index}, ui.joined_history_path)
	ui.show_library("Previously Joined Villages")
	await process_frame
	await process_frame
	check(ui.library_body.get_child_count() == 7, "six rows with names, Join and Remove")
	await capture("saved-shortcuts")
	var row: HBoxContainer = ui.library_body.get_child(1)
	var removed: String = ui.Library.shortcuts(ui.joined_history_path)[0].code
	await click(row.get_child(2))
	var dialog: ConfirmationDialog
	for child: Node in ui.root_control.get_children():
		if child is ConfirmationDialog: dialog = child
	check(dialog != null and dialog.visible and ui.Library.shortcuts(ui.joined_history_path).size() == 6, "Remove click asks confirmation before changing shortcuts")
	if dialog != null: dialog.confirmed.emit()
	await process_frame
	await process_frame
	check(ui.Library.shortcuts(ui.joined_history_path).size() == 5 and not ui.Library.shortcuts(ui.joined_history_path).any(func(entry: Dictionary): return entry.code == removed), "confirmation removes exactly the selected shortcut")
	var previous := {"code": "offline-menu", "name": "Offline Friends", "address": "127.0.0.1", "port": 24859, "nickname": "Guest"}
	ui.Library.record_play(previous, ui.joined_history_path)
	ui.continue_button.disabled = false
	ui.show_library("Continue Village")
	check(not ui.lobby_form.visible and ui.library_body.get_child_count() == 0 and client.connection_address == "127.0.0.1", "guest Continue reconnects immediately without a form or list")
	client.connection_deadline = Time.get_ticks_msec() - 1
	await process_frame
	await process_frame
	check(ui.status.text.contains("Host unavailable") and ui.Library.latest_session(ui.joined_history_path).code == previous.code, "offline host gives friendly feedback and preserves Continue")
	client.close()
	client.queue_free()
	await process_frame
	print("FRIENDS SHORTCUT MENU RESULT: %d failures" % failures)
	quit(1 if failures else 0)
