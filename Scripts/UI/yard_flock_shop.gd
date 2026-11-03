extends VBoxContainer
var ui: VillageUI
var client: ValleyClientUI
var world: Node
var picker: OptionButton
var notice: Label
var coops: Array[YardCoop]=[]
var operation: String
var buy: Button
static func populate(context: VillageUI, valley: ValleyClientUI, category: String) -> void:
 if category not in ["All","Livestock","Flock"]:return
 if category=="Flock":
  var world: Node=valley.world if valley!=null else context.get_parent()
  var data: BuildingData=world.get_node("SaveManager").get_building_data("pigeon_loft")
  var body:=context.card("Pigeon Loft","Eight entrance holes and landing shelves · Buy pigeons separately",load("res://Assets/Previews/pigeon_loft.png"),true)
  body.add_child(context.button("Place Pigeon Loft\n$%s"%data.build_cost,func():
   if valley!=null:
    valley.controller.cursor_released=true
    world.get_node("BuildingPlacement").select_building(data)
    valley.game_interface.close_menu()
   else:context.buy_building(data),true))
 for species: String in ["Duckling","PekinDuck","WildDuck"]:
  if species!="Duckling":
   var body:=context.card(species,"Coming soon · Not available to buy yet",load("res://Assets/Previews/animal_"+species+".png"),true)
   var title:=context.label(species,18)
   title.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
   body.add_child(title)
   var disabled:=context.button("Coming soon",func():pass)
   disabled.disabled=true
   body.add_child(disabled)
   continue
  var texture: Texture2D=load("res://Assets/Models/YardFlock/duckling_icon.png") if species=="Duckling" else load("res://Assets/Models/Pigeon/pigeon_pecking.png")
  if species=="Pigeon":
   var crop:=AtlasTexture.new()
   crop.atlas=texture
   crop.region=Rect2(0,0,32,32)
   texture=crop
  var duck:=AtlasTexture.new()
  duck.atlas=texture
  duck.region=Rect2(24,40,28,32)
  texture=duck
  var body:=context.card(species,"Coming soon · Not available to buy yet",texture,true)
  var heading:=context.label(species,18)
  heading.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
  body.add_child(heading)
  var disabled:=context.button("Coming soon",func():pass)
  disabled.disabled=true
  body.add_child(disabled)
 for op: String in ["hen","rooster","rocky","pigeon","model_rooster","model_pigeon","turkey","care"]:
  var title: String="Adult Hen · $100" if op=="hen" else "Adult Rooster · $150" if op=="rooster" else "Adult Rocky Chicken · $100" if op=="rocky" else "Adult Pigeon · $100" if op=="pigeon" else "Bird supplies and eggs"
  if op in ["model_rooster","model_pigeon","turkey"]:title={"model_rooster":"3D Rooster · $150","model_pigeon":"3D Pigeon · $100","turkey":"Turkey · $150"}[op]
  var texture: Texture2D=load("res://Assets/Models/YardFlock/"+("hen" if op in ["care","rocky","pigeon","model_rooster","model_pigeon","turkey"] else op)+"_icon.png")
  if op in ["hen","rooster"]:
   var crop:=AtlasTexture.new()
   crop.atlas=texture
   crop.region=Rect2(24,42,24,30)
   texture=crop
  if op in ["pigeon","rocky"]:
   var atlas:=AtlasTexture.new()
   atlas.atlas=load("res://Assets/Models/Pigeon/pigeon_walking.png" if op=="pigeon" else "res://Assets/Models/YardFlock/Rocky/walk.png")
   atlas.region=Rect2(0,0,32,32) if op=="pigeon" else Rect2(0,0,103,103)
   atlas.filter_clip=true
   texture=atlas
  if op in ["model_rooster","model_pigeon","turkey"]:texture=load("res://Assets/Previews/animal_"+{"model_rooster":"Chicken","model_pigeon":"GroundedPigeon","turkey":"Turkey"}[op]+".png")
  var body:=context.card(title,"Buy adults separately · 8 birds per coop" if op!="care" else "Chickens: feed + water per cycle; hens lay eggs. Pigeons: daily feed + water.",texture,true)
  var label:=context.label(title,18)
  label.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
  body.add_child(label)
  var controls=load("res://Scripts/UI/yard_flock_shop.gd").new()
  body.add_child(controls)
  controls.setup(context,valley,op)
func setup(context: VillageUI, valley: ValleyClientUI, op: String) -> void:
 ui=context;client=valley;operation=op
 world=client.world if client!=null else ui.get_parent()
 picker=OptionButton.new()
 picker.fit_to_longest_item=false
 picker.custom_minimum_size.y=44
 picker.size_flags_horizontal=Control.SIZE_EXPAND_FILL
 picker.clip_text=true
 add_child(picker)
 for item: Node in world.get_children():
  if item is YardCoop:
   if op!="care" and ((item is PigeonLoft)!=(op in ["pigeon","model_pigeon"]) or (item.get_building_type()=="turkey_home")!=(op=="turkey")):continue
   coops.append(item)
   picker.add_item("Coop %s · %s/8 birds" % [item.grid_position,item.flock.size()])
 if coops.is_empty():picker.add_item("Place a Turkey Home first" if op=="turkey" else "Place a Pigeon Loft first" if op in ["pigeon","model_pigeon"] else "Place a Chicken Coop first")
 for action: String in (["feed","water","collect"] if op=="care" else [op]):
  var chosen:=action
  var caption: String="Deliver 1 feed" if action=="feed" else "Deliver 1 water" if action=="water" else "Collect eggs" if action=="collect" else "Buy adult "+{"model_rooster":"rooster","model_pigeon":"pigeon"}.get(action,action)
  var button:=ui.button(caption,func():act(chosen))
  button.add_theme_font_size_override("font_size",14)
  button.clip_text=true
  button.disabled=coops.is_empty()
  add_child(button)
 notice=ui.label("Approach your pigeon loft. Pigeons need daily feed and water and return before sunset." if op=="pigeon" else "Choose a bird home. Supply only the inputs it needs, or collect ready eggs from a chicken coop." if op=="care" else "Approach your selected coop. Hens lay eggs; a rooster enables a 1% hatch chance. Chicks grow over 10 minutes, usually into hens.",14)
 notice.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
 add_child(notice)
 move_child(notice,0)
 if client!=null:client.network.connection_status.connect(show_result)
func show_result(message: String) -> void:
 if is_instance_valid(notice):notice.text=message
func act(action: String) -> void:
 if coops.is_empty() or picker.selected<0:return
 var coop:=coops[picker.selected]
 if not is_instance_valid(coop):return
 if client!=null:
  notice.text="Sending request to the host…"
  var record: Dictionary=client.rotation_ui.record(coop.grid_position)
  client.request_id+=1
  client.network.personal_upgrade.rpc_id(1,"flock:%s:%s:%s:%s" % [coop.grid_position.x,coop.grid_position.y,record.get("removal_token",""),action],client.request_id)
 else:notice.text=preload("res://Scripts/Economy/yard_flock_rules.gd").action(world,coop,action)
func _process(_delta: float) -> void:
 for i in range(coops.size()):
  if is_instance_valid(coops[i]) and coops[i] is PigeonLoft:
   picker.set_item_text(i,"Pigeon loft %s · %s/8 pigeons"%[coops[i].grid_position,coops[i].flock.size()])
  elif is_instance_valid(coops[i]):picker.set_item_text(i,"Coop %s · %s/8 · Hens %s / Roosters %s / Chicks %s" % [coops[i].grid_position,coops[i].flock.size(),coops[i].count_kind("hen"),coops[i].count_kind("rooster"),coops[i].count_kind("chick")])
