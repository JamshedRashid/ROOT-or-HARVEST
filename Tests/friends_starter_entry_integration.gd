extends "res://Tests/friends_save_continue_integration.gd"
const Starter = preload("res://Scripts/Multiplayer/valley_starter.gd")
const Storage = preload("res://Scripts/Multiplayer/valley_storage.gd")

func click_entry(button: Button) -> void:
	var point := button.get_global_rect().get_center()
	var motion := InputEventMouseMotion.new()
	motion.position = point
	root.push_input(motion)
	await process_frame
	for pressed: bool in [true, false]:
		var event := InputEventMouseButton.new()
		event.position = point
		event.button_index = MOUSE_BUTTON_LEFT
		event.pressed = pressed
		root.push_input(event)
		await process_frame

func run() -> void:
	root.size = Vector2i(1280, 1000)
	if "--capture-entry" in OS.get_cmdline_user_args(): test_port = 24861
	var client := launch(false)
	await wait_join(client)
	code = client.local_room
	check(not code.is_empty(), "new personal village starts")
	if code.is_empty(): quit(1); return
	var ui: ValleyClientUI = client.get_node("ClientUI")
	var room: Dictionary = ui.local_server.rooms[code]
	var world: Node3D = room.world
	var save: Node = world.get_node("SaveManager")
	var economy: Node = world.get_node("ValleyEconomy")
	var identity := token.sha256_text()
	check(ui.entry_gate.blocked and ui.entry_gate.panel.visible and not ui.world.visible and not ui.session_active(), "profession selection appears before entering the world")
	await create_timer(0.15).timeout
	check(ui.entry_gate.panel.get_global_rect().position.y >= 0 and ui.entry_gate.panel.get_global_rect().end.y <= root.size.y and not ui.game_interface.quick.visible, "profession chooser fits the screen with gameplay HUD hidden")
	if "--capture-entry" in OS.get_cmdline_user_args():
		await process_frame
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png("user://friends-profession-entry.png")
	for entry: Array in Starter.STARTERS:
		var matches: Array = world.get_node("GridManager").occupied_positions.values().filter(func(item: Building): return item.get_building_type() == entry[0])
		check(matches.map(func(item: Building): return item.get_instance_id()).reduce(func(ids: Dictionary, id: int): ids[id] = true; return ids, {}).size() == 1 and matches[0].is_operational() and matches[0].road_access_active(), "one completed, road-accessible starter " + str(entry[0]))
	var count: int = save.capture_state().buildings.size()
	check(Starter.ensure(world) and save.capture_state().buildings.size() == count, "starter migration is idempotent")
	for item: Node in world.get_children():
		if item is FarmerHome: check(not is_instance_valid(item.worker), "no automatic NPC at " + item.get_building_type())
	await click_entry(ui.entry_gate.panel.get_child(0).get_child(2))
	for attempt in range(200):
		await create_timer(0.02).timeout
		if not ui.entry_gate.blocked: break
	check(not ui.entry_gate.blocked and ui.session_active() and ui.world.visible, "confirmed profession opens gameplay")
	var person: Dictionary = room.players[client.multiplayer.get_unique_id()]
	var home: Building
	for item: Building in world.get_node("GridManager").occupied_positions.values():
		if item.get_building_type() == "farmer_home": home = item
	var point: Vector3 = world.get_node("FarmWork").world(home.door_cell())
	check(Vector2(float(person.position[0]), float(person.position[1])).distance_to(Vector2(point.x, point.z)) < 5.0, "Farmer starts at the Farmer home doorway")
	var remote := guest()
	await wait_join(remote)
	var guest_ui: ValleyClientUI = remote.get_node("ClientUI")
	check(guest_ui.entry_gate.blocked, "joining player chooses an independent profession")
	remote.select_profession.rpc_id(1, "woodcutter")
	for attempt in range(200):
		await create_timer(0.02).timeout
		if not guest_ui.entry_gate.blocked: break
	var guest_person: Dictionary = room.players[remote.multiplayer.get_unique_id()]
	var tree: Building
	var shed: Building
	for item: Building in world.get_node("GridManager").occupied_positions.values():
		if item is WoodTree and tree == null: tree = item
		if item.get_building_type() == "woodshed": shed = item
	guest_person.position = [tree.global_position.x, tree.global_position.z]
	var gathered := ValleyPersonalRules.gather(world, guest_person, tree.grid_position)
	var guest_account: Dictionary = economy.data().accounts[guest_person.identity]
	check(int(guest_account.inventory.get("wood", 0)) > 0, "Woodcutter can harvest starter trees without an NPC reservation: " + gathered)
	guest_person.position = [shed.global_position.x, shed.global_position.z]
	check(Storage.transfer(world, guest_person, shed.grid_position, "woodshed", "store_selected", "wood", 1).begins_with("Stored"), "Woodcutter can immediately share harvested wood through starter shed")
	client.select_profession.rpc_id(1, "builder")
	await create_timer(0.1).timeout
	person.position = [shed.global_position.x, shed.global_position.z]
	check(Storage.transfer(world, person, shed.grid_position, "woodshed", "take_selected", "wood", 1).begins_with("Taken"), "Builder can take shared wood immediately")
	var work: FarmWork = world.get_node("FarmWork")
	var road_cell: Vector2i = save.find_space(Vector2i(14, 10), Vector2i.ONE)
	var near := work.world(road_cell + Vector2i.DOWN)
	person.position = [near.x, near.z]
	check(ValleyPersonalRules.build(world, person, "mud-road", road_cell).begins_with("Placed"), "Builder can start a road with the supplied hut and shared wood")
	await stop_guest(remote)
	var account: Dictionary = economy.data().accounts[identity]
	account.money = 54321
	person.position = [near.x, near.z]
	check(save.save_game(), "save chosen profession and progress")
	await stop(client)
	client = launch(true)
	await wait_join(client)
	ui = client.get_node("ClientUI")
	check(not ui.entry_gate.blocked and ui.game_interface.own().role == "builder" and int(ui.game_interface.own().money) == 54321, "Continue retains profession and balance without a fresh grant or forced selection")
	check(ui.local_server.rooms[code].world.get_node("GridManager").get_building(road_cell) != null, "placed road survives reopening")
	await stop(client)
	for suffix: String in ["", ".bak", ".bak2", ".tmp"]: DirAccess.remove_absolute(ProjectSettings.globalize_path(Library.ROOT + code + ".json" + suffix))
	for path: String in [guest_history, host_history]:
		for suffix: String in ["", ".bak", ".tmp", ".menu", ".menu.bak", ".menu.tmp"]: DirAccess.remove_absolute(ProjectSettings.globalize_path(path + suffix))
	print("FRIENDS STARTER ENTRY RESULT: %d failures" % failures)
	quit(1 if failures else 0)
