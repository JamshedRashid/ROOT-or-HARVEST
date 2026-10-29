extends "res://Tests/friends_save_continue_integration.gd"
var host: ValleyNetwork
var remote: ValleyNetwork
var ui: ValleyClientUI
var world: Node3D
var save: Node
var first: Dictionary
var second: Dictionary
var sequence := 100

func remove(peer: ValleyNetwork,building: Building) -> void:
 sequence += 1
 peer.demolish.rpc_id(1,building.grid_position,sequence,str(building.get_instance_id()))
 await create_timer(0.1).timeout

func run() -> void:
 test_port = 24874
 host = launch(false)
 await wait_join(host)
 code = host.local_room
 if code.is_empty(): check(false,"host joins"); quit(1); return
 ui = host.get_node("ClientUI")
 remote = guest()
 await wait_join(remote)
 var guest_ui: ValleyClientUI = remote.get_node("ClientUI")
 ui.set_physics_process(false)
 guest_ui.set_physics_process(false)
 host.select_profession.rpc_id(1,"builder")
 remote.select_profession.rpc_id(1,"farmer")
 await create_timer(0.2).timeout
 var room: Dictionary = ui.local_server.rooms[code]
 world = room.world
 save = world.get_node("SaveManager")
 var grid: GridManager = world.get_node("GridManager")
 var bank: Node = world.get_node("Inventory")
 first = room.players[host.multiplayer.get_unique_id()]
 second = room.players[remote.multiplayer.get_unique_id()]
 var crop: Building = save.create_building(save.get_building_data("crop"),Vector2i(25,22),{})
 var tree: Building = save.create_building(save.get_building_data("rain_tree"),Vector2i(25,25),{})
 save.room_metadata["owners"] = {"25,22":first.identity,"25,25":first.identity}
 var at: Vector3 = world.get_node("FarmWork").world(Vector2i(25,23))
 first.position = [at.x,at.z]
 second.position = [at.x,at.z]
 first.direction = [0.0,0.0]
 second.direction = [0.0,0.0]
 var before: int = bank.money
 await remove(host,crop)
 check(grid.get_building(crop.grid_position) == crop and bank.money == before,"Builder cannot remove own Farmer crop")
 ui.local_server.publish_world(code)
 ui.local_server.publish_players(code)
 await create_timer(0.2).timeout
 var replica: Building = guest_ui.world.get_node("GridManager").get_building(crop.grid_position)
 check(guest_ui.game_interface.removal.describe(replica).allowed,"Farmer client can review another player's crop for removal")
 await remove(remote,crop)
 check(grid.get_building(Vector2i(25,22)) == null,"Farmer removes host-owned crop")
 check(not save.room_metadata.owners.has("25,22"),"Cross-owner removal clears placement metadata")
 var refunded: int = bank.money
 remote.demolish.rpc_id(1,Vector2i(25,22),sequence)
 await create_timer(0.1).timeout
 check(bank.money == refunded,"Cross-owner replay cannot duplicate refunds")
 second.position = [tree.global_position.x,tree.global_position.z-4]
 await remove(remote,tree)
 check(grid.get_building(tree.grid_position) == tree,"Farmer cannot remove a Woodcutter tree")
 remote.select_profession.rpc_id(1,"woodcutter")
 await create_timer(0.15).timeout
 await remove(remote,tree)
 check(grid.get_building(Vector2i(25,25)) == null,"Switching to Woodcutter permits removing another player's tree")
 # Shared starter objects have no individual owner and use the same role check.
 var shared: Building = save.create_building(save.get_building_data("crop"),Vector2i(25,22),{})
 second.position = [shared.global_position.x,shared.global_position.z+4]
 remote.select_profession.rpc_id(1,"farmer")
 await create_timer(0.15).timeout
 await remove(remote,shared)
 check(grid.get_building(Vector2i(25,22)) == null,"Matching profession can remove ownerless shared crops")
 # Confirmation must recheck the profession on the host.
 crop = save.create_building(save.get_building_data("crop"),Vector2i(25,22),{})
 remote.select_profession.rpc_id(1,"builder")
 await create_timer(0.15).timeout
 await remove(remote,crop)
 check(grid.get_building(crop.grid_position) == crop,"Switching profession before confirming cannot bypass host checks")
 var road: Building = save.create_building(save.get_building_data("mud_road"),Vector2i(27,25),{})
 save.room_metadata.owners["27,25"] = first.identity
 second.position = [road.global_position.x,road.global_position.z-4]
 await remove(remote,road)
 check(grid.get_building(Vector2i(27,25)) == null,"Builder removes another Builder's isolated road")
 var cafe: ProductionBuilding = save.create_building(save.get_building_data("cafe"),Vector2i(25,25),{"legacy_road_exempt":true})
 second.position = [cafe.global_position.x,cafe.global_position.z-4]
 cafe.manual_orders = [{"identity":first.identity,"name":"Host","recipe":cafe.active_recipe(),"supplies":{},"state":"waiting","outputs":{}}]
 await remove(remote,cafe)
 check(grid.get_building(cafe.grid_position) == cafe,"Matching Builder still cannot destroy a workshop with queued orders")
 cafe.manual_orders.clear()
 var old_position: Array = second.position.duplicate()
 second.position = [-1000.0,-1000.0]
 await remove(remote,cafe)
 check(grid.get_building(cafe.grid_position) == cafe,"Profession permission does not bypass distance requirements")
 second.position = old_position
 await remove(remote,cafe)
 check(grid.get_building(Vector2i(25,25)) == null,"Builder removes shared production building after orders are cleared")
 await stop_guest(remote)
 await stop(host)
 for suffix: String in ["", ".bak", ".bak2", ".tmp"]: DirAccess.remove_absolute(ProjectSettings.globalize_path(Library.ROOT+code+".json"+suffix))
 print("PROFESSION REMOVAL RESULT: %s failures" % failures)
 quit(1 if failures else 0)
