extends "res://Tests/friends_save_continue_integration.gd"
const Watering = preload("res://Scripts/Economy/watering_cosmetics.gd")
const Styles = preload("res://Scripts/Economy/building_styles.gd")
func run() -> void:
 root.size=Vector2i(1280,800)
 var solo: Node3D=load("res://Scenes/Game/main.tscn").instantiate()
 var save: Node=solo.get_node("SaveManager")
 save.save_path="user://farm-store-solo-"+Crypto.new().generate_random_bytes(6).hex_encode()+".json"
 DirAccess.remove_absolute(ProjectSettings.globalize_path(save.save_path))
 root.add_child(solo)
 await process_frame
 await process_frame
 var inventory: Node=solo.get_node("Inventory")
 inventory.money=10000
 var services: Node=solo.get_node("SoloServices")
 for kind: String in ["well","windmill"]:
  var before: int=inventory.money
  check(Styles.purchase(solo,kind,1).contains("updated"),"Solo buys "+kind+" style")
  check(inventory.money==before-int(Styles.PRICES[kind]),"Style costs charged once")
  Styles.purchase(solo,kind,0)
  Styles.purchase(solo,kind,1)
  check(inventory.money==before-int(Styles.PRICES[kind]),"Owned style switches are free")
 var well: Building=save.create_building(save.get_building_data("drinking_well"),Vector2i(4,4),{"legacy_road_exempt":true})
 var mill: Building=save.create_building(save.get_building_data("mill"),Vector2i(12,4),{"legacy_road_exempt":true})
 await create_timer(0.2).timeout
 for building: Building in [well,mill]:
  var helpers:=building.find_children("*","Node3D",true,false)
  var styled:=false
  for node: Node in helpers:
   if node.get_script()!=null and node.get_script().resource_path.ends_with("building_style_visual.gd"):
    styled=node.alternative!=null and node.alternative.visible and not node.original.visible
  check(styled,"Purchased model is visible and original retained")
 var solo_ui: VillageUI=solo.get_node("UI")
 solo_ui.category="Building styles"
 solo_ui.open_menu("shop")
 check(not solo_ui.grid.find_children("*","Button",true,false).is_empty(),"Solo Store exposes building style choices")
 solo_ui.overlay.hide()
 var balance_before: int=inventory.money
 check(Watering.purchase(solo,1).contains("equipped") and inventory.money==balance_before-250,"Solo buys farmer watering can")
 Watering.purchase(solo,0)
 Watering.purchase(solo,1)
 check(inventory.money==balance_before-250,"Watering tool switches free once owned")
 var farmer:=VoxelFarmer.new()
 farmer.role="farmer"
 solo.add_child(farmer)
 farmer.pose("WALKING",0.1,0,{})
 check(int(farmer.water_pail.get_meta("variant",0))==1 and farmer.water_pail.visible,"Solo Farmer shows owned watering can")
 check(Styles.purchase(solo,"well",2).contains("updated"),"Harvest well can be bought as third style")
 check(Styles.purchase(solo,"coop",1).contains("updated"),"Farmhouse coop style can be bought")
 for kind: String in ["coop","well","pump"]:
  var variant: int=3 if kind=="well" else 1 if kind=="pump" else 2
  var before: int=inventory.money
  check(Styles.purchase(solo,kind,variant).contains("updated"),"Quaternius "+kind+" is purchasable")
  check(inventory.money==before-Styles.price(kind,variant),"New style pays exact price")
  Styles.purchase(solo,kind,0)
  Styles.purchase(solo,kind,variant)
  check(inventory.money==before-Styles.price(kind,variant),"New owned style switches free")
 var coop: Building=save.create_building(save.get_building_data("chicken_coop"),Vector2i(20,12),{"legacy_road_exempt":true})
 await create_timer(0.2).timeout
 var prop_cells: Array[Vector2i]=[]
 for id: String in ["farm_stool","garden_beehive","farm_scarecrow"]:
  var data: BuildingData=save.get_building_data(id)
  check(data!=null and data.menu_category=="Decoration" and data.icon!=null,"Catalog and preview contain "+id)
  check(ValleyPersonalRules.allowed(data,"dairy" if id=="farm_stool" else "farmer"),"Decoration matches its profession")
  var cell:=Vector2i(24,20+["farm_stool","garden_beehive","farm_scarecrow"].find(id))
  while not solo.get_node("GridManager").can_place_footprint(cell,data.footprint):cell.x+=1
  prop_cells.append(cell)
  var prop: Building=save.create_building(data,cell,{})
  check(prop!=null and not prop is ProductionBuilding and prop.is_operational(),"Placeable prop needs no recipes or construction")
 var coop_style: Node
 for node: Node in coop.find_children("*","Node3D",true,false):
  if node.get_script()!=null and node.get_script().resource_path.ends_with("building_style_visual.gd"):coop_style=node
 check(coop_style!=null and coop_style.variants.has(2) and coop_style.variants[2].visible,"New coop shelter renders without replacing production")
 var pump_cell:=Vector2i(1,12)
 while not solo.get_node("GridManager").can_place_footprint(pump_cell,Vector2i.ONE):pump_cell.x+=1
 mill=save.create_building(save.get_building_data("wind_pump"),pump_cell,{"legacy_road_exempt":true})
 await create_timer(0.1).timeout
 var mill_style: Node
 for node: Node in mill.find_children("*","Node3D",true,false):
  if node.get_script()!=null and node.get_script().resource_path.ends_with("building_style_visual.gd"):mill_style=node
 check(mill_style!=null and mill_style.imported_rotors.size()==1,"Tower windmill has one separate rotor")
 var rotation_before: Basis=mill_style.imported_rotors[0].basis
 await create_timer(0.1).timeout
 check(not rotation_before.is_equal_approx(mill_style.imported_rotors[0].basis),"Tower fan rotates independently")
 var boat: TradeBoat=solo.get_node("TradeBoat")
 var money_before: int=inventory.money
 boat.state="OUTBOUND"
 boat.elapsed=3.0
 boat.update_visual(0.1)
 check(boat.rowing.oars.size()==2,"Two native oars replace the old pole")
 var first: Transform3D=boat.rowing.oars[0].global_transform
 boat.elapsed=3.2
 boat.update_visual(0.1)
 check(not first.is_equal_approx(boat.rowing.oars[0].global_transform),"Rowing follows smooth trip-clock motion")
 for i in range(2):
  var hand: Node3D=boat.boatman.left_elbow if i==0 else boat.boatman.right_elbow
  check(boat.rowing.oars[i].global_position.distance_to(hand.to_global(Vector3(0,-0.36,0)))<0.001,"Oar grip follows boatman's hand")
  var grip_x: float=boat.vessel.to_local(boat.rowing.oars[i].global_position).x
  var blade: Vector3=boat.vessel.global_basis.inverse()*boat.rowing.oars[i].global_basis.x
  check(grip_x*blade.x>0,"Oars extend outwards without crossing the boatman")
 check(inventory.money==money_before,"Rowing never changes money")
 boat.state="IDLE"
 boat.update_visual(2.0)
 check(boat.rowing.blend<0.01,"Rowing settles smoothly while docked")
 var snapshot: Dictionary=services.worker_levels.duplicate(true)
 check(save.save_game() and save.load_game(),"Styles save and reload")
 check(int(solo.get_node("SoloServices").worker_levels.get("well_style",0))==3 and int(solo.get_node("SoloServices").worker_levels.get("windmill_style",0))==1 and int(solo.get_node("SoloServices").worker_levels.get("well_rustic_owned",0))==1 and int(solo.get_node("SoloServices").worker_levels.get("windmill_rustic_owned",0))==1,"Purchased choices persist")
 for cell: Vector2i in prop_cells:check(solo.get_node("GridManager").get_building(cell)!=null,"Placed farm decoration survives reload")
 solo.queue_free()
 await process_frame
 var host:=launch(false)
 await wait_join(host)
 code=host.local_room
 var ui: ValleyClientUI=host.get_node("ClientUI")
 var world: Node3D=ui.local_server.rooms[code].world
 var remote:=guest()
 await wait_join(remote)
 var person: Dictionary=ui.local_server.rooms[code].players[remote.multiplayer.get_unique_id()]
 var wallet:=ValleyPersonalRules.account(world,str(person.identity))
 wallet.money=5000
 remote.select_profession.rpc_id(1,"builder")
 await create_timer(0.1).timeout
 remote.personal_upgrade.rpc_id(1,"style:well:3",100)
 remote.personal_upgrade.rpc_id(1,"style:well:3",100)
 await create_timer(0.3).timeout
 check(wallet.money==4500,"Duplicate purchase RPC charges exactly once")
 var remote_world: Node3D=remote.get_node("ClientUI").world
 var remote_ui: ValleyClientUI=remote.get_node("ClientUI")
 remote_ui.game_interface.open_menu("Store")
 check(not remote_ui.actions_body.find_children("*","OptionButton",true,false).is_empty(),"Friends Store exposes category navigation including styles")
 remote_ui.game_interface.close_menu()
 check(int(remote_world.get_node("SoloServices").worker_levels.get("well_style",0))==3,"Style replicates to remote village")
 var denied_before: int=wallet.money
 remote.personal_upgrade.rpc_id(1,"watering:1",101)
 await create_timer(0.1).timeout
 check(wallet.money==denied_before and int(wallet.get("upgrades",{}).get("farm_watering_can",0))==0,"Non-Farmer watering purchase rejected by host")
 remote.select_profession.rpc_id(1,"farmer")
 await create_timer(0.1).timeout
 remote.personal_upgrade.rpc_id(1,"watering:1",102)
 remote.personal_upgrade.rpc_id(1,"watering:1",102)
 await create_timer(0.2).timeout
 check(wallet.money==denied_before-250 and int(wallet.upgrades.get("watering_variant",0))==1,"Farmer tool purchase is duplicate-safe")
 wallet.equipped="tool:watering"
 ui.local_server.publish_world(code)
 ui.local_server.publish_players(code)
 await create_timer(0.2).timeout
 check(int(remote.latest.get("players",{}).get(str(remote.multiplayer.get_unique_id()),{}).get("watering_variant",0))==1,"Watering appearance broadcasts to players")
 remote_ui.controller.render(0.1)
 var avatar: VoxelFarmer=remote_ui.actors[str(remote.multiplayer.get_unique_id())]
 check(int(avatar.water_pail.get_meta("variant",0))==1,"Remote Farmer actually renders the new watering can")
 remote_ui.camera_mode=1
 remote_ui.controller.held_id=""
 remote_ui.controller.render(0.1)
 check(is_instance_valid(remote_ui.controller.held) and remote_ui.controller.held.get_meta("variant",0)==1,"First-person arm clones the selected watering tool")
 remote.select_profession.rpc_id(1,"builder")
 await create_timer(0.1).timeout
 var failed_save: Node=world.get_node("SaveManager")
 var original_path: String=failed_save.save_path
 failed_save.save_path="user://absent-style-directory/fail.json"
 var before: int=wallet.money
 var old: Dictionary=world.get_node("SoloServices").worker_levels.duplicate(true)
 check(Styles.purchase(world,"windmill",1,person).contains("returned"),"Failed save rejects style purchase")
 check(wallet.money==before and world.get_node("SoloServices").worker_levels==old,"Failed purchase restores coins and selection")
 failed_save.save_path=original_path
 await stop_guest(remote)
 await stop(host)
 print("QUATERNIUS FARM STYLES FAILURES: ",failures)
 quit(1 if failures else 0)
