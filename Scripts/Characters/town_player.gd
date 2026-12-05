extends Node3D
class_name TownPlayer

const Motion = preload("res://Scripts/Multiplayer/valley_motion.gd")
var motion: Dictionary = {}
var camera_height := 2.1
var camera_fov := 70.0
var camera_follow := true
var mouse_look_lock := false
var cursor_released := false
var temporary_mouse_lock := false
var inventory_view: Node
var held_resource: Node3D
var held_id := ""
var swing := 0.0

enum View { THIRD_PERSON, FIRST_PERSON, ISOMETRIC }
var view: View = View.THIRD_PERSON
var camera_button: Button
var camera_yaw := 0.0
var camera_pitch := -0.3
var look_drag := false
var touch_look: Dictionary = {}
var touch_zoom := 1.0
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
 camera_follow = bool(GameSettings.read("camera", "follow_character", true))
 mouse_look_lock = bool(GameSettings.read("camera", "mouse_look_lock", false))
 avatar = VoxelFarmer.new()
 avatar.role = "visitor"
 add_child(avatar)
 avatar.set_meta("profession_terrain", get_parent().get_node("WorldAtmosphere").terrain)
 avatar.enable_profession_visual("farmer")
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
 camera_button = ui.button("View · Third · C", cycle_camera)
 camera_button.add_theme_font_size_override("font_size", 13)
 camera_button.tooltip_text = "C: change view · Tab: release / capture mouse"
 controls.add_child(camera_button)
 controls.add_child(ui.button("Village projects", func(): $"../SoloServices".open_projects()))
 get_viewport().size_changed.connect(layout)
 layout()
 if $"../SaveManager".authoritative and $"../SaveManager".world_kind == "your_town":
  inventory_view = preload("res://Scripts/UI/solo_inventory_view.gd").new()
  inventory_view.player = self
  add_child(inventory_view)
 initialize.call_deferred()

func initialize() -> void:
 if has_restored_position:
  global_position = restored_position
 else:
  global_position = work.world(Vector2i(6, 11))
 ensure_clear()

func layout() -> void:
 var safe := MobileRuntime.safe_rect()
 var size := safe.size
 controls.position = safe.position + Vector2(16, 98)
 controls.size = Vector2(minf(216, size.x - 32), 0)
 controls.get_child(2).visible = walk_mode and MobileRuntime.enabled()
 interact_button.visible = walk_mode
 camera_button.visible = walk_mode

func toggle_walk() -> void:
 if Motion.work_locked(motion): return
 if not $"../BuildingPlacement".session_buildings.is_empty():
  ui.notify("Confirm or cancel your buildings before walking.")
  return
 if not walk_mode: capture_management_camera()
 walk_mode = not walk_mode
 visible = walk_mode
 pad = Vector2.ZERO
 motion.clear()
 cursor_released = false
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
  ui.notify("WASD Walk · Shift Sprint · Space Jump · Ctrl Crouch · E Inventory · F Interact · C/F5 Camera")
 else:
  restore_management_camera()
 layout()
 apply_mouse_mode()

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
 if not work.player_walkable(at, 0.35): return false
 for offset: Vector3 in [Vector3.ZERO, Vector3(0.35, 0, 0), Vector3(-0.35, 0, 0), Vector3(0, 0, 0.35), Vector3(0, 0, -0.35)]:
  var candidate := at + offset
  var cell := grid.world_to_grid(candidate)
  if not grid.is_inside_grid(cell) and not get_parent().get_node("WorldAtmosphere").terrain.walkable_point(candidate): return false
 return true

const ForestSticks = preload("res://Scripts/World/forest_sticks.gd")
var has_torch := false
var stick_id := -1

func place_held_torch() -> void:
 if not has_torch: return
 var cell := grid.world_to_grid(global_position)
 if not grid.can_place_footprint(cell, Vector2i.ONE):
  ui.notify("Stand on an empty village tile to place the torch.")
  return
 var problem := work.placement_problem(cell, Vector2i.ONE, "fire_torch", self)
 if not problem.is_empty():
  ui.notify(problem)
  return
 var save: Node = get_parent().get_node("SaveManager")
 var previous: Dictionary = save.capture_state()
 if previous.is_empty(): return
 if save.create_building(save.get_building_data("fire_torch"), cell, {}) == null: return
 has_torch = false
 if not ValleyPersonalRules.commit(get_parent(), previous):
  ui.notify("Could not save the torch placement.")
  return
 ui.notify("Torch placed.")

func pickup_torch(item: Building) -> void:
 if not is_instance_valid(item) or item.get_building_type() != "fire_torch" or not item.is_operational(): return
 if not walk_mode or global_position.distance_to(item.global_position) > 5.0 or has_torch:
  ui.notify("Walk beside the torch with a free hand.")
  return
 var save: Node = get_parent().get_node("SaveManager")
 var previous: Dictionary = save.capture_state()
 if previous.is_empty(): return
 grid.remove_building(item.grid_position)
 item.queue_free()
 has_torch = true
 if not save.save_game():
  save.load_data(previous)
  ui.notify("Could not save the torch pickup.")
  return
 ui.placement.clear_selection()
 ui.notify("Torch picked up.")
var stick_started := -1
var stick_prop: Node3D
var first_person_special: Node3D
var first_person_special_id := ""

func finish_stick_throw() -> void:
 var terrain: Node3D = get_parent().get_node("WorldAtmosphere").terrain
 ForestSticks.land(terrain, terrain.loose_sticks[stick_id], global_position, camera_yaw if perspective_active() else rotation.y - PI, (Time.get_ticks_msec() - stick_started) / 1000.0)
 ForestSticks.display(terrain)
 stick_id = -1
 stick_started = -1
 stick_prop.queue_free()
 stick_prop = null
 avatar.profession_visual.trigger(&"OverhandThrow")

func stick_key(event: InputEventKey) -> bool:
 if event.echo: return false
 if stick_id >= 0:
  if event.pressed:
   stick_started = Time.get_ticks_msec()
  elif stick_started >= 0:
   finish_stick_throw()
  return true
 if not event.pressed or scenic_seat >= 0: return false
 var terrain: Node3D = get_parent().get_node("WorldAtmosphere").terrain
 stick_id = ForestSticks.nearest(terrain, global_position)
 if stick_id < 0: return false
 terrain.loose_sticks[stick_id]["owner"] = "solo"
 ForestSticks.display(terrain)
 stick_prop = ForestSticks.model()
 avatar.rig.add_child(stick_prop)
 ui.notify("Stick picked up · Hold F to aim and throw")
 return true

func start_work(clip: String, target: Vector3, duration: float) -> void:
 if Motion.work_locked(motion): return
 scenic_seat = -1
 motion["position"] = [global_position.x, global_position.z]
 motion["y"] = global_position.y
 motion["yaw"] = rotation.y - PI
 Motion.start_work(motion, clip, target, duration)
 rotation.y = float(motion.work_yaw) + PI
 if view == View.FIRST_PERSON: camera_yaw = float(motion.work_yaw)

func move_screen(direction: Vector2, delta: float, sprinting: bool = false, sneaking: bool = false, jumping: bool = false) -> void:
 var seating: Node3D=get_parent().get_node("WorldAtmosphere")
 if scenic_seat>=0 and not seating.valid_seat(scenic_seat):scenic_seat=-1
 if scenic_seat >= 0:
  global_position=seating.seat_position(scenic_seat)
  if scenic_seat<1000:rotation.y=seating.seat_yaw(scenic_seat)+PI
  if direction.length_squared() > 0.01 or jumping: scenic_seat = -1
  else:
   avatar.pose("IDLE", delta, 0, {})
   avatar.rig.position.y=0.1
   avatar.left_leg.rotation.x = -PI/2
   avatar.right_leg.rotation.x = -PI/2
   avatar.left_knee.rotation.x=PI/2
   avatar.right_knee.rotation.x=PI/2
   avatar.profession_visual.update_motion(delta, {"seat": scenic_seat}, false, "", 0.0, "farmer")
   return
 var camera: Camera3D = $"../CameraPivot/MainCamera"
 var right := camera.global_basis.x
 right.y = 0
 var down := camera.global_basis.z
 down.y = 0
 var movement := (right.normalized() * direction.x + down.normalized() * direction.y).limit_length()
 # Reconcile external restore/teleport positions without carrying stale velocity.
 if not motion.is_empty():
  var old := Vector3(float(motion.position[0]), float(motion.get("y", global_position.y)), float(motion.position[1]))
  if old.distance_to(global_position) > 0.02: motion.clear()
 motion.merge({"position": [global_position.x, global_position.z], "y": global_position.y, "direction": [movement.x, movement.z], "sprint": sprinting, "sneak": sneaking, "jump": jumping}, true)
 var steps := maxi(1, ceili(delta / 0.02))
 for index in range(steps): Motion.step(get_parent(), motion, delta / steps, 7.0)
 global_position = Vector3(float(motion.position[0]), float(motion.y), float(motion.position[1]))
 var velocity: Array = motion.get("velocity", [0, 0])
 var moving := Vector2(float(velocity[0]), float(velocity[1])).length_squared() > 0.01
 # No input has no facing direction; keep the last angle during deceleration.
 var target_yaw := rotation.y
 if not movement.is_zero_approx(): target_yaw = atan2(movement.x, movement.z)
 if perspective_active() and (camera_follow or view == View.FIRST_PERSON): target_yaw = camera_yaw + PI
 if Motion.work_locked(motion):
  rotation.y = float(motion.work_yaw) + PI
 elif moving or (perspective_active() and (camera_follow or view == View.FIRST_PERSON)):
  rotation.y = lerp_angle(rotation.y, target_yaw, 1 - exp(-18 * delta))
 avatar.pose("WALKING" if moving else "IDLE", delta * (1.45 if bool(motion.get("running", false)) else 0.45 if sneaking else 1.0), 0, {})
 avatar.rig.position.y -= 0.35 if sneaking else 0.0
 avatar.rig.rotation.x = 0.12 if sneaking else 0.0
 if not bool(motion.get("grounded", true)):
  avatar.left_leg.rotation.x = -0.25
  avatar.right_leg.rotation.x = 0.25
 swing = maxf(0, swing - delta)
 update_equipment()
 var item := "forest_stick" if stick_id >= 0 else str(held_resource.get_meta("item", "")) if is_instance_valid(held_resource) else "tool:torch" if has_torch else ""
 avatar.profession_visual.update_motion(delta, motion, moving, item, swing, "farmer")
 avatar.profession_visual.show_prop(stick_prop if stick_id >= 0 else held_resource, true)
 avatar.profession_visual.show_stamina(motion)
 camera_height = lerpf(camera_height, 1.7 if sneaking else 2.1, 1 - exp(-14 * delta))
 camera_fov = lerpf(camera_fov, 78.0 if bool(motion.get("running", false)) else 70.0, 1 - exp(-9 * delta))

func _process(delta: float) -> void:
 if stick_started >= 0:
  if not walk_mode or not camera_controls_free():
   stick_started = -1
  elif Time.get_ticks_msec() - stick_started >= 5000:
   finish_stick_throw()
 controls.visible = not ui.overlay.visible and not $"../SoloServices".panel.visible
 if not camera_controls_free(): look_drag = false
 apply_mouse_mode()
 if not walk_mode or ui.overlay.visible or $"../SoloServices".panel.visible or $"../BuildingPlacement".placement_mode_active or $"../BuildingPlacement".removal_mode:
  pad = Vector2.ZERO
  if walk_mode and Motion.work_locked(motion): move_screen(Vector2.ZERO, minf(delta, 0.1))
  return
 var direction := pad
 if get_viewport().gui_get_focus_owner() == null:
  direction += Vector2(float(Input.is_key_pressed(KEY_D) or Input.is_key_pressed(KEY_RIGHT)) - float(Input.is_key_pressed(KEY_A) or Input.is_key_pressed(KEY_LEFT)), float(Input.is_key_pressed(KEY_S) or Input.is_key_pressed(KEY_DOWN)) - float(Input.is_key_pressed(KEY_W) or Input.is_key_pressed(KEY_UP)))
 move_screen(direction.limit_length(), minf(delta, 0.1), Input.is_key_pressed(KEY_SHIFT), Input.is_key_pressed(KEY_CTRL), Input.is_key_pressed(KEY_SPACE))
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
 if Motion.work_locked(motion): return
 swing = 0.35
 var atmosphere: Node3D = get_parent().get_node("WorldAtmosphere")
 if not walk_mode or not camera_controls_free(): return
 if has_torch and stick_id < 0 and scenic_seat < 0 and (not is_instance_valid(inventory_view) or inventory_view.selected_item().is_empty()):
  place_held_torch()
  return
 if scenic_seat>=0:
  scenic_seat=-1
  ui.notify("Standing up")
  return
 var nearby_seat: int = atmosphere.nearest_seat(global_position)
 if walk_mode and camera_controls_free() and nearby_seat>=0:
  scenic_seat=nearby_seat
  global_position=atmosphere.seat_position(scenic_seat)
  rotation.y=snappedf(rotation.y,PI/2) if scenic_seat>=1000 else atmosphere.seat_yaw(scenic_seat)+PI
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
  if building.is_finished:
   var result: String = work.offer_crop(building)
   if not building.is_finished: avatar.profession_visual.trigger(&"Farm_Harvest")
   ui.notify(result)
  else:
   ui.notify("This crop is still growing. Your farmer will harvest when it is ripe.")
 elif building is BuilderYard:
  $"../SoloServices".open_projects()
 elif building is FishingPond:
  ui.notify("Fish ready for your fisherman." if building.fish_ready() else "Pond fish are replenishing · Build a fisherman courtyard for home delivery.")
 elif building is FarmerHome:
  ui.notify(building.building_data.display_name + " · Your worker handles gathering and home delivery.")
 elif building is YardCoop:
  ui.category="Flock"
  ui.open_menu("shop")
 elif building is ProductionBuilding:
  ui.notify("Choose a recipe in the workshop panel. NPCs run production.")
 else:
  ui.notify(building.building_data.display_name + " · Village workers handle routine gathering.")

func _unhandled_input(event: InputEvent) -> void:
 if MobileRuntime.emulated_mouse(event): return
 if not walk_mode or not camera_controls_free(): return
 if event is InputEventKey and event.keycode == KEY_F and not event.shift_pressed and stick_key(event):
  get_viewport().set_input_as_handled()
  return
 if event is InputEventKey and event.pressed and not event.echo:
  if get_viewport().gui_get_focus_owner() is LineEdit: return
  if event.keycode == KEY_ESCAPE:
   cursor_released = true
   apply_mouse_mode()
   get_viewport().set_input_as_handled()
  elif event.keycode in [KEY_C, KEY_F5]:
   cycle_camera()
   get_viewport().set_input_as_handled()
  elif event.keycode == KEY_E and is_instance_valid(inventory_view):
   inventory_view.open()
   get_viewport().set_input_as_handled()
  elif event.keycode == KEY_F and not event.shift_pressed:
   interact()
   get_viewport().set_input_as_handled()
 if not perspective_active(): return
 if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT and cursor_released and wants_mouse_lock():
  resume_mouse_look()
  get_viewport().set_input_as_handled()
  return
 if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_RIGHT:
  look_drag = event.pressed
  get_viewport().set_input_as_handled()
 if event is InputEventMouseMotion and (look_drag or Input.mouse_mode == Input.MOUSE_MODE_CAPTURED):
  look_around(event.relative)
  get_viewport().set_input_as_handled()
 if MobileRuntime.enabled() and event is InputEventScreenTouch and event.pressed:
  if touch_look.size() < 2:
   touch_look[event.index] = event.position
  get_viewport().set_input_as_handled()
  return
 if event is InputEventScreenDrag:
  if MobileRuntime.enabled():
   if not touch_look.has(event.index): return
   var factor := MobileRuntime.pinch_factor(touch_look, event.index, event.position)
   if touch_look.size() == 2:
    touch_zoom = clampf(touch_zoom * factor, 0.65, 1.45)
   else:
    look_around(event.relative * MobileRuntime.camera_sensitivity())
  else:
   look_around(event.relative)
  get_viewport().set_input_as_handled()

func _input(event: InputEvent) -> void:
 if event is InputEventScreenTouch and (not event.pressed or event.canceled):
  touch_look.erase(event.index)
 if event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_TAB and walk_mode and $"../SaveManager".authoritative and camera_controls_free() and perspective_active():
  if not wants_mouse_lock(): temporary_mouse_lock = true; cursor_released = false
  else: cursor_released = not cursor_released
  look_drag = false
  get_viewport().gui_release_focus()
  apply_mouse_mode()
  get_viewport().set_input_as_handled()
  return
 if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_RIGHT and not event.pressed: look_drag = false

func camera_controls_free() -> bool:
 return not $"../CameraPivot".blocked() and not $"../BuildingPlacement".placement_mode_active and not $"../BuildingPlacement".removal_mode and not (is_instance_valid(ui.gameplay_settings) and ui.gameplay_settings.opened())

func wants_mouse_lock() -> bool:
 return not MobileRuntime.enabled() and perspective_active() and (view == View.FIRST_PERSON or mouse_look_lock or temporary_mouse_lock)

func apply_mouse_mode() -> void:
 if not $"../SaveManager".authoritative or $"../SaveManager".world_kind != "your_town": return
 Input.mouse_mode = Input.MOUSE_MODE_CAPTURED if wants_mouse_lock() and camera_controls_free() and not cursor_released else Input.MOUSE_MODE_VISIBLE

func resume_mouse_look() -> void:
 cursor_released = false
 apply_mouse_mode()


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
 Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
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
 cursor_released = false
 look_drag = false
 camera_button.release_focus()
 if view == View.ISOMETRIC:
  restore_management_camera()
  var pivot: Node3D = $"../CameraPivot"
  pivot.global_position.x = global_position.x
  pivot.global_position.z = global_position.z
  pivot.camera.size = minf(pivot.camera.size, 42)
 else: update_walk_camera()
 camera_button.text = "View · " + ["Third", "First", "Map"][view] + " · C"
 apply_mouse_mode()

func look_around(relative: Vector2) -> void:
 camera_yaw = wrapf(camera_yaw - relative.x * 0.006, -PI, PI)
 camera_pitch = clampf(camera_pitch - relative.y * 0.006, -1.2, 0.6 if view == View.FIRST_PERSON else -0.05)
 update_walk_camera()

func update_walk_camera() -> void:
 if not perspective_active(): return
 var pivot: Node3D = $"../CameraPivot"
 var camera: Camera3D = pivot.camera
 camera_button.text = "View · " + ["Third", "First", "Map"][view] + " · C"
 if is_instance_valid(pivot.navigation): pivot.navigation.hide()
 avatar.visible = view != View.FIRST_PERSON
 if not is_instance_valid(first_person_arm):
  first_person_arm = avatar.right_arm.duplicate() as Node3D
  camera.add_child(first_person_arm)
  first_person_arm.position = Vector3(0.6, -1.05, -0.3)
  first_person_arm.rotation = Vector3(-1.05, 0, PI + 0.15)
  first_person_arm.scale = Vector3(0.9, 1.1, 0.9)
  strip_arm_tools(first_person_arm)
 first_person_arm.visible = view == View.FIRST_PERSON
 pivot.global_position = global_position
 pivot.rotation = Vector3.ZERO
 camera.projection = Camera3D.PROJECTION_PERSPECTIVE
 camera.fov = clampf(camera_fov * touch_zoom, 45.0, 95.0) if MobileRuntime.enabled() and view == View.FIRST_PERSON else camera_fov
 camera.near = 0.08
 var pitch := minf(camera_pitch, -0.05) if view == View.THIRD_PERSON else camera_pitch
 var behind := Vector3(sin(camera_yaw) * cos(pitch), -sin(pitch), cos(camera_yaw) * cos(pitch))
 var eye := global_position + Vector3(0, camera_height, 0)
 var goal := eye + behind * (9.0 * touch_zoom if view == View.THIRD_PERSON else 0.0)
 if view == View.THIRD_PERSON:
  var hit := get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(eye, goal))
  if not hit.is_empty(): goal = hit.position + hit.normal * 0.25
 camera.global_position = goal
 camera.look_at(eye if view == View.THIRD_PERSON else eye - behind)
 update_equipment()

func _notification(what: int) -> void:
 if what in [NOTIFICATION_WM_WINDOW_FOCUS_OUT, NOTIFICATION_APPLICATION_PAUSED]:
  touch_look.clear()
  pad = Vector2.ZERO
  look_drag = false
  cursor_released = true
  Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
  pad = Vector2.ZERO

func save_state() -> Dictionary:
 var data := {"x": global_position.x, "z": global_position.z, "has_torch": has_torch}
 if is_instance_valid(inventory_view): data["quick_slots"] = inventory_view.order.duplicate(); data["selected_slot"] = inventory_view.selected
 return data

func restore(data: Dictionary) -> void:
 has_torch = bool(data.get("has_torch", false))
 motion.clear()
 if is_instance_valid(inventory_view):
  inventory_view.restore_layout(data)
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

func strip_arm_tools(arm: Node) -> void:
 # Reuse the Friends Valley arm hierarchy rule; generated tool pivots have no names.
 for child: Node in arm.get_children():
  if child is Sprite3D:
   arm.remove_child(child)
   child.queue_free()
  elif child is Node3D and not child is MeshInstance3D:
   for tool: Node in child.get_children():
    if tool is Node3D and not tool is MeshInstance3D:
     child.remove_child(tool)
     tool.queue_free()

func update_equipment() -> void:
 avatar.sickle.hide()
 avatar.axe.hide()
 avatar.stool.hide()
 avatar.hammer.hide()
 avatar.milk_pail.hide()
 avatar.water_pail.hide()
 avatar.fishing_rod.hide()
 var id: String = inventory_view.selected_item() if is_instance_valid(inventory_view) else ""
 var key := id+str(preload("res://Scripts/Characters/resource_bits_visuals.gd").variant(int(ui.inventory.resources.get("wood",0)))) if id == "wood" else id
 if key != held_id:
  held_id = key
  if is_instance_valid(held_resource):
   held_resource.get_parent().remove_child(held_resource)
   held_resource.queue_free()
   held_resource = null
  var item: ItemData = ui.catalog.item_for(id)
  if item != null and item.icon != null:
   if preload("res://Scripts/Characters/resource_bits_visuals.gd").supported(id):
    held_resource = preload("res://Scripts/Characters/resource_bits_visuals.gd").held(id,int(ui.inventory.resources.get("wood",0)))
   else:
    var sprite := Sprite3D.new()
    sprite.texture = item.icon
    sprite.pixel_size = 0.45 / maxf(1,item.icon.get_width())
    held_resource = sprite
   held_resource.set_meta("item",id)
   avatar.right_arm.add_child(held_resource)
 if is_instance_valid(held_resource):
  var hand: Node3D = first_person_arm if view == View.FIRST_PERSON and is_instance_valid(first_person_arm) else avatar.right_arm if held_resource is Sprite3D else avatar.right_elbow
  if held_resource.get_parent() != hand: held_resource.reparent(hand, false)
  held_resource.position = Vector3(0, -0.7, 0.2) if hand == first_person_arm or held_resource is Sprite3D else Vector3(0,-0.4,0.2)
  held_resource.rotation.z = PI if hand == first_person_arm and not held_resource is Sprite3D else 0.0
 if is_instance_valid(first_person_arm):
  first_person_arm.rotation.x = -1.05 - sin(swing * 12) * 0.15
  var special := "stick" if stick_id >= 0 else "torch" if has_torch and id.is_empty() else ""
  if first_person_special_id != special:
   first_person_special_id = special
   if is_instance_valid(first_person_special): first_person_special.queue_free()
   first_person_special = null
   if not special.is_empty():
    first_person_special = ForestSticks.model() if special == "stick" else avatar.profession_visual.make_torch()
    first_person_arm.add_child(first_person_special)
    first_person_special.position = Vector3(0, -0.72, 0.06)
    if special == "torch": first_person_special.rotation.x = PI / 2.0
  if is_instance_valid(held_resource): held_resource.visible = view != View.FIRST_PERSON or special.is_empty()

func _exit_tree() -> void:
 Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
