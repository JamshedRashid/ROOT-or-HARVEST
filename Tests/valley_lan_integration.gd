extends SceneTree
var failures := 0
var branches: Array[Node] = []

func check(ok: bool, description: String) -> void:
	print(("PASS: " if ok else "FAIL: ") + description)
	if not ok: failures += 1

func _initialize() -> void:
	run.call_deferred()

func wait_join(client: ValleyNetwork) -> void:
	for attempt in range(250):
		await create_timer(0.02).timeout
		if not client.local_room.is_empty() and client.received_snapshots > 0: return

func guest(label: String, code: String, token: String = "") -> ValleyNetwork:
	var branch := Node.new()
	branch.name = label
	root.add_child(branch)
	branches.append(branch)
	var api := SceneMultiplayer.new()
	api.root_path = branch.get_path()
	set_multiplayer(api, branch.get_path())
	var client := ValleyNetwork.new()
	client.name = "Valley"
	client.identity_token = token if not token.is_empty() else Crypto.new().generate_random_bytes(32).hex_encode()
	branch.add_child(client)
	client.connect_to_server("127.0.0.1", 24840, label, code, false, 3)
	return client

func run() -> void:
	var host: ValleyNetwork = load("res://Scenes/Multiplayer/FriendsValley.tscn").instantiate()
	root.add_child(host)
	var ui: ValleyClientUI = host.get_node("ClientUI")
	ui.capacity.value = 3
	ui.starting_player_balance = 0
	ui.starting_village_balance = 5000
	ui.host_port = 24840
	ui.start_lan_host()
	await wait_join(host)
	check(not host.local_room.is_empty() and ui.world != null, "host enters existing village through the Wi-Fi button")
	if host.local_room.is_empty():
		host.close(); ui.stop_local_test(); quit(1); return
	check(not ui.local_server.local_testing and not ui.test_profiles.visible, "Wi-Fi room disables sandbox profiles and free supplies")
	check(ui.camera_mode == 0, "third-person camera is the default")
	ui.cycle_camera()
	check(ui.camera_mode == 1, "camera cycles to first person")
	ui.cycle_camera()
	check(ui.camera_mode == 2, "camera cycles to the existing isometric world")
	ui.cycle_camera()
	var code := host.local_room
	var second := guest("Windows", code)
	await wait_join(second)
	var third := guest("iPhone", code)
	await wait_join(third)
	for attempt in range(250):
		if host.latest.get("players", {}).size() == 3 and second.latest.get("players", {}).size() == 3 and third.latest.get("players", {}).size() == 3: break
		await create_timer(0.02).timeout
	check(host.latest.get("players", {}).size() == 3 and second.latest.get("players", {}).size() == 3 and third.latest.get("players", {}).size() == 3, "three independent peers receive the same village roster")
	check(ui.participants.text.contains("Host IP:"), "host displays join IP addresses and room code")
	host.select_profession.rpc_id(1, "farmer")
	second.select_profession.rpc_id(1, "woodcutter")
	third.select_profession.rpc_id(1, "builder")
	await create_timer(0.3).timeout
	var room: Dictionary = ui.local_server.rooms[code]
	var identities: Dictionary = {}
	for person: Dictionary in room.players.values(): identities[person.identity] = true
	check(identities.size() == 3, "three peers have separate persistent identities")
	var own_id := str(second.multiplayer.get_unique_id())
	var initial: Array = second.latest.players[own_id].position.duplicate()
	for step in range(20):
		second.movement.rpc_id(1, Vector2.RIGHT)
		await create_timer(0.05).timeout
	second.movement.rpc_id(1, Vector2.ZERO)
	await create_timer(0.2).timeout
	for attempt in range(100):
		if float(host.latest.players[own_id].position[0]) > float(initial[0]) + 1: break
		await create_timer(0.02).timeout
	check(float(host.latest.players[own_id].position[0]) > float(initial[0]) + 1, "host broadcasts guest movement to all peers")
	var economy: ValleyEconomy = room.world.get_node("ValleyEconomy")
	var third_identity: String = third.identity_token.sha256_text()
	var before: int = economy.data().accounts[third_identity].money
	third.test_supplies.rpc_id(1)
	await create_timer(0.15).timeout
	check(int(economy.data().accounts[third_identity].money) == before, "network clients cannot grant sandbox money")
	check(bool(room.world.get_node("SaveManager").room_metadata.get("personal_mode", false)), "new Wi-Fi rooms persist four-profession personal economy rules")
	var owner_identity: String = host.identity_token.sha256_text()
	var owner_wallet := ValleyPersonalRules.account(room.world, owner_identity)
	var guest_wallet := ValleyPersonalRules.account(room.world, third_identity)
	var bank: Node = room.world.get_node("Inventory")
	var bank_before: int = bank.money
	third.personal_transaction.rpc_id(1, "withdraw", "", 100, 10)
	await create_timer(0.15).timeout
	check(bank.money == bank_before and int(guest_wallet.money) == 0, "ordinary clients cannot withdraw shared bank money")
	host.personal_transaction.rpc_id(1, "withdraw", "", 100, 10)
	await create_timer(0.15).timeout
	check(int(owner_wallet.money) == 100 and bank.money == bank_before - 100, "creator withdrawal moves existing bank money into their wallet")
	host.personal_transaction.rpc_id(1, "withdraw", "", 100, 10)
	await create_timer(0.1).timeout
	check(int(owner_wallet.money) == 100, "replayed bank requests cannot duplicate money")
	var save: Node = room.world.get_node("SaveManager")
	var grid: GridManager = room.world.get_node("GridManager")
	var crop: Crop = save.create_building(save.get_building_data("crop"), Vector2i(14, 18), {})
	crop.finish_growing()
	save.save_game()
	var farmer_peer: Dictionary = room.players[host.multiplayer.get_unique_id()]
	farmer_peer.position = [room.world.get_node("FarmWork").world(Vector2i(14, 17)).x, room.world.get_node("FarmWork").world(Vector2i(14, 17)).z]
	host.request_gather.rpc_id(1, Vector2i(14, 18), 11)
	await create_timer(0.15).timeout
	check(int(owner_wallet.inventory.get("wheat", 0)) == 1 and int(guest_wallet.get("inventory", {}).get("wheat", 0)) == 0, "ready crop enters only the collecting player's inventory")
	host.request_gather.rpc_id(1, Vector2i(14, 18), 12)
	await create_timer(0.1).timeout
	check(int(owner_wallet.inventory.get("wheat", 0)) == 1, "a second harvest cannot duplicate the same product")
	var wheat_price: int = room.world.get_node("BuildingPlacement").catalog.item_for("wheat").sell_price
	host.personal_transaction.rpc_id(1, "sell", "wheat", 1, 13)
	await create_timer(0.15).timeout
	var sale_boat: TradeBoat = room.world.get_node("TradeBoat")
	check(sale_boat.state == "LOADING" and int(owner_wallet.money) == 100, "sale loads the boat before crediting a wallet")
	for phase in range(3): sale_boat._process(sale_boat.duration() + 0.01)
	check(int(owner_wallet.money) == 100 + wheat_price and int(owner_wallet.inventory.get("wheat", 0)) == 0, "sale consumes personal goods and credits the same player's wallet")
	# Existing catalog material cost supplied as an isolated test fixture.
	owner_wallet.inventory["wood"] = 3
	save.save_game()
	ui.world.get_node("BuildingPlacement").select_building(save.get_building_data("crop"))
	host.build.rpc_id(1, "crop", Vector2i(15, 18), 14)
	await create_timer(0.2).timeout
	check(grid.get_building(Vector2i(15, 18)) != null and int(owner_wallet.money) == 50 + wheat_price and int(owner_wallet.inventory.wood) == 2, "Farmer places an existing crop using personal money and materials")
	for attempt in range(150):
		if ui.world.get_node("GridManager").get_building(Vector2i(15, 18)) != null: break
		await create_timer(0.02).timeout
	check(ui.world.get_node("BuildingPlacement").placement_mode_active, "another world update preserves the player's independent carried preview")
	ui.cancel_carry()
	host.build.rpc_id(1, "crop", Vector2i(16, 18), 14)
	await create_timer(0.1).timeout
	check(grid.get_building(Vector2i(16, 18)) == null and int(owner_wallet.inventory.wood) == 2, "replayed placement cannot charge or build twice")
	host.build.rpc_id(1, "cow_shed", Vector2i(16, 18), 15)
	await create_timer(0.1).timeout
	check(grid.get_building(Vector2i(16, 18)) == null, "host rejects a Farmer buying Dairy objects")
	var money_before_deposit: int = owner_wallet.money
	host.personal_transaction.rpc_id(1, "deposit", "", 10, 16)
	await create_timer(0.1).timeout
	check(int(owner_wallet.money) == money_before_deposit - 10 and bank.money == bank_before - 90, "bank deposit preserves the separation of wallet and village funds")
	ui.open_actions()
	check(ui.actions_panel.visible and ui.available_roles.size() == 4, "Wi-Fi client exposes four professions and the personal store")
	ui.actions_panel.hide()
	var second_identity := second.identity_token.sha256_text()
	var wood_wallet := ValleyPersonalRules.account(room.world, second_identity)
	var wood_peer: Dictionary = room.players[second.multiplayer.get_unique_id()]
	var tree: WoodTree = save.create_building(save.get_building_data("rain_tree"), Vector2i(13, 18), {})
	tree.growth_progress = 1.0
	wood_peer.position = [room.world.get_node("FarmWork").world(Vector2i(13, 17)).x, room.world.get_node("FarmWork").world(Vector2i(13, 17)).z]
	second.request_gather.rpc_id(1, Vector2i(13, 18), 20)
	await create_timer(0.15).timeout
	check(int(wood_wallet.inventory.get("wood", 0)) == tree.wood_yield and tree.growth_progress < 1.0, "Woodcutter receives private wood and starts the existing tree regrowth timer")
	second.personal_transaction.rpc_id(1, "supply", "wood", 1, 21)
	await create_timer(0.15).timeout
	check(int(wood_wallet.inventory.wood) == tree.wood_yield - 1 and bank.get_resource_amount("wood") >= 1, "Woodcutter contributes personal wood to shared village storage")
	host.personal_transaction.rpc_id(1, "allocate_money", "", 300, 17, third_identity)
	await create_timer(0.15).timeout
	check(int(guest_wallet.money) == 300, "creator allocates village funds directly to another player's wallet")
	# Seed only the construction fixture's materials; live clients cannot do this.
	guest_wallet.inventory["wood"] = 10
	save.create_building(save.get_building_data("mud-road"), Vector2i(23, 16), {})
	var builder_peer: Dictionary = room.players[third.multiplayer.get_unique_id()]
	builder_peer.position = [room.world.get_node("FarmWork").world(Vector2i(23, 16)).x, room.world.get_node("FarmWork").world(Vector2i(23, 16)).z]
	third.build.rpc_id(1, "builder_yard", Vector2i(23, 14), 11)
	await create_timer(0.2).timeout
	check(grid.get_building(Vector2i(23, 14)) is BuilderYard and int(guest_wallet.money) == 0 and int(guest_wallet.inventory.wood) == 0, "Builder constructs the existing first hut using their own quoted funds and wood")
	third.select_profession.rpc_id(1, "dairy")
	await create_timer(0.15).timeout
	var cow: MilkCow = grid.get_building(Vector2i(18, 15))
	cow.milk_ready = true
	builder_peer.position = [room.world.get_node("FarmWork").world(Vector2i(18, 17)).x, room.world.get_node("FarmWork").world(Vector2i(18, 17)).z]
	third.request_gather.rpc_id(1, Vector2i(18, 15), 12)
	await create_timer(0.15).timeout
	check(int(guest_wallet.inventory.get(cow.milk_item_id, 0)) == 1 and not cow.milk_ready, "Dairy Farmer collects milk into their inventory and resets the original production cycle")
	save.create_building(save.get_building_data("mud-road"), Vector2i(25, 16), {})
	var coop: ProductionBuilding = save.create_building(save.get_building_data("chicken_coop"), Vector2i(25, 14), {})
	coop.pending_outputs = {"eggs": 2}
	coop.ensure_runner()
	check(not coop.supply_runner.begin_output_delivery() and coop.pending_outputs.get("eggs", 0) == 2, "completed eggs wait for the human collector rather than an automatic shared delivery")
	builder_peer.position = [room.world.get_node("FarmWork").world(Vector2i(25, 16)).x, room.world.get_node("FarmWork").world(Vector2i(25, 16)).z]
	third.request_gather.rpc_id(1, Vector2i(25, 14), 13)
	await create_timer(0.15).timeout
	check(int(guest_wallet.inventory.get("eggs", 0)) == 2 and coop.pending_outputs.is_empty(), "Dairy Farmer collects the existing chicken production outputs once")
	second.select_profession.rpc_id(1, "dairy")
	await create_timer(0.15).timeout
	check(str(wood_wallet.role) == "dairy" and str(guest_wallet.role) == "dairy", "Wi-Fi villages allow duplicate professions so six players can share four roles")
	second.select_profession.rpc_id(1, "woodcutter")
	await create_timer(0.15).timeout

	var balance_before_failure: int = ValleyPersonalRules.account(room.world, owner_identity).money
	var bank_before_failure: int = bank.money
	save.authoritative = false
	host.personal_transaction.rpc_id(1, "deposit", "", 1, 18)
	await create_timer(0.15).timeout
	save.authoritative = true
	owner_wallet = ValleyPersonalRules.account(room.world, owner_identity)
	check(int(owner_wallet.money) == balance_before_failure and bank.money == bank_before_failure, "failed save restores personal and shared balances before replying")
	var saved_money: int = owner_wallet.money

	var overflow := guest("Overflow", code)
	await create_timer(0.5).timeout
	check(not overflow.denied.is_empty(), "fourth player is rejected at the selected three-player limit")
	overflow.close()
	var token := second.identity_token
	var identity := token.sha256_text()
	second.close()
	await create_timer(0.3).timeout
	var rejoined := guest("Rejoined", code, token)
	await wait_join(rejoined)
	check(not rejoined.local_room.is_empty() and economy.data().accounts[identity].role == "woodcutter", "rejoining restores the same character and profession")
	rejoined.close(); third.close()
	host.close(); ui.stop_local_test()
	await process_frame
	ui.room_code.text = code
	ui.start_lan_host()
	await wait_join(host)
	check(host.local_room == code, "host resumes the saved Wi-Fi village after server restart")
	if ui.local_server.rooms.has(code):
		var restored := ValleyPersonalRules.account(ui.local_server.rooms[code].world, owner_identity)
		check(int(restored.money) == saved_money and int(restored.inventory.get("wood", 0)) == 2, "personal wallet and inventory survive host restart")
	host.close(); ui.stop_local_test()
	for branch: Node in branches:
		set_multiplayer(null, branch.get_path())
		branch.queue_free()
	host.queue_free()
	await process_frame
	print("VALLEY LAN RESULT: %d failures" % failures)
	quit(1 if failures else 0)
