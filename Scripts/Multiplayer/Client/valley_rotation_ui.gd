extends Node
var client: ValleyClientUI
var button: Button
var last_cell := Vector2i(-1,-1)
var last_token := ""
var last_turn := 0

func initialize(context: ValleyClientUI) -> void:
 client = context
 button = client.game_interface.make_button("",func(): request_at(last_cell,last_token,last_turn))
 button.icon = client.game_interface.Retro.pixel_icon(load("res://Assets/Icons/rotate.svg"))
 button.expand_icon = true
 button.add_theme_constant_override("icon_max_width",24)
 button.custom_minimum_size = Vector2(40,36)
 button.tooltip_text = "Rotate building 90 degrees · Q"
 add_child(button)
 button.hide()

func record(at: Vector2i) -> Dictionary:
 for entry: Dictionary in client.network.latest.get("world",{}).get("buildings",[]):
  if Vector2i(int(entry.grid_x),int(entry.grid_y)) == at: return entry
 return {}

func _process(_delta: float) -> void:
 button.disabled = true
 if not client.session_active(): last_cell = Vector2i(-1,-1); last_token = ""; return
 var placement: Node = client.world.get_node("BuildingPlacement")
 if placement.placement_mode_active: return
 if not client.game_interface.menu.is_empty(): return
 var pointing: Building = client.world.get_node("GridManager").get_building(client.guidance.target_cell)
 var pointer := client.get_viewport().get_mouse_position()
 if is_instance_valid(pointing) and not client.game_interface.quick.get_global_rect().has_point(pointer):
  var entry := record(pointing.grid_position)
  last_cell = pointing.grid_position
  last_token = str(entry.get("removal_token",""))
  last_turn = pointing.orientation
 var item: Building = client.world.get_node("GridManager").get_building(last_cell)
 if not is_instance_valid(item): return
 var own: Dictionary = client.network.latest.get("players",{}).get(str(client.network.multiplayer.get_unique_id()),{})
 button.disabled = not item.is_operational() or own.is_empty() or not ValleyPersonalRules.near(client.world,own,item.grid_position,item.building_data.footprint) or not ValleyPersonalRules.allowed(item.building_data,str(client.game_interface.own().get("role","")))
 button.tooltip_text = "Rotate " + item.building_data.display_name + " 90 degrees · Q"

func request_at(at: Vector2i,token: String = "",turn: int = -1) -> void:
 if not client.session_active(): return
 if client.world.get_node("BuildingPlacement").placement_mode_active: client.guidance.notify("Finish placement before rotating a building."); return
 var item: Building = client.world.get_node("GridManager").get_building(at)
 if not is_instance_valid(item): client.guidance.notify("Aim at a building, then press Q or Rotate."); return
 var entry := record(at)
 var expected_token := token if not token.is_empty() else str(entry.get("removal_token",""))
 if expected_token.is_empty(): client.guidance.notify("Waiting for this building to synchronize."); return
 client.request_id += 1
 var nonce: String = client.network.latest.get("world",{}).get("valley",{}).get("session_nonce","")
 client.network.rotate_building.rpc_id(1,at,item.orientation if turn < 0 else turn,expected_token,client.request_id,nonce)

func handle(event: InputEvent) -> bool:
 if not client.session_active() or not client.game_interface.menu.is_empty() or client.gameplay_settings.opened(): return false
 if event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_Q:
  client.guidance.refresh_target()
  request_at(client.guidance.target_cell)
  return true
 return false
