extends "res://Tests/friends_save_continue_integration.gd"
const Barns=preload("res://Scripts/Economy/cow_barn_rules.gd")
func free_cell(world: Node) -> Vector2i:
 for y in range(8,28):
  for x in range(8,28):
   var cell:=Vector2i(x,y)
   if world.get_node("GridManager").can_place_footprint(cell,Vector2i(4,4)):return cell
 return Vector2i(-1,-1)
func run() -> void:
 root.size=Vector2i(1280,800)
 var solo: Node3D=load("res://Scenes/Game/main.tscn").instantiate()
 var save: Node=solo.get_node("SaveManager")
 save.save_path="user://barn-test-"+Crypto.new().generate_random_bytes(6).hex_encode()+".json"
 root.add_child(solo)
 await process_frame
 var bank: Node=solo.get_node("Inventory")
 bank.money=10000
 bank.resources["animal_feed"]=100
 bank.resources["well_water"]=100
 var cell:=free_cell(solo)
 var barn: CowBarn=save.create_building(save.get_building_data("cow_barn"),cell,{"legacy_road_exempt":true})
 barn.set_process(false)
 check(barn.cow_count==0 and barn.capacity()==2,"Level-one barn starts empty with two capacity")
 for level in range(1,4):
  check(barn.barn_level==level and barn.capacity()==level*2,"Correct level and cow capacity")
  while barn.cow_count<barn.capacity():check(Barns.action(solo,barn,"buy").contains("updated"),"Separate cow purchase succeeds")
  var balance: int=bank.money
  check(Barns.action(solo,barn,"buy").contains("full") and bank.money==balance,"Full barn rejects purchase without charging")
  if level<3:check(Barns.action(solo,barn,"upgrade").contains("updated"),"Barn upgrades without changing footprint")
 check(barn.herd.size()==6,"Level-three yard shows six separated cows")
 check(not solo.get_node("BuildingPlacement").removal_problem(barn).is_empty(),"Occupied barn cannot silently delete cows")
 for i in range(6):
  Barns.action(solo,barn,"feed")
  Barns.action(solo,barn,"water")
 var feed_before: int=bank.resources.animal_feed
 Barns.action(solo,barn,"feed")
 check(bank.resources.animal_feed==feed_before and barn.feed_stock==6 and barn.drinking_water==6,"Feed and water cannot overfill")
 check(save.save_game() and save.load_game(),"Barn with partial input stocks saves and reloads")
 barn=solo.get_node("GridManager").get_building(cell)
 barn.set_process(false)
 check(barn.barn_level==3 and barn.cow_count==6 and barn.feed_stock==6 and barn.drinking_water==6,"Reload preserves capacity, purchased cows and all six inputs")
 barn.tick_barn(0)
 check(barn.feed_reserved and barn.cycle_cows==6 and barn.feed_stock==0 and barn.drinking_water==0,"Six cows reserve six feed and six water once")
 barn.tick_barn(12)
 check(Barns.action(solo,barn,"buy").contains("batch"),"Herd cannot change during a batch")
 check(save.save_game() and save.load_game(),"In-progress cow batch survives reload")
 barn=solo.get_node("GridManager").get_building(cell)
 barn.set_process(false)
 check(barn.feed_reserved and barn.cycle_cows==6 and is_equal_approx(barn.milk_progress,12),"Cycle progress and herd reservation preserved")
 barn.tick_barn(100)
 check(barn.milk_ready and int(bank.harvest_goods(barn).get("milk",0))==6,"Ready milk scales with cows in the cycle")
 check(Barns.action(solo,barn,"collect").contains("full") and barn.milk_ready,"Full Solo storage keeps ready milk safe")
 bank.storage_limit=1000 # Provide room after verifying the storage guard.
 var milk_before: int=bank.resources.get("milk",0)
 Barns.action(solo,barn,"collect")
 Barns.action(solo,barn,"collect")
 check(int(bank.resources.milk)==milk_before+6 and not barn.milk_ready,"Milk collects exactly once")
 barn.tick_barn(100)
 check(not barn.feed_reserved,"Next cycle waits for fresh inputs")
 solo.queue_free()
 await process_frame
 test_port=24955
 var host:=launch(false)
 await wait_join(host)
 code=host.local_room
 var ui: ValleyClientUI=host.get_node("ClientUI")
 var room: Dictionary=ui.local_server.rooms[code]
 var world: Node3D=room.world
 var server_save: Node=world.get_node("SaveManager")
 cell=free_cell(world)
 barn=server_save.create_building(server_save.get_building_data("cow_barn"),cell,{"legacy_road_exempt":true})
 barn.set_process(false)
 var remote:=guest()
 await wait_join(remote)
 remote.select_profession.rpc_id(1,"dairy")
 await create_timer(0.1).timeout
 var person: Dictionary=room.players[remote.multiplayer.get_unique_id()]
 var wallet:=ValleyPersonalRules.account(world,str(person.identity))
 wallet.money=5000
 var at: Vector3=world.get_node("FarmWork").world(cell)
 person.position=[at.x,at.z]
 var option: String="barn:%s:%s:%s:buy" % [cell.x,cell.y,barn.get_instance_id()]
 remote.personal_upgrade.rpc_id(1,option,100)
 remote.personal_upgrade.rpc_id(1,option,100)
 await create_timer(0.2).timeout
 check(barn.cow_count==1 and wallet.money==4750,"Duplicate remote cow purchase charges once")
 ui.local_server.publish_world(code)
 await create_timer(0.2).timeout
 var replica: CowBarn=remote.get_node("ClientUI").world.get_node("GridManager").get_building(cell)
 check(replica.cow_count==1 and replica.barn_level==1,"Owned cows and barn level replicate")
 option="barn:%s:%s:%s:upgrade" % [cell.x,cell.y,barn.get_instance_id()]
 remote.personal_upgrade.rpc_id(1,option,101)
 await create_timer(0.2).timeout
 check(barn.barn_level==2 and barn.cow_count==1 and wallet.money==4250,"Remote upgrade increases capacity and preserves cow")
 var path: String=server_save.save_path
 server_save.save_path="user://missing-barn-dir/fail.json"
 var before: int=wallet.money
 check(Barns.action(world,barn,"buy",person).contains("restored"),"Failed save rejects cow purchase")
 check(barn.cow_count==1 and wallet.money==before,"Failed cow purchase restores money and herd")
 server_save.save_path=path
 remote.select_profession.rpc_id(1,"farmer")
 await create_timer(0.1).timeout
 check(Barns.action(world,barn,"buy",person).contains("Dairy Farmer"),"Host enforces cow-management profession")
 person.position=[at.x,at.z]
 wallet.inventory={"animal_feed":2,"well_water":2}
 wallet.equipped="animal_feed"
 remote.use_tool.rpc_id(1,cell,102)
 remote.use_tool.rpc_id(1,cell,102)
 await create_timer(0.2).timeout
 check(barn.feed_stock==1 and int(wallet.inventory.animal_feed)==1,"Other professions can deliver exactly one feed without duplicate charges")
 remote.select_profession.rpc_id(1,"dairy")
 await create_timer(0.1).timeout
 person.position=[at.x,at.z]
 barn.feed_stock=0
 barn.feed_reserved=true
 barn.cycle_cows=1
 barn.milk_ready=true
 server_save.room_metadata.get_or_add("owners",{})["%s,%s" % [cell.x,cell.y]]="another-builder"
 var milk_before_remote: int=wallet.inventory.get("milk",0)
 remote.request_gather.rpc_id(1,cell,103)
 remote.request_gather.rpc_id(1,cell,103)
 await create_timer(0.2).timeout
 check(int(wallet.inventory.get("milk",0))==milk_before_remote+1 and not barn.milk_ready,"Same-profession milk collection works across owners exactly once")
 await stop_guest(remote)
 await stop(host)
 print("COW BARN FAILURES: ",failures)
 quit(1 if failures else 0)
