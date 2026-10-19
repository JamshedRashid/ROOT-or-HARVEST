extends "res://Tests/friends_save_continue_integration.gd"

func find_button(parent: Node, title: String) -> Button:
	for child: Node in parent.find_children("*", "Button", true, false):
		if child.text == title: return child
	return null

func run() -> void:
	root.size = Vector2i(1280, 1000)
	var host := launch(false)
	await wait_join(host)
	code = host.local_room
	check(not code.is_empty(), "host available for shortcut offer test")
	if code.is_empty(): quit(1); return
	var host_ui: ValleyClientUI = host.get_node("ClientUI")
	host.select_profession.rpc_id(1, "builder")
	for attempt in range(200):
		await create_timer(0.02).timeout
		if not host_ui.entry_gate.blocked: break
	await process_frame
	check(host_ui.game_interface.menu == "Save village shortcut", "host receives the same optional shortcut offer after profession selection")
	var host_save := find_button(host_ui.actions_body, "SAVE SHORTCUT")
	if host_save != null: host_save.pressed.emit()
	check(Library.shortcuts(host_history).size() == 1 and Library.shortcuts(host_history)[0].mode == "host", "host shortcut is persisted with host mode")
	check(Library.record_play(Library.latest_session(host_history), host_history) and Library.shortcuts(host_history).size() == 1, "replaying host updates its shortcut without duplicates")
	check(Library.remove_shortcut(code, host_history) and Library.shortcuts(host_history).is_empty() and not Library.read_save(Library.ROOT + code + ".json", code).is_empty(), "removing host shortcut preserves saved world and Continue")
	for index in range(6):
		Library.save_shortcut({"code": "offer-test-" + str(index), "name": "Saved Friends " + str(index + 1), "address": "127.0.0.1", "port": 24852, "joined_at": index}, guest_history)
	var remote := guest()
	var ui: ValleyClientUI = remote.get_node("ClientUI")
	ui.room_code.text = code
	ui.address.text = "127.0.0.1"
	ui.connect_room(false)
	await wait_join(remote)
	remote.select_profession.rpc_id(1, "woodcutter")
	for attempt in range(200):
		await create_timer(0.02).timeout
		if not ui.entry_gate.blocked: break
	await process_frame
	check(ui.game_interface.menu == "Save village shortcut", "successful manual join opens optional save prompt")
	var save_button := find_button(ui.actions_body, "SAVE SHORTCUT")
	check(save_button != null and save_button.disabled and Library.shortcuts(guest_history).size() == 6, "full slots disable Save without evicting another village")
	var message_found := false
	for child: Node in ui.actions_body.find_children("*", "Label", true, false):
		if child.text == Library.FULL_MESSAGE: message_found = true
	check(message_found, "full shortcut prompt displays the exact six-village message")
	if "--capture-offer" in OS.get_cmdline_user_args():
		await process_frame
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png("user://friends-full-shortcut-offer.png")
	var remove := find_button(ui.actions_body, "REMOVE Saved Friends 3")
	check(remove != null, "player can choose which of the six shortcuts to remove")
	if remove != null: remove.pressed.emit()
	var dialog: ConfirmationDialog
	for child: Node in ui.root_control.get_children():
		if child is ConfirmationDialog: dialog = child
	if dialog != null: dialog.canceled.emit()
	await process_frame
	check(Library.shortcuts(guest_history).size() == 6, "cancelling removal leaves every shortcut intact")
	remove.pressed.emit()
	for child: Node in ui.root_control.get_children():
		if child is ConfirmationDialog: dialog = child
	if dialog != null: dialog.confirmed.emit()
	await process_frame
	save_button = find_button(ui.actions_body, "SAVE SHORTCUT")
	check(save_button != null and not save_button.disabled and Library.shortcuts(guest_history).size() == 5, "selected removal frees one slot and enables saving the new village")
	if save_button != null: save_button.pressed.emit()
	check(Library.shortcuts(guest_history).size() == 6 and Library.shortcuts(guest_history).any(func(entry: Dictionary): return entry.code == code) and not Library.shortcuts(guest_history).any(func(entry: Dictionary): return entry.code == "offer-test-2"), "Save replaces only the explicitly removed shortcut")
	check(ui.game_interface.menu.is_empty() and not ui.actions_panel.visible, "saving closes all prompt controls and returns to gameplay")
	await stop_guest(remote)
	check(Library.save_shortcut(Library.latest_session(host_history), host_history).is_empty(), "host can explicitly restore a removed shortcut")
	await stop(host)
	host = launch(true)
	await wait_join(host)
	host_ui = host.get_node("ClientUI")
	check(host.local_room == code and host_ui.lan_hosting and Library.shortcuts(host_history).size() == 1, "saved host village reopens with its existing shortcut")
	check(host_ui.game_interface.menu != "Save village shortcut", "saved host shortcut is not offered again on Continue")
	await stop(host)
	host = load("res://Scenes/Multiplayer/FriendsValley.tscn").instantiate()
	host.identity_token = token
	root.add_child(host)
	host_ui = host.get_node("ClientUI")
	host_ui.joined_history_path = host_history
	host_ui.show_library("Previously Joined Villages")
	var reopen := find_button(host_ui.library_body, "JOIN")
	check(reopen != null, "saved host shortcut is visible in quick-join list after restart")
	if reopen != null: reopen.pressed.emit()
	await wait_join(host)
	check(host.local_room == code and host_ui.lan_hosting, "host shortcut JOIN reopens the original village as host")
	await stop(host)
	for suffix: String in ["", ".bak", ".bak2", ".tmp"]: DirAccess.remove_absolute(ProjectSettings.globalize_path(Library.ROOT + code + ".json" + suffix))
	for path: String in [guest_history, host_history]:
		for suffix: String in ["", ".bak", ".tmp", ".menu", ".menu.bak", ".menu.tmp"]: DirAccess.remove_absolute(ProjectSettings.globalize_path(path + suffix))
	print("FRIENDS SHORTCUT OFFER RESULT: %d failures" % failures)
	quit(1 if failures else 0)
