extends "res://Tests/friends_save_continue_integration.gd"
func run() -> void:
 test_port = 24913
 var host := launch(false,"Boat levels test")
 await wait_join(host)
 code = host.local_room
 if code.is_empty(): check(false,"Host starts"); quit(1); return
 var ui: ValleyClientUI = host.get_node("ClientUI")
 var world: Node3D = ui.local_server.rooms[code].world
 var person: Dictionary = ui.local_server.rooms[code].players[host.multiplayer.get_unique_id()]
 var boat: TradeBoat = world.get_node("TradeBoat")
 var wallet := ValleyPersonalRules.account(world,str(person.identity))
 wallet.money = 5000
 var initial_bank: int = world.get_node("Inventory").money
 var old_position: Array = person.position.duplicate()
 person.position = [boat.home_position.x-2,boat.home_position.z+3.1]
 person.velocity = [0.0,0.0]
 var work: FarmWork = world.get_node("FarmWork")
 check(preload("res://Scripts/Multiplayer/valley_motion.gd").clear_at(work,Vector3(boat.home_position.x-2,work.height(),boat.home_position.z+3.1)),"Host movement permits walking to offshore landing")
 var request := int(person.last_request)+1
 host.personal_upgrade.rpc_id(1,"dock",request)
 host.personal_upgrade.rpc_id(1,"dock",request)
 await create_timer(0.25).timeout
 check(boat.dock_level == 2 and int(wallet.money) == 4550,"Level 2 upgrade charges once despite duplicate request")
 check(ui.world.get_node("TradeBoat").capacity() == 20,"Level 2 capacity synchronizes to client")
 host.personal_upgrade.rpc_id(1,"dock",request+1)
 await create_timer(0.25).timeout
 check(boat.dock_level == 3 and boat.capacity() == 30 and int(wallet.money)==3650,"Level 3 upgrade costs 900 and unlocks 30 goods")
 check(world.get_node("Inventory").money == initial_bank,"Personal upgrade never spends shared village bank")
 host.personal_upgrade.rpc_id(1,"dock",request+2)
 await create_timer(0.15).timeout
 check(boat.dock_level == 3 and int(wallet.money)==3650,"Maximum level rejects another charge")
 var save: Node = world.get_node("SaveManager")
 var snapshot: Dictionary = save.capture_state()
 check(int(snapshot.boat.dock_level)==3,"Upgrade level persists in saved village")
 boat.dock_level=1
 wallet.money=0
 var result: String=preload("res://Scripts/Economy/boat_upgrade.gd").purchase(world,person)
 check(boat.dock_level==1 and result.contains("Not enough"),"Insufficient funds cannot upgrade")
 wallet.money=5000
 boat.state="LOADING"
 result=preload("res://Scripts/Economy/boat_upgrade.gd").purchase(world,person)
 check(boat.dock_level==1 and wallet.money==5000 and result.contains("return"),"Busy boat upgrade cannot alter a trip")
 boat.state="IDLE"
 person.position=old_position
 result=preload("res://Scripts/Economy/boat_upgrade.gd").purchase(world,person)
 check(boat.dock_level==1 and wallet.money==5000 and result.contains("Walk"),"Host rejects remote upgrade away from landing")
 await stop(host)
 print("BOAT LEVEL MULTIPLAYER RESULT: %s failures" % failures)
 quit(1 if failures else 0)
