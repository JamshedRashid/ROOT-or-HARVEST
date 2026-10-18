extends "res://Tests/friends_lobby_input_integration.gd"
const Storage = preload("res://Scripts/Multiplayer/valley_storage.gd")
var branches: Array[Node] = []
var host: ValleyNetwork
var ui: ValleyClientUI
var code := ""
var sequence := 100
var guest_token := Crypto.new().generate_random_bytes(32).hex_encode()
var second_token := Crypto.new().generate_random_bytes(32).hex_encode()
var silo_cell := Vector2i(17, 12)

func wait_join(client: ValleyNetwork) -> void:
	for attempt in range(300):
		await create_timer(0.02).timeout
		if not client.local_room.is_empty() and client.received_snapshots > 0: return

func guest(token: String) -> ValleyNetwork:
	var branch := Node.new(); branch.name = "StorageGuest" + str(branches.size())
	root.add_child(branch); branches.append(branch)
	var api := SceneMultiplayer.new(); api.root_path = branch.get_path(); set_multiplayer(api, branch.get_path())
	var client := ValleyNetwork.new(); client.name = "Valley"; client.identity_token = token
	branch.add_child(client)
	client.connect_to_server("127.0.0.1", 24856, "Guest", code, false, 6)
	return client

func near_storage(client: ValleyNetwork) -> void:
	var world: Node3D = ui.local_server.rooms[code].world
	var person: Dictionary = ui.local_server.rooms[code].players[client.multiplayer.get_unique_id()]
	var point: Vector3 = world.get_node("FarmWork").world(Vector2i(17, 14))
	person.position = [point.x, point.z]
	person.direction = [0.0, 0.0]

func wait_condition(predicate: Callable) -> void:
	var deadline := Time.get_ticks_msec() + 10000
	while not predicate.call() and Time.get_ticks_msec() < deadline: await create_timer(0.02).timeout

func request(client: ValleyNetwork, operation: String, item: String, amount: int, nonce: String = "", request_number: int = -1) -> void:
	sequence += 1
	var snapshots_before := client.received_snapshots
	client.storage_transfer.rpc_id(1, silo_cell, "large_building", operation, item, amount, sequence if request_number < 0 else request_number, str(client.latest.world.valley.session_nonce) if nonce.is_empty() else nonce)
	await wait_condition(func(): return client.received_snapshots > snapshots_before)

func same_counts(first: Dictionary, second: Dictionary) -> bool:
	for key: String in first:
		if int(first[key]) != int(second.get(key, 0)): return false
	for key: String in second:
		if int(second[key]) != int(first.get(key, 0)): return false
	return true

func run() -> void:
	root.size = Vector2i(1280, 1000)
	var solo_before := FileAccess.get_file_as_string("user://savegame.json") if FileAccess.file_exists("user://savegame.json") else ""
	host = load("res://Scenes/Multiplayer/FriendsValley.tscn").instantiate()
	host.identity_token = Crypto.new().generate_random_bytes(32).hex_encode()
	root.add_child(host)
	ui = host.get_node("ClientUI"); ui.host_port = 24856; ui.village_title.text = "Storage test fixture"
	ui.start_lan_host(); await wait_join(host)
	if host.local_room.is_empty(): check(false, "host starts"); quit(1); return
	code = host.local_room
	var room: Dictionary = ui.local_server.rooms[code]
	var world: Node3D = room.world
	var save: Node = world.get_node("SaveManager")
	var bank: Node = world.get_node("Inventory")
	var economy: Node = world.get_node("ValleyEconomy")
	var own_id := host.identity_token.sha256_text()
	var account: Dictionary = economy.data().accounts[own_id]
	account.role = "farmer"; account.inventory = {"wheat": 20, "wood": 9, "milk": 6}
	bank.resources["wheat"] = 0
	near_storage(host)
	ui.local_server.publish_world(code); ui.local_server.publish_players(code)
	await create_timer(0.2).timeout
	await wait_condition(func(): return int(ui.game_interface.own().get("inventory", {}).get("wheat", 0)) == 20 and ValleyPersonalRules.near(ui.world, host.latest.get("players", {}).get(str(host.multiplayer.get_unique_id()), {"position": [0,0]}), silo_cell))
	var wallet_before: int = account.money
	var bank_before: int = bank.money
	ui.game_interface.open_storage(silo_cell)
	await process_frame
	var screen: Node = ui.actions_body.get_child(ui.actions_body.get_child_count()-1)
	screen.selected = "wheat"; screen.refresh(); screen.quantity.value = 5
	check(not screen.selected_button.disabled and screen.rows.get_child_count() == 3, "storage UI shows personal goods, eligible selection and exact quantities")
	await click(screen.selected_button)
	await wait_condition(func(): return int(account.inventory.wheat) == 15)
	check(int(account.inventory.wheat) == 15 and bank.get_resource_amount("wheat") == 5, "actual Store Selected click moves exactly five crops")
	check(int(account.missions.get("supplied:wheat", 0)) == 5, "storage contributions preserve existing mission counters")
	check(ui.actions_panel.visible and ui.game_interface.menu == "Storage", "storage stays open after a transfer")
	await wait_condition(func(): return not screen.pending and int(ui.game_interface.own().get("inventory", {}).get("wheat", 0)) == 15 and screen.capacity_label.text.contains("5 / 100"))
	if "--capture-storage" in OS.get_cmdline_user_args():
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png("user://friends-shared-storage.png")
	var take_tab: Button
	var store_tab: Button
	for node: Node in screen.find_children("*", "Button", true, false):
		if node.text == "TAKE": take_tab = node
		if node.text == "STORE": store_tab = node
	await click(take_tab)
	await process_frame
	screen.selected = "wheat"; screen.refresh(); screen.quantity.value = 2
	await click(screen.selected_button)
	await wait_condition(func(): return int(account.inventory.wheat) == 17 and not screen.pending)
	check(bank.get_resource_amount("wheat") == 3 and int(account.inventory.wheat) == 17, "actual TAKE tab and Take Selected click transfer the exact quantity")
	await click(store_tab)
	await process_frame
	screen.selected = "wheat"; screen.refresh(); screen.quantity.value = 2
	await click(screen.selected_button)
	await wait_condition(func(): return int(account.inventory.wheat) == 15 and not screen.pending)
	ui.game_interface.close_menu()
	await request(host, "store_selected", "wood", 1)
	check(int(account.inventory.wood) == 9 and bank.get_resource_amount("wheat") == 5, "incompatible resource cannot enter a silo")
	await request(host, "store_all", "", 0)
	check(int(account.inventory.wheat) == 0 and int(account.inventory.wood) == 9 and bank.get_resource_amount("wheat") == 20, "Store All transfers only eligible category goods")
	account.inventory.wheat = 1000
	await request(host, "store_all", "", 0)
	check(int(account.inventory.wheat) == 1000 and bank.get_resource_amount("wheat") == 20, "full storage rejects an entire batch without partial loss")
	var first := guest(guest_token); await wait_join(first)
	var second := guest(second_token); await wait_join(second)
	near_storage(first); near_storage(second)
	var first_id := guest_token.sha256_text(); var second_id := second_token.sha256_text()
	var a: Dictionary = economy.data().accounts[first_id]; a.role = "woodcutter"
	var b: Dictionary = economy.data().accounts[second_id]; b.role = "builder"
	ui.local_server.publish_world(code); ui.local_server.publish_players(code)
	await create_timer(0.2).timeout
	await wait_condition(func(): return host.latest.get("world", {}).get("valley", {}).get("accounts", {}).has(first_id) and first.latest.get("world", {}).get("valley", {}).get("accounts", {}).has(own_id))
	check(not first.latest.world.room.has("economy") and not first.latest.world.valley.accounts[own_id].has("inventory") and first.latest.world.valley.accounts[first_id].has("inventory"), "guest snapshots contain only their owner's personal inventory")
	check(not host.latest.world.valley.accounts[first_id].has("inventory"), "the host's client UI cannot inspect another backpack through snapshots")
	a.inventory["wheat"] = 2
	await request(first, "store_selected", "wheat", 1)
	check(int(a.inventory.wheat) == 2 and bank.get_resource_amount("wheat") == 20, "Woodcutter cannot deposit agricultural crops")
	var shed: Building = save.create_building(save.get_building_data("woodshed"), Vector2i(8, 8), {"legacy_road_exempt": true})
	if not save.room_metadata.has("owners"): save.room_metadata["owners"] = {}
	save.room_metadata.owners["8,8"] = own_id
	check(Storage.is_storage(shed), "existing woodshed is reused as shared timber storage")
	var point: Vector3 = world.get_node("FarmWork").world(Vector2i(8, 10))
	for peer: ValleyNetwork in [host, first, second]: room.players[peer.multiplayer.get_unique_id()].position = [point.x, point.z]
	a.inventory["wood"] = 11
	var timber_before: int = bank.get_resource_amount("wood")
	host.storage_transfer.rpc_id(1, Vector2i(8, 8), "woodshed", "store_selected", "wood", 1, 500, str(host.latest.world.valley.session_nonce))
	await create_timer(0.12).timeout
	check(int(account.inventory.wood) == 9 and bank.get_resource_amount("wood") == timber_before, "Farmer cannot deposit wood even at a valid woodshed")
	first.storage_transfer.rpc_id(1, Vector2i(8, 8), "woodshed", "store_selected", "wood", 11, 500, str(first.latest.world.valley.session_nonce))
	await create_timer(0.12).timeout
	check(int(a.inventory.wood) == 0 and bank.get_resource_amount("wood") == timber_before+11, "Woodcutter deposits an exact timber quantity")
	second.storage_transfer.rpc_id(1, Vector2i(8, 8), "woodshed", "take_all", "", 0, 500, str(second.latest.world.valley.session_nonce))
	await create_timer(0.12).timeout
	check(int(b.inventory.get("wood", 0)) == timber_before+11 and bank.get_resource_amount("wood") == 0, "Builder withdraws all timber without profession or owner restrictions")
	point = world.get_node("FarmWork").world(Vector2i(21, 14))
	for peer: ValleyNetwork in [host, first, second]: room.players[peer.multiplayer.get_unique_id()].position = [point.x, point.z]
	host.storage_transfer.rpc_id(1, Vector2i(21, 12), "dairy_store", "store_selected", "milk", 6, 600, str(host.latest.world.valley.session_nonce))
	await create_timer(0.12).timeout
	check(int(account.inventory.milk) == 0 and bank.get_resource_amount("milk") == 6, "Storehouse accepts its existing appropriate goods category")
	second.storage_transfer.rpc_id(1, Vector2i(21, 12), "dairy_store", "take_all", "", 0, 600, str(second.latest.world.valley.session_nonce))
	await create_timer(0.12).timeout
	check(int(b.inventory.get("milk", 0)) == 6 and bank.get_resource_amount("milk") == 0, "all professions may withdraw from the storehouse")
	for peer: ValleyNetwork in [host, first, second]: near_storage(peer)
	sequence = 700
	var crop: Crop = save.create_building(save.get_building_data("crop"), Vector2i(15, 18), {"growth_progress": 1.0})
	var wrong_person: Dictionary = room.players[first.multiplayer.get_unique_id()].duplicate(true)
	point = world.get_node("FarmWork").world(Vector2i(15, 19)); wrong_person.position = [point.x, point.z]
	check(ValleyPersonalRules.gather(world, wrong_person, Vector2i(15, 18)).contains("profession") and crop.is_finished, "Woodcutter cannot harvest Farmer crops")
	wrong_person = room.players[host.multiplayer.get_unique_id()].duplicate(true)
	var timber_tree: WoodTree = world.get_node("GridManager").get_building(Vector2i(3, 7))
	timber_tree.growth_progress = 1.0; timber_tree.update_visual()
	point = world.get_node("FarmWork").world(Vector2i(3, 8)); wrong_person.position = [point.x, point.z]
	check(ValleyPersonalRules.gather(world, wrong_person, Vector2i(3, 7)).contains("profession"), "Farmer cannot harvest a Woodcutter tree")
	bank.resources.wheat = 20; a.inventory.wheat = 0; b.inventory["wheat"] = 0
	first.storage_transfer.rpc_id(1, silo_cell, "large_building", "take_selected", "wheat", 15, 1000, str(first.latest.world.valley.session_nonce))
	second.storage_transfer.rpc_id(1, silo_cell, "large_building", "take_selected", "wheat", 15, 1000, str(second.latest.world.valley.session_nonce))
	await create_timer(0.2).timeout
	check(int(a.inventory.wheat) + int(b.inventory.wheat) == 15 and bank.get_resource_amount("wheat") == 5, "simultaneous withdrawals serialize: stock cannot duplicate or become negative")
	var owned_before: int = a.inventory.wheat
	first.storage_transfer.rpc_id(1, silo_cell, "large_building", "take_selected", "wheat", 15, 1000, str(first.latest.world.valley.session_nonce))
	await create_timer(0.12).timeout
	check(int(a.inventory.wheat) == owned_before and bank.get_resource_amount("wheat") == 5, "replayed request does not transfer twice")
	sequence = 2000
	await request(second, "take_all", "", 0)
	check(bank.get_resource_amount("wheat") == 0 and int(a.inventory.wheat)+int(b.inventory.wheat) == 20, "every profession can Take All without ownership permissions")
	bank.resources.wheat = 300001
	await request(host, "take_selected", "wheat", 300001)
	check(bank.get_resource_amount("wheat") == 0 and int(account.inventory.wheat) == 301001, "withdrawals and personal backpacks have no legacy 100000 quantity or slot cap")
	await wait_condition(func(): return int(ui.game_interface.own().get("inventory", {}).get("wheat", 0)) == 301001 and ui.game_interface.bindings.size() > 4096)
	ui.game_interface.open_menu("Backpack")
	await process_frame
	check(ui.game_interface.bindings.size() > 4096 and ui.actions_body.find_children("*", "Button", true, false).size() < 50, "unlimited holdings use paginated inventory controls instead of thousands of UI nodes")
	ui.game_interface.swap_slots(9, 10)
	await wait_condition(func(): return account.get("loadout", []).size() > 4096)
	check(account.get("loadout", []).size() > 4096, "large backpack drag-and-drop layout is host-validated and saved without a fixed slot cap")
	ui.game_interface.close_menu()
	var personal_before: Dictionary = account.inventory.duplicate(true)
	var shared_before: Dictionary = bank.resources.duplicate(true)
	var path_before: String = save.save_path
	save.save_path = "user://missing-storage-test-directory/blocked.json"
	await request(host, "store_selected", "wheat", 1)
	check(account.inventory == personal_before and bank.resources == shared_before, "failed durable save rolls back both inventories atomically")
	save.save_path = path_before
	await request(host, "take_selected", "wheat", -1)
	check(account.inventory == personal_before and bank.resources == shared_before, "negative quantities cannot mutate either inventory")
	var old_nonce: String = first.latest.world.valley.session_nonce
	var first_stock: Dictionary = a.inventory.duplicate(true)
	first.close(); await create_timer(0.2).timeout
	first = guest(guest_token); await wait_join(first); near_storage(first)
	a = economy.data().accounts[first_id]
	check(a.inventory == first_stock, "disconnect and reconnect restore exactly the same private inventory")
	bank.resources.wheat = 3
	await request(first, "take_selected", "wheat", 1, old_nonce)
	check(a.inventory == first_stock and bank.get_resource_amount("wheat") == 3, "old-session nonce is rejected after reconnect")
	await request(first, "take_all", "", -1)
	check(bank.get_resource_amount("wheat") == 3 and same_counts(a.inventory, first_stock), "negative all-transfer requests cannot move stock")
	var distant: Dictionary = room.players[host.multiplayer.get_unique_id()].duplicate(true)
	distant.position = [10000.0, 10000.0]
	check(Storage.transfer(world, distant, silo_cell, "large_building", "take_selected", "wheat", 1).contains("closer") and bank.get_resource_amount("wheat") == 3, "host rejects out-of-reach storage access")
	check(save.save_game(), "personal and shared stock save in the same village file")
	var owner_stock: Dictionary = account.inventory.duplicate(true)
	var shared_stock: Dictionary = bank.resources.duplicate(true)
	var saved_slot: Dictionary = account.get("loadout", [])[9].duplicate(true)
	first.close(); second.close(); host.close(); ui.stop_local_test()
	await process_frame; await process_frame
	ui.room_code.text = code; ui.start_lan_host(); await wait_join(host)
	world = ui.local_server.rooms[code].world
	account = world.get_node("ValleyEconomy").data().accounts[own_id]
	check(same_counts(account.inventory, owner_stock) and same_counts(world.get_node("Inventory").resources, shared_stock), "host restart restores shared and personal contents without duplication")
	var restored_slots: Array = ui.game_interface.slots(account)
	check(str(restored_slots[9].get("id", "")) == str(saved_slot.get("id", "")) and int(restored_slots[9].get("offset", 0)) == int(saved_slot.get("offset", 0)), "saved inventory ordering survives JSON numeric normalization and reconnect")
	check(int(account.money) == wallet_before and world.get_node("Inventory").money == bank_before, "storage never changes personal money or shared treasury")
	host.close(); ui.stop_local_test(); host.queue_free()
	for branch: Node in branches: set_multiplayer(null, branch.get_path()); branch.queue_free()
	await process_frame; await process_frame
	for suffix: String in ["", ".bak", ".bak2", ".tmp"]: DirAccess.remove_absolute(ProjectSettings.globalize_path("user://friends_valley/rooms/"+code+".json"+suffix))
	check(not FileAccess.file_exists("user://savegame.json") or FileAccess.get_file_as_string("user://savegame.json") == solo_before, "storage tests leave Solo save byte-for-byte unchanged")
	print("SHARED STORAGE RESULT: %d failures" % failures)
	quit(1 if failures else 0)
