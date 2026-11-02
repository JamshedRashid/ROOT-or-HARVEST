extends VBoxContainer
const Styles=preload("res://Scripts/Economy/building_styles.gd")
var ui: VillageUI
var client: ValleyClientUI
var world: Node
var kind: String
var variant: int
var data: BuildingData
var choose_button: Button
var place_button: Button
var notice: Label
static func populate(context: VillageUI, valley: ValleyClientUI, category: String) -> void:
 var world: Node=valley.world if valley!=null else context.get_parent()
 var role: String=str(valley.game_interface.own().get("role","")) if valley!=null else ""
 for kind: String in ["well","coop","windmill","pump"]:
  if valley!=null and role!=Styles.role_for(kind):continue
  var base: BuildingData=world.get_node("BuildingPlacement").catalog.building_for({"well":"drinking_well","coop":"chicken_coop","windmill":"mill","pump":"wind_pump"}[kind])
  var section: String=context.category_for(base)
  if category not in ["All","Building styles",section]:continue
  for variant: int in Styles.variants_for(kind):
   var path: String="res://Assets/Previews/quaternius_"+("windmill" if kind=="pump" else kind)+".png" if Styles.quaternius(kind,variant) else "res://Assets/Previews/harvest_"+kind+".png" if (kind=="coop" or variant==2) else "res://Assets/Previews/rustic_well.png" if kind=="well" else "res://Assets/Previews/rustic_windmill.png"
   if variant==0:path="res://Assets/Previews/"+str({"well":"drinking_well","coop":"chicken_coop","windmill":"mill","pump":"wind_pump"}[kind])+".png"
   var name:=Styles.label(kind,variant)
   var body:=context.card(name,"",load(path),true)
   var title:=context.label(name,18)
   title.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
   body.add_child(title)
   var card=load("res://Scripts/UI/building_design_card.gd").new()
   body.add_child(card)
   card.setup(context,valley,kind,variant)
func setup(context: VillageUI, valley: ValleyClientUI, id: String, selected: int) -> void:
 ui=context;client=valley;kind=id;variant=selected
 world=client.world if client!=null else ui.get_parent()
 data=world.get_node("BuildingPlacement").catalog.building_for({"well":"drinking_well","coop":"chicken_coop","windmill":"mill","pump":"wind_pump"}[kind])
 var detail:=ui.label("Design for "+data.display_name+" · Changes existing matching buildings too.",12)
 detail.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
 add_child(detail)
 choose_button=ui.button("",choose)
 choose_button.add_theme_font_size_override("font_size",12)
 choose_button.custom_minimum_size.y=64
 add_child(choose_button)
 place_button=ui.button("Place "+data.display_name+"\n$"+str(data.build_cost),place)
 place_button.add_theme_font_size_override("font_size",12)
 place_button.custom_minimum_size.y=64
 add_child(place_button)
 notice=ui.label("",12)
 notice.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
 add_child(notice)
func choose() -> void:
 if client!=null:
  client.request_id+=1
  client.network.personal_upgrade.rpc_id(1,"style:"+kind+":"+str(variant),client.request_id)
 else:notice.text=Styles.purchase(world,kind,variant)
func place() -> void:
 if int(world.get_node("SoloServices").worker_levels.get(kind+"_style",0))!=variant:return
 if client!=null:
  client.controller.cursor_released=true
  world.get_node("BuildingPlacement").select_building(data)
  client.game_interface.close_menu()
 else:ui.buy_building(data)
func _process(_delta: float) -> void:
 if world==null:return
 var options: Dictionary=world.get_node("SoloServices").worker_levels
 var active: bool=int(options.get(kind+"_style",0))==variant
 var owned: bool=variant==0 or int(options.get(Styles.owned_key(kind,variant),0))>0
 choose_button.text="Design selected" if active else "Switch free" if owned else "Buy design · $"+str(Styles.price(kind,variant))
 choose_button.disabled=active
 place_button.disabled=not active
