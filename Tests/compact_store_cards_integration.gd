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
  check(not details.visible,"Descriptions and controls start collapsed")
  var info: Button=body.find_children("InformationButton","Button",true,false)[0]
  info.pressed.emit()
  check(details.visible,"Top-right i opens description and purchase options")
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
 ui.local_server.publish_world(code)
 await create_timer(0.25).timeout
 var replica: YardCoop=ui.world.get_node("GridManager").get_building(coop.grid_position)
 replica.render_flock()
 for id: String in replica.flock_sprites:
  check(replica.flock_sprites[id].visible,"Client renders the same purchased flock after sunrise")
 var homes: Array[Vector3]=[]
 for id in range(1,5):homes.append(coop.home_point(id))
 check(homes[0].distance_to(homes[2])>5 and homes[1].distance_to(homes[3])>5,"Birds spread around different coop sides")
 await stop(host)
 print("COMPACT STORE FAILURES: ",failures)
 quit(1 if failures else 0)
