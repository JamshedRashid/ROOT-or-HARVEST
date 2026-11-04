extends "res://Tests/friends_save_continue_integration.gd"
func run() -> void:
 root.size=Vector2i(1280,800)
 test_port=24961
 var host:=launch(false)
 await wait_join(host)
 code=host.local_room
 host.select_profession.rpc_id(1,"dairy")
 await create_timer(0.15).timeout
 var ui: ValleyClientUI=host.get_node("ClientUI")
 ui.game_interface.open_menu("Store")
 await create_timer(0.2).timeout
 var grid: GridContainer=ui.actions_body.find_children("*","GridContainer",true,false)[0]
 check(grid.columns==4,"Desktop store shows four cards per row")
 var checked:=0
 for panel: Node in grid.get_children():
  if not panel is PanelContainer:continue
  var body: VBoxContainer=panel.get_child(0)
  var details: VBoxContainer=body.get_meta("store_details")
  check(not details.visible,"Descriptions start collapsed")
  var info: Button=body.find_children("InformationButton","Button",true,false)[0]
  var actions := body.find_children("*","Button",true,false).filter(func(button: Button): return button != info)
  check(not actions.is_empty() and actions.all(func(button: Button): return button.is_visible_in_tree()),"Card actions are visible with details closed")
  info.pressed.emit()
  check(details.visible,"Top-right i opens the description")
  info.pressed.emit()
  check(not details.visible,"i closes details")
  checked+=1
 check(checked>10,"Every kind of store card uses compact presentation")
 root.size=Vector2i(390,844)
 await create_timer(0.2).timeout
 check(grid.columns==1,"Phone-sized store uses one readable column")
 check(ui.actions_panel.get_global_rect().end.x<=391,"Phone store stays inside screen")
 var world: Node3D=ui.local_server.rooms[code].world
 var coop: YardCoop=world.get_node("SaveManager").create_building(world.get_node("SaveManager").get_building_data("chicken_coop"),Vector2i(5,5),{"legacy_road_exempt":true})
 coop.set_process(false)
 for kind: String in ["hen","rooster","rooster","hen"]:coop.add_bird(kind)
 coop.flock[0]["style"]="rocky"
 coop.flock[2]["library_model"]="Chicken"
 world.get_node("DayNightCycle").enabled=false
 world.get_node("DayNightCycle").day_fraction=0.093
 coop.render_flock()
 for id: String in coop.flock_sprites:
  var bird: Node3D=coop.flock_sprites[id]
  check(bird.visible,"Purchased bird visible after sunrise")
  check(world.get_node("FarmWork").player_walkable(bird.global_position),"Bird is clear of buildings and its own visual mesh")
 var homes_to_check: Array[Building]=[]
 for family: String in ["cow","sheep","goat"]:
  var cell:=Vector2i(10+homes_to_check.size()*5,5)
  var barn: CowBarn=world.get_node("SaveManager").create_building(world.get_node("SaveManager").get_building_data(family+"_barn"),cell,{"legacy_road_exempt":true,"barn":{"cows":1}})
  homes_to_check.append(barn)
 var loft: PigeonLoft=world.get_node("SaveManager").create_building(world.get_node("SaveManager").get_building_data("pigeon_loft"),Vector2i(25,5),{})
 loft.add_bird("pigeon")
 homes_to_check.append(loft)
 ui.local_server.publish_world(code)
 await create_timer(0.25).timeout
 for home: Building in homes_to_check:
  var copy: Building=ui.world.get_node("GridManager").get_building(home.grid_position)
  check(copy.is_processing(),"Purchased-animal home receives automatic client updates: "+copy.get_building_type())
  if copy is CowBarn:
   check(copy.herd.size()==1 and copy.herd[0].visible and copy.herd[0].is_visible_in_tree(),"Purchased barn animal appears automatically: "+copy.family())
  else:check(copy.flock_sprites.size()==1,"Pigeon is created automatically on the client")
 var replica: YardCoop=ui.world.get_node("GridManager").get_building(coop.grid_position)
 check(replica.is_processing(),"Client keeps owned-flock rendering enabled automatically")
 check(replica.flock_sprites.size()==4,"Client creates all four birds without a manual render call")
 for id: String in replica.flock_sprites:
  check(replica.flock_sprites[id].visible and replica.flock_sprites[id].is_visible_in_tree(),"Client bird is actually visible in the scene after sunrise")
 var homes: Array[Vector3]=[]
 for id in range(1,5):homes.append(coop.home_point(id))
 check(homes[0].distance_to(homes[2])>5 and homes[1].distance_to(homes[3])>5,"Birds spread around different coop sides")
 await stop(host)
 print("COMPACT STORE FAILURES: ",failures)
 quit(1 if failures else 0)
