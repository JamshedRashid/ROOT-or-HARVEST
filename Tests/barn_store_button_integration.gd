extends "res://Tests/friends_save_continue_integration.gd"
func run() -> void:
 test_port=24962
 var host:=launch(false)
 await wait_join(host)
 code=host.local_room
 host.select_profession.rpc_id(1,"dairy")
 await create_timer(0.15).timeout
 var ui: ValleyClientUI=host.get_node("ClientUI")
 var room: Dictionary=ui.local_server.rooms[code]
 var world: Node3D=room.world
 var save: Node=world.get_node("SaveManager")
 var a: CowBarn=save.create_building(save.get_building_data("cow_barn"),Vector2i(5,5),{"legacy_road_exempt":true})
 var b: CowBarn=save.create_building(save.get_building_data("cow_barn"),Vector2i(15,5),{"legacy_road_exempt":true})
 var person: Dictionary=room.players[host.multiplayer.get_unique_id()]
 var wallet:=ValleyPersonalRules.account(world,str(person.identity))
 wallet.money=5000
 ui.local_server.publish_world(code)
 await create_timer(0.2).timeout
 var id:=str(host.multiplayer.get_unique_id())
 if ui.actors.has(id):ui.actors[id].global_position=b.global_position
 person.position=[b.global_position.x,b.global_position.z+4]
 ui.game_interface.open_menu("Store")
 await create_timer(0.2).timeout
 var sent:=false
 for node: Node in ui.actions_body.find_children("*","VBoxContainer",true,false):
  if node.get_script()==null or not node.get_script().resource_path.ends_with("cow_barn_shop.gd"):continue
  for row: Dictionary in node.rows:
   if row.barn.grid_position!=b.grid_position or not row.has("buy_HolsteinCow"):continue
   check(node.rows[0].barn.grid_position==b.grid_position and node.picker.selected==0,"Nearest barn is the default destination")
   person.position=[0.0,0.0] # Store animal delivery does not require standing at the home.
   print("BUTTON ",row["buy_HolsteinCow"].text," disabled ",row["buy_HolsteinCow"].disabled)
   row["buy_HolsteinCow"].pressed.emit()
   sent=true
   await create_timer(0.25).timeout
   print("REPLY ",node.notice.text," COUNTS ",a.cow_count," / ",b.cow_count," MONEY ",wallet.money)
   break
  if sent:break
 check(int(ui.game_interface.own().get("money",0))==4750,"Client wallet display receives the animal purchase charge")
 var replica: CowBarn=ui.world.get_node("GridManager").get_building(b.grid_position)
 check(replica.cow_count==1,"Client receives the purchased cow in the selected barn")
 check(sent,"Actual cow store button located")
 check(a.cow_count==0 and b.cow_count==1 and int(wallet.money)==4750,"Actual store button purchases exactly one cow in selected barn")
 for family: String in ["goat","sheep"]:
  var cell:=Vector2i(5 if family=="goat" else 15,20)
  var barn: CowBarn=save.create_building(save.get_building_data(family+"_barn"),cell,{})
  check(not barn.road_access_active(),"New test barn has no road")
  ui.local_server.publish_world(code)
  await create_timer(0.2).timeout
  ui.game_interface.open_menu("Store")
  await create_timer(0.2).timeout
  var clicked:=false
  var before: int=wallet.money
  for node: Node in ui.actions_body.find_children("*","VBoxContainer",true,false):
   if node.get_script()==null or not node.get_script().resource_path.ends_with("cow_barn_shop.gd"):continue
   for row: Dictionary in node.rows:
    if row.barn.grid_position!=cell or not row.has("buy_"+str(barn.breeds()[0])):continue
    person.position=[0.0,0.0]
    row["buy_"+str(barn.breeds()[0])].pressed.emit()
    clicked=true
    await create_timer(0.2).timeout
    break
   if clicked:break
  check(clicked and barn.cow_count==1 and int(wallet.money)==before-250,"Actual "+family+" store button delivers and charges once without a road or proximity requirement")
 await stop(host)
 print("BARN STORE BUTTON FAILURES: ",failures)
 quit(1 if failures else 0)
