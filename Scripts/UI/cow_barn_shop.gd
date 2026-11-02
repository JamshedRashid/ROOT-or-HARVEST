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
func setup(context: VillageUI, valley: ValleyClientUI=null) -> void:
 ui=context
 client=valley
 world=client.world if client!=null else ui.get_parent()
 add_child(wrapped("Cow barns · L1: 2 / L2: 4 / L3: 6 cows · Cows $250 each",16))
 add_child(wrapped("Place a Cow Barn from Livestock, then approach it to buy cows, upgrade or supply it. Each cow needs 1 feed + 1 water for 1 milk. Existing cow sheds are unchanged.",14))
 for node: Node in world.get_children():
  if not node is CowBarn:continue
  var barn: CowBarn=node
  var heading:=wrapped("",16)
  add_child(heading)
  var row: Dictionary={"barn":barn,"label":heading}
  for operation: String in ["buy","upgrade","feed","water","collect"]:
   var chosen:=operation
   var target: CowBarn=barn
   var button:=ui.button("",func():act(target,chosen))
   button.clip_text=true
   add_child(button)
   row[operation]=button
  rows.append(row)
 if rows.is_empty():add_child(wrapped("No cow barns placed yet.",14))
 notice=wrapped("",14)
 add_child(notice)
func act(barn: CowBarn, operation: String) -> void:
 if not is_instance_valid(barn):return
 if client!=null:
  var record: Dictionary=client.rotation_ui.record(barn.grid_position)
  var token: String=str(record.get("removal_token",""))
  client.request_id+=1
  client.network.personal_upgrade.rpc_id(1,"barn:%s:%s:%s:%s" % [barn.grid_position.x,barn.grid_position.y,token,operation],client.request_id)
 else:notice.text=preload("res://Scripts/Economy/cow_barn_rules.gd").action(world,barn,operation)
func _process(_delta: float) -> void:
 for row: Dictionary in rows:
  var barn: CowBarn=row.barn
  if not is_instance_valid(barn):continue
  row.label.text="Barn %s · L%s · %s/%s cows · Feed %s · Water %s · %s" % [barn.grid_position,barn.barn_level,barn.cow_count,barn.capacity(),barn.feed_stock,barn.drinking_water,"Milk ready" if barn.milk_ready else "Producing" if barn.feed_reserved else "Waiting"]
  row.buy.text="Buy cow $250"
  row.upgrade.text="Level 3 · Maximum" if barn.barn_level==3 else "Upgrade to L%s · $%s" % [barn.barn_level+1,barn.barn_level*500]
  row.feed.text="Deliver 1 feed"
  row.water.text="Deliver 1 water"
  row.collect.text="Collect %s milk" % barn.milk_output()
  var busy: bool=barn.feed_reserved or barn.milk_ready
  row.buy.disabled=busy or barn.cow_count>=barn.capacity()
  row.upgrade.disabled=busy or barn.barn_level>=3
  row.feed.disabled=busy or barn.feed_stock>=barn.cow_count
  row.water.disabled=busy or barn.drinking_water>=barn.cow_count
  row.collect.disabled=not barn.milk_ready
