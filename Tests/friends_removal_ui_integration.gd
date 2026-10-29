extends "res://Tests/friends_save_continue_integration.gd"
var ui: ValleyClientUI
var authority: Node3D
var person: Dictionary

func button(title: String) -> Button:
	for item: Node in ui.actions_body.find_children("*", "Button", true, false):
		if item.text == title and item.is_visible_in_tree(): return item
	return null

func click(point: Vector2) -> void:
	var motion := InputEventMouseMotion.new(); motion.position = point; root.push_input(motion)
	await process_frame
	for pressed: bool in [true, false]:
		var event := InputEventMouseButton.new(); event.position = point; event.button_index = MOUSE_BUTTON_LEFT; event.pressed = pressed
		root.push_input(event); await process_frame

func sync_world() -> void:
	var expected: Array = person.position.duplicate()
	var before: int = ui.network.received_snapshots
	ui.local_server.publish_world(code)
	ui.local_server.publish_players(code)
	for attempt in range(300):
		await create_timer(0.02).timeout
		var visible_person: Dictionary = ui.network.latest.get("players", {}).get(str(ui.network.multiplayer.get_unique_id()), {})
		var position: Array = visible_person.get("position", [])
		if ui.network.received_snapshots > before and position.size() == 2 and Vector2(float(position[0]), float(position[1])).distance_to(Vector2(float(expected[0]), float(expected[1]))) < 0.1: break


func aim(cell: Vector2i) -> Vector2:
	var item: Building = ui.world.get_node("GridManager").get_building(cell)
	var point := item.global_position
	var camera: Camera3D = ui.world.get_node("CameraPivot/MainCamera")
	camera.global_position = point + Vector3(0, 12, 12)
	camera.look_at(point)
	var pointer := camera.unproject_position(point)
	var motion := InputEventMouseMotion.new(); motion.position = pointer; root.push_input(motion)
	await process_frame
	ui.guidance.refresh_target()
	return pointer

func run() -> void:
	root.size = Vector2i(1280, 1000)
	test_port = 24864
	var host := launch(false)
	await wait_join(host)
	code = host.local_room
	if code.is_empty(): check(false, "host starts"); quit(1); return
	ui = host.get_node("ClientUI")
	host.select_profession.rpc_id(1, "farmer")
	for attempt in range(200):
		await create_timer(0.02).timeout
		if ui.session_active(): break
	# Dismiss the new optional host shortcut dialog before testing world clicks.
	for attempt in range(200):
		await create_timer(0.02).timeout
		if button("NOT NOW") != null: break
	check(button("NOT NOW") != null, "host shortcut prompt appears before removal gameplay")
	if button("NOT NOW") != null: button("NOT NOW").pressed.emit()
	await process_frame
	ui.set_process(false)
	ui.set_physics_process(false)
	ui.controller.mouse_look_lock = true
	authority = ui.local_server.rooms[code].world
	person = ui.local_server.rooms[code].players[host.multiplayer.get_unique_id()]
	var save: Node = authority.get_node("SaveManager")
	var bank: Node = authority.get_node("Inventory")
	var cell := Vector2i(14, 22)
	var crop: Building = save.create_building(save.get_building_data("crop"), cell, {})
	save.room_metadata["owners"] = {"14,22": person.identity}
	person.position = [crop.global_position.x, crop.global_position.z + 4]
	person.direction = [0.0, 0.0]
	await sync_world()
	var removal: Node = ui.game_interface.removal
	await click(removal.button.get_global_rect().get_center())
	check(removal.active, "toolbar mouse click enables removal mode")
	var pointer := await aim(cell)
	check(ui.guidance.target_cell == cell and ui.guidance.describe(ui.world.get_node("GridManager").get_building(cell)).action == "remove", "pointing at a crop selects removal instead of harvesting")
	check(ui.guidance.outline.visible and ui.guidance.material.albedo_color.r > 0.8, "selected crop has red outline")
	var money: int = bank.money
	await click(pointer)
	await process_frame
	await process_frame
	check(button("CONFIRM REMOVAL") != null and ui.actions_panel.visible, "crop click opens a clear confirmation panel")
	if "--capture-removal" in OS.get_cmdline_user_args():
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png("user://friends-removal-confirm.png")
	var cancel := button("CANCEL · KEEP ITEM")
	if cancel != null: await click(cancel.get_global_rect().get_center())
	check(authority.get_node("GridManager").get_building(cell) == crop and bank.money == money, "Cancel keeps crop and all money unchanged")
	pointer = await aim(cell)
	await click(pointer)
	await process_frame
	await process_frame
	var confirm := button("CONFIRM REMOVAL")
	if confirm != null: await click(confirm.get_global_rect().get_center())
	for attempt in range(100):
		await create_timer(0.02).timeout
		if authority.get_node("GridManager").get_building(cell) == null: break
	check(authority.get_node("GridManager").get_building(cell) == null and not ui.actions_panel.visible, "Confirm removes the crop through the host and closes its panel")
	var refunded: int = bank.money
	check(refunded == money + int(save.get_building_data("crop").build_cost / 2), "existing half-cost refund reaches shared bank once")
	host.demolish.rpc_id(1, cell, ui.request_id)
	await create_timer(0.08).timeout
	check(bank.money == refunded, "replayed removal does not duplicate refunds")
	var replacement: Building = save.create_building(save.get_building_data("crop"), cell, {})
	save.room_metadata.owners["14,22"] = person.identity
	await sync_world()
	var replica: Building = ui.world.get_node("GridManager").get_building(cell)
	removal.review(replica)
	await process_frame
	var stale_confirm := button("CONFIRM REMOVAL")
	authority.get_node("GridManager").remove_building(cell)
	replacement.queue_free()
	var new_item: Building = save.create_building(save.get_building_data("crop"), cell, {})
	save.room_metadata.owners["14,22"] = person.identity
	if stale_confirm != null: stale_confirm.pressed.emit()
	await create_timer(0.1).timeout
	check(authority.get_node("GridManager").get_building(cell) == new_item and bank.money == refunded, "stale confirmation cannot remove a replacement item")
	host.select_profession.rpc_id(1,"builder")
	await create_timer(0.12).timeout
	var road: Building = authority.get_node("GridManager").get_building(Vector2i(14, 16))
	save.room_metadata.owners["14,16"] = person.identity
	var before: int = bank.money
	ui.request_id += 1
	host.demolish.rpc_id(1, road.grid_position, ui.request_id, str(road.get_instance_id()))
	await create_timer(0.08).timeout
	check(authority.get_node("GridManager").get_building(road.grid_position) == road and bank.money == before, "host rejects removing an essential supporting road")
	person.position = [new_item.global_position.x, new_item.global_position.z + 4]
	host.select_profession.rpc_id(1,"farmer")
	await create_timer(0.12).timeout
	var original_path: String = save.save_path
	save.save_path = "user://missing-removal-save-directory/blocked.json"
	ui.request_id += 1
	host.demolish.rpc_id(1, cell, ui.request_id, str(new_item.get_instance_id()))
	await create_timer(0.1).timeout
	check(authority.get_node("GridManager").get_building(cell) != null and bank.money == before, "save failure restores removed item and refund atomically")
	save.save_path = original_path
	host.select_profession.rpc_id(1,"builder")
	await create_timer(0.12).timeout
	var remote := guest()
	await wait_join(remote)
	# Both test clients share a viewport; keep the guest lobby from intercepting host clicks.
	remote.get_node("ClientUI").root_control.hide()
	var guest_id := "b".repeat(64).sha256_text()
	var guest_person: Dictionary = ui.local_server.rooms[code].players[remote.multiplayer.get_unique_id()]
	var guest_wallet: Dictionary = authority.get_node("ValleyEconomy").data().accounts[guest_id]
	guest_wallet.role = "farmer"
	guest_wallet.inventory = {"wood": 10}
	guest_wallet.money = 70000
	var guest_cell := Vector2i(25, 22)
	var guest_position: Vector3 = authority.get_node("FarmWork").world(guest_cell + Vector2i(0, 1))
	guest_person.position = [guest_position.x, guest_position.z]
	remote.build.rpc_id(1, "crop", guest_cell, 100)
	await create_timer(0.15).timeout
	check(save.room_metadata.owners.get("25,22") == guest_id, "actual guest placement records persistent player ownership")
	var guest_crop: Building = authority.get_node("GridManager").get_building(guest_cell)
	if guest_crop == null:
		print("Placement response: ", remote.get_node("ClientUI").status.text)
		quit(1); return
	person.position = guest_person.position.duplicate()
	ui.request_id += 1
	host.demolish.rpc_id(1, guest_cell, ui.request_id)
	await create_timer(0.1).timeout
	check(authority.get_node("GridManager").get_building(guest_cell) == guest_crop, "Builder cannot remove a Farmer crop")
	var remote_ui: ValleyClientUI = remote.get_node("ClientUI")
	check(remote_ui.game_interface.removal.allowed(), "guest has access to removal mode")
	await sync_world()
	check(not ui.game_interface.removal.describe(ui.world.get_node("GridManager").get_building(guest_cell)).allowed, "host UI blocks an item outside current profession")
	check(save.save_game(), "ownership saves before reconnect")
	var persisted := Library.read_save(save.save_path, code)
	check(persisted.room.owners.get("25,22") == guest_id, "saved world retains guest ownership")
	await stop_guest(remote)
	remote = guest(true)
	await wait_join(remote)
	remote.get_node("ClientUI").root_control.hide()
	guest_person = ui.local_server.rooms[code].players[remote.multiplayer.get_unique_id()]
	guest_person.position = [guest_position.x, guest_position.z]
	check(str(guest_person.identity) == guest_id and save.room_metadata.owners.get("25,22") == guest_id, "reconnecting guest retains ownership through persistent identity")
	remote.demolish.rpc_id(1, guest_cell, 101)
	await create_timer(0.1).timeout
	check(authority.get_node("GridManager").get_building(guest_cell) == null and not save.room_metadata.owners.has("25,22"), "guest removes their own crop and clears ownership atomically")
	var guest_refund: int = bank.money
	remote.demolish.rpc_id(1, guest_cell, 101)
	await create_timer(0.1).timeout
	check(bank.money == guest_refund, "guest replay cannot duplicate a removal refund")
	var shared: Building = authority.get_node("GridManager").get_building(Vector2i(17, 12))
	ui.request_id += 1
	host.demolish.rpc_id(1, shared.grid_position, ui.request_id)
	await create_timer(0.1).timeout
	check(authority.get_node("GridManager").get_building(shared.grid_position) == shared and bank.money == guest_refund, "wrong profession cannot remove shared items")
	before = bank.money
	remote.select_profession.rpc_id(1,"woodcutter")
	await create_timer(0.12).timeout
	var restored_item: Building = authority.get_node("GridManager").get_building(cell)
	guest_person.position = [restored_item.global_position.x, restored_item.global_position.z + 4]
	remote.demolish.rpc_id(1, cell, 102)
	await create_timer(0.1).timeout
	check(authority.get_node("GridManager").get_building(cell) != null and bank.money == before, "Woodcutter cannot remove the host crop without switching to Farmer")
	for entry: Array in [["woodshed", Vector2i(23, 25)], ["mud-road", Vector2i(26, 26)]]:
		var item: Building = save.create_building(save.get_building_data(entry[0]), entry[1], {"legacy_road_exempt": true})
		save.room_metadata.owners["%s,%s" % [item.grid_position.x, item.grid_position.y]] = person.identity
		host.select_profession.rpc_id(1,ValleyPersonalRules.store_role(item.building_data))
		await create_timer(0.12).timeout
		person.position = [item.global_position.x, item.global_position.z + 4]
		await sync_world()
		pointer = await aim(entry[1])
		await click(pointer)
		await process_frame
		await process_frame
		confirm = button("CONFIRM REMOVAL")
		check(confirm != null, "interactive confirmation exists for " + str(entry[0]))
		if confirm != null: await click(confirm.get_global_rect().get_center())
		for attempt in range(100):
			await create_timer(0.02).timeout
			if authority.get_node("GridManager").get_building(entry[1]) == null: break
		check(authority.get_node("GridManager").get_building(entry[1]) == null, "confirmed host removal works for " + str(entry[0]))
	for attempt in range(100):
		await create_timer(0.02).timeout
		var records: Array = remote.latest.get("world", {}).get("buildings", [])
		if not records.any(func(entry: Dictionary): return Vector2i(int(entry.grid_x), int(entry.grid_y)) in [Vector2i(23, 25), Vector2i(26, 26)]) and int(remote.latest.world.valley.vault_money) == int(bank.money): break
	check(not remote.latest.world.buildings.any(func(entry: Dictionary): return Vector2i(int(entry.grid_x), int(entry.grid_y)) in [Vector2i(23, 25), Vector2i(26, 26)]) and int(remote.latest.world.valley.vault_money) == int(bank.money), "connected guest receives removals and updated shared-bank balance")
	await stop_guest(remote)
	var expected_bank: int = bank.money
	var escape := InputEventKey.new(); escape.pressed = true; escape.keycode = KEY_ESCAPE
	check(removal.handle(escape) and not removal.active, "Escape cleanly exits removal mode")
	var key := InputEventKey.new(); key.pressed = true; key.keycode = KEY_R
	check(ui.game_interface.handle(key) and removal.active, "R shortcut enters removal mode through gameplay input")
	var right := InputEventMouseButton.new(); right.pressed = true; right.button_index = MOUSE_BUTTON_RIGHT
	check(ui.game_interface.handle(right) and not removal.active, "right click exits removal mode without another action")
	check(save.save_game(), "remaining world saves after removal checks")
	await stop(host)
	host = launch(true)
	await wait_join(host)
	ui = host.get_node("ClientUI")
	var resumed: Node3D = ui.local_server.rooms[code].world
	check(resumed.get_node("GridManager").get_building(Vector2i(23, 25)) == null and resumed.get_node("GridManager").get_building(Vector2i(26, 26)) == null and int(resumed.get_node("Inventory").money) == expected_bank, "Continue preserves removals and applies no second refund")
	check(resumed.get_node("SaveManager").room_metadata.owners.get("14,22") == str(person.identity), "host ownership survives Continue")
	check(not ui.game_interface.removal.active, "restarting returns to normal interaction mode")
	await stop(host)
	for suffix: String in ["", ".bak", ".bak2", ".tmp"]: DirAccess.remove_absolute(ProjectSettings.globalize_path(Library.ROOT + code + ".json" + suffix))
	for path: String in [guest_history, host_history]:
		for suffix: String in ["", ".bak", ".tmp", ".menu", ".menu.bak", ".menu.tmp"]: DirAccess.remove_absolute(ProjectSettings.globalize_path(path + suffix))
	print("FRIENDS REMOVAL UI RESULT: %d failures" % failures)
	quit(1 if failures else 0)
