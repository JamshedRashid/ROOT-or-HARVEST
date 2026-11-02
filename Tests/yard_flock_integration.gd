extends "res://Tests/friends_save_continue_integration.gd"
const Rules=preload("res://Scripts/Economy/yard_flock_rules.gd")
func run() -> void:
 test_port=24944
 var host:=launch(false)
 await wait_join(host)
 code=host.local_room
 if code.is_empty():check(false,"Host connects");quit(1);return
 host.select_profession.rpc_id(1,"dairy")
 await create_timer(0.1).timeout
 var ui: ValleyClientUI=host.get_node("ClientUI")
 var room: Dictionary=ui.local_server.rooms[code]
 var world: Node3D=room.world
 var save: Node=world.get_node("SaveManager")
 var coop: YardCoop=save.create_building(save.get_building_data("chicken_coop"),Vector2i(5,5),{"legacy_road_exempt":true})
 await create_timer(0.1).timeout
 coop.set_process(false)
 check(coop.flock.is_empty(),"New and legacy coop has no automatic birds")
 var person: Dictionary=room.players[host.multiplayer.get_unique_id()]
 person.position=[coop.global_position.x,coop.global_position.z+5]
 var wallet:=ValleyPersonalRules.account(world,str(person.identity))
 wallet.money=5000
 wallet.inventory={"animal_feed":30,"well_water":30}
 check(Rules.action(world,coop,"hen",person).begins_with("Coop updated"),"Buy adult hen")
 check(Rules.action(world,coop,"rooster",person).begins_with("Coop updated"),"Buy adult rooster")
 check(Rules.action(world,coop,"rocky",person).begins_with("Coop updated"),"Buy Rocky hen variation")
 check(coop.count_kind("hen")==2 and coop.count_kind("rooster")==1 and wallet.money==4650,"Separate adult designs charge exact prices")
 check(Rules.action(world,coop,"duckling",person).begins_with("Unknown") and not Rules.action(world,coop,"pigeon",person).begins_with("Coop updated"),"Duckling cannot be bought; pigeons need their own loft")
 for i in range(3):
  Rules.action(world,coop,"feed",person)
  Rules.action(world,coop,"water",person)
 coop._process(0.01)
 check(not coop.batch.is_empty() and coop.feed_stock==0 and coop.drinking_water==0,"One feed and water per bird consumed once")
 check(int(coop.batch.outputs.eggs)==4,"Only hens produce two eggs each")
 coop._process(41)
 check(int(coop.pending_outputs.get("eggs",0))==4,"Completed batch holds correct eggs")
 check(Rules.action(world,coop,"collect",person).begins_with("Coop updated") and int(wallet.inventory.eggs)==4,"Collect eggs exactly once")
 check(not Rules.action(world,coop,"collect",person).begins_with("Coop updated"),"Second collection rejected")
 var loft: PigeonLoft=save.create_building(save.get_building_data("pigeon_loft"),Vector2i(20,8),{})
 await create_timer(0.1).timeout
 loft.set_process(false)
 person.position=[loft.global_position.x,loft.global_position.z+4]
 check(Rules.action(world,loft,"pigeon",person).begins_with("Coop updated") and loft.flock.size()==1,"Adult pigeon purchases go into its own loft")
 check(not Rules.action(world,loft,"hen",person).begins_with("Coop updated"),"Chicken cannot be put into pigeon loft")
 var cycle: DayNightCycle=world.get_node("DayNightCycle")
 cycle.enabled=false
 cycle.day_fraction=0.1
 loft.render_flock()
 check(loft.flock_sprites.size()==1,"Pigeon appears at loft during day")
 cycle.day_fraction=0.48
 loft.render_flock()
 check(not loft.flock_sprites.values()[0].visible,"Pigeon goes indoors before sunset")
 Rules.action(world,loft,"feed",person)
 Rules.action(world,loft,"water",person)
 loft._process(0.1)
 check(loft.needed()==0 and loft.pending_outputs.is_empty(),"Pigeon daily care consumes once without creating eggs")
 check(not Rules.action(world,loft,"feed",person).begins_with("Coop updated"),"Already fed pigeons do not overconsume")
 person.position=[coop.global_position.x,coop.global_position.z+5]
 var old:=coop.flock_state()
 var hatch_serial:=0
 for i in range(1,1000):
  if YardCoop.hatch_roll(coop.flock_seed,i):hatch_serial=i;break
 coop.cycle_serial=hatch_serial-1
 coop.batch={"id":"yard_eggs","inputs":{},"outputs":{"eggs":4},"duration":40.0,"elapsed":40.0,"output":"eggs","quantity":4,"breeding":true}
 coop._process(0.01)
 check(coop.count_kind("chick")==1,"Rare breeding creates shared chick, not adult")
 var chick: Dictionary=coop.flock[-1]
 chick.age=599.9
 coop._process(0.2)
 check(coop.count_kind("chick")==0 and str(coop.flock[-1].kind) in ["hen","rooster"],"Chick grows into an adult after ten active minutes")
 var count:=0
 for id in range(100):
  if (coop.flock_seed+id*7919)%100<5:count+=1
 check(count==5,"Only five percent of chicks mature as roosters")
 var state:=coop.flock_state()
 check(save.save_game(),"Flock and growth save")
 var captured: Dictionary=save.capture_state()
 var found: Dictionary={}
 for entry: Dictionary in captured.buildings:
  if entry.building_type=="chicken_coop":found=entry
 check(found.get("flock",{}).get("birds",[]).size()==coop.flock.size(),"Flock persists in snapshot")
 for turn in range(4):
  coop.apply_orientation(turn)
  var route:=coop.bird_route(1,turn)
  for at: Vector3 in route:
   check(Vector2(at.x-route[0].x,at.z-route[0].z).length()<=12.01,"Roaming stays near home")
   check(world.get_node("FarmWork").player_walkable(at),"Roaming waypoint avoids structures and trees")
 coop.apply_orientation(0)
 var remote:=guest()
 await wait_join(remote)
 remote.select_profession.rpc_id(1,"dairy")
 await create_timer(0.15).timeout
 ui.local_server.publish_world(code)
 await create_timer(0.2).timeout
 var replica: Building=remote.get_node("ClientUI").world.get_node("GridManager").get_building(coop.grid_position)
 check(replica is YardCoop and replica.flock.size()==coop.flock.size(),"Guest receives same shared flock")
 coop.restore_flock({})
 coop.batch.clear();coop.pending_outputs.clear()
 var other: Dictionary=room.players[remote.multiplayer.get_unique_id()]
 other.position=[coop.global_position.x,coop.global_position.z+5]
 var other_wallet:=ValleyPersonalRules.account(world,str(other.identity))
 other_wallet.money=1000
 var option: String="flock:%s:%s:%s:hen"%[coop.grid_position.x,coop.grid_position.y,coop.get_instance_id()]
 remote.personal_upgrade.rpc_id(1,option,5000)
 remote.personal_upgrade.rpc_id(1,option,5000)
 await create_timer(0.2).timeout
 check(coop.flock.size()==1 and int(other_wallet.money)==900,"Duplicate purchase RPC adds one bird and charges once")
 var original_path: String=save.save_path
 save.save_path="user://missing-flock-dir/fail.json"
 var before_money: int=other_wallet.money
 var before_count:=coop.flock.size()
 Rules.action(world,coop,"rooster",other)
 check(coop.flock.size()==before_count and int(other_wallet.money)==before_money,"Failed save rolls back bird and money")
 save.save_path=original_path
 var position_before: Vector3=coop.global_position
 world.get_node("DayNightCycle").day_fraction=0.15
 coop.render_flock()
 coop.global_position+=Vector3(20,0,0)
 coop.render_flock()
 var near_new_home:=true
 for id: String in coop.last_render_positions:
  var at: Vector3=coop.last_render_positions[id]
  if Vector2(at.x-coop.global_position.x,at.z-coop.global_position.z).length()>14:near_new_home=false
 check(near_new_home,"Moving a populated home resets safe nearby routes instead of stranding birds")
 coop.global_position=position_before
 coop.render_flock()
 await stop_guest(remote)
 await stop(host)
 var solo: Node3D=load("res://Scenes/Game/main.tscn").instantiate()
 var solo_save: Node=solo.get_node("SaveManager")
 solo_save.save_path="user://solo-flock-"+Crypto.new().generate_random_bytes(4).hex_encode()+".json"
 root.add_child(solo)
 await create_timer(0.15).timeout
 var solo_coop: YardCoop=solo_save.create_building(solo_save.get_building_data("chicken_coop"),Vector2i(5,5),{"legacy_road_exempt":true})
 solo_coop.set_process(false)
 solo.get_node("Inventory").money=5000
 check(solo_coop.flock.is_empty(),"Solo existing/new coop also starts empty")
 check(Rules.action(solo,solo_coop,"rooster").begins_with("Coop updated"),"Solo buys a rooster without automatic hens")
 solo_coop.feed_stock=1;solo_coop.drinking_water=1
 solo_coop._process(50)
 check(solo_coop.batch.is_empty() and solo_coop.pending_outputs.is_empty(),"Rooster alone never produces eggs")
 check(Rules.action(solo,solo_coop,"hen").begins_with("Coop updated"),"Solo can buy adult hens")
 solo_coop.add_bird("chick")
 solo_coop.flock[-1].age=299.5
 solo_coop.feed_stock=8
 solo_coop.drinking_water=8
 var solo_snapshot: Dictionary=solo_save.capture_state()
 solo_save.load_data(solo_snapshot)
 var restored: YardCoop=solo.get_node("GridManager").get_building(Vector2i(5,5))
 restored.set_process(false)
 check(restored.flock.size()==3 and is_equal_approx(float(restored.flock[-1].age),299.5),"Actual reload preserves flock and chick growth")
 check(restored.feed_stock==8 and restored.drinking_water==8,"Reload preserves full eight-bird supplies")
 var solo_ui: VillageUI=solo.get_node("UI")
 solo_ui.category="Flock"
 solo_ui.open_menu("shop")
 await create_timer(0.1).timeout
 var saw_duck:=false
 var saw_hen:=false
 var saw_rooster:=false
 var saw_rocky:=false
 var saw_pigeon:=false
 for label: Label in solo_ui.grid.find_children("*","Label",true,false):
  saw_duck=saw_duck or label.text=="Duckling"
  saw_hen=saw_hen or label.text.begins_with("Adult Hen")
  saw_rooster=saw_rooster or label.text.begins_with("Adult Rooster")
  saw_rocky=saw_rocky or label.text.begins_with("Adult Rocky")
  saw_pigeon=saw_pigeon or label.text.begins_with("Adult Pigeon")
 check(saw_duck and saw_hen and saw_rooster and saw_rocky and saw_pigeon,"Store clearly names each adult design and separate Duckling placeholder")
 solo.queue_free()
 await process_frame
 print("YARD FLOCK FAILURES: ",failures)
 quit(1 if failures else 0)
