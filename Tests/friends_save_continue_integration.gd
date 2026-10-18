extends SceneTree
const Library = preload("res://Scripts/Multiplayer/Client/valley_library.gd")
var failures := 0
var test_port := 24852
var code := "lan-save-test-" + Crypto.new().generate_random_bytes(6).hex_encode()
var token := Crypto.new().generate_random_bytes(32).hex_encode()
var original_solo := ""
var guest_history := "user://friends_valley/guest-rejoin-test-" + code + ".json"
var host_history := guest_history + ".host"
var guest_branch: Node

func guest(continue_latest: bool = false) -> ValleyNetwork:
	guest_branch = Node.new()
	guest_branch.name = "GuestBranch"
	root.add_child(guest_branch)
	var api := SceneMultiplayer.new()
	api.root_path = guest_branch.get_path()
	set_multiplayer(api, guest_branch.get_path())
	var remote: ValleyNetwork = load("res://Scenes/Multiplayer/FriendsValley.tscn").instantiate()
	remote.name = "Valley"
	remote.identity_token = "b".repeat(64)
	guest_branch.add_child(remote)
	var ui: ValleyClientUI = remote.get_node("ClientUI")
	ui.joined_history_path = guest_history
	ui.host_port = test_port
	ui.nickname.text = "Guest"
	if continue_latest:
		ui.show_library("Continue Village")
	elif not Library.shortcuts(guest_history).is_empty():
		ui.show_library("Previously Joined Villages")
		var join: Button = ui.library_body.get_child(1).get_child(1)
		join.pressed.emit()
	else:
		ui.address.text = "127.0.0.1"
		ui.room_code.text = code
		ui.connect_room(false)
	return remote

func stop_guest(remote: ValleyNetwork) -> void:
	remote.close()
	set_multiplayer(null, guest_branch.get_path())
	guest_branch.queue_free()
	await create_timer(0.2).timeout

func check(ok: bool, message: String) -> void:
	print(("PASS: " if ok else "FAIL: ") + message)
	if not ok: failures += 1

func _initialize() -> void: run.call_deferred()

func wait_join(client: ValleyNetwork) -> void:
	for attempt in range(300):
		await create_timer(0.02).timeout
		if not client.local_room.is_empty() and client.received_snapshots > 0: return

func launch(resume: bool, title: String = "Test Golden Fields") -> ValleyNetwork:
	var client: ValleyNetwork = load("res://Scenes/Multiplayer/FriendsValley.tscn").instantiate()
	client.identity_token = token
	root.add_child(client)
	var ui: ValleyClientUI = client.get_node("ClientUI")
	ui.joined_history_path = host_history
	ui.host_port = test_port
	ui.village_title.text = title
	ui.room_code.text = code if resume else ""
	# New creation uses a generated room code; continuation explicitly selects a save.
	if resume:
		ui.show_library("Continue Village")
	else: ui.start_lan_host()
	return client

func stop(client: ValleyNetwork) -> void:
	client.close()
	client.get_node("ClientUI").stop_local_test()
	client.queue_free()
	await process_frame
	await process_frame

func run() -> void:
	if FileAccess.file_exists("user://savegame.json"): original_solo = FileAccess.get_file_as_string("user://savegame.json")
	root.size = Vector2i(1280, 900)
	var menu: ValleyNetwork = load("res://Scenes/Multiplayer/FriendsValley.tscn").instantiate()
	root.add_child(menu)
	var menu_ui: ValleyClientUI = menu.get_node("ClientUI")
	for title: String in ["Create New Village", "Join Village", "Continue Village", "Previously Joined Villages", "Create New Village"]:
		menu_ui.show_library(title)
		await process_frame
		check(menu_ui.lobby_form.visible == (title in ["Create New Village", "Join Village"]), "menu navigation: " + title)
	if "--capture-menu" in OS.get_cmdline_user_args():
		menu_ui.lobby_form.hide()
		await process_frame
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png("user://friends-save-menu-test.png")
	menu.queue_free()
	await process_frame
	var client := launch(false)
	await wait_join(client)
	check(not client.local_room.is_empty(), "create and host a named village")
	if client.local_room.is_empty(): quit(1); return
	code = client.local_room
	var ui: ValleyClientUI = client.get_node("ClientUI")
	var authoritative: Node3D = ui.local_server.rooms[code].world
	var save: Node = authoritative.get_node("SaveManager")
	var economy: Node = authoritative.get_node("ValleyEconomy")
	var identity := token.sha256_text()
	var account: Dictionary = economy.data().accounts[identity]
	account.money = 61234
	account.inventory["wood"] = 37
	account.role = "woodcutter"
	authoritative.get_node("Inventory").money = 54321
	var person: Dictionary = ui.local_server.rooms[code].players[client.multiplayer.get_unique_id()]
	person.position[0] += 0.25
	await create_timer(0.04).timeout
	var saved_position: Array = account.position.duplicate()
	check(save.save_game(), "save personal inventory, profession and both balances")
	save.checkpoint_remaining = 0.01
	await create_timer(0.04).timeout
	check(float(Library.read_save(save.save_path, code).room.get("saved_at", 0)) > 0 and save.checkpoint_remaining > 0.01, "automatic checkpoint saves without menu interaction")
	var count: int = save.capture_state().buildings.size()
	check(save.save_game() and FileAccess.file_exists(save.save_path + ".bak2"), "rotate two backup generations")
	check(not Library.hosted().any(func(entry: Dictionary): return entry.code == code), "automated fixtures stay out of the player Continue menu")
	check(Library.hosted(true).any(func(entry: Dictionary): return entry.code == code and entry.name == "Test Golden Fields"), "named village appears in Continue library")
	await stop(client)
	client = launch(true)
	await wait_join(client)
	ui = client.get_node("ClientUI")
	check(client.local_room == code, "close and reopen the selected village without making another save")
	authoritative = ui.local_server.rooms[code].world
	save = authoritative.get_node("SaveManager")
	account = authoritative.get_node("ValleyEconomy").data().accounts[identity]
	check(int(account.money) == 61234 and int(account.inventory.get("wood", 0)) == 37 and account.role == "woodcutter", "persistent identity restores character with no new starting grant")
	check(absf(float(account.position[0]) - float(saved_position[0])) < 0.05 and absf(float(account.position[1]) - float(saved_position[1])) < 0.05, "reconnect restores the saved player position")
	check(authoritative.get_node("Inventory").money == 54321 and save.capture_state().buildings.size() == count, "bank and buildings restore without duplication")
	var remote := guest()
	await wait_join(remote)
	check(remote.local_room == code, "a separate guest joins the resumed host")
	var guest_ui: ValleyClientUI = remote.get_node("ClientUI")
	check(Library.latest_session(guest_history).get("code") == code and Library.shortcuts(guest_history).is_empty(), "guest Continue is remembered independently of optional shortcuts")
	check(Library.save_shortcut(Library.latest_session(guest_history), guest_history).is_empty(), "explicitly save a confirmed guest shortcut")
	guest_ui.game_interface.close_menu()
	var guest_id := "b".repeat(64).sha256_text()
	var guest_account: Dictionary = authoritative.get_node("ValleyEconomy").data().accounts[guest_id]
	guest_account.money = 23456
	guest_account.inventory["wheat"] = 19
	await stop_guest(remote)
	remote = guest()
	await wait_join(remote)
	guest_account = authoritative.get_node("ValleyEconomy").data().accounts[guest_id]
	check(remote.local_room == code and int(guest_account.money) == 23456 and int(guest_account.inventory.wheat) == 19, "one-click Previously Joined rejoin restores the same account without duplicate money or items")
	var removed_ui: ValleyClientUI = remote.get_node("ClientUI")
	var world_before_remove := FileAccess.get_file_as_string(save.save_path)
	check(Library.remove_shortcut(code, guest_history) and FileAccess.get_file_as_string(save.save_path) == world_before_remove, "removing shortcut never writes or deletes the world save")
	await stop_guest(remote)
	remote = guest()
	await wait_join(remote)
	guest_account = authoritative.get_node("ValleyEconomy").data().accounts[guest_id]
	removed_ui = remote.get_node("ClientUI")
	await process_frame
	check(remote.local_room == code and int(guest_account.money) == 23456 and int(guest_account.inventory.wheat) == 19, "manual rejoin after removal restores inventory and money")
	check(Library.shortcuts(guest_history).is_empty() and removed_ui.pending_shortcut.get("code") == code, "removed shortcut is offered for saving again without automatically adding it")
	check(Library.save_shortcut(removed_ui.pending_shortcut, guest_history).is_empty(), "save shortcut again after manual rejoin")
	await stop_guest(remote)
	remote = guest(true)
	await wait_join(remote)
	guest_account = authoritative.get_node("ValleyEconomy").data().accounts[guest_id]
	check(remote.local_room == code and int(guest_account.money) == 23456 and int(guest_account.inventory.wheat) == 19, "fresh guest UI Continue restores latest village and saved account in one click")
	await stop_guest(remote)
	var original_path: String = save.save_path
	save.save_path = "user://missing-save-test-directory/blocked.json"
	ui._notification(Node.NOTIFICATION_WM_CLOSE_REQUEST)
	check(ui.gameplay_settings.opened() and ui.gameplay_settings.hint.text.contains("Could not save village"), "failed save-on-exit keeps the host open with visible feedback")
	save.save_path = original_path
	ui.gameplay_settings.close()
	var history_path := "user://friends_valley/save-test-history.json"
	var entry := {"code": code, "name": "Golden Fields", "address": "127.0.0.1", "port": test_port}
	check(Library.remember(entry, history_path) and Library.remember(entry, history_path) and Library.history(history_path).size() == 1, "joined connections persist and repeated joining does not duplicate the listing")
	for suffix: String in ["", ".bak", ".tmp"]: DirAccess.remove_absolute(ProjectSettings.globalize_path(history_path + suffix))
	check(save.save_game(), "checkpoint before recovery test")
	await stop(client)
	var second := launch(false, "Test Silver Fields")
	await wait_join(second)
	var second_code := second.local_room
	check(not second_code.is_empty() and second_code != code and Library.hosted(true).any(func(entry: Dictionary): return entry.code == code) and Library.hosted(true).any(func(entry: Dictionary): return entry.code == second_code and entry.name == "Test Silver Fields"), "multiple named villages remain independently available in Continue")
	await stop(second)
	for suffix: String in ["", ".bak", ".bak2", ".tmp"]: DirAccess.remove_absolute(ProjectSettings.globalize_path(Library.ROOT + second_code + ".json" + suffix))
	var path := Library.ROOT + code + ".json"
	var file := FileAccess.open(path, FileAccess.WRITE)
	file.store_string("interrupted write fixture"); file.close()
	Library.record_play({"mode": "host", "code": code, "port": test_port}, host_history)
	client = launch(true)
	await wait_join(client)
	check(client.local_room == code, "recover corrupt primary from backup when reopening")
	ui = client.get_node("ClientUI")
	account = ui.local_server.rooms[code].world.get_node("ValleyEconomy").data().accounts[identity]
	check(int(account.money) == 61234 and int(account.inventory.wood) == 37, "backup recovery preserves personal progress")
	await stop(client)
	var offline := ValleyNetwork.new()
	offline.identity_token = token
	root.add_child(offline)
	var offline_messages: Array[String] = []
	offline.connection_status.connect(func(message: String): offline_messages.append(message))
	offline.connect_to_server("127.0.0.1", test_port, "Guest", code, false, 6)
	offline.connection_deadline = Time.get_ticks_msec() - 1
	await process_frame
	await process_frame
	check(offline.local_room.is_empty() and offline_messages.any(func(message: String): return message.contains("Host unavailable")), "offline host times out gracefully without creating a village")
	offline.close(); offline.queue_free()
	check(not FileAccess.file_exists("user://savegame.json") or FileAccess.get_file_as_string("user://savegame.json") == original_solo, "Friends create, continue and recovery leave Solo save unchanged")
	for suffix: String in ["", ".bak", ".bak2", ".tmp"]: DirAccess.remove_absolute(ProjectSettings.globalize_path(path + suffix))
	for suffix: String in ["", ".bak", ".tmp", ".menu", ".menu.bak", ".menu.tmp"]: DirAccess.remove_absolute(ProjectSettings.globalize_path(guest_history + suffix))
	await process_frame
	await process_frame
	for suffix: String in ["", ".bak", ".tmp", ".menu", ".menu.bak", ".menu.tmp"]: DirAccess.remove_absolute(ProjectSettings.globalize_path(host_history + suffix))
	print("FRIENDS SAVE CONTINUE RESULT: %d failures" % failures)
	quit(1 if failures else 0)
