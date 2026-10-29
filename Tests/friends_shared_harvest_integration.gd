extends "res://Tests/friends_save_continue_integration.gd"

func run() -> void:
 test_port = 24871
 var host := launch(false)
 await wait_join(host)
 code = host.local_room
 if code.is_empty(): check(false,"Host joins"); quit(1); return
 var ui: ValleyClientUI = host.get_node("ClientUI")
 var remote := guest()
 await wait_join(remote)
 var guest_ui: ValleyClientUI = remote.get_node("ClientUI")
 ui.set_physics_process(false)
 guest_ui.set_physics_process(false)
 host.select_profession.rpc_id(1,"farmer")
 remote.select_profession.rpc_id(1,"farmer")
 await create_timer(0.2).timeout
 var room: Dictionary = ui.local_server.rooms[code]
 var world: Node3D = room.world
 var save: Node = world.get_node("SaveManager")
 var economy: Node = world.get_node("ValleyEconomy")
 var person: Dictionary = room.players[remote.multiplayer.get_unique_id()]
 var owner: Dictionary = room.players[host.multiplayer.get_unique_id()]
 var wallet: Dictionary = economy.data().accounts[person.identity]
 var owner_wallet: Dictionary = economy.data().accounts[owner.identity]
 var crop: Crop = save.create_building(save.get_building_data("crop"),Vector2i(25,22),{})
 var tree: WoodTree = save.create_building(save.get_building_data("rain_tree"),Vector2i(25,25),{})
 crop.growth_progress = 1
 tree.growth_progress = 1
 save.room_metadata["owners"] = {"25,22": owner.identity,"25,25": owner.identity}
 var point: Vector3 = world.get_node("FarmWork").world(Vector2i(25,23))
 person.position = [point.x,point.z]
 person.direction = [0.0,0.0]
 ui.local_server.publish_world(code)
 ui.local_server.publish_players(code)
 await create_timer(0.25).timeout
 var replica: Building = guest_ui.world.get_node("GridManager").get_building(crop.grid_position)
 var hint: Dictionary = guest_ui.guidance.describe(replica)
 check(hint.allowed and hint.action == "gather", "Farmer sees Harvest for another player's ready crop")
 var goods: Dictionary = world.get_node("Inventory").harvest_goods(crop)
 var id: String = goods.keys()[0]
 var before: int = wallet.inventory.get(id,0)
 var owner_before: Dictionary = owner_wallet.inventory.duplicate(true)
 remote.request_gather.rpc_id(1,crop.grid_position,100)
 await create_timer(0.15).timeout
 check(int(wallet.inventory.get(id,0)) == before + int(goods[id]), "Farmer collects another player's crop into their own inventory")
 check(owner_wallet.inventory == owner_before, "Harvest credits only the collecting player")
 remote.request_gather.rpc_id(1,crop.grid_position,100)
 remote.request_gather.rpc_id(1,crop.grid_position,101)
 await create_timer(0.15).timeout
 check(int(wallet.inventory.get(id,0)) == before + int(goods[id]), "Repeated harvest requests cannot duplicate products")
 point = world.get_node("FarmWork").world(Vector2i(25,24))
 person.position = [point.x,point.z]
 var wood_before: int = wallet.inventory.get("wood",0)
 remote.request_gather.rpc_id(1,tree.grid_position,102)
 await create_timer(0.15).timeout
 check(int(wallet.inventory.get("wood",0)) == wood_before and tree.growth_progress >= 1, "Farmer cannot chop trees")
 remote.select_profession.rpc_id(1,"woodcutter")
 await create_timer(0.2).timeout
 ui.local_server.publish_world(code)
 ui.local_server.publish_players(code)
 await create_timer(0.25).timeout
 replica = guest_ui.world.get_node("GridManager").get_building(tree.grid_position)
 hint = guest_ui.guidance.describe(replica)
 check(hint.allowed and hint.action == "gather", "After switching, Woodcutter sees Chop wood for another player's tree")
 remote.request_gather.rpc_id(1,tree.grid_position,103)
 await create_timer(0.15).timeout
 check(int(wallet.inventory.get("wood",0)) > wood_before, "Switched Woodcutter collects another player's wood")
 crop.growth_progress = 1
 point = world.get_node("FarmWork").world(Vector2i(25,23))
 person.position = [point.x,point.z]
 before = wallet.inventory.get(id,0)
 remote.request_gather.rpc_id(1,crop.grid_position,104)
 await create_timer(0.15).timeout
 check(int(wallet.inventory.get(id,0)) == before and crop.growth_progress >= 1, "Woodcutter cannot harvest crops after switching profession")
 check(not ValleyPersonalRules.removal_profession_problem(crop.building_data,str(wallet.role)).is_empty(), "Woodcutter cannot remove crops belonging to the Farmer profession")
 check(save.room_metadata.owners["25,22"] == owner.identity and save.room_metadata.owners["25,25"] == owner.identity, "Harvesting preserves original placement ownership")
 check(save.save_game(), "Shared harvest progress saves")
 var persisted: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(save.save_path))
 check(persisted.room.owners["25,22"] == owner.identity, "Saved ownership remains unchanged")
 await stop_guest(remote)
 await stop(host)
 for suffix: String in ["", ".bak", ".bak2", ".tmp"]:
  DirAccess.remove_absolute(ProjectSettings.globalize_path(Library.ROOT+code+".json"+suffix))
 print("SHARED HARVEST RESULT: %s failures" % failures)
 quit(1 if failures else 0)
