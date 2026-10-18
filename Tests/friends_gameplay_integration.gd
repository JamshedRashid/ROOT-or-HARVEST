extends SceneTree
const Motion = preload("res://Scripts/Multiplayer/valley_motion.gd")
var failures := 0
var branches: Array[Node] = []

func check(value: bool, message: String) -> void:
	print(("PASS: " if value else "FAIL: ") + message)
	if not value: failures += 1
func _initialize() -> void: run.call_deferred()
func wait_join(client: ValleyNetwork) -> void:
	for attempt in range(250):
		await create_timer(0.02).timeout
		if not client.local_room.is_empty() and client.received_snapshots > 0: return
func guest(name: String, code: String) -> ValleyNetwork:
	var branch := Node.new()
	branch.name = name
	root.add_child(branch)
	branches.append(branch)
	var api := SceneMultiplayer.new()
	api.root_path = branch.get_path()
	set_multiplayer(api, branch.get_path())
	var peer := ValleyNetwork.new()
	peer.name = "Valley"
	peer.identity_token = Crypto.new().generate_random_bytes(32).hex_encode()
	branch.add_child(peer)
	peer.connect_to_server("127.0.0.1", 24838, name, code, false, 3)
	return peer

func run() -> void:
	var host: ValleyNetwork = load("res://Scenes/Multiplayer/FriendsValley.tscn").instantiate()
	root.add_child(host)
	var ui: ValleyClientUI = host.get_node("ClientUI")
	ui.host_port = 24838
	ui.start_lan_host()
	await wait_join(host)
	check(ui.world != null, "Host joins isolated real ENet session")
	if ui.world == null: host.close(); ui.stop_local_test(); quit(1); return
	var second := guest("GuestTwo", host.local_room)
	await wait_join(second)
	var third := guest("GuestThree", host.local_room)
	await wait_join(third)
	await create_timer(0.15).timeout
	var room: Dictionary = ui.local_server.rooms[host.local_room]
	var economy: ValleyEconomy = room.world.get_node("ValleyEconomy")
	var save: Node = room.world.get_node("SaveManager")
	var bank: Node = room.world.get_node("Inventory")
	check(room.players.size() == 3, "Three clients share one room")
	check(bank.money == 70000, "New shared treasury starts at 70000")
	for person: Dictionary in room.players.values():
		check(economy.data().accounts[person.identity].money == 70000, "Each new player starts with 70000")
	var second_identity: String = second.identity_token.sha256_text()
	var wallet: Dictionary = economy.data().accounts[second_identity]
	var own_identity: String = host.identity_token.sha256_text()
	var own_wallet: Dictionary = economy.data().accounts[own_identity]
	host.select_profession.rpc_id(1, "farmer")
	second.select_profession.rpc_id(1, "woodcutter")
	third.select_profession.rpc_id(1, "builder")
	await create_timer(0.2).timeout
	second.personal_transaction.rpc_id(1, "deposit", "", 100, 1)
	await create_timer(0.15).timeout
	second.personal_transaction.rpc_id(1, "deposit", "", 100, 1)
	await create_timer(0.15).timeout
	check(wallet.money == 69900 and bank.money == 70100, "Deposit is charged once despite replay")
	check(own_wallet.money == 70000, "Other player's wallet is untouched")
	second.personal_transaction.rpc_id(1, "withdraw", "", 100, 2)
	await create_timer(0.15).timeout
	check(wallet.money == 69900 and bank.money == 70100, "Non-owner withdrawal denied")
	wallet["inventory"] = {"wood": 130}
	ui.local_server.publish_world(host.local_room)
	second.arrange_inventory.rpc_id(1, [{"id": "wood", "offset": 64}, {"id": "tool:axe", "offset": 0}])
	await create_timer(0.15).timeout
	check(wallet.get("loadout", []).size() == 2 and wallet.inventory.wood == 130, "Inventory reorder persists references without duplicating resources")
	second.arrange_inventory.rpc_id(1, [{"id": "wood", "offset": 0}, {"id": "wood", "offset": 0}])
	await create_timer(0.15).timeout
	check(wallet.loadout[0].offset == 64, "Duplicated stack references are rejected")
	second.equip_item.rpc_id(1, "tool:hammer")
	await create_timer(0.1).timeout
	check(wallet.get("equipped", "") == "tool:axe", "Cannot equip another profession's tool")
	second.equip_item.rpc_id(1, "tool:axe")
	await create_timer(0.1).timeout
	check(wallet.get("equipped", "") == "tool:axe", "Profession tool can be equipped")
	check(host.latest.players[str(second.multiplayer.get_unique_id())].get("equipped", "") == "tool:axe", "Equipment reaches other clients")
	var server_player: Dictionary = room.players[second.multiplayer.get_unique_id()]
	second.player_input.rpc_id(1, 100, Vector2.ZERO, 0.7, true, true, true)
	await create_timer(0.12).timeout
	check(float(server_player.get("air", 0)) > 0, "Jump is simulated by the host")
	check(bool(server_player.get("sneak", false)), "Sneaking reaches host")
	check(absf(float(host.latest.players[str(second.multiplayer.get_unique_id())].motion.yaw) - 0.7) < 0.01, "Rotation reaches other peers")
	await create_timer(0.8).timeout
	check(float(server_player.get("air", -1)) == 0, "Jump lands on ground")
	# Deterministic controller checks in the same authoritative world.
	var origin: Vector3 = room.world.get_node("FarmWork").world(Vector2i(14, 23))
	var results := []
	for flags: Array in [[false, false, Vector2.RIGHT], [true, false, Vector2.RIGHT], [false, true, Vector2.RIGHT], [false, false, Vector2.ONE]]:
		var person := {"position": [origin.x, origin.z], "direction": [flags[2].x, flags[2].y], "sprint": flags[0], "sneak": flags[1]}
		for tick in range(60): Motion.step(room.world, person, 1.0 / 60, 7)
		results.append(Vector2(person.position[0] - origin.x, person.position[1] - origin.z).length())
	check(results[1] > results[0] * 1.3 and results[2] < results[0] * 0.4, "Sprint and sneak speeds differ correctly")
	check(absf(results[3] - results[0]) < 0.05, "Diagonal input has equal speed")
	var grid: GridManager = room.world.get_node("GridManager")
	var boundary: Vector3 = grid.ground.to_global(Vector3(grid.ground_size.x / 2, 0, 0))
	var edge := {"position": [boundary.x - 1, origin.z], "direction": [1, 0], "sneak": true}
	for tick in range(120): Motion.step(room.world, edge, 1.0 / 60, 7)
	check(edge.position[0] <= boundary.x + 1.0 - Motion.RADIUS + 0.001, "Character radius cannot enter the ocean beyond the shoreline")
	# Water care reuses existing wells and crop resources, with host-owned mutations.
	var farmer: Dictionary = room.players[host.multiplayer.get_unique_id()]
	var well: Building = grid.get_building(Vector2i(20, 15))
	var near_well: Vector3 = room.world.get_node("FarmWork").world(Vector2i(20, 16))
	farmer.position = [near_well.x, near_well.z]
	host.equip_item.rpc_id(1, "tool:watering")
	await create_timer(0.1).timeout
	host.use_tool.rpc_id(1, well.grid_position, 10)
	await create_timer(0.15).timeout
	check(int(own_wallet.inventory.get("well_water", 0)) == 1, "Watering tool fills at an existing well")
	host.use_tool.rpc_id(1, well.grid_position, 10)
	await create_timer(0.1).timeout
	check(int(own_wallet.inventory.get("well_water", 0)) == 1, "Replayed tool action cannot duplicate water")
	var crop: Crop = save.create_building(save.get_building_data("crop"), Vector2i(14, 21), {})
	var near_crop: Vector3 = room.world.get_node("FarmWork").world(Vector2i(14, 22))
	farmer.position = [near_crop.x, near_crop.z]
	host.use_tool.rpc_id(1, crop.grid_position, 11)
	await create_timer(0.15).timeout
	check(own_wallet.inventory.well_water == 0 and save.room_metadata.get("watered_crops", {}).has("14,21"), "Watering consumes one personal resource and persists field care")
	var old_cash: int = own_wallet.money
	own_wallet.inventory["wood"] = 3
	host.build.rpc_id(1, "crop", Vector2i(15, 21), 12)
	await create_timer(0.15).timeout
	var cost: int = save.get_building_data("crop").build_cost
	check(grid.get_building(Vector2i(15, 21)) != null and own_wallet.money == old_cash - cost, "Host placement charges the correct personal wallet")
	host.build.rpc_id(1, "crop", Vector2i(16, 21), 12)
	await create_timer(0.1).timeout
	check(grid.get_building(Vector2i(16, 21)) == null and own_wallet.money == old_cash - cost, "Replayed purchase cannot place or charge twice")
	var money_before: int = wallet.money
	economy.register(second_identity, "GuestTwo")
	check(wallet.money == money_before and bank.money == 70100, "Registration never repeats starting grants")
	check(save.save_game(), "Save succeeds")
	var saved: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(save.save_path))
	check(saved.room.economy.accounts[second_identity].money == money_before, "Wallet persists to disk")
	check(saved.money == 70100 and saved.room.treasury_initialized, "Treasury balance and initialization marker persist")
	check(saved.room.economy.accounts[second_identity].loadout[0].offset == 64, "Inventory layout persists to disk")
	second.close()
	third.close()
	host.close()
	ui.stop_local_test()
	for branch: Node in branches:
		set_multiplayer(null, branch.get_path())
		branch.queue_free()
	host.queue_free()
	await process_frame
	print("GAMEPLAY RESULT: %s failures" % failures)
	quit(1 if failures else 0)
