extends "res://Tests/friends_save_continue_integration.gd"
const RoadHelp = preload("res://Scripts/Multiplayer/valley_road_construction.gd")

func run() -> void:
 test_port = 24873
 var host := launch(false)
 await wait_join(host)
 code = host.local_room
 if code.is_empty(): check(false,"host joins"); quit(1); return
 var ui: ValleyClientUI = host.get_node("ClientUI")
 var remote := guest()
 await wait_join(remote)
 var guest_ui: ValleyClientUI = remote.get_node("ClientUI")
 host.select_profession.rpc_id(1,"builder")
 remote.select_profession.rpc_id(1,"builder")
 await create_timer(0.2).timeout
 ui.set_process(false)
 ui.set_physics_process(false)
 guest_ui.set_process(false)
 guest_ui.set_physics_process(false)
 var room: Dictionary = ui.local_server.rooms[code]
 var world: Node3D = room.world
 var save: Node = world.get_node("SaveManager")
 var services: SoloServices = world.get_node("SoloServices")
 services.set_process(false)
 var first: Dictionary = room.players[host.multiplayer.get_unique_id()]
 var second: Dictionary = room.players[remote.multiplayer.get_unique_id()]
 var first_wallet := ValleyPersonalRules.account(world,str(first.identity))
 var second_wallet := ValleyPersonalRules.account(world,str(second.identity))
 check(first_wallet.role == "builder" and second_wallet.role == "builder","Two connected friends can both be Builder simultaneously")
 first_wallet.inventory["wood"] = 10
 second_wallet.inventory["wood"] = 10
 first_wallet.equipped = "wood"
 second_wallet.equipped = "wood"
 var first_money: int = first_wallet.money
 var second_money: int = second_wallet.money
 var at: Vector3 = world.get_node("FarmWork").world(Vector2i(25,24))
 first.position = [at.x,at.z]
 second.position = [at.x+4,at.z]
 first.direction = [0.0,0.0]
 second.direction = [0.0,0.0]
 host.build.rpc_id(1,"mud-road",Vector2i(25,25),100)
 remote.build.rpc_id(1,"mud-road",Vector2i(26,25),100)
 await create_timer(0.2).timeout
 var grid: GridManager = world.get_node("GridManager")
 var road_a: Building = grid.get_building(Vector2i(25,25))
 var road_b: Building = grid.get_building(Vector2i(26,25))
 check(road_a != null and road_b != null,"Both Builders place separate roads at the same time")
 if road_a == null or road_b == null: await stop_guest(remote); await stop(host); quit(1); return
 check(int(first_wallet.inventory.wood) == 9 and int(second_wallet.inventory.wood) == 9,"Each road charges its placing player's one wood once")
 check(int(first_wallet.money) == first_money-5 and int(second_wallet.money) == second_money-5,"Each road charges its own player's five dollars once")
 var first_nonce := str(first.nonce)
 var second_nonce := str(second.nonce)
 # Cover the builder already carrying the second road's paid wood.
 services.construction.target = road_b
 services.construction.cargo = {"wood":1}
 road_b.construction.reserved["wood"] = 0
 ui.local_server.publish_world(code)
 ui.local_server.publish_players(code)
 await create_timer(0.2).timeout
 var hint: Dictionary = ui.guidance.describe(ui.world.get_node("GridManager").get_building(road_a.grid_position))
 check(hint.allowed and hint.action == "construction","Unfinished road shows manual prepaid-wood delivery action")
 host.help_construction.rpc_id(1,road_a.grid_position,101,first_nonce)
 remote.help_construction.rpc_id(1,road_b.grid_position,101,second_nonce)
 await create_timer(0.15).timeout
 check(bool(road_a.construction.get("manual_assembly",false)) and bool(road_b.construction.get("manual_assembly",false)),"Both manual roads start independent assembly timers")
 check(int(road_a.construction.delivered.wood) == 1 and int(road_b.construction.delivered.wood) == 1,"Reserved and already-carried wood both deliver exactly once")
 check(services.construction.cargo.is_empty(),"Taking over delivery removes NPC cargo without duplicating wood")
 check(int(first_wallet.inventory.wood) == 9 and int(second_wallet.inventory.wood) == 9,"Delivering while holding wood does not charge another piece")
 host.help_construction.rpc_id(1,road_a.grid_position,101,first_nonce)
 host.help_construction.rpc_id(1,road_a.grid_position,102,first_nonce)
 await create_timer(0.12).timeout
 check(int(first_wallet.inventory.wood) == 9 and int(road_a.construction.delivered.wood) == 1,"Repeated clicks cannot spend or duplicate road materials")
 services.construction.advance_manual(2.99)
 check(not road_a.construction.is_empty() and not road_b.construction.is_empty(),"Neither road completes before its three-second assembly time")
 check(save.save_game() and save.load_game(),"Manual delivery and both partial timers survive disk save/reload")
 road_a = grid.get_building(Vector2i(25,25))
 road_b = grid.get_building(Vector2i(26,25))
 services.construction.advance_manual(0.02)
 check(road_a.construction.is_empty() and road_b.construction.is_empty(),"Both roads finish together after three seconds without NPC travel or queue delay")
 first_wallet = ValleyPersonalRules.account(world,str(first.identity))
 second_wallet = ValleyPersonalRules.account(world,str(second.identity))
 check(int(first_wallet.inventory.wood) == 9 and int(second_wallet.inventory.wood) == 9,"Completion and reload preserve one-time material charges")
 check(RoadHelp.deliver(world,first,road_a.grid_position).contains("already complete"),"Finished road rejects further deliveries")
 # Failed saves and distance checks cannot consume reserved wood.
 host.build.rpc_id(1,"mud-road",Vector2i(27,25),103)
 await create_timer(0.15).timeout
 var road_c: Building = grid.get_building(Vector2i(27,25))
 check(road_c != null,"Third isolated regression road placed")
 var old_position: Array = first.position.duplicate()
 first.position = [-1000.0,-1000.0]
 check(RoadHelp.deliver(world,first,road_c.grid_position).contains("closer"),"Remote road delivery is rejected")
 first.position = old_position
 var path: String = save.save_path
 save.save_path = "user://missing-road-test-directory/blocked.json"
 check(RoadHelp.deliver(world,first,road_c.grid_position).contains("restored"),"Failed delivery save reports rollback")
 save.save_path = path
 road_c = grid.get_building(Vector2i(27,25))
 check(not bool(road_c.construction.get("manual_assembly",false)) and int(road_c.construction.reserved.wood) == 1,"Failed delivery restores reserved wood and unstarted timer")
 # A production farm must finish construction before its recipe menu opens.
 save.create_building(save.get_building_data("mud_road"),Vector2i(25,26),{})
 var near_farm: Vector3 = world.get_node("FarmWork").world(Vector2i(25,26))
 first.position = [near_farm.x,near_farm.z]
 host.select_profession.rpc_id(1,"dairy")
 await create_timer(0.15).timeout
 first_wallet = ValleyPersonalRules.account(world,str(first.identity))
 var before_farm_wood: int = first_wallet.inventory.wood
 host.build.rpc_id(1,"turkey_ranch",Vector2i(25,27),104)
 await create_timer(0.15).timeout
 var farm: Building = grid.get_building(Vector2i(25,27))
 check(farm != null and not farm.construction.is_empty(),"Turkey farm begins as an unfinished construction site")
 if farm == null: await stop_guest(remote); await stop(host); quit(1); return
 check(int(first_wallet.inventory.wood) == before_farm_wood-5,"Turkey farm's five wood are paid once at placement")
 ui.local_server.publish_world(code)
 ui.local_server.publish_players(code)
 await create_timer(0.2).timeout
 var replica_farm: Building = ui.world.get_node("GridManager").get_building(farm.grid_position)
 hint = ui.guidance.describe(replica_farm)
 check(hint.allowed and hint.action == "construction","Unfinished turkey farm offers material delivery instead of turkey recipes")
 ui.game_interface.open_production(farm.grid_position)
 check(ui.game_interface.menu != "Production","Direct production-menu requests cannot open an unfinished farm")
 var denied: String = preload("res://Scripts/Multiplayer/valley_manual_production.gd").select(world,first,farm.grid_position,farm.building_data.recipes[0].recipe_id)
 check(denied.begins_with("Approach"),"Host rejects cooking orders until construction is finished")
 # The helper accounts for both reserved materials and an NPC's partial load.
 services.construction.target = farm
 services.construction.cargo = {"wood":3}
 farm.construction.reserved["wood"] = 2
 host.help_construction.rpc_id(1,farm.grid_position,105,first_nonce)
 await create_timer(0.15).timeout
 check(int(farm.construction.delivered.wood) == 5 and bool(farm.construction.manual_assembly),"Turkey farm accepts all five prepaid wood, including partial NPC cargo")
 check(int(first_wallet.inventory.wood) == before_farm_wood-5,"Manual farm delivery does not charge another five wood")
 var build_time: float = farm.construction.duration
 services.construction.advance_manual(build_time-0.05)
 check(not farm.construction.is_empty(),"Farm waits for its full construction duration")
 services.construction.advance_manual(0.06)
 check(farm.is_operational(),"Farm becomes operational after construction completes")
 ui.local_server.publish_world(code)
 ui.local_server.publish_players(code)
 await create_timer(0.2).timeout
 replica_farm = ui.world.get_node("GridManager").get_building(farm.grid_position)
 check(ui.guidance.describe(replica_farm).action == "production","Completed turkey farm now offers the illustrated production menu")
 ui.game_interface.open_production(farm.grid_position)
 check(ui.game_interface.menu == "Production" and ui.actions_panel.visible,"Turkey recipe cards open only after the farm is built")
 ui.game_interface.close_menu()
 await stop_guest(remote)
 await stop(host)
 for suffix: String in ["", ".bak", ".bak2", ".tmp"]: DirAccess.remove_absolute(ProjectSettings.globalize_path(Library.ROOT+code+".json"+suffix))
 print("MANUAL ROAD RESULT: %s failures" % failures)
 quit(1 if failures else 0)
