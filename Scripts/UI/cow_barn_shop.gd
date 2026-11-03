extends VBoxContainer
var world: Node
var client: ValleyClientUI
var ui: VillageUI
var rows: Array[Dictionary]=[]
var notice: Label
var picker: OptionButton
func wrapped(value: String, font_size: int) -> Label:
 var result:=ui.label(value,font_size)
 result.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
 result.size_flags_horizontal=Control.SIZE_EXPAND_FILL
 return result
static func populate(context: VillageUI, valley: ValleyClientUI, category: String) -> void:
 if category not in ["All","Livestock","Cow barns"]:return
 for breed: String in ["HolsteinCow","BrownCow","Goat","Sheep","BighornSheep"]:
  var body:=context.card(breed,"Adult animal · $250 · Buy for a matching fenced barn",load("res://Assets/Previews/animal_"+breed+".png"),true)
  var title:=context.label(breed+" · $250",18)
  title.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
  body.add_child(title)
  var controls=load("res://Scripts/UI/cow_barn_shop.gd").new()
  body.add_child(controls)
  controls.setup(context,valley,breed)
func setup(context: VillageUI, valley: ValleyClientUI=null, selected_breed: String="") -> void:
 ui=context
 client=valley
 world=client.world if client!=null else ui.get_parent()
 notice=wrapped("Choose the destination barn. Adults cost $250. Production still needs road access; feeding and collection are nearby interactions.",14)
 add_child(notice)
 picker=OptionButton.new()
 picker.fit_to_longest_item=false
 picker.clip_text=true
 picker.custom_minimum_size.y=44
 picker.size_flags_horizontal=Control.SIZE_EXPAND_FILL
 add_child(picker)
 var position:=Vector3.ZERO
 if client!=null:
  var id:=str(client.network.multiplayer.get_unique_id())
  if client.actors.has(id):position=client.actors[id].global_position
 else:position=world.get_node("TownPlayer").global_position
 var barns: Array[CowBarn]=[]
 for node: Node in world.get_children():
  if node is CowBarn and (selected_breed.is_empty() or selected_breed in node.breeds()):barns.append(node)
 barns.sort_custom(func(a: CowBarn,b: CowBarn):return a.global_position.distance_squared_to(position)<b.global_position.distance_squared_to(position))
 for barn: CowBarn in barns:
  picker.add_item("%s barn %s · %s/%s"%[barn.family().capitalize(),barn.grid_position,barn.cow_count,barn.capacity()])
  var group:=VBoxContainer.new()
  add_child(group)
  var heading:=wrapped("",14)
  group.add_child(heading)
  var row: Dictionary={"barn":barn,"label":heading,"group":group}
  for operation: String in (["buy_"+str(barn.breeds()[0])]+(["buy_"+str(barn.breeds()[1])] if barn.breeds().size()>1 else [])+["upgrade","feed","water","collect"]):
   if operation.begins_with("buy_") and not selected_breed.is_empty() and operation!="buy_"+selected_breed:continue
   var button:=ui.button("",act.bind(barn,operation))
   button.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
   button.add_theme_font_size_override("font_size",14)
   group.add_child(button)
   row[operation]=button
  group.visible=rows.is_empty()
  rows.append(row)
 if rows.is_empty():
  picker.add_item("Place the matching barn first")
  picker.disabled=true
 picker.item_selected.connect(select_barn)
 if client!=null:client.network.connection_status.connect(show_result)
func select_barn(index: int) -> void:
 for i in range(rows.size()):rows[i].group.visible=i==index
 notice.text="Selected "+picker.get_item_text(index)
func show_result(message: String) -> void:
 if is_instance_valid(notice):notice.text=message
func act(barn: CowBarn, operation: String) -> void:
 if not is_instance_valid(barn):return
 if client!=null:
  notice.text="Sending request to the host…"
  var record: Dictionary=client.rotation_ui.record(barn.grid_position)
  var token: String=str(record.get("removal_token",""))
  client.request_id+=1
  client.network.personal_upgrade.rpc_id(1,"barn:%s:%s:%s:%s" % [barn.grid_position.x,barn.grid_position.y,token,operation],client.request_id)
 else:notice.text=preload("res://Scripts/Economy/cow_barn_rules.gd").action(world,barn,operation)
func _process(_delta: float) -> void:
 for index in range(rows.size()):
  var row: Dictionary=rows[index]
  var barn: CowBarn=row.barn
  if not is_instance_valid(barn):continue
  picker.set_item_text(index,"%s barn %s · %s/%s"%[barn.family().capitalize(),barn.grid_position,barn.cow_count,barn.capacity()])
  row.label.text="%s Barn %s · L%s · %s/%s animals · Feed %s · Water %s · %s" % [barn.family().capitalize(),barn.grid_position,barn.barn_level,barn.cow_count,barn.capacity(),barn.feed_stock,barn.drinking_water,"Needs road for production" if not barn.road_access_active() else "Products ready" if barn.milk_ready or not barn.retired_products.is_empty() else "Producing" if barn.feed_reserved else "Waiting"]
  for breed: String in barn.breeds():
   if not row.has("buy_"+breed):continue
   row["buy_"+breed].text="Buy "+breed+" · $250"
   row["buy_"+breed].disabled=barn.feed_reserved or barn.milk_ready or barn.cow_count>=barn.capacity()
  row.upgrade.text="Level 3 · Maximum" if barn.barn_level==3 else "Upgrade to L%s · $%s" % [barn.barn_level+1,barn.barn_level*500]
  row.feed.text="Deliver 1 feed"
  row.water.text="Deliver 1 water"
  row.collect.text="Collect %s %s" % [barn.milk_output(),barn.product()]
  var busy: bool=barn.feed_reserved or barn.milk_ready
  row.upgrade.disabled=busy or barn.barn_level>=3
  row.feed.disabled=busy or barn.feed_stock>=barn.cow_count
  row.water.disabled=busy or barn.drinking_water>=barn.cow_count
  row.collect.disabled=not barn.milk_ready and barn.retired_products.is_empty()
