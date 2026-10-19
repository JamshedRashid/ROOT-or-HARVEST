extends SceneTree
var failures := 0
func check(ok: bool, description: String) -> void:
 if ok: print("PASS: " + description)
 else: failures += 1; push_error("FAIL: " + description)
func _initialize() -> void: run.call_deferred()
func run() -> void:
 var client: Node = load("res://Scenes/Multiplayer/FriendsValley.tscn").instantiate()
 root.add_child(client)
 await process_frame
 var ui: Node = client.get_node("ClientUI")
 ui.capacity.value = 5
 ui.starting_player_balance = 0
 ui.starting_village_balance = 5000
 ui.start_local_test()
 for i: int in range(300):
  await create_timer(0.02).timeout
  if not client.local_room.is_empty() and ui.world != null: break
 check(not client.local_room.is_empty() and ui.world != null, "one tester joins a five-player-capacity valley without waiting for friends")
 check(client.latest.get("capacity", 0) == 5 and ui.test_profiles.visible, "room cap remains five and test-character selector is visible")
 for role: String in ValleyEconomy.ROLES:
  client.test_character.rpc_id(1, role)
  for attempt: int in range(100):
   await create_timer(0.03).timeout
   if client.latest.get("players", {}).get(str(client.multiplayer.get_unique_id()), {}).get("role", "") == role: break
  var own: Dictionary = client.latest.get("players", {}).get(str(client.multiplayer.get_unique_id()), {})
  check(own.get("role", "") == role, "one tester can check " + role + " profession")
 var room: Dictionary = ui.local_server.rooms[client.local_room]
 var economy: ValleyEconomy = room.world.get_node("ValleyEconomy")
 var server_clock: DayNightCycle = room.world.get_node("DayNightCycle")
 server_clock.set_process(false)
 server_clock.day_fraction = 0.42
 server_clock.day = 9
 server_clock.apply_lighting()
 ui.local_server.publish_world(client.local_room)
 for attempt: int in range(100):
  await create_timer(0.03).timeout
  if int(client.latest.get("day_cycle", {}).get("day", 0)) == 9: break
 var client_clock: DayNightCycle = ui.world.get_node("DayNightCycle")
 check(client_clock.day == 9 and absf(client_clock.day_fraction - 0.42) < 0.03, "real client receives server time of day and matching sunset")
 check(client_clock.environment != server_clock.environment, "server and client lighting resources are independent")
 var profiles := 0
 for identity: String in economy.data().accounts:
  if identity.contains(":test:"): profiles += 1
 check(profiles == 6, "six distinct test characters keep separate earnings accounts")
 check(room.players.size() == 1, "test characters do not occupy extra human slots")
 ui.open_actions()
 check(ui.actions_panel.visible, "test mode exposes shared vault and complete action board")
 # Exercise genuine client requests against the local authoritative server.
 client.test_character.rpc_id(1, "builder")
 for attempt: int in range(100):
  await create_timer(0.03).timeout
  if room.players.values()[0].identity.ends_with(":test:builder"): break
 var builder_id: String = room.players.values()[0].identity
 var server_save: Node = room.world.get_node("SaveManager")
 var server_grid: GridManager = room.world.get_node("GridManager")
 var funds_before_road: int = room.world.get_node("Inventory").money
 client.build.rpc_id(1, "mud-road", Vector2i(24, 16), 90)
 for attempt: int in range(100):
  await create_timer(0.03).timeout
  if int(room.players.values()[0].last_request) == 90: break
 check(server_grid.get_building(Vector2i(24, 16)) == null and room.world.get_node("Inventory").money == funds_before_road and not economy.busy(builder_id), "road request without a hut is declined without charges or a stuck labor reservation")
 # One already-built lane is part of this isolated network test fixture.
 server_save.create_building(server_save.get_building_data("mud-road"), Vector2i(23, 16), {})
 client.build.rpc_id(1, "builder_yard", Vector2i(23, 14), 91)
 for attempt: int in range(100):
  await create_timer(0.03).timeout
  if server_grid.get_building(Vector2i(23, 14)) != null: break
 check(server_grid.get_building(Vector2i(23, 14)) != null and not economy.busy(builder_id), "real client bootstraps the first Builder Hut")
 client.build.rpc_id(1, "woodshed", Vector2i(22, 16), 92)
 for attempt: int in range(100):
  await create_timer(0.03).timeout
  if server_grid.get_building(Vector2i(22, 16)) != null: break
 check(server_grid.get_building(Vector2i(22, 16)) != null and not economy.busy(builder_id), "real client bootstraps reachable timber storage")
 var labor_before_road: int = economy.data().accounts[builder_id].money
 client.build.rpc_id(1, "mud-road", Vector2i(24, 16), 93)
 for attempt: int in range(100):
  await create_timer(0.03).timeout
  if server_grid.get_building(Vector2i(24, 16)) != null: break
 var road_site: Building = server_grid.get_building(Vector2i(24, 16))
 check(road_site != null and not road_site.is_operational() and economy.data().accounts[builder_id].money == labor_before_road, "real road request waits for builder delivery and holds labor pay")
 var services: SoloServices = room.world.get_node("SoloServices")
 services.set_process(false)
 for i in range(2000):
  services._process(0.1)
  if not services.construction.busy(): break
 check(road_site.is_operational() and economy.data().accounts[builder_id].money == labor_before_road + 60 and not economy.busy(builder_id), "authoritative builder completes the road and pays its fee exactly once")
 var funds_after_road: int = room.world.get_node("Inventory").money
 client.build.rpc_id(1, "mud-road", Vector2i(25, 16), 93)
 await create_timer(0.1).timeout
 check(server_grid.get_building(Vector2i(25, 16)) == null and room.world.get_node("Inventory").money == funds_after_road and economy.data().accounts[builder_id].money == labor_before_road + 60, "replayed road request cannot charge or pay again")
 ui.local_server.publish_world(client.local_room)
 for attempt: int in range(100):
  await create_timer(0.03).timeout
  var replica: Building = ui.world.get_node("GridManager").get_building(Vector2i(24, 16))
  if replica != null and replica.is_operational(): break
 var replicated_road: Building = ui.world.get_node("GridManager").get_building(Vector2i(24, 16))
 check(replicated_road != null and replicated_road.is_operational() and (replicated_road.connection_mask & 8) != 0, "client sees completed road joined to its neighbor rather than a stale worksite")
 var builder_before_crop: int = economy.data().accounts[builder_id].money
 client.build.rpc_id(1, "crop", Vector2i(14, 18), 100)
 for attempt: int in range(100):
  await create_timer(0.03).timeout
  if room.world.get_node("GridManager").get_building(Vector2i(14, 18)) != null: break
 var crop: Crop = room.world.get_node("GridManager").get_building(Vector2i(14, 18))
 check(crop != null and economy.data().accounts[builder_id].money == builder_before_crop + 60, "real client construction creates a shared crop and pays builder labor")
 check(server_save.room_metadata.get("owners", {}).get("14,18") == builder_id, "shared-economy construction also saves the placing player as owner")
 var vault_after_build: int = room.world.get_node("Inventory").money
 for attempt: int in range(100):
  if ui.world != null and ui.world.get_node("GridManager").get_building(Vector2i(14, 18)) != null: break
  await create_timer(0.03).timeout
 ui.ask_demolition(Vector2i(14, 18))
 var cancel_removal: Button
 for control: Node in ui.actions_body.get_children():
  if control is Button and control.text == "CANCEL · KEEP ITEM": cancel_removal = control
 check(cancel_removal != null and crop != null, "Friends Valley asks for confirmation before sending a demolition request")
 if cancel_removal != null: cancel_removal.pressed.emit()
 await create_timer(0.1).timeout
 check(room.world.get_node("GridManager").get_building(Vector2i(14, 18)) == crop and room.world.get_node("Inventory").money == vault_after_build, "Friends Valley cancellation preserves the shared building and funds")
 client.build.rpc_id(1, "crop", Vector2i(15, 18), 100)
 await create_timer(0.2).timeout
 check(room.world.get_node("Inventory").money == vault_after_build and room.world.get_node("GridManager").get_building(Vector2i(15, 18)) == null, "replayed client construction cannot spend or pay twice")
 client.test_character.rpc_id(1, "farmer")
 for attempt: int in range(100):
  await create_timer(0.03).timeout
  if room.players.values()[0].identity.ends_with(":test:farmer"): break
 var farmer_id: String = room.players.values()[0].identity
 if crop != null: crop.finish_growing()
 var shared_inventory: Node = room.world.get_node("Inventory")
 var stock_before: Dictionary = shared_inventory.resources.duplicate(true)
 shared_inventory.resources["wheat"] = shared_inventory.storage_capacity("crops")
 client.request_gather.rpc_id(1, Vector2i(14, 18), 101)
 for attempt: int in range(100):
  await create_timer(0.03).timeout
  if int(room.players.values()[0].last_request) == 101: break
 check(not economy.busy(farmer_id) and crop.is_finished and shared_inventory.money == vault_after_build, "real server rejects gathering into full storage without collecting or reserving labor pay")
 shared_inventory.resources = stock_before
 client.request_gather.rpc_id(1, Vector2i(14, 18), 102)
 for attempt: int in range(100):
  await create_timer(0.03).timeout
  if economy.busy(farmer_id): break
 var farmer: Node
 for node: Node in get_nodes_in_group("farmers"):
  if node.get_parent() == room.world and node.role == "farmer": farmer = node
 if farmer != null:
  farmer.set_process(false)
  for i: int in range(1000):
   farmer._process(0.1)
   if economy.data().accounts[farmer_id].money == 10: break
 check(economy.data().accounts[farmer_id].money == 10 and room.world.get_node("Inventory").get_resource_amount("wheat") == 1, "real client harvest request pays the test farmer only after shared delivery")
 client.test_character.rpc_id(1, "trader")
 for attempt: int in range(100):
  await create_timer(0.03).timeout
  if room.players.values()[0].identity.ends_with(":test:trader"): break
 var trader_id: String = room.players.values()[0].identity
 client.trade.rpc_id(1, "wheat", 1, "wholesale", false, 103)
 for attempt: int in range(100):
  await create_timer(0.03).timeout
  if economy.busy(trader_id): break
 var boat: TradeBoat = room.world.get_node("TradeBoat")
 boat.set_process(false)
 for i: int in range(4): boat._process(boat.duration() + 0.1)
 check(economy.data().accounts[trader_id].money == 25 and boat.state == "IDLE", "real client trade request completes and pays the separate trader account")
 ui.local_server.publish_world(client.local_room)
 await create_timer(0.2).timeout
 var personal_before: int = economy.data().accounts[trader_id].money
 client.test_supplies.rpc_id(1)
 for attempt: int in range(100):
  await create_timer(0.03).timeout
  if int(economy.data().accounts[trader_id].money) == personal_before + 1000: break
 check(economy.data().accounts[trader_id].money == personal_before + 1000, "sandbox-only supplies let one tester try personal upgrades without waiting")
 client.personal_upgrade.rpc_id(1, "boat", 104)
 for attempt: int in range(100):
  await create_timer(0.03).timeout
  if economy.data().accounts[trader_id].get("upgrades", {}).get("boat", 0) == 1: break
 check(economy.data().accounts[trader_id].get("upgrades", {}).get("boat", 0) == 1 and economy.data().accounts[trader_id].money == personal_before + 800, "real client buys a private boat from personal test earnings")
 var code: String = client.local_room
 var identities: Array = economy.data().accounts.keys()
 client.close()
 ui.stop_local_test()
 await process_frame
 ui.room_code.text = code
 ui.start_local_test()
 for attempt: int in range(200):
  await create_timer(0.03).timeout
  if client.local_room == code and ui.world != null: break
 check(client.local_room == code, "local test valley resumes its isolated saved room")
 room = ui.local_server.rooms.get(code, {})
 if room.has("world"):
  var restored: ValleyEconomy = room.world.get_node("ValleyEconomy")
  check(restored.data().accounts.size() == identities.size(), "all six test-character accounts survive a dedicated-server restart")
 client.close()
 ui.stop_local_test()
 client.queue_free()
 await process_frame
 print("VALLEY SOLO TEST RESULT: %d failures" % failures)
 quit(1 if failures else 0)
