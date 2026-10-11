extends Node3D
class_name TownPlayer

var walk_mode := false
var avatar: VoxelFarmer
var controls: VBoxContainer
var toggle: Button
var interact_button: Button
var pad := Vector2.ZERO
var restored_position := Vector3.ZERO
var has_restored_position := false
@onready var work: FarmWork = $"../FarmWork"
@onready var grid: GridManager = $"../GridManager"
@onready var ui: Node = $"../UI"

func _ready() -> void:
 add_to_group("town_player")
 avatar = VoxelFarmer.new()
 avatar.role = "visitor"
 add_child(avatar)
 visible = false
 controls = VBoxContainer.new()
 controls.add_theme_constant_override("separation", 4)
 ui.root_control.add_child(controls)
 toggle = ui.button("Walk village", toggle_walk)
 controls.add_child(toggle)
 interact_button = ui.button("Interact · F", interact)
 controls.add_child(interact_button)
 var row := HBoxContainer.new()
 controls.add_child(row)
 for entry: Array in [["←", Vector2.LEFT], ["↑", Vector2.UP], ["↓", Vector2.DOWN], ["→", Vector2.RIGHT]]:
  var key: Button = ui.button(entry[0], func(): pass)
  key.custom_minimum_size = Vector2(48, 42)
  key.focus_mode = Control.FOCUS_NONE
  for state: String in ["normal", "hover", "pressed", "disabled", "focus"]:
   var box: StyleBox = key.get_theme_stylebox(state).duplicate()
   box.content_margin_left = 8
   box.content_margin_right = 8
   key.add_theme_stylebox_override(state, box)
  var direction: Vector2 = entry[1]
  key.button_down.connect(func(): pad = direction)
  key.button_up.connect(func(): pad = Vector2.ZERO)
  row.add_child(key)
 controls.add_child(ui.button("Village projects", func(): $"../SoloServices".open_projects()))
 get_viewport().size_changed.connect(layout)
 layout()
 initialize.call_deferred()

func initialize() -> void:
 if has_restored_position:
  global_position = restored_position
 else:
  global_position = work.world(Vector2i(6, 11))
 ensure_clear()

func layout() -> void:
 var size := get_viewport().get_visible_rect().size
 controls.position = Vector2(16, 98)
 controls.size = Vector2(minf(216, size.x - 32), 0)
 controls.get_child(2).visible = walk_mode
 interact_button.visible = walk_mode

func toggle_walk() -> void:
 if not $"../BuildingPlacement".session_buildings.is_empty():
  ui.notify("Confirm or cancel your buildings before walking.")
  return
 walk_mode = not walk_mode
 visible = walk_mode
 pad = Vector2.ZERO
 toggle.text = "Manage village" if walk_mode else "Walk village"
 toggle.release_focus()
 if walk_mode:
  ensure_clear()
  $"../CameraPivot".global_position.x = global_position.x
  $"../CameraPivot".global_position.z = global_position.z
  $"../CameraPivot".camera.size = minf($"../CameraPivot".camera.size, 42)
  ui.notify("WASD or arrow buttons to walk · F to interact nearby")
 layout()

func ensure_clear() -> void:
 if work.walkable(grid.world_to_grid(global_position)):
  global_position.y = work.height()
  return
 var nearest := Vector2i(-1, -1)
 var distance := INF
 for x: int in range(grid.grid_dimensions.x):
  for y: int in range(grid.grid_dimensions.y):
   var cell := Vector2i(x, y)
   if work.walkable(cell):
    var d := work.world(cell).distance_squared_to(global_position)
    if d < distance:
     distance = d
     nearest = cell
 if nearest.x >= 0:
  global_position = work.world(nearest)

func can_stand(at: Vector3) -> bool:
 for offset: Vector3 in [Vector3.ZERO, Vector3(0.35, 0, 0), Vector3(-0.35, 0, 0), Vector3(0, 0, 0.35), Vector3(0, 0, -0.35)]:
  if not work.walkable(grid.world_to_grid(at + offset)):
   return false
 return true

func move_screen(direction: Vector2, delta: float) -> void:
 var camera: Camera3D = $"../CameraPivot/MainCamera"
 var right := camera.global_basis.x
 right.y = 0
 var down := camera.global_basis.z
 down.y = 0
 var velocity := (right.normalized() * direction.x + down.normalized() * direction.y).limit_length() * 7.0
 var steps := maxi(1, ceili(delta / 0.03))
 for step: int in range(steps):
  var change := velocity * delta / steps
  var next := global_position + Vector3(change.x, 0, 0)
  if can_stand(next): global_position = next
  next = global_position + Vector3(0, 0, change.z)
  if can_stand(next): global_position = next
 if velocity.length_squared() > 0.01:
  rotation.y = atan2(velocity.x, velocity.z)
 avatar.pose("WALKING" if velocity.length_squared() > 0.01 else "IDLE", delta, 0, {})
 avatar.sickle.hide()
 avatar.axe.hide()
 avatar.stool.hide()

func _process(delta: float) -> void:
 controls.visible = not ui.overlay.visible and not $"../SoloServices".panel.visible
 if not walk_mode or ui.overlay.visible or $"../SoloServices".panel.visible or not $"../BuildingPlacement".session_buildings.is_empty():
  pad = Vector2.ZERO
  return
 ensure_clear()
 var direction := pad
 if get_viewport().gui_get_focus_owner() == null:
  direction += Vector2(float(Input.is_key_pressed(KEY_D) or Input.is_key_pressed(KEY_RIGHT)) - float(Input.is_key_pressed(KEY_A) or Input.is_key_pressed(KEY_LEFT)), float(Input.is_key_pressed(KEY_S) or Input.is_key_pressed(KEY_DOWN)) - float(Input.is_key_pressed(KEY_W) or Input.is_key_pressed(KEY_UP)))
 move_screen(direction.limit_length(), delta)
 var pivot: Node3D = $"../CameraPivot"
 pivot.global_position.x = lerpf(pivot.global_position.x, global_position.x, minf(1, delta * 5))
 pivot.global_position.z = lerpf(pivot.global_position.z, global_position.z, minf(1, delta * 5))

func nearest_building() -> Building:
 var result: Building
 var distance := 6.5
 for building: Building in grid.occupied_positions.values():
  if not is_instance_valid(building) or not building.placement_confirmed: continue
  for cell: Vector2i in work.access_cells(building):
   var d := work.world(cell).distance_to(global_position)
   if d < distance:
    distance = d
    result = building
 return result

func interact() -> void:
 interact_button.release_focus()
 if not walk_mode or ui.overlay.visible: return
 var building := nearest_building()
 if global_position.distance_to($"../TradeBoat".home_position) < 11.0 and building == null:
  ui.open_menu("market")
  return
 if building == null:
  ui.notify("Walk beside a field, home or workshop to interact.")
  return
 ui.placement.has_inspection = true
 ui.placement.inspected_cell = building.grid_position
 ui.placement.inspected_building = building
 ui.inspector.refresh()
 if building is Crop:
  ui.notify(work.offer_crop(building) if building.is_finished else "This crop is still growing. Your farmer will harvest when it is ripe.")
 elif building is BuilderYard:
  $"../SoloServices".open_projects()
 elif building is FishingPond:
  ui.notify("Fish ready for your fisherman." if building.fish_ready() else "Pond fish are replenishing · Build a fisherman courtyard for home delivery.")
 elif building is FarmerHome:
  ui.notify(building.building_data.display_name + " · Your worker handles gathering and home delivery.")
 elif building is ProductionBuilding:
  ui.notify("Choose a recipe in the workshop panel. NPCs run production.")
 else:
  ui.notify(building.building_data.display_name + " · Village workers handle routine gathering.")

func _unhandled_input(event: InputEvent) -> void:
 if event is InputEventKey and event.pressed and not event.echo and walk_mode and event.keycode == KEY_F:
  interact()
  get_viewport().set_input_as_handled()

func save_state() -> Dictionary:
 return {"x": global_position.x, "z": global_position.z}

func restore(data: Dictionary) -> void:
 restored_position = Vector3(float(data.get("x", work.world(Vector2i(6, 11)).x)), work.height(), float(data.get("z", work.world(Vector2i(6, 11)).z)))
 if not is_finite(restored_position.x) or not is_finite(restored_position.z):
  restored_position = work.world(Vector2i(6, 11))
 var low := work.world(Vector2i.ZERO)
 var high := work.world(grid.grid_dimensions - Vector2i.ONE)
 restored_position.x = clampf(restored_position.x, low.x, high.x)
 restored_position.z = clampf(restored_position.z, low.z, high.z)
 has_restored_position = true
 global_position = restored_position
 ensure_clear()
