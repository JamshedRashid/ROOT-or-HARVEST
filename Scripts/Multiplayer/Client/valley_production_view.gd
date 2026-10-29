extends VBoxContainer
const Cards = preload("res://Scripts/Multiplayer/Client/valley_product_cards.gd")
var solo_ui: VillageUI
const Manual = preload("res://Scripts/Multiplayer/valley_manual_production.gd")
var interface: Node
var cell: Vector2i
var building_type := ""
var rows: VBoxContainer
var status: Label
var reply: Label
var elapsed := 0.0
var signature := ""
var focus_delivery := false

func make_button(value: String,callback: Callable) -> Button:
 return Cards.button(solo_ui,value,callback)

func label(value: String,parent: Node = self) -> Label:
 var result := Cards.text(solo_ui,value)
 parent.add_child(result)
 return result

func columns() -> int:
 return clampi(int((minf(960,get_viewport().get_visible_rect().size.x-32)-64)/280),1,3)

func initialize(owner_interface: Node,at: Vector2i) -> void:
 interface = owner_interface
 solo_ui = interface.client.world.get_node("UI")
 theme = solo_ui.root_control.theme
 add_theme_constant_override("separation",14)
 cell = at
 var building: Building = interface.client.world.get_node("GridManager").get_building(cell)
 if not building is ProductionBuilding: label("Workshop unavailable."); return
 building_type = building.get_building_type()
 var header := HBoxContainer.new()
 add_child(header)
 var shop_picture := TextureRect.new()
 shop_picture.texture = building.building_data.icon
 shop_picture.custom_minimum_size = Vector2(64,64)
 shop_picture.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
 shop_picture.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
 header.add_child(shop_picture)
 header.add_child(Cards.text(solo_ui,building.building_data.display_name,28,Color("244777")))
 var rotate := Cards.button(solo_ui,"Rotate building · 90°",func(): interface.client.rotation_ui.request_at(cell))
 rotate.icon = load("res://Assets/Icons/rotate.svg")
 add_child(rotate)
 label("Choose a product and supply its ingredients. Ready orders cook in turn.")
 status = label("")
 rows = VBoxContainer.new()
 add_child(rows)
 reply = label("")
 interface.client.network.connection_status.connect(on_status)
 get_viewport().size_changed.connect(on_resize)
 refresh()

func on_resize() -> void:
 signature = ""
 refresh()
 interface.client.settle_actions_layout()

func on_status(message: String) -> void:
 if is_instance_valid(reply): reply.text = message
 signature = ""
 if focus_delivery:
  focus_delivery = false
  if message.begins_with("Order added"):
   var scroll: ScrollContainer = interface.client.actions_body.get_parent()
   scroll.set_deferred("scroll_vertical",0)

func _process(delta: float) -> void:
 if interface == null or rows == null or interface.menu != "Production": return
 var bounds: Rect2 = interface.client.actions_panel.get_rect()
 if bounds.position.x < 0 or bounds.end.x > get_viewport().get_visible_rect().size.x: interface.client.layout()
 elapsed += delta
 if elapsed < 0.2: return
 elapsed = 0
 refresh()

func refresh() -> void:
 if not is_instance_valid(interface) or not interface.client.session_active(): return
 var building: Building = interface.client.world.get_node("GridManager").get_building(cell)
 var person: Dictionary = interface.client.network.latest.get("players",{}).get(str(interface.client.network.multiplayer.get_unique_id()),{})
 var usable: bool = building is ProductionBuilding and building.get_building_type() == building_type and not person.is_empty() and ValleyPersonalRules.near(interface.client.world,person,cell,building.building_data.footprint)
 if usable and not building.is_operational():
  interface.close_menu()
  interface.client.guidance.notify("Finish construction before making products.")
  return
 var problem := ""
 var account: Dictionary = interface.own()
 if not usable: problem = "Workshop unavailable or out of reach. Approach it again."
 elif not building.is_operational(): problem = "Workshop is under construction."

 if not usable: status.text = problem
 elif not problem.is_empty(): status.text = problem
 elif not building.pending_outputs.is_empty(): status.text = "Ready to collect: " + building.goods_text(building.pending_outputs)
 elif not building.batch.is_empty(): status.text = "Cooking · " + BuildingEffects.timer(maxf(0,float(building.batch.duration)-float(building.batch.elapsed))) + " remaining"
 elif not building.enabled: status.text = "Select a recipe to begin."
 else:
  var context: String = Manual.blocked(building)
  status.text = "Waiting for ingredients · Starts when all ingredients are supplied." if context.is_empty() else context
 var next := ""
 # Elapsed time changes the status, but does not require rebuilding buttons.
 if usable: next = str(columns()) + problem + str(building.manual_orders) + str(building.pending_outputs) + str(building.batch.is_empty()) + str(building.enabled) + str(account.get("inventory",{}))
 if next == signature: return
 signature = next
 for child: Node in rows.get_children(): rows.remove_child(child); child.queue_free()
 if not usable: return
 var mine: Dictionary = Manual.draft(building,str(person.get("identity","")))
 if not building.manual_orders.is_empty():
  label("Cooking queue",rows)
  var queue_grid := GridContainer.new()
  queue_grid.columns = columns()
  queue_grid.add_theme_constant_override("h_separation",14)
  queue_grid.add_theme_constant_override("v_separation",14)
  rows.add_child(queue_grid)
  for order: Dictionary in building.manual_orders:
   var order_body := Cards.panel(solo_ui,queue_grid,Color("e0eff1"))
   var row := HBoxContainer.new()
   order_body.add_child(row)
   row.add_child(Cards.picture(solo_ui,str(order.recipe.outputs.keys()[0]),Vector2(64,64)))
   var details := VBoxContainer.new()
   details.size_flags_horizontal = Control.SIZE_EXPAND_FILL
   row.add_child(details)
   var states := {"waiting":"Needs ingredients","ready":"Queued","cooking":"Cooking","done":"Ready to collect"}
   details.add_child(Cards.text(solo_ui,str(order.get("name","Player"))+" · "+str(order.recipe.get("name",building.goods_text(order.recipe.outputs))),18))
   details.add_child(Cards.text(solo_ui,str(states.get(str(order.state),str(order.state))),16,Color("2695b3")))
 var active: Dictionary = mine.recipe if not mine.is_empty() else building.active_recipe()
 if not mine.is_empty(): label("Your order · " + building.goods_text(active.outputs) + " · " + BuildingEffects.timer(float(active.duration)),rows)
 var ids: Array = active.inputs.keys() if not mine.is_empty() else []
 for slot: String in (active.get("alternatives",{}) if not mine.is_empty() else {}):
  for option: String in active.alternatives[slot]:
   if option not in ids: ids.append(option)
 if not ids.is_empty(): label("Deliver ingredients",rows)
 var supply_grid := GridContainer.new()
 supply_grid.columns = columns()
 supply_grid.add_theme_constant_override("h_separation",14)
 supply_grid.add_theme_constant_override("v_separation",14)
 rows.add_child(supply_grid)
 for item: String in ids:
  var held := int(account.get("inventory",{}).get(item,0))
  var missing := Manual.needed(mine,item) if not mine.is_empty() else 0
  var count := mini(missing,held)
  var body := Cards.panel(solo_ui,supply_grid,Color("c9eef0"))
  body.add_child(Cards.picture(solo_ui,item,Vector2(0,64)))
  body.add_child(Cards.text(solo_ui,building.item_name(item),18))
  body.add_child(Cards.text(solo_ui,"Delivered %s · Need %s\nIn backpack: %s" % [mine.get("supplies",{}).get(item,0),missing,held],14))
  var give := make_button("Give ×%s" % count,func(): transfer("supply",item,count))
  give.disabled = not problem.is_empty() or mine.is_empty() or count <= 0
  body.add_child(give)
 var take: Button = make_button("Cancel waiting order",func(): transfer("return","",0))
 var legacy_owned: bool = building.manual_user.is_empty() or building.manual_user == str(person.get("identity",""))
 var can_cancel: bool = not mine.is_empty() or (not building.supplies.is_empty() and legacy_owned)
 var can_collect := false
 for order: Dictionary in building.manual_orders:
  if str(order.identity) != str(person.get("identity","")): continue
  can_cancel = can_cancel or order.state == "ready"
  can_collect = can_collect or order.state == "done"
 take.disabled = not problem.is_empty() or not can_cancel
 take.visible = can_cancel
 rows.add_child(take)
 var collect: Button = make_button("Collect my products",func(): transfer("collect","",0))
 collect.disabled = not problem.is_empty() or (not can_collect and (building.pending_outputs.is_empty() or not legacy_owned))
 collect.visible = can_collect or (not building.pending_outputs.is_empty() and legacy_owned)
 rows.add_child(collect)
 label("Recipes",rows)
 var recipe_grid := GridContainer.new()
 recipe_grid.columns = columns()
 recipe_grid.add_theme_constant_override("h_separation",18)
 recipe_grid.add_theme_constant_override("v_separation",18)
 rows.add_child(recipe_grid)
 var recipes: Array[Dictionary] = []
 for data: RecipeData in building.building_data.recipes:
  recipes.append({"id":data.recipe_id,"inputs":data.inputs,"outputs":data.outputs,"duration":data.duration,"alternatives":data.input_alternatives})
 if recipes.is_empty(): recipes.append(building.active_recipe())
 for recipe: Dictionary in recipes:
  var id: String = recipe.id
  var chosen: bool = not mine.is_empty() and mine.recipe.id == id
  var disabled: bool = not problem.is_empty() or (not mine.is_empty() and not mine.supplies.is_empty())
  Cards.recipe(solo_ui,recipe_grid,recipe,func(): send_recipe(id),disabled,chosen)
 interface.client.settle_actions_layout()

func send_recipe(id: String) -> void:
 focus_delivery = true
 interface.client.request_id += 1
 interface.client.network.recipe.rpc_id(1,cell,id,interface.client.request_id)
 reply.text = "Saving recipe…"

func transfer(operation: String,item: String,amount: int) -> void:
 interface.client.request_id += 1
 var nonce: String = interface.client.network.latest.get("world",{}).get("valley",{}).get("session_nonce","")
 interface.client.network.workshop_transfer.rpc_id(1,cell,operation,item,amount,interface.client.request_id,nonce)
 reply.text = "Saving…"
