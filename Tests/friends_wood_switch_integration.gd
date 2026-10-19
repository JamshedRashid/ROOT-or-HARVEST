extends "res://Tests/friends_lobby_input_integration.gd"

func key(code: Key) -> void:
	for pressed: bool in [true, false]:
		var event := InputEventKey.new()
		event.keycode = code
		event.pressed = pressed
		root.push_input(event)
		await process_frame
	await create_timer(0.12).timeout

func run() -> void:
	var host: ValleyNetwork = load("res://Scenes/Multiplayer/FriendsValley.tscn").instantiate()
	root.add_child(host)
	var ui: ValleyClientUI = host.get_node("ClientUI")
	ui.host_port = 24843
	ui.start_lan_host()
	for attempt in range(250):
		await create_timer(0.02).timeout
		if ui.world != null and host.received_snapshots > 0: break
	if ui.world == null: host.close(); ui.stop_local_test(); quit(1); return
	host.select_profession.rpc_id(1, "woodcutter")
	await create_timer(0.15).timeout
	# Equipment keys apply after dismissing the optional host shortcut menu.
	var dismissed := false
	for attempt in range(200):
		await create_timer(0.02).timeout
		for child: Node in ui.actions_body.find_children("*", "Button", true, false):
			if child.text == "NOT NOW":
				child.pressed.emit()
				dismissed = true
				break
		if dismissed: break
	check(dismissed, "dismiss host shortcut offer before testing hotbar input")
	await process_frame
	var room: Dictionary = ui.local_server.rooms[host.local_room]
	var save: Node = room.world.get_node("SaveManager")
	var tree: WoodTree = save.create_building(save.get_building_data("rain_tree"), Vector2i(13, 18), {})
	tree.growth_progress = 1
	var point: Vector3 = room.world.get_node("FarmWork").world(Vector2i(13, 17))
	room.players[host.multiplayer.get_unique_id()].position = [point.x, point.z]
	host.request_gather.rpc_id(1, tree.grid_position, 1)
	await create_timer(0.2).timeout
	var wallet: Dictionary = room.world.get_node("ValleyEconomy").data().accounts[host.identity_token.sha256_text()]
	var count: int = wallet.inventory.get("wood", 0)
	check(count > 0, "Collect actual wood from a mature tree")
	check(ui.game_interface.bindings[0].id == "tool:axe" and ui.game_interface.bindings[1].id == "wood", "Axe and collected wood occupy slots 1 and 2")
	for camera_mode in [0, 1]:
		ui.camera_mode = camera_mode
		for repeat in range(3):
			await key(KEY_2)
			check(wallet.equipped == "wood", "Key 2 equips wood")
			await key(KEY_1)
			check(wallet.equipped == "tool:axe", "Key 1 equips the axe")
			var avatar: Node = ui.actors[str(host.multiplayer.get_unique_id())]
			check(not avatar.has_meta("equipped_resource"), "Switching back to tool clears the resource reference")
	check(wallet.inventory.wood == count, "Equipment switching does not consume or duplicate wood")
	host.close()
	ui.stop_local_test()
	host.queue_free()
	await process_frame
	print("WOOD SWITCH RESULT: %s failures" % failures)
	quit(1 if failures else 0)
