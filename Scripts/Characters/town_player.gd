extends Node3D
class_name TownPlayer

enum View { THIRD_PERSON, FIRST_PERSON, ISOMETRIC }
var view: View = View.THIRD_PERSON
var camera_button: Button
var camera_yaw := 0.0
var camera_pitch := -0.3
var look_drag := false
var management_camera: Dictionary = {}
var first_person_arm: Node3D
var walk_mode := false
var scenic_seat := -1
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
 camera_button = ui.button("Camera · Third person · C", cycle_camera)
 camera_button.add_theme_font_size_override("font_size", 13)
 controls.add_child(camera_button)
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
 camera_button.visible = walk_mode

func toggle_walk() -> void:
 if not $"../BuildingPlacement".session_buildings.is_empty():
  ui.notify("Confirm or cancel your buildings before walking.")
  return
 if not walk_mode: capture_management_camera()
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
  view = View.THIRD_PERSON
  camera_yaw = rotation.y + PI
  camera_pitch = -0.3
  update_walk_camera()
  ui.notify("WASD to walk · Right-drag to look · C changes camera · E/F interacts · You are a visitor")
 else:
  restore_management_camera()
 layout()

func ensure_clear() -> void:
 if not grid.is_inside_grid(grid.world_to_grid(global_position)):
  var terrain: Node3D = get_parent().get_node("WorldAtmosphere").terrain
  if is_instance_valid(terrain) and terrain.walkable_point(global_position):
   global_position.y = terrain.height_at(global_position.x, global_position.z)
   return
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
  var candidate := at + offset
  var cell := grid.world_to_grid(candidate)
  if grid.is_inside_grid(cell):
   if not work.walkable(cell): return false
  elif not get_parent().get_node("WorldAtmosphere").terrain.walkable_point(candidate): return false
 return true

func move_screen(direction: Vector2, delta: float) -> void:
 if scenic_seat>=0:
  if direction.length_squared()>0.01: scenic_seat=-1
  else:
   avatar.pose("IDLE", delta, 0, {})
   avatar.left_leg.rotation.x=-PI/2
   avatar.right_leg.rotation.x=-PI/2
   return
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
 if not grid.is_inside_grid(grid.world_to_grid(global_position)):
  global_position.y = get_parent().get_node("WorldAtmosphere").terrain.height_at(global_position.x, global_position.z)
 if velocity.length_squared() > 0.01:
  rotation.y = atan2(velocity.x, velocity.z)
 avatar.pose("WALKING" if velocity.length_squared() > 0.01 else "IDLE", delta, 0, {})
 avatar.sickle.hide()
 avatar.axe.hide()
 avatar.stool.hide()

func _process(delta: float) -> void:
 controls.visible = not ui.overlay.visible and not $"../SoloServices".panel.visible
 if not camera_controls_free(): look_drag = false
 if not walk_mode or ui.overlay.visible or $"../SoloServices".panel.visible or not $"../BuildingPlacement".session_buildings.is_empty():
  pad = Vector2.ZERO
  return
 ensure_clear()
 var direction := pad
 if get_viewport().gui_get_focus_owner() == null:
  direction += Vector2(float(Input.is_key_pressed(KEY_D) or Input.is_key_pressed(KEY_RIGHT)) - float(Input.is_key_pressed(KEY_A) or Input.is_key_pressed(KEY_LEFT)), float(Input.is_key_pressed(KEY_S) or Input.is_key_pressed(KEY_DOWN)) - float(Input.is_key_pressed(KEY_W) or Input.is_key_pressed(KEY_UP)))
 move_screen(direction.limit_length(), delta)
 if perspective_active():
  update_walk_camera()
  return
 var pivot: Node3D = $"../CameraPivot"
 pivot.global_position.x = lerpf(pivot.global_position.x, global_position.x, minf(1, delta * 5))
 pivot.global_position.z = lerpf(pivot.global_position.z, global_position.z, minf(1, delta * 5))

func nearest_building() -> Building:
 var result: Building
 var distance := 6.5
 for building: Building in grid.occupied_positions.values():
  if not is_instance_valid(building) or not building.is_operational(): continue
  for cell: Vector2i in work.access_cells(building):
   var d := work.world(cell).distance_to(global_position)
   if d < distance:
    distance = d
    result = building
 return result

func interact() -> void:
 interact_button.release_focus()
 var atmosphere: Node3D = get_parent().get_node("WorldAtmosphere")
 if not walk_mode or not camera_controls_free(): return
 if scenic_seat>=0:
  scenic_seat=-1
  ui.notify("Standing up")
  return
 var nearby_seat: int = atmosphere.nearest_seat(global_position)
 if walk_mode and camera_controls_free() and nearby_seat>=0:
  scenic_seat=nearby_seat
  global_position=atmosphere.terrain.seats[scenic_seat]
  rotation.y=PI/2 if scenic_seat<2 else PI
  ui.notify("Enjoy the view · F or movement to stand")
  return
 if not walk_mode or ui.overlay.visible: return
 var building := nearest_building()
 if global_position.distance_to($"../TradeBoat".home_position) < 11.0 and building == null:
  ui.open_menu("market")
  return
 if building == null:
  ui.notify("Walk beside a field, home or workshop to interact.")
  return
 if atmosphere.audio!=null:
  atmosphere.audio.interact.global_position=building.global_position
  atmosphere.audio.interact.play()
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
 if not walk_mode or not camera_controls_free(): return
 if event is InputEventKey and event.pressed and not event.echo:
  if get_viewport().gui_get_focus_owner() is LineEdit: return
  if event.keycode == KEY_C:
   cycle_camera()
   get_viewport().set_input_as_handled()
  elif event.keycode in [KEY_E, KEY_F] and not event.shift_pressed:
   interact()
   get_viewport().set_input_as_handled()
 if not perspective_active(): return
 if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_RIGHT:
  look_drag = event.pressed
  get_viewport().set_input_as_handled()
 if event is InputEventMouseMotion and look_drag:
  look_around(event.relative)
  get_viewport().set_input_as_handled()
 if event is InputEventScreenDrag:
  look_around(event.relative)
  get_viewport().set_input_as_handled()

func _input(event: InputEvent) -> void:
 if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_RIGHT and not event.pressed: look_drag = false

func camera_controls_free() -> bool:
 return not $"../CameraPivot".blocked()

func perspective_active() -> bool:
 return walk_mode and view != View.ISOMETRIC and $"../SaveManager".world_kind == "your_town"

func capture_management_camera() -> void:
 var pivot: Node3D = $"../CameraPivot"
 var camera: Camera3D = pivot.camera
 management_camera = {"pivot": pivot.transform, "camera": camera.transform, "projection": camera.projection, "size": camera.size, "near": camera.near, "fov": camera.fov}
 pivot.snapping = false
 pivot.left_down = false
 pivot.right_down = false
 pivot.middle_down = false
 pivot.dragging = false
 pivot.touch_positions.clear()

func restore_management_camera() -> void:
 look_drag = false
 avatar.show()
 if is_instance_valid(first_person_arm): first_person_arm.hide()
 if management_camera.is_empty(): return
 var pivot: Node3D = $"../CameraPivot"
 var camera: Camera3D = pivot.camera
 pivot.transform = management_camera.pivot
 camera.transform = management_camera.camera
 camera.projection = management_camera.projection
 camera.size = management_camera.size
 camera.near = management_camera.near
 camera.fov = management_camera.fov
 if is_instance_valid(pivot.navigation): pivot.navigation.visible = not pivot.blocked()

func cycle_camera() -> void:
 if not walk_mode: return
 view = ((int(view) + 1) % 3) as View
 look_drag = false
 camera_button.release_focus()
 if view == View.ISOMETRIC:
  restore_management_camera()
  var pivot: Node3D = $"../CameraPivot"
  pivot.global_position.x = global_position.x
  pivot.global_position.z = global_position.z
  pivot.camera.size = minf(pivot.camera.size, 42)
 else: update_walk_camera()
 camera_button.text = "Camera · " + ["Third person", "First person", "Isometric"][view] + " · C"

func look_around(relative: Vector2) -> void:
 camera_yaw = wrapf(camera_yaw - relative.x * 0.006, -PI, PI)
 camera_pitch = clampf(camera_pitch - relative.y * 0.006, -1.2, 0.6 if view == View.FIRST_PERSON else -0.05)
 update_walk_camera()

func update_walk_camera() -> void:
 if not perspective_active(): return
 var pivot: Node3D = $"../CameraPivot"
 var camera: Camera3D = pivot.camera
 camera_button.text = "Camera · " + ["Third person", "First person", "Isometric"][view] + " · C"
 if is_instance_valid(pivot.navigation): pivot.navigation.hide()
 avatar.visible = view != View.FIRST_PERSON
 if not is_instance_valid(first_person_arm):
  first_person_arm = avatar.right_arm.duplicate() as Node3D
  camera.add_child(first_person_arm)
  first_person_arm.position = Vector3(0.4, -0.35, -0.55)
  first_person_arm.rotation = Vector3(-PI / 2, 0, 0)
  first_person_arm.scale = Vector3.ONE * 0.6
 first_person_arm.visible = view == View.FIRST_PERSON
 pivot.global_position = global_position
 pivot.rotation = Vector3.ZERO
 camera.projection = Camera3D.PROJECTION_PERSPECTIVE
 camera.fov = 70
 camera.near = 0.08
 var pitch := minf(camera_pitch, -0.05) if view == View.THIRD_PERSON else camera_pitch
 var behind := Vector3(sin(camera_yaw) * cos(pitch), -sin(pitch), cos(camera_yaw) * cos(pitch))
 var eye := global_position + Vector3(0, 2.1, 0)
 camera.global_position = eye + behind * (9.0 if view == View.THIRD_PERSON else 0.0)
 camera.look_at(eye if view == View.THIRD_PERSON else eye - behind)

func _notification(what: int) -> void:
 if what == NOTIFICATION_WM_WINDOW_FOCUS_OUT:
  look_drag = false
  pad = Vector2.ZERO

func save_state() -> Dictionary:
 return {"x": global_position.x, "z": global_position.z}

func restore(data: Dictionary) -> void:
 restored_position = Vector3(float(data.get("x", work.world(Vector2i(6, 11)).x)), work.height(), float(data.get("z", work.world(Vector2i(6, 11)).z)))
 if not is_finite(restored_position.x) or not is_finite(restored_position.z):
  restored_position = work.world(Vector2i(6, 11))
 var low := work.world(Vector2i.ZERO)
 var high := work.world(grid.grid_dimensions - Vector2i.ONE)
 var terrain: Node3D = get_parent().get_node("WorldAtmosphere").terrain
 if is_instance_valid(terrain) and terrain.walkable_point(restored_position):
  has_restored_position = true
  if is_node_ready(): initialize()
  return
 restored_position.x = clampf(restored_position.x, low.x, high.x)
 restored_position.z = clampf(restored_position.z, low.z, high.z)
 has_restored_position = true
 global_position = restored_position
 ensure_clear()
