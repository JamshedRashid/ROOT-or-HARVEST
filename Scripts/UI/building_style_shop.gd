extends VBoxContainer
const Styles = preload("res://Scripts/Economy/building_styles.gd")
var world: Node
var client: ValleyClientUI
var rows: Array[Dictionary]=[]
var notice: Label
func setup(ui: VillageUI, valley: ValleyClientUI=null, only_kind: String="") -> void:
 world=ui.get_parent()
 client=valley
 var caption:=ui.label("Buy once, switch free · Applies to matching buildings",14)
 caption.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
 add_child(caption)
 for kind: String in ["well","windmill","coop","pump"]:
  if not only_kind.is_empty() and kind!=only_kind:continue
  if client!=null and str(client.game_interface.own().get("role",""))!=Styles.role_for(kind):continue
  for variant in Styles.variants_for(kind):
   var id:=kind
   var selected: int=variant
   var button:=ui.button("",func():choose(id,selected))
   button.add_theme_font_size_override("font_size",12)
   button.custom_minimum_size.y=64
   if (kind=="coop" and variant==1) or (kind=="well" and variant==2):
    button.icon=load("res://Assets/Previews/harvest_coop.png" if kind=="coop" else "res://Assets/Previews/harvest_well.png")
    button.expand_icon=true
    button.add_theme_constant_override("icon_max_width",64)
   if Styles.quaternius(kind,variant):
    button.icon=load("res://Assets/Previews/quaternius_"+("windmill" if kind=="pump" else kind)+".png")
    button.expand_icon=true
    button.add_theme_constant_override("icon_max_width",64)
   add_child(button)
   rows.append({"button":button,"kind":kind,"variant":variant})
 notice=ui.label("Cosmetic only · Existing production and stored resources stay intact",14)
 notice.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
 add_child(notice)
func choose(kind: String, variant: int) -> void:
 if client!=null:
  client.request_id+=1
  client.network.personal_upgrade.rpc_id(1,"style:"+kind+":"+str(variant),client.request_id)
 else:notice.text=preload("res://Scripts/Economy/building_styles.gd").purchase(world,kind,variant)
func _process(_delta: float) -> void:
 if world==null:return
 var options: Dictionary=world.get_node("SoloServices").worker_levels
 for row: Dictionary in rows:
  var active: bool=int(options.get(row.kind+"_style",0))==row.variant
  var owned: bool=row.variant==0 or int(options.get(Styles.owned_key(row.kind,row.variant),0))>0
  row.button.text=Styles.label(row.kind,row.variant)+"\n"+("Selected" if active else "Switch free" if owned else "Buy $"+str(Styles.price(row.kind,row.variant)))
  row.button.disabled=active
