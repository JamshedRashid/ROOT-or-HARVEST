extends "res://Tests/friends_save_continue_integration.gd"
var host: ValleyNetwork
var remote: ValleyNetwork
var ui: ValleyClientUI
var world: Node3D
var save: Node
var first: Dictionary
var second: Dictionary

func sync() -> void:
 ui.local_server.publish_world(code)
 ui.local_server.publish_players(code)
 await create_timer(0.18).timeout

func repeat_place(type: String,role: String,cells: Array,standing: Vector2i) -> void:
 host.select_profession.rpc_id(1,role)
 await create_timer(0.12).timeout
 var at: Vector3 = world.get_node("FarmWork").world(standing)
 first.position = [at.x,at.z]
 first.direction = [0.0,0.0]
 var wallet := ValleyPersonalRules.account(world,str(first.identity))
 wallet.money = 500000
 wallet.inventory = {"wood":100,"bamboo":100,"rope":100}
 await sync()
 var data: BuildingData = save.get_building_data(type)
 var placement: Node = ui.world.get_node("BuildingPlacement")
 placement.select_building(data)
 var cost: int = data.build_cost
 for index in range(cells.size()):
  ui.selected_cell = cells[index]
  placement.current_position_is_valid = true
  var camera: Camera3D = ui.world.get_node("CameraPivot/MainCamera")
  var target: Vector3 = ui.world.get_node("FarmWork").world(cells[index])
  camera.global_position = target + Vector3(0, 18, 10)
  camera.look_at(target)
  var click := InputEventMouseButton.new()
  click.button_index = MOUSE_BUTTON_LEFT
  click.pressed = true
  click.position = camera.unproject_position(target)
  ui._unhandled_input(click)
  await create_timer(0.18).timeout
  check(world.get_node("GridManager").get_building(cells[index]) != null,"Repeated placement creates "+type+" #"+str(index+1))
  if data is CropData:
   for view: Node3D in [world,ui.world,remote.get_node("ClientUI").world]:
    var crop := view.get_node("GridManager").get_building(cells[index]) as Crop
    var ground: float = view.get_node("FarmWork").height()
    check(crop != null and is_equal_approx(crop.stage_1.global_position.y,ground),"Purchased "+type+" is grounded on host and both replicas")
  check(placement.placement_mode_active and placement.selected_building_data.building_type == data.building_type,"Selected item remains active after placement and replication")
  check(int(wallet.money) == 500000-cost*(index+1),"Each successful repeated placement charges exactly once")
  for id: String in data.resource_costs:
   check(int(wallet.inventory.get(id,0)) == 100-int(data.resource_costs[id])*(index+1),"Correct repeated material cost for "+id)
 # Re-clicking an occupied tile cannot place or charge twice.
 var funds: int = wallet.money
 placement.current_position_is_valid = true
 ui.confirm_carry()
 await create_timer(0.1).timeout
 check(int(wallet.money) == funds and placement.placement_mode_active,"Blocked click preserves funds and keeps repeat placement active")
 var right := InputEventMouseButton.new()
 right.button_index = MOUSE_BUTTON_RIGHT
 right.pressed = true
 ui._unhandled_input(right)
 check(not placement.placement_mode_active,"Right-click ends repeated placement")
 placement.select_building(data)
 var escape := InputEventKey.new()
 escape.keycode = KEY_ESCAPE
 escape.pressed = true
 ui._unhandled_input(escape)
 check(not placement.placement_mode_active,"Escape ends repeated placement")

func run() -> void:
 test_port = 24876
 host = launch(false)
 await wait_join(host)
 code = host.local_room
 if code.is_empty(): check(false,"host joins"); quit(1); return
 ui = host.get_node("ClientUI")
 remote = guest()
 await wait_join(remote)
 var guest_ui: ValleyClientUI = remote.get_node("ClientUI")
 ui.set_process(false)
 ui.set_physics_process(false)
 guest_ui.set_process(false)
 guest_ui.set_physics_process(false)
 world = ui.local_server.rooms[code].world
 save = world.get_node("SaveManager")
 world.get_node("SoloServices").set_process(false)
 first = ui.local_server.rooms[code].players[host.multiplayer.get_unique_id()]
 second = ui.local_server.rooms[code].players[remote.multiplayer.get_unique_id()]
 second.position = world.get_node("ValleyEconomy").data().accounts[second.identity].get("position",[0,0]).duplicate()
 host.select_profession.rpc_id(1,"farmer")
 for attempt in range(120):
  await create_timer(0.02).timeout
  var dismissed := false
  for button: Node in ui.actions_body.find_children("*","Button",true,false):
   if button.text == "NOT NOW": button.pressed.emit(); dismissed = true; break
  if dismissed: break
 ui.game_interface.close_menu()
 # Check state that headless DisplayServer cannot emulate through native capture.
 ui.camera_mode = 1
 ui.controller.cursor_released = false
 check(ui.controller.toggle_cursor() and ui.controller.cursor_released, "TAB releases first-person cursor")
 var left := InputEventMouseButton.new()
 left.button_index = MOUSE_BUTTON_LEFT
 left.pressed = true
 ui.controller.handle(left)
 check(ui.controller.cursor_released, "Left click never resets explicit cursor release")
 ui.game_interface.close_menu() # The normal interaction click may open an inspector.
 check(ui.controller.toggle_cursor() and not ui.controller.cursor_released, "Second TAB restores capture intent")
 if DisplayServer.get_name() != "headless":
  check(Input.mouse_mode == Input.MOUSE_MODE_CAPTURED, "Windows TAB captures native cursor")
 var placement: Node = ui.world.get_node("BuildingPlacement")
 placement.select_building(save.get_building_data("crop"))
 ui.controller.apply_mouse_mode()
 check(Input.mouse_mode == Input.MOUSE_MODE_VISIBLE and not ui.controller.aim_locked(), "Placement overrides capture and uses visible pointer")
 check(not ui.controller.toggle_cursor(), "TAB cannot capture during placement")
 ui.game_interface.open_menu("Store")
 for button: Node in ui.actions_body.find_children("*", "Button", true, false):
  if button.text.begins_with("Place"):
   button.pressed.emit()
   break
 check(placement.placement_mode_active and ui.controller.cursor_released and Input.mouse_mode == Input.MOUSE_MODE_VISIBLE, "Store selection keeps preview and cursor visible after closing")
 ui.cancel_carry()
 ui.controller.apply_mouse_mode()
 check(Input.mouse_mode == Input.MOUSE_MODE_VISIBLE, "Cancel does not implicitly recapture")
 await repeat_place("crop","farmer",[Vector2i(23,22),Vector2i(24,22),Vector2i(25,22)],Vector2i(24,21))
 await repeat_place("coffee_plant","farmer",[Vector2i(20,20),Vector2i(21,20)],Vector2i(21,19))
 await repeat_place("peppermint_field","farmer",[Vector2i(23,20),Vector2i(24,20)],Vector2i(24,19))
 await repeat_place("cocoa_tree","farmer",[Vector2i(26,18),Vector2i(27,18)],Vector2i(27,17))
 await repeat_place("rain_tree","woodcutter",[Vector2i(22,18),Vector2i(25,18)],Vector2i(24,17))
 await repeat_place("mud-road","builder",[Vector2i(23,24),Vector2i(24,24),Vector2i(25,24)],Vector2i(24,23))
 save.create_building(save.get_building_data("mud_road"),Vector2i(22,25),{})
 save.create_building(save.get_building_data("mud_road"),Vector2i(25,25),{})
 await repeat_place("cafe","builder",[Vector2i(22,26),Vector2i(25,26)],Vector2i(24,25))
 var grid: GridManager = world.get_node("GridManager")
 var cafe: ProductionBuilding = grid.get_building(Vector2i(22,26))
 cafe.set_construction({})
 await sync()
 check(ui.rotation_ui.button != null and ui.rotation_ui.button.icon != null,"Friends Valley has the Solo Rotate icon in the toolbar")
 ui.camera_mode = 1
 ui.controller.cursor_released = false
 var camera: Camera3D = ui.world.get_node("CameraPivot/MainCamera")
 camera.global_position = cafe.global_position + Vector3(0,12,12)
 camera.look_at(cafe.global_position)
 var key := InputEventKey.new()
 key.keycode = KEY_Q
 key.pressed = true
 check(ui.game_interface.handle(key),"Q shortcut invokes rotation of aimed building")
 await create_timer(0.2).timeout
 check(cafe.orientation == 1,"Q rotates placed building 90 degrees on the host")
 await sync()
 var replicated: Building = guest_ui.world.get_node("GridManager").get_building(cafe.grid_position)
 check(replicated.orientation == 1,"Rotation reaches the other connected player")
 var wallet := ValleyPersonalRules.account(world,str(first.identity))
 var money: int = wallet.money
 var goods: Dictionary = wallet.inventory.duplicate(true)
 var token := str(cafe.get_instance_id())
 ui.rotation_ui.last_cell = cafe.grid_position
 ui.rotation_ui.last_token = token
 ui.rotation_ui.last_turn = 1
 ui.rotation_ui.button.pressed.emit()
 await create_timer(0.2).timeout
 check(cafe.orientation == 2,"Rotate toolbar button turns the intended building another 90 degrees")
 check(int(wallet.money) == money and wallet.inventory == goods,"Rotation is free and preserves inventory")
 ui.request_id += 1
 host.rotate_building.rpc_id(1,cafe.grid_position,1,token,ui.request_id,str(first.nonce))
 await create_timer(0.1).timeout
 check(cafe.orientation == 2,"Stale rotation request cannot turn the building again")
 remote.select_profession.rpc_id(1,"farmer")
 await create_timer(0.12).timeout
 var at: Vector3 = world.get_node("FarmWork").world(Vector2i(24,25))
 second.position = [at.x,at.z]
 remote.rotate_building.rpc_id(1,cafe.grid_position,2,token,100,str(second.nonce))
 await create_timer(0.1).timeout
 check(cafe.orientation == 2,"Wrong profession cannot rotate the workshop")
 remote.select_profession.rpc_id(1,"builder")
 await create_timer(0.12).timeout
 remote.rotate_building.rpc_id(1,cafe.grid_position,2,token,101,str(second.nonce))
 await create_timer(0.15).timeout
 check(cafe.orientation == 3,"Another matching Builder can rotate the placed workshop")
 cafe.manual_orders = [{"identity":first.identity,"name":"Host","recipe":cafe.active_recipe(),"supplies":{},"state":"waiting","outputs":{}}]
 ui.request_id += 1
 host.rotate_building.rpc_id(1,cafe.grid_position,3,token,ui.request_id,str(first.nonce))
 await create_timer(0.1).timeout
 check(cafe.orientation == 3,"Queued production prevents unsafe workshop rotation")
 cafe.manual_orders.clear()
 # Rotated rectangular footprints must not collide with another player's body.
 save.create_building(save.get_building_data("mud_road"),Vector2i(28,20),{})
 var cow: Building = save.create_building(save.get_building_data("cow_shed"),Vector2i(28,21),{"feed_exempt":true})
 host.select_profession.rpc_id(1,"dairy")
 await create_timer(0.12).timeout
 at = world.get_node("FarmWork").world(Vector2i(27,20))
 first.position = [at.x,at.z]
 at = world.get_node("FarmWork").world(Vector2i(28,22))
 second.position = [at.x,at.z]
 ui.request_id += 1
 host.rotate_building.rpc_id(1,cow.grid_position,0,str(cow.get_instance_id()),ui.request_id,str(first.nonce))
 await create_timer(0.1).timeout
 check(cow.orientation == 0,"Rotated footprint cannot overlap another player's body")
 at = world.get_node("FarmWork").world(Vector2i(30,24))
 second.position = [at.x,at.z]
 ui.request_id += 1
 host.rotate_building.rpc_id(1,cow.grid_position,0,str(cow.get_instance_id()),ui.request_id,str(first.nonce))
 await create_timer(0.15).timeout
 check(cow.orientation == 1 and cow.building_data.footprint == Vector2i(1,2),"Rectangular building rotates with its proper swapped footprint")
 check(grid.get_building(Vector2i(28,22)) == cow and grid.get_building(Vector2i(29,21)) == null,"Rotation updates grid occupancy without moving the anchor cell")
 check(save.save_game() and save.load_game(),"Rotated buildings and repeated placements save and reload")
 check(grid.get_building(Vector2i(22,26)).orientation == 3 and grid.get_building(Vector2i(28,21)).orientation == 1,"Saved orientations survive reload")
 guest_ui.game_interface.close_menu()
 guest_ui.camera_mode = 1
 guest_ui.controller.cursor_released = true
 guest_ui.controller.handle(left)
 check(guest_ui.controller.cursor_released, "Remote client left click never recaptures")
 guest_ui.game_interface.close_menu()
 check(guest_ui.controller.toggle_cursor() and not guest_ui.controller.cursor_released, "Remote client TAB restores capture intent")
 await stop_guest(remote)
 await stop(host)
 for suffix: String in ["", ".bak", ".bak2", ".tmp"]: DirAccess.remove_absolute(ProjectSettings.globalize_path(Library.ROOT+code+".json"+suffix))
 print("MOUSE PLACEMENT RESULT: %s failures" % failures)
 quit(1 if failures else 0)
