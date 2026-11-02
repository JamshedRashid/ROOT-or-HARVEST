extends VBoxContainer
var ui: VillageUI
var client: ValleyClientUI
var buttons: Array[Button]=[]
var notice: Label
func setup(context: VillageUI, valley: ValleyClientUI = null) -> void:
 ui=context
 client=valley
 for variant in [0,1]:
  var selected: int=variant
  var button:=ui.button("",func(): choose(selected))
  button.add_theme_font_size_override("font_size",12)
  button.custom_minimum_size.y=64
  add_child(button)
  buttons.append(button)
 notice=ui.label("Farmer only · Appearance only · Uses the existing water delivery rules",14)
 notice.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
 add_child(notice)
func choose(variant: int) -> void:
 if client!=null:
  client.request_id+=1
  client.network.personal_upgrade.rpc_id(1,"watering:"+str(variant),client.request_id)
 else:
  notice.text=preload("res://Scripts/Economy/watering_cosmetics.gd").purchase(ui.get_parent(),variant)
func _process(_delta: float) -> void:
 if ui==null or buttons.size()!=2:return
 var state: Dictionary=client.game_interface.own().get("upgrades",{}) if client!=null else ui.get_parent().get_node("SoloServices").worker_levels
 var selected:=int(state.get("watering_variant",0))
 buttons[0].text="Original Watering Tool\n"+("Equipped" if selected==0 else "Equip free")
 buttons[0].disabled=selected==0
 buttons[1].text="Farm Watering Can\n"+("Equipped" if selected==1 else "Equip free" if int(state.get("farm_watering_can",0))>0 else "Buy $250")
 buttons[1].disabled=selected==1
