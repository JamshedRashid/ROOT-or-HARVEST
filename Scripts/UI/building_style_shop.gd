extends VBoxContainer
var world: Node
var client: ValleyClientUI
var rows: Array[Dictionary]=[]
var notice: Label
func setup(ui: VillageUI, valley: ValleyClientUI=null) -> void:
 world=ui.get_parent()
 client=valley
 add_child(ui.label("Village building styles · Buy once, switch free · Applies to all matching buildings",14))
 for kind: String in ["well","windmill","coop"]:
  for variant in ([0,1,2] if kind=="well" else [0,1]):
   var id:=kind
   var selected: int=variant
   var button:=ui.button("",func():choose(id,selected))
   if (kind=="coop" and variant==1) or (kind=="well" and variant==2):
    button.icon=load("res://Assets/Previews/harvest_coop.png" if kind=="coop" else "res://Assets/Previews/harvest_well.png")
    button.expand_icon=true
    button.add_theme_constant_override("icon_max_width",64)
   add_child(button)
   rows.append({"button":button,"kind":kind,"variant":variant})
 notice=ui.label("Cosmetic only · Existing production and stored resources stay intact",14)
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
  var owned: bool=row.variant==0 or int(options.get(row.kind+("_harvest_owned" if row.variant==2 else "_rustic_owned"),0))>0
  row.button.text=("Original " if row.variant==0 else "Harvest " if row.variant==2 else "Farmhouse " if row.kind=="coop" else "Rustic ")+str(row.kind).capitalize()+" · "+("Selected" if active else "Switch free" if owned else "Buy $"+str(750 if row.variant==2 else preload("res://Scripts/Economy/building_styles.gd").PRICES[row.kind]))
  row.button.disabled=active
