extends "res://Tests/friends_save_continue_integration.gd"
const Manual = preload("res://Scripts/Multiplayer/valley_manual_production.gd")
var host: ValleyNetwork
var remote: ValleyNetwork
var ui: ValleyClientUI
var world: Node3D
var save: Node
var shop: ProductionBuilding
var first: Dictionary
var second: Dictionary
var first_wallet: Dictionary
var second_wallet: Dictionary
var seq := 100

func send(peer: ValleyNetwork,who: Dictionary,operation: String,item: String = "",amount: int = 0) -> void:
 seq += 1
 peer.workshop_transfer.rpc_id(1,shop.grid_position,operation,item,amount,seq,str(who.nonce))
 await create_timer(0.08).timeout

func select_order(peer: ValleyNetwork,id: String) -> void:
 seq += 1
 peer.recipe.rpc_id(1,shop.grid_position,id,seq)
 await create_timer(0.08).timeout

func run() -> void:
 test_port = 24872
 host = launch(false)
 await wait_join(host)
 code = host.local_room
 if code.is_empty(): check(false,"host joins"); quit(1); return
 ui = host.get_node("ClientUI")
 remote = guest()
 await wait_join(remote)
 var guest_ui: ValleyClientUI = remote.get_node("ClientUI")
 host.select_profession.rpc_id(1,"farmer")
 remote.select_profession.rpc_id(1,"woodcutter")
 await create_timer(0.2).timeout
 ui.set_physics_process(false)
 guest_ui.set_physics_process(false)
 ui.set_process(false)
 guest_ui.set_process(false)
 var room: Dictionary = ui.local_server.rooms[code]
 world = room.world
 save = world.get_node("SaveManager")
 var grid: GridManager = world.get_node("GridManager")
 first = room.players[host.multiplayer.get_unique_id()]
 second = room.players[remote.multiplayer.get_unique_id()]
 first_wallet = world.get_node("ValleyEconomy").data().accounts[first.identity]
 second_wallet = world.get_node("ValleyEconomy").data().accounts[second.identity]
 var catalog: GameCatalog = world.get_node("BuildingPlacement").catalog
 var tested := 0
 # Every catalog production building exposes exactly its Solo recipe list and accepts every role.
 for data: BuildingData in catalog.buildings:
  if "--visual" in OS.get_cmdline_user_args(): break
  if data.building_scene == null: continue
  var prototype: Node = data.building_scene.instantiate()
  var production := prototype is ProductionBuilding
  prototype.free()
  if not production: continue
  shop = save.create_building(data,Vector2i(25,25),{})
  shop.set_process(false)
  shop.building_data = shop.building_data.duplicate(true)
  shop.building_data.road_required = false
  shop.building_data.required_service = ""
  shop.building_data.required_worker_role = ""
  shop.building_data.needs_drinking_water = false
  var point: Vector3 = world.get_node("FarmWork").world(Vector2i(25,24))
  first.position = [point.x,point.z]
  second.position = [point.x,point.z]
  first.direction = [0.0,0.0]
  second.direction = [0.0,0.0]
  ui.local_server.publish_world(code)
  ui.local_server.publish_players(code)
  await create_timer(0.12).timeout
  var replica: Building = ui.world.get_node("GridManager").get_building(shop.grid_position)
  var hint: Dictionary = ui.guidance.describe(replica)
  check(hint.allowed and hint.action == "production",data.display_name+" opens nearby production menu")
  ui.game_interface.open_production(shop.grid_position)
  check(ui.game_interface.menu == "Production" and ui.actions_panel.visible,data.display_name+" opens same menu frame as storage")
  var screen: Node = ui.actions_body.get_child(ui.actions_body.get_child_count()-1)
  check(screen.rows.get_child_count() > 0,data.display_name+" lists recipe and ingredient controls")
  var cards := 0
  var pictures := 0
  for panel: Node in screen.find_children("*","PanelContainer",true,false):
   if panel.has_meta("recipe_id"): cards += 1
  for picture: Node in screen.find_children("*","TextureRect",true,false):
   if picture.has_meta("product_id") and picture.texture != null: pictures += 1
  check(cards == maxi(1,data.recipes.size()),data.display_name+" has Solo-style cards for every recipe")
  check(pictures >= cards,data.display_name+" uses existing product pictures")

  ui.game_interface.close_menu()
  var ids: Array[String] = []
  for recipe: RecipeData in data.recipes: ids.append(recipe.recipe_id)
  if ids.is_empty(): ids.append("default")
  for id: String in ids:
   var message := Manual.select(world,first,shop.grid_position,id)
   check(message.begins_with("Order added"),data.display_name+" accepts Solo recipe "+id+" for Farmer")
   var order: Dictionary = shop.manual_orders.back()
   check(not order.is_empty() and order.recipe.id == id,"Saved order retains exact recipe ID")
   var production_recipe: Dictionary = order.recipe.duplicate(true)
   var previous_stock: Dictionary = first_wallet.inventory.duplicate(true)
   for ingredient: String in production_recipe.inputs:
    first_wallet.inventory[ingredient] = int(first_wallet.inventory.get(ingredient,0)) + int(production_recipe.inputs[ingredient])
    Manual.transfer(world,first,shop.grid_position,"supply",ingredient,int(production_recipe.inputs[ingredient]))
   Manual.tick(shop,0.01)
   check(not shop.batch.is_empty(),data.display_name+" starts fully supplied recipe "+id)
   Manual.tick(shop,float(production_recipe.duration)+1)
   check(shop.manual_orders[0].state == "done",data.display_name+" completes timed recipe "+id)
   Manual.transfer(world,first,shop.grid_position,"collect","",0)
   var outputs_correct := true
   for product: String in production_recipe.outputs:
    outputs_correct = outputs_correct and int(first_wallet.inventory.get(product,0)) == int(previous_stock.get(product,0)) + int(production_recipe.outputs[product])
   check(outputs_correct,data.display_name+" returns correct products for "+id)
   await create_timer(0.02).timeout
  grid.remove_building(shop.grid_position)
  shop.queue_free()
  await process_frame
  tested += 1
 check(tested >= 10 or "--visual" in OS.get_cmdline_user_args(),"All catalog production buildings covered: %s" % tested)
 # Two actual network clients queue coffee and hot cocoa at the same cafe.
 shop = save.create_building(save.get_building_data("cafe"),Vector2i(25,25),{})
 shop.set_process(false)
 shop.building_data = shop.building_data.duplicate(true)
 shop.building_data.road_required = false
 shop.building_data.required_service = ""
 shop.building_data.required_worker_role = ""
 shop.building_data.needs_drinking_water = false
 save.create_building(save.get_building_data("mud_road"),Vector2i(25,24),{})
 save.room_metadata["owners"] = {"25,25":first.identity}
 var cafe_point: Vector3 = world.get_node("FarmWork").world(Vector2i(25,24))
 first.position = [cafe_point.x,cafe_point.z]
 second.position = [cafe_point.x,cafe_point.z]
 first.direction = [0.0,0.0]
 second.direction = [0.0,0.0]
 ui.local_server.publish_world(code)
 ui.local_server.publish_players(code)
 await create_timer(0.15).timeout
 ui.game_interface.open_production(shop.grid_position)
 var make: Button
 for button: Node in ui.actions_body.find_children("*","Button",true,false):
  if str(button.get_meta("recipe_action","")) == "cup_of_coffee": make = button; break
 check(make != null,"Coffee product card has a Make button")
 if make != null: make.pressed.emit()
 await create_timer(0.15).timeout
 check(not Manual.draft(shop,str(first.identity)).is_empty(),"Clicking the pictured product card creates an authoritative cooking order")
 ui.game_interface.close_menu()
 await select_order(host,"cup_of_coffee")
 var order := Manual.draft(shop,str(first.identity))
 if order.is_empty():
  check(false,"network recipe order accepted")
  print("ORDER DIAGNOSTIC ",first," orders=",shop.manual_orders," notice=",ui.game_interface.notice_text)
  await stop_guest(remote)
  await stop(host)
  quit(1)
  return
 var recipe: Dictionary = order.recipe.duplicate(true)
 for id: String in recipe.inputs: first_wallet.inventory[id] = int(recipe.inputs[id])
 var ingredients: Array = recipe.inputs.keys()
 var first_item: String = ingredients[0]
 var original_goods: Dictionary = world.get_node("Inventory").resources.duplicate(true)
 var coffee_before: Dictionary = first_wallet.inventory.duplicate(true)
 await send(host,first,"supply",first_item,int(recipe.inputs[first_item]))
 Manual.tick(shop,1.0)
 if ingredients.size() > 1: check(shop.batch.is_empty(),"Partial ingredients never start cooking")
 for index in range(1,ingredients.size()):
  var id: String = ingredients[index]
  await send(host,first,"supply",id,int(recipe.inputs[id]))
 check(shop.manual_orders[0].state == "ready","Fully paid ingredient order enters queue")
 Manual.tick(shop,0.01)
 check(not shop.batch.is_empty() and shop.manual_orders[0].state == "cooking","First fully supplied order starts cooking")
 var consumed: Dictionary = first_wallet.inventory.duplicate(true)
 await send(host,first,"supply",first_item,1)
 check(first_wallet.inventory == consumed,"Extra ingredient submissions cannot consume or duplicate goods")
 await select_order(remote,"hot_cocoa")
 var other := Manual.draft(shop,str(second.identity))
 var other_recipe: Dictionary = other.recipe.duplicate(true)
 for id: String in other_recipe.inputs:
  second_wallet.inventory[id] = int(other_recipe.inputs[id])
  await send(remote,second,"supply",id,int(other_recipe.inputs[id]))
 check(shop.manual_orders[1].state == "ready" and shop.batch.id == "cup_of_coffee","Another profession queues fully supplied cocoa behind current coffee")
 if "--visual" in OS.get_cmdline_user_args():
  ui.local_server.publish_world(code)
  ui.local_server.publish_players(code)
  await create_timer(0.3).timeout
  guest_ui.root_control.hide()
  ui.game_interface.open_production(shop.grid_position)
  for size: Vector2i in [Vector2i(1280,800),Vector2i(390,844)]:
   root.size = size
   ui.layout()
   await create_timer(0.2).timeout
   await process_frame
   await process_frame
   await RenderingServer.frame_post_draw
   root.get_texture().get_image().save_png("C:/Users/HEMEL/.codex/.chatgpt-projects/g-p-6a6762ea51d08191b1552262b3fb8871/implementation/production-menu-%s.png" % size.x)
   check(ui.actions_panel.get_rect().end.x <= size.x,"Production panel fits viewport %s" % size.x)
  ui.game_interface.close_menu()

 var before_second: Dictionary = second_wallet.inventory.duplicate(true)
 await send(remote,second,"collect")
 check(second_wallet.inventory == before_second,"Cannot collect before cooking completes")
 var state: Dictionary = shop.production_save()
 shop.restore_production(state)
 check(shop.manual_orders.size() == 2 and shop.manual_orders[1].state == "ready","Queue, per-player ingredients and active batch survive production save/restore")
 var disk: Dictionary = save.capture_state()
 check(save.save_game(),"Active queue saves to disk")
 var persisted: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(save.save_path))
 var found := false
 for entry: Dictionary in persisted.buildings:
  if entry.get("building_type","") == "cafe": found = entry.get("production",{}).get("manual_orders",[]).size() == 2
 check(found,"On-disk save contains both players' orders")
 check(save.load_game(),"Village reload succeeds with cooking and queued orders")
 shop = world.get_node("GridManager").get_building(Vector2i(25,25))
 shop.set_process(false)
 first_wallet = world.get_node("ValleyEconomy").data().accounts[first.identity]
 second_wallet = world.get_node("ValleyEconomy").data().accounts[second.identity]
 check(shop.manual_orders.size() == 2 and shop.manual_orders[0].state == "cooking" and shop.manual_orders[1].state == "ready", "Actual disk reload preserves queue order, cook identities and cooking timer")
 check(not world.get_node("BuildingPlacement").removal_problem(shop).is_empty(),"Workshop with outstanding orders cannot be demolished")

 var seconds: float = shop.batch.duration
 Manual.tick(shop,seconds-0.5)
 check(shop.manual_orders[0].state == "cooking","Products remain unavailable before full cooking duration")
 Manual.tick(shop,0.6)
 check(shop.manual_orders[0].state == "done" and shop.manual_orders[1].state == "ready","Coffee finishes without skipping queued cocoa")
 before_second = second_wallet.inventory.duplicate(true)
 await send(remote,second,"collect")
 check(second_wallet.inventory == before_second,"Other player cannot take finished coffee")
 Manual.tick(shop,0.01)
 check(shop.batch.id == "hot_cocoa","Next ready order starts after current order finishes")
 await send(host,first,"collect")
 for id: String in recipe.outputs: check(int(first_wallet.inventory.get(id,0)) == int(coffee_before.get(id,0)) + int(recipe.outputs[id]),"Coffee credited only to its cook")
 var paid: Dictionary = first_wallet.inventory.duplicate(true)
 await send(host,first,"collect")
 check(first_wallet.inventory == paid,"Collecting twice cannot duplicate finished products")
 Manual.tick(shop,float(other_recipe.duration)+1)
 await send(remote,second,"collect")
 for id: String in other_recipe.outputs: check(int(second_wallet.inventory.get(id,0)) == int(other_recipe.outputs[id]),"Queued cocoa credited only to second cook")
 check(shop.manual_orders.is_empty(),"Completed and collected queue is empty")
 var shared_unchanged := true
 var all_ids: Array = original_goods.keys()
 for id: String in world.get_node("Inventory").resources:
  if id not in all_ids: all_ids.append(id)
 for id: String in all_ids:
  shared_unchanged = shared_unchanged and int(original_goods.get(id,0)) == int(world.get_node("Inventory").resources.get(id,0))
 check(shared_unchanged,"Manual cooking never takes ingredients from shared storage")
 # Missing ingredients can be cancelled and refunded; wrong nonce/replay are rejected.
 await select_order(remote,"hot_cocoa")
 other = Manual.draft(shop,str(second.identity))
 first_item = other.recipe.inputs.keys()[0]
 second_wallet.inventory[first_item] = 5
 await send(remote,second,"supply",first_item,1)
 var after_supply: int = second_wallet.inventory[first_item]
 remote.workshop_transfer.rpc_id(1,shop.grid_position,"supply",first_item,1,seq,str(second.nonce))
 await create_timer(0.1).timeout
 check(int(second_wallet.inventory[first_item]) == after_supply,"Replayed ingredient RPC rejected")
 await send(remote,second,"return")
 check(int(second_wallet.inventory[first_item]) == 5,"Cancel returns submitted ingredients to original cook")
 check(shop.manual_orders.is_empty(),"Cancel removes unfinished draft")
 # Ready-order priority follows completion of ingredient delivery, not draft selection time.
 Manual.select(world,first,shop.grid_position,"cup_of_coffee")
 Manual.select(world,second,shop.grid_position,"hot_cocoa")
 for cook: Dictionary in [second,first]:
  var ticket := Manual.draft(shop,str(cook.identity))
  var wallet := ValleyPersonalRules.account(world,str(cook.identity))
  for ingredient: String in ticket.recipe.inputs:
   var needed: int = ticket.recipe.inputs[ingredient]
   wallet.inventory[ingredient] = needed
   Manual.transfer(world,cook,shop.grid_position,"supply",ingredient,needed)
 check(shop.manual_orders[0].identity == second.identity,"Queue priority follows fully submitted ingredients")
 Manual.transfer(world,first,shop.grid_position,"return","",0)
 Manual.transfer(world,second,shop.grid_position,"return","",0)
 # Distance checks and save failure rollback protect backpack goods and orders.
 var old_position: Array = second.position.duplicate()
 second.position = [-1000.0,-1000.0]
 check(Manual.select(world,second,shop.grid_position,"hot_cocoa").begins_with("Approach"),"Out-of-range order rejected by host")
 second.position = old_position
 var original_path: String = save.save_path
 save.save_path = "user://missing-cooking-directory/blocked.json"
 check(Manual.select(world,second,shop.grid_position,"hot_cocoa").contains("could not be saved"),"Failed save rejects recipe order")
 save.save_path = original_path
 shop = world.get_node("GridManager").get_building(Vector2i(25,25))
 shop.set_process(false)
 check(shop.manual_orders.is_empty(),"Failed order save rolls back queue")
 # Alternative ingredients use the exact Solo substitution list.
 world.get_node("GridManager").remove_building(shop.grid_position)
 shop.queue_free()
 await process_frame
 shop = save.create_building(save.get_building_data("candy_shop"),Vector2i(25,25),{})
 shop.set_process(false)
 if "--visual" in OS.get_cmdline_user_args():
  ui.local_server.publish_world(code)
  ui.local_server.publish_players(code)
  await create_timer(0.25).timeout
  ui.game_interface.open_production(shop.grid_position)
  for size: Vector2i in [Vector2i(1280,800),Vector2i(390,844)]:
   root.size = size
   ui.layout()
   await create_timer(0.3).timeout
   await process_frame
   await process_frame
   await RenderingServer.frame_post_draw
   root.get_texture().get_image().save_png("C:/Users/HEMEL/.codex/.chatgpt-projects/g-p-6a6762ea51d08191b1552262b3fb8871/implementation/candy-product-cards-%s.png" % size.x)
  ui.game_interface.close_menu()
 Manual.select(world,first,shop.grid_position,"trick_or_treat_bag")
 var bag := Manual.draft(shop,str(first.identity))
 first_wallet = ValleyPersonalRules.account(world,str(first.identity))
 for ingredient: String in bag.recipe.inputs:
  var chosen := "wool_yarn" if ingredient == "cotton_yarn" else ingredient
  var needed: int = bag.recipe.inputs[ingredient]
  first_wallet.inventory[chosen] = needed
  Manual.transfer(world,first,shop.grid_position,"supply",chosen,needed)
 Manual.tick(shop,0.01)
 check(shop.batch.inputs.has("wool_yarn") and not shop.batch.inputs.has("cotton_yarn"),"Solo alternative wool yarn works for queued candy recipe")
 Manual.tick(shop,1441)
 Manual.transfer(world,first,shop.grid_position,"collect","",0)
 check(int(first_wallet.inventory.get("trick_or_treat_bag",0)) > 0,"Alternative-ingredient order produces correct product")
 await stop_guest(remote)
 await stop(host)
 for suffix: String in ["", ".bak", ".bak2", ".tmp"]: DirAccess.remove_absolute(ProjectSettings.globalize_path(Library.ROOT+code+".json"+suffix))
 print("PRODUCTION QUEUE RESULT: %s failures" % failures)
 quit(1 if failures else 0)
