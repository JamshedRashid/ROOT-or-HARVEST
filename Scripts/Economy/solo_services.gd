extends Node3D
class_name SoloServices

var construction := BuildingConstruction.new(self)

var job: Dictionary = {}
var worker_levels: Dictionary = {}
var builder: VoxelFarmer
var path: Array[Vector2i] = []
var returning := false
var panel: PanelContainer
var body: VBoxContainer
var status: Label
var project_buttons: Dictionary = {}
var milestones: Dictionary = {}
var guide: Label
var last_size := Vector2.ZERO
@onready var work: FarmWork = $"../FarmWork"
@onready var inventory: Node = $"../Inventory"
@onready var ui: Node = $"../UI"
@onready var boat: TradeBoat = $"../TradeBoat"

func _ready() -> void:
 builder = VoxelFarmer.new()
 builder.role = "builder"
 add_child(builder)
 builder.enable_profession_visual("builder", true)
 builder.visible = false
 panel = PanelContainer.new()
 panel.add_theme_stylebox_override("panel", ui.style(ui.CREAM, 16))
 ui.root_control.add_child(panel)
 var scroll := ScrollContainer.new()
 scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
 panel.add_child(scroll)
 body = VBoxContainer.new()
 body.size_flags_horizontal = Control.SIZE_EXPAND_FILL
 scroll.add_child(body)
 var row := HBoxContainer.new()
 body.add_child(row)
 var title: Label = ui.label("Village projects", 20, ui.GREEN)
 title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
 row.add_child(title)
 row.add_child(ui.button("Close", func(): panel.hide()))
 guide = ui.label("", 14, ui.GREEN)
 guide.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
 body.add_child(guide)
 status = ui.label("", 14)
 status.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
 status.size_flags_horizontal = Control.SIZE_EXPAND_FILL
 body.add_child(status)
 for entry: Array in [["dock", "Expand dock"], ["repair", "Repair own boat"], ["farmer", "Farmer equipment"], ["woodcutter", "Woodcutter equipment"], ["dairy", "Dairy equipment"], ["fisherman", "Fishing equipment"]]:
  var id: String = entry[0]
  var button: Button = ui.button(entry[1], func(): start_project(id))
  button.custom_minimum_size.y = 64
  button.add_theme_font_size_override("font_size", 14)
  button.clip_text = false
  body.add_child(button)
  project_buttons[id] = button
 body.move_child(guide, body.get_child_count() - 1)
 panel.hide()

func yard() -> BuilderYard:
 for building: Building in work.grid.occupied_positions.values():
  if building is BuilderYard and building.is_operational() and (building.road_access_active() or construction.pending_road_access(building)):
   return building
 return null

func quote(id: String) -> Dictionary:
 if id == "repair":
  return {"money": 0, "resources": {"wood": 3}, "seconds": 8.0}
 if id == "dock":
  return {"money": 450 * boat.dock_level, "resources": {"wood": 16 * boat.dock_level, "rope": 3 * boat.dock_level}, "seconds": 18.0}
 return {"money": 200, "resources": {"wood": 8, "rope": 2}, "seconds": 12.0}

func destination(id: String) -> Vector2i:
 if id == "dock":
  var ground: MeshInstance3D = get_parent().get_node("Ground")
  return work.grid.world_to_grid(Vector3(ground.global_position.x+ground.mesh.size.x/2.0-2.0,work.height(),ground.global_position.z+TradeBoat.DOCK_Z))
 var home := yard()
 return home.entrance_cell() if home != null else Vector2i(-1, -1)

func available(id: String) -> bool:
 if construction.busy() or not job.is_empty() or boat.state != "IDLE" or not $"../BuildingPlacement".session_buildings.is_empty(): return false
 if id == "repair": return boat.hull_condition < 100
 if yard() == null: return false
 return boat.dock_level < 3 if id == "dock" else int(worker_levels.get(id, 1)) < 2

func start_project(id: String, valley_task: String = "") -> bool:
 if id not in ["dock", "repair", "farmer", "woodcutter", "dairy", "fisherman"] or not available(id):
  ui.notify("Finish the current project, return the boat, or build a roadside builder courtyard.")
  return false
 var offer := quote(id)
 if not inventory.has_enough_money(int(offer.money)) or not inventory.has_resources(offer.resources):
  ui.notify("This project needs its quoted money, timber and rope.")
  return false
 if id != "repair":
  var home := yard()
  if not construction.positioned or not work.walkable(work.grid.world_to_grid(global_position)):
   global_position = work.world(home.entrance_cell())
  construction.positioned = true
  path = work.route(global_position, [destination(id)])
  if path.is_empty():
   ui.notify("Keep a clear route from the builder courtyard to the worksite.")
   return false
 returning = false
 job = {"id": id, "elapsed": 0.0, "duration": offer.seconds, "money": offer.money, "resources": offer.resources.duplicate(true)}
 if not valley_task.is_empty():
  job["valley_task"] = valley_task
  var economy := get_parent().get_node_or_null("ValleyEconomy")
  if economy != null and id != "repair": job.duration = economy.action_duration("builder", float(job.duration))
 inventory.spend_money(int(offer.money))
 inventory.spend_resources(offer.resources)
 if not $"../SaveManager".save_game():
  inventory.add_money(int(offer.money))
  inventory.refund_resources(offer.resources)
  job.clear()
  path.clear()
  return false
 ui.notify("Boatman is repairing his boat." if id == "repair" else "Builder booked · Materials reserved.")
 refresh_panel()
 return true

func busy() -> bool:
 return not job.is_empty()

func open_projects() -> void:
 ui.overlay.hide()
 $"../TownPlayer".controls.hide()
 panel.show()
 refresh_panel()

func refresh_panel() -> void:
 update_guide()
 var size := get_viewport().get_visible_rect().size
 panel.size = Vector2(minf(460, size.x - 32), minf(600, size.y - 180))
 panel.position = Vector2((size.x - panel.size.x) / 2, 90)
 status.text = "Dock level %s · Capacity %s · Hull %s%%
" % [boat.dock_level, boat.capacity(), boat.hull_condition]
 status.text += ("Builder working: %s · %ss remaining" % [str(job.id).capitalize(), ceili(maxf(0, float(job.duration) - float(job.elapsed)))]) if busy() else "Timber comes from the woodcutter; rope comes from farmer-grown jute. Equipment improves worker walking speed by 25%."
 for id: String in project_buttons:
  var offer := quote(id)
  var caption := "Boat level %s · %s goods · %ss trip" % [boat.dock_level+1,(boat.dock_level+1)*10,60-boat.dock_level*10] if id == "dock" else "Boat repair" if id == "repair" else id.capitalize() + " equipment"
  project_buttons[id].clip_text = true
  project_buttons[id].add_theme_font_size_override("font_size", 10 if size.x < 620 and ui.solo_retro else 12 if ui.solo_retro else 14)
  project_buttons[id].text = ("%s" + String.chr(10) + "$%s · %s wood%s") % [caption, offer.money, offer.resources.get("wood", 0), " · %s rope" % offer.resources.get("rope") if offer.resources.has("rope") else ""]
  project_buttons[id].disabled = not available(id) or not inventory.has_enough_money(int(offer.money)) or not inventory.has_resources(offer.resources)

func _process(delta: float) -> void:
 if panel.visible: refresh_panel()
 if $"../SaveManager".loading or not $"../BuildingPlacement".session_buildings.is_empty(): return
 construction.advance_manual(delta)
 if not busy():
  construction.advance(delta)
  if construction.busy(): returning = false
  return
 builder.visible = busy() and str(job.id) != "repair" if busy() else returning
 if not busy():
  if returning: walk_path(delta)
  return
 if str(job.id) != "repair":
  if yard() == null: return
  if not path.is_empty():
   walk_path(delta)
   return
  var goal := destination(str(job.id))
  if not work.walkable(goal): return
  if work.grid.world_to_grid(global_position) != goal:
   path = work.route(global_position, [goal])
   return
 builder.pose("CHOPPING", delta, fmod(float(job.elapsed), 2.8) / 2.8, {})
 job.elapsed = minf(float(job.duration), float(job.elapsed) + delta)
 if float(job.elapsed) < float(job.duration): return
 var economy := get_parent().get_node_or_null("ValleyEconomy")
 var previous_economy: Dictionary = economy.data().duplicate(true) if economy != null else {}
 var previous := job.duplicate(true)
 var old_level := boat.dock_level
 var old_hull := boat.hull_condition
 var old_workers := worker_levels.duplicate(true)
 var id := str(job.id)
 if id == "dock":
  boat.dock_level += 1
  boat.hull_condition = 100
 elif id == "repair": boat.hull_condition = 100
 else: worker_levels[id] = 2
 if economy != null and job.has("valley_task"): economy.complete(str(job.valley_task))
 job.clear()
 if not $"../SaveManager".save_game():
  boat.dock_level = old_level
  boat.hull_condition = old_hull
  worker_levels = old_workers
  job = previous
  if economy != null: economy.save.room_metadata.economy = previous_economy
  return
 for worker: Node in get_tree().get_nodes_in_group("farmers"):
  if worker.get_parent() != get_parent(): continue
  worker.move_speed = 4.0 if int(worker_levels.get(worker.role, 1)) > 1 else 3.2
 boat.update_visual(0)
 ui.refresh()
 ui.notify("Project complete · " + id.capitalize())
 if id != "repair" and yard() != null:
  construction.positioned = true
  construction.path.clear()
  path = work.route(global_position, [yard().entrance_cell()])
  returning = not path.is_empty()

func walk_path(delta: float) -> void:
 builder.pose("WALKING", delta, 0, {})
 if path.is_empty():
  returning = false
  return
 if not work.walkable(path[0]):
  var goal := destination(str(job.id)) if busy() else yard().entrance_cell() if yard() != null else Vector2i(-1, -1)
  path = work.route(global_position, [goal])
  return
 var next := work.world(path[0])
 var direction := next - global_position
 rotation.y = atan2(direction.x, direction.z)
 global_position = global_position.move_toward(next, delta * 4)
 if global_position.distance_to(next) < 0.05:
  global_position = next
  path.pop_front()

func save_state() -> Dictionary:
 return {"construction": construction.save_state(), "job": job.duplicate(true), "worker_levels": worker_levels.duplicate(true), "position": [global_position.x, global_position.z], "milestones": milestones.duplicate(true)}

func restore(data: Dictionary) -> void:
 construction.restore(data.get("construction", {}))
 var saved_milestones: Variant = data.get("milestones", {})
 milestones = saved_milestones.duplicate(true) if saved_milestones is Dictionary else {}
 var raw: Variant = data.get("job", {})
 job = raw.duplicate(true) if raw is Dictionary else {}
 if not job.is_empty() and str(job.get("id", "")) not in ["dock", "repair", "farmer", "woodcutter", "dairy", "fisherman"]: job.clear()
 var levels: Variant = data.get("worker_levels", {})
 worker_levels = levels.duplicate(true) if levels is Dictionary else {}
 preload("res://Scripts/Economy/building_styles.gd").migrate(worker_levels)
 path.clear()
 returning = false
 if not job.is_empty():
  job.duration = clampf(float(job.get("duration", 18)), 1, 60)
  job.elapsed = clampf(float(job.get("elapsed", 0)), 0, float(job.duration))
  var position: Variant = data.get("position", [])
  if position is Array and position.size() == 2:
   global_position = Vector3(float(position[0]), work.height(), float(position[1]))
  if str(job.id) != "repair" and yard() != null:
   construction.positioned = true
   if not work.walkable(work.grid.world_to_grid(global_position)):
    global_position = work.world(yard().entrance_cell())
   path = work.route(global_position, [destination(str(job.id))])


func update_guide() -> void:
 var goals: Array = [
  ["wood", "1. Forestry · Sell delivered timber", int(boat.exports.get("wood", 0)) > 0],
  ["bread", "2. Bakery · Grow wheat, mill flour, bake and export bread", int(boat.exports.get("bread", 0)) > 0],
  ["dairy", "3. Dairy · Feed livestock and export milk or butter", int(boat.exports.get("milk", 0)) + int(boat.exports.get("butter", 0)) > 0],
  ["jute", "4. Materials · Grow jute and make rope for construction", inventory.get_resource_amount("rope") > 0],
  ["fish", "5. Fisheries · Catch, smoke and export fish", int(boat.exports.get("smoked_fish", 0)) > 0],
  ["dock", "6. Expansion · Ask the builder for a bigger dock", boat.dock_level >= 2],
  ["gear", "7. Equipment · Commission a profession upgrade", not worker_levels.is_empty()],
  ["river", "8. River trade · Improve the dock and maintain your boat", boat.dock_level >= 3 and boat.hull_condition >= 40]
 ]
 var lines: Array[String] = ["Your Town · Village development"]
 for goal: Array in goals:
  if bool(goal[2]): milestones[str(goal[0])] = true
  lines.append(("✓ " if bool(milestones.get(str(goal[0]), false)) else "○ ") + str(goal[1]))
 guide.text = String.chr(10).join(lines)
