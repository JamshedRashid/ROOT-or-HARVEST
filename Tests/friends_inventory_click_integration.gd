extends "res://Tests/friends_lobby_input_integration.gd"

func run() -> void:
	root.size = Vector2i(1280, 1000)
	var host: ValleyNetwork = load("res://Scenes/Multiplayer/FriendsValley.tscn").instantiate()
	root.add_child(host)
	var ui: ValleyClientUI = host.get_node("ClientUI")
	ui.host_port = 24842
	ui.start_lan_host()
	for attempt in range(250):
		await create_timer(0.02).timeout
		if ui.world != null and host.received_snapshots > 0: break
	check(ui.world != null, "Isolated host joins")
	if ui.world == null: host.close(); ui.stop_local_test(); quit(1); return
	host.select_profession.rpc_id(1, "farmer")
	await create_timer(0.2).timeout
	var interface: Node = ui.game_interface
	for index in range(9):
		await click(interface.bar.get_child(index))
		await process_frame
		check(interface.bar.get_child_count() == 9, "Clicking hotbar slot %s keeps exactly nine slots" % (index + 1))
	ui.camera_mode = 1
	ui.controller.cursor_released = false
	interface.open_menu("Backpack")
	await process_frame
	Input.warp_mouse(Vector2(150,180))
	await create_timer(0.15).timeout
	var cursor_before := root.get_mouse_position()
	interface.open_menu("Backpack")
	interface.open_menu("Settings")
	interface.open_menu("Backpack")
	await create_timer(0.15).timeout
	print("CURSOR before=",cursor_before," after=",root.get_mouse_position()," mode=",Input.mouse_mode)
	check(Input.mouse_mode == Input.MOUSE_MODE_VISIBLE and root.get_mouse_position().distance_to(cursor_before)<40, "Menu refresh and settings transitions preserve the unlocked cursor position")


	for index in [0, 8, 9, 35]:
		await create_timer(0.12).timeout
		await process_frame
		var chosen: Control
		for node: Node in ui.actions_body.find_children("*", "Button", true, false):
			if node.get_script() != null and node.get_script().resource_path.ends_with("valley_inventory_slot.gd") and node.slot_index == index: chosen = node
		check(chosen != null, "Backpack slot %s exists" % index)
		if chosen != null: await click(chosen)
		await process_frame
		check(ui.actions_panel.visible, "Backpack remains open after clicking slot %s" % index)
	# Execute the actual drop callback while the source slot is still alive.
	for node: Node in ui.actions_body.find_children("*", "Button", true, false):
		if node.get_script() != null and node.get_script().resource_path.ends_with("valley_inventory_slot.gd") and node.slot_index == 9:
			node._drop_data(Vector2.ZERO, {"slot": 0, "source": interface.get_instance_id()})
			break
	await create_timer(0.2).timeout
	check(interface.bar.get_child_count() == 9 and ui.actions_panel.visible, "Drag/drop rebuild is safe")
	check(Input.mouse_mode == Input.MOUSE_MODE_VISIBLE, "Slot clicks and drag/drop keep the cursor unlocked")
	interface.close_menu()
	var room: Dictionary = ui.local_server.rooms[host.local_room]
	var identity: String = host.identity_token.sha256_text()
	var wallet: Dictionary = room.world.get_node("ValleyEconomy").data().accounts[identity]
	var save: Node = room.world.get_node("SaveManager")
	var crop: BuildingData = save.get_building_data("crop")
	check(ValleyPersonalRules.purchase_problem(crop, wallet).contains("wood"), "Missing wood is stated explicitly")
	var placement: Node = ui.world.get_node("BuildingPlacement")
	placement.select_building(crop)
	ui.update_carry_preview()
	check(not placement.current_position_is_valid, "Missing personal materials cannot show a green preview")
	var previous_request := ui.request_id
	placement.current_position_is_valid = true
	ui.confirm_carry()
	check(ui.request_id == previous_request and placement.placement_mode_active, "Missing materials keep preview without sending a purchase")
	wallet.inventory["wood"] = 1
	ui.local_server.publish_world(host.local_room)
	await create_timer(0.15).timeout
	check(ValleyPersonalRules.purchase_problem(crop, interface.own()).is_empty(), "Personal wood and wallet satisfy the quote")
	var money_before: int = wallet.money
	ui.selected_cell = Vector2i(14, 18)
	placement.current_position_is_valid = true
	ui.confirm_carry()
	await create_timer(0.2).timeout
	check(room.world.get_node("GridManager").get_building(Vector2i(14, 18)) != null, "Crop can be placed once the displayed materials are available")
	check(wallet.money == money_before - crop.build_cost and wallet.inventory.wood == 0, "Crop charges the personal wallet and wood exactly once")
	host.close()
	ui.stop_local_test()
	host.queue_free()
	await process_frame
	print("INVENTORY CLICK RESULT: %s failures" % failures)
	quit(1 if failures else 0)
