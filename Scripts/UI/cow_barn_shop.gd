extends VBoxContainer
var world: Node
var client: ValleyClientUI
var ui: VillageUI
var rows: Array[Dictionary]=[]
var notice: Label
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
 add_child(wrapped("Barn capacity · L1: 2 / L2: 4 / L3: 6 animals",16))
 add_child(wrapped("Place the matching barn from Livestock, then approach it to buy animals, upgrade or supply it. Each animal needs 1 feed + 1 water. Cows/goats give milk; sheep give wool. Cows, goats and sheep must be bought separately. Animals stay in fenced yards and return indoors at sunset.",14))
 for node: Node in world.get_children():
  if not node is CowBarn:continue
  var barn: CowBarn=node
  if not selected_breed.is_empty() and selected_breed not in barn.breeds():continue
  var heading:=wrapped("",16)
  add_child(heading)
  var row: Dictionary={"barn":barn,"label":heading}
  for operation: String in (["buy_"+str(barn.breeds()[0])]+(["buy_"+str(barn.breeds()[1])] if barn.breeds().size()>1 else [])+["upgrade","feed","water","collect"]):
   if operation.begins_with("buy_") and not selected_breed.is_empty() and operation!="buy_"+selected_breed:continue
   var chosen:=operation
   var target: CowBarn=barn
   var button:=ui.button("",func():act(target,chosen))
   button.clip_text=true
   add_child(button)
   row[operation]=button
  rows.append(row)
 if rows.is_empty():add_child(wrapped("Place the matching barn from Livestock first.",14))
 notice=wrapped("",14)
 add_child(notice)
 move_child(notice,0)
 if client!=null:client.network.connection_status.connect(show_result)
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
 for row: Dictionary in rows:
  var barn: CowBarn=row.barn
  if not is_instance_valid(barn):continue
  row.label.text="%s Barn %s · L%s · %s/%s animals · Feed %s · Water %s · %s" % [barn.family().capitalize(),barn.grid_position,barn.barn_level,barn.cow_count,barn.capacity(),barn.feed_stock,barn.drinking_water,"Products ready" if barn.milk_ready or not barn.retired_products.is_empty() else "Producing" if barn.feed_reserved else "Waiting"]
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
