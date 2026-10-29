extends "res://Tests/friends_save_continue_integration.gd"
const Testing = preload("res://Scripts/Multiplayer/valley_testing_economy.gd")

func run() -> void:
	root.size = Vector2i(1280,800)
	test_port = 24909
	var raw: GameCatalog = load("res://Content/game_catalog.tres")
	var original_sheep := raw.building_for("sheep_pen").build_cost
	var host := launch(false)
	await wait_join(host)
	code = host.local_room
	if code.is_empty(): check(false,"Host connects"); quit(1); return
	var ui: ValleyClientUI = host.get_node("ClientUI")
	var room: Dictionary = ui.local_server.rooms[code]
	var world: Node3D = room.world
	var save: Node = world.get_node("SaveManager")
	var economy: ValleyEconomy = world.get_node("ValleyEconomy")
	var first: Dictionary = room.players[host.multiplayer.get_unique_id()]
	var wallet := ValleyPersonalRules.account(world,str(first.identity))
	check(int(wallet.money) >= 1000000 and bool(wallet.get(Testing.GRANT_KEY,false)),"New player receives one million personal testing coins")
	var balance: int = wallet.money
	economy.register(str(first.identity),"Host")
	check(int(wallet.money) == balance,"Register/reconnect cannot repeat the grant")
	var bank: int = world.get_node("Inventory").money
	economy.data().accounts["offline-test-person"] = {"name":"Offline player","money":37,"role":"farmer","inventory":{},"missions":{}}
	var offline: Dictionary = economy.data().accounts["offline-test-person"]
	check(int(offline.money) == 1000037,"Existing offline player keeps their balance and receives the testing grant")
	check(int(world.get_node("Inventory").money) == bank,"Personal testing grants do not drain or increase the shared bank")
	check(save.save_game() and save.load_game(),"Testing grants save and reopen normally")
	wallet = ValleyPersonalRules.account(world,str(first.identity))
	check(int(wallet.money) == balance and bool(wallet.get(Testing.GRANT_KEY,false)),"Saved grant marker prevents duplication after reopening")
	var cheap: GameCatalog = world.get_node("BuildingPlacement").catalog
	check(cheap.building_for("sheep_pen").build_cost == 2000,"Expensive livestock store item is capped at 2000")
	var valid := true
	for item: BuildingData in cheap.buildings: valid = valid and item.build_cost <= 2000
	for item: ItemData in cheap.produce: valid = valid and item.buy_price <= 2000 and item.sell_price <= 2000 and (item.buy_price == 0 or item.sell_price <= item.buy_price)
	check(valid,"All store prices use cheap testing tiers without buy/sell arbitrage")
	check(raw.building_for("sheep_pen").build_cost == original_sheep,"Shared base catalog and Solo prices remain unchanged")
	var local: GameCatalog = ui.world.get_node("BuildingPlacement").catalog
	check(local.building_for("sheep_pen").build_cost == cheap.building_for("sheep_pen").build_cost,"Client preview/store and host use identical testing prices")
	var remote := guest()
	await wait_join(remote)
	var second: Dictionary = room.players[remote.multiplayer.get_unique_id()]
	check(int(ValleyPersonalRules.account(world,str(second.identity)).money) >= 1000000,"Another connected player independently receives a million coins")
	await stop_guest(remote)
	await stop(host)
	print("TESTING ECONOMY RESULT: %s failures" % failures)
	quit(1 if failures else 0)
