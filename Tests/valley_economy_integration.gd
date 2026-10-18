extends "res://Tests/six_role_integration.gd"
var economy: ValleyEconomy
func run() -> void:
 main = load("res://Scenes/Game/main.tscn").instantiate()
 var manager: Node = main.get_node("SaveManager")
 manager.configure_world("friends_valley", "economy-integration-" + Crypto.new().generate_random_bytes(6).hex_encode())
 DirAccess.remove_absolute(ProjectSettings.globalize_path(manager.save_path))
 root.add_child(main)
 await process_frame
 await process_frame
 save = manager
 placement = main.get_node("BuildingPlacement")
 work = main.get_node("FarmWork")
 inventory = main.get_node("Inventory")
 ui = main.get_node("UI")
 boat = main.get_node("TradeBoat")
 economy = ValleyEconomy.new()
 economy.name = "ValleyEconomy"
 main.add_child(economy)
 freeze()
 for node: Node in get_nodes_in_group("farmers"):
  node.release_job()
  node.path.clear()
  node.state = "RESTING"
  node.at_home = true
 save.room_metadata["starting_balances"] = {"player": 0, "village": 5000}
 economy.register("alice", "Alice")
 economy.register("bob", "Bob")
 check(economy.choose_role("alice", "farmer").begins_with("Profession selected"), "first character selects farmer")
 check(economy.choose_role("bob", "farmer") == "That profession is occupied.", "occupied professions reject another character")
 var crop := add("crop", Vector2i(14, 18)) as Crop
 crop.finish_growing()
 var farmer := worker("farmer")
 check(not farmer.acquire_job(), "occupied farmer routine waits for a player request")
 var before: int = inventory.money
 check(economy.reserve("alice", "gather-1", "farmer", "Harvest wheat"), "vault reserves a visible gathering fee")
 farmer.valley_task = "gather-1"
 assign(farmer, crop)
 check(economy.busy("alice") and economy.choose_role("alice", "builder").begins_with("Finish"), "busy workers cannot switch professions")
 until_cargo(farmer)
 check(inventory.get_resource_amount("wheat") == 0 and economy.data().accounts.alice.money == 0, "goods and wages wait for delivery")
 check(save.save_game(), "carried goods and reserved wage save together")
 await reload()
 farmer = worker("farmer")
 check(farmer.valley_task == "gather-1", "the gathering contract restores with carried goods")
 until_home(farmer)
 check(inventory.get_resource_amount("wheat") == 1 and economy.data().accounts.alice.money == 10 and inventory.money == before - 10, "home delivery credits shared goods and personal labor pay")
 check(not economy.complete("gather-1"), "completed task cannot pay twice")
 check(save.save_game(), "completed transaction saves")
 await reload()
 check(economy.data().accounts.alice.money == 10 and economy.data().ledger.size() == 1, "earnings and audit ledger survive reload once")
 economy.disconnect_player("alice")
 crop = by_type("crop") as Crop
 crop.finish_growing()
 farmer = worker("farmer")
 check(farmer.acquire_job(), "disconnect returns essential work to NPC automation")
 until_cargo(farmer)
 until_home(farmer)
 check(economy.data().accounts.alice.money == 10, "NPC fallback does not award idle humans")
 economy.register("alice", "Alice")
 check(economy.data().accounts.alice.money == 10, "reconnecting identity keeps its earnings")
 check(economy.choose_role("alice", "builder").begins_with("Profession selected"), "idle character switches professions")
 var yard := add("builder_yard", Vector2i(23, 14))
 inventory.resources["wood"] = 200
 inventory.resources["rope"] = 50
 var services: SoloServices = main.get_node("SoloServices")
 check(economy.reserve("alice", "dock-1", "builder", "Expand dock") and services.start_project("dock", "dock-1"), "shared timber and quoted builder labor book an infrastructure job")
 finish_project(services)
 check(boat.capacity() == 10 and economy.data().accounts.alice.money == 70, "builder earns labor when shared dock expansion completes")
 check(economy.choose_role("bob", "trader").begins_with("Profession selected"), "second character takes trader")
 inventory.resources["wheat"] = 5
 before = inventory.money
 check(economy.reserve("bob", "trade-1", "trader", "Export wheat"), "boat service fee reserves from vault")
 check(boat.dispatch(placement.catalog.item_for("wheat"), 5, "wholesale", "trade-1"), "trader dispatches shared vault goods")
 for i: int in range(4): boat._process(boat.duration() + 0.1)
 check(boat.state == "IDLE" and economy.data().accounts.bob.money == 25 and inventory.money == before - 25 + 5 * placement.catalog.item_for("wheat").sell_price, "sales proceeds enter vault while trader earns only quoted service pay")
 check(save.save_game(), "shared sale and service payment save")
 await reload()
 check(economy.data().accounts.bob.money == 25 and not economy.complete("trade-1"), "sale service pay cannot duplicate after reload")
 check(not economy.pay("alice", "bob", 1, "disabled-payment"), "player-to-player transfers stay disabled by user decision")
 economy.personal_payments_enabled = true
 var vault_before_payment: int = inventory.money
 check(economy.pay("alice", "bob", 15, "gift-1"), "player confirms a payment from personal earnings")
 check(economy.data().accounts.alice.money == 55 and economy.data().accounts.bob.money == 40 and inventory.money == vault_before_payment, "personal payments conserve total coins and cannot withdraw village funds")
 check(not economy.pay("alice", "bob", 15, "gift-1") and not economy.pay("alice", "bob", 9999, "overdraft"), "duplicate transfers and overdrafts are rejected")
 var old_path: String = save.save_path
 save.save_path = "user://missing-valley-directory/save.json"
 check(not economy.pay("alice", "bob", 1, "failed-save"), "failed payment save rejects transaction")
 save.save_path = old_path
 check(economy.data().accounts.alice.money == 55 and economy.data().accounts.bob.money == 40, "failed personal payment restores both accounts")
 economy.personal_payments_enabled = false
 var shared_before_tools: int = inventory.money
 economy.data().accounts.alice.money = 1000
 check(economy.purchase_upgrade("alice", "tools"), "builder buys personal equipment from labor earnings")
 check(economy.data().accounts.alice.money == 800 and inventory.money == shared_before_tools and economy.action_duration("builder", 18) == 13.5, "private tools charge only personal money and improve work speed")
 check(not economy.purchase_upgrade("alice", "tools"), "owned tool upgrade cannot charge again")
 economy.data().accounts.bob.money = 1000
 check(economy.purchase_upgrade("bob", "boat") and economy.purchase_upgrade("bob", "boat"), "trader can buy two personal cargo upgrades")
 economy.prepare_personal_boat("bob")
 check(economy.data().accounts.bob.money == 400 and inventory.money == shared_before_tools and boat.personal_cargo_limit == 20 and boat.capacity() == 10, "personal boat equipment uses personal money while trip capacity remains ten")
 check(not economy.purchase_upgrade("bob", "boat"), "personal boat upgrade stops at its advertised level")
 economy.data().accounts.bob.boat_hull = 30
 boat.hull_condition = 30
 var wood_before_repair: int = inventory.get_resource_amount("wood")
 var wood_value: int = 3 * placement.catalog.item_for("wood").sell_price
 check(economy.purchase_upgrade("bob", "repair"), "private boat repair uses personal earnings")
 check(economy.data().accounts.bob.boat_hull == 100 and inventory.money == shared_before_tools + wood_value and inventory.get_resource_amount("wood") == wood_before_repair - 3, "private repair pays shared bank for its timber rather than charging village funds")
 check(save.save_game(), "personal equipment ownership saves")
 await reload()
 check(economy.data().accounts.alice.upgrades["builder:tools"] == 1 and economy.data().accounts.bob.upgrades.boat == 2, "personal upgrades survive reload in separate character records")
 economy.disconnect_player("alice")
 economy.disconnect_player("bob")
 economy.register("watcher", "Watcher")
 for role: String in ValleyEconomy.ROLES:
  if not economy.mystery().clues.has(role): check(economy.investigate("watcher", role), "NPC clue fallback for missing " + role)
 economy._process(15.1)
 check(economy.mystery().solved and economy.mystery().clues.size() == 6, "cooperative mystery remains solvable with missing professions")
 check(save.save_game(), "shared quest notes save")
 await reload()
 check(economy.mystery().solved, "cooperative discovery survives reload")
 inventory.money = 0
 check(not economy.reserve("bob", "poor-trip", "trader", "Export"), "empty vault cannot create unpaid or negative-balance contracts")
 var fixture_path: String = save.save_path
 main.queue_free()
 await process_frame
 for suffix: String in ["", ".bak", ".bak2", ".tmp"]: DirAccess.remove_absolute(ProjectSettings.globalize_path(fixture_path + suffix))
 print("VALLEY ECONOMY RESULT: %d failures" % failures)
 quit(1 if failures else 0)
