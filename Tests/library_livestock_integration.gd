extends "res://Tests/friends_save_continue_integration.gd"
const Barns=preload("res://Scripts/Economy/cow_barn_rules.gd")
const Flocks=preload("res://Scripts/Economy/yard_flock_rules.gd")
func cell_for(world: Node, size: Vector2i) -> Vector2i:
 for y in range(3,28):
  for x in range(3,28):
   if world.get_node("GridManager").can_place_footprint(Vector2i(x,y),size):return Vector2i(x,y)
 return Vector2i(-1,-1)
func run() -> void:
 test_port=24949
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
 var person: Dictionary=room.players[host.multiplayer.get_unique_id()]
 var wallet:=ValleyPersonalRules.account(world,str(person.identity))
 wallet.money=10000
 wallet.inventory={"animal_feed":100,"well_water":100}
 var saved_cells: Array[Vector2i]=[]
 for family: String in ["cow","goat","sheep"]:
  var cell:=cell_for(world,Vector2i(4,4))
  var barn: CowBarn=save.create_building(save.get_building_data(family+"_barn"),cell,{"legacy_road_exempt":true})
  barn.set_process(false)
  person.position=[barn.global_position.x,barn.global_position.z+5]
  check(barn.family()==family and barn.cow_count==0,"Matching empty "+family+" barn")
  var before: int=wallet.money
  for breed: String in barn.breeds():check(Barns.action(world,barn,"buy_"+breed,person).contains("updated"),"Purchase "+breed)
  check(wallet.money==before-barn.cow_count*250,"Exact animal price")
  check(not Barns.action(world,barn,"buy_RedFox",person).contains("updated"),"Wrong species rejected")
  for i in range(barn.cow_count):
   Barns.action(world,barn,"feed",person)
   Barns.action(world,barn,"water",person)
  barn.tick_barn(0)
  barn.tick_barn(barn.milk_interval+1)
  check(barn.milk_ready and barn.feed_stock==0 and barn.drinking_water==0,"Exact cycle inputs and ready "+barn.product())
  var quantity:=barn.cow_count
  var existing: int=wallet.inventory.get(barn.product(),0)
  Barns.action(world,barn,"collect",person)
  Barns.action(world,barn,"collect",person)
  check(int(wallet.inventory.get(barn.product(),0))==existing+quantity,"Collect species product exactly once")
  saved_cells.append(cell)
 check(save.save_game() and save.load_game(),"Real save/reload of all purchased breeds")
 for cell: Vector2i in saved_cells:
  var barn: CowBarn=world.get_node("GridManager").get_building(cell)
  barn.set_process(false)
  check(barn.cow_designs==barn.breeds(),"Purchased breed identity survives reload: "+barn.family())
  var cycle: Node=world.get_node("DayNightCycle")
  cycle.day_fraction=0.25
  barn._process(0)
  check(barn.herd.all(func(animal):return animal.visible),"Herd visible inside yard by day")
  cycle.day_fraction=0.75
  barn._process(0)
  check(barn.herd.all(func(animal):return not animal.visible),"Herd sheltered at night")
 for kind: String in ["chicken_coop","pigeon_loft","turkey_home"]:
  var data: BuildingData=save.get_building_data(kind)
  var coop: YardCoop=save.create_building(data,cell_for(world,data.footprint),{"legacy_road_exempt":true})
  coop.set_process(false)
  person.position=[coop.global_position.x,coop.global_position.z+5]
  var op: String={"chicken_coop":"model_rooster","pigeon_loft":"model_pigeon","turkey_home":"turkey"}[kind]
  check(coop.flock.is_empty() and Flocks.action(world,coop,op,person).begins_with("Coop updated"),"Separate native animal purchase: "+op)
  check(coop.flock.size()==1 and not str(coop.flock[0].get("library_model","")).is_empty(),"Native animal model recorded")
  world.get_node("DayNightCycle").day_fraction=0.25
  coop.render_flock()
  check(coop.flock_sprites.size()==1,"Native member renders safely")
  if kind=="turkey_home":
   coop.feed_stock=1;coop.drinking_water=1
   coop._process(0)
   check(coop.batch.get("outputs",{})=={"turkey_meat":1},"Purchased turkey fixed product and one input each")
 # Conversion preserves old paid progress/products while retiring free animals.
 var migrated: Dictionary=preload("res://Scripts/Persistence/livestock_barn_migration.gd").convert(save,{"building_type":"sheep_pen","production":{"pending_outputs":{"wool":2},"batch":{"outputs":{"wool":1},"elapsed":50,"duration":2160}},"feed_stock":1,"drinking_water":1})
 var legacy: CowBarn=save.create_building(save.get_building_data("sheep_barn"),cell_for(world,Vector2i(4,4)),migrated)
 legacy.set_process(false)
 check(legacy.cow_count==0 and legacy.retired_products.get("wool",0)==2 and legacy.retired_cycles[0].elapsed==50,"Retirement keeps products and exact old cycle progress without free sheep")
 legacy.tick_retired(2200)
 check(legacy.retired_products.get("wool",0)==3 and legacy.retired_cycles.is_empty(),"Retired cycle finishes once")
 var atmosphere: Node3D=world.get_node("WorldAtmosphere")
 var fauna: Node3D=preload("res://Scripts/World/library_fauna.gd").new()
 atmosphere.add_child(fauna)
 fauna.configure()
 world.get_node("DayNightCycle").day_fraction=0.25
 atmosphere.rain=0
 for epoch in range(7):
  for tick in [16,30,40,57,72,90]:
   atmosphere.elapsed=epoch*100+tick
   fauna.tick(atmosphere)
   if fauna.ground.visible:
    check(fauna.clear_point(atmosphere,fauna.ground.global_position),"Wildlife remains in safe outer forest")
   check(fauna.insects.filter(func(value):return value.visible).size()<=3,"Sparse insect budget")
   check(not "GreenFrog" in fauna.GROUND,"No frog visits")
 check(save.save_game(),"Final mixed-livestock save succeeds")
 var state: Dictionary=save.capture_state()
 var old_cell:=cell_for(world,Vector2i(4,4))
 state.buildings.append({"building_type":"goat_shed","grid_x":old_cell.x,"grid_y":old_cell.y,"feed_stock":1,"drinking_water":1,"milk_ready":true})
 check(save.load_data(state),"Full legacy shelter migration loads")
 var migrated_count:=0
 for node: Node in world.get_children():
  if node is CowBarn and node.family()=="goat" and node.cow_count==0 and node.retired_products.get("milk",0)==1:migrated_count+=1
 check(migrated_count==1,"Old goat shed becomes empty fenced barn and retains ready milk")
 check(save.save_game() and save.load_game(),"Migrated empty barn and retired goods survive actual reload")
 var remote:=guest()
 await wait_join(remote)
 remote.select_profession.rpc_id(1,"dairy")
 await create_timer(0.15).timeout
 var other: Dictionary=room.players[remote.multiplayer.get_unique_id()]
 var other_wallet:=ValleyPersonalRules.account(world,str(other.identity))
 other_wallet.money=2000
 var target: CowBarn=world.get_node("GridManager").get_building(saved_cells[1])
 target.set_process(false)
 other.position=[target.global_position.x,target.global_position.z+5]
 var request: String="barn:%s:%s:%s:buy_Goat"%[target.grid_position.x,target.grid_position.y,target.get_instance_id()]
 remote.personal_upgrade.rpc_id(1,request,9091)
 remote.personal_upgrade.rpc_id(1,request,9091)
 await create_timer(0.25).timeout
 check(target.cow_count==2 and int(other_wallet.money)==1750,"Duplicate remote breed purchase charges exactly once")
 ui.local_server.publish_world(code)
 await create_timer(0.2).timeout
 var replica: CowBarn=remote.get_node("ClientUI").world.get_node("GridManager").get_building(target.grid_position)
 check(replica.family()=="goat" and replica.cow_designs==["Goat","Goat"],"Guest receives species and exact purchased breeds")
 await stop_guest(remote)
 await stop(host)
 print("LIBRARY LIVESTOCK FAILURES: ",failures)
 quit(1 if failures else 0)
