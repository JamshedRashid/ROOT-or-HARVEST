extends Node3D
class_name VillagePlacement


var catalog: GameCatalog = load("res://Content/game_catalog.tres")
var removal_mode: bool = false
var pending_removals: Array[Building] = []
var removal_markers: Node3D
var inspected_building: Building
var inspected_worker: Node3D
var selection_outline: Node3D
var inspected_cell := Vector2i.ZERO
var has_inspection := false
var transform_actions: BuildingTransform
var click_start := Vector2.ZERO
var click_pending := false
var click_dragged := false

@export var camera: Camera3D
@export var pond_data: BuildingData
@export var crop_data: BuildingData
@export var large_building_data: BuildingData
@export var mud_road_data: BuildingData
@export var cow_data: BuildingData

@onready var inventory: Node = $"../Inventory"
@onready var grid_manager: GridManager = $"../GridManager"
@onready var save_manager: Node = $"../SaveManager"

# Grid position -> Crop node
var crops: Dictionary = {}

var preview_building: MeshInstance3D
var preview_material: StandardMaterial3D

var current_grid_position: Vector2i = Vector2i.ZERO
var current_world_position: Vector3 = Vector3.ZERO

var mouse_is_on_ground: bool = false
var current_position_is_valid: bool = false
var placement_reason: String = ""


var selected_building_size: Vector3 = Vector3(3.0, 0.6, 3.0)
var selected_building_color: Color = Color(0.2, 0.8, 0.2)

# For now, every building occupies one grid cell.
# Later this will come from BuildingData.
var selected_building_footprint: Vector2i = Vector2i.ONE

var selected_building_data: BuildingData
var placement_mode_active: bool = false
var session_buildings: Array[Dictionary] = []

var building_selection: BuildingSelection = BuildingSelection.new(self)
var building_preview: BuildingPreview = BuildingPreview.new(self)
var building_removal: BuildingRemoval = BuildingRemoval.new(self)
var crop_influence: CropInfluence = CropInfluence.new(self)

var preview_turn := 0
var touch_preview := Vector2.INF
var placement_finger := -1

func _ready() -> void:
	transform_actions = BuildingTransform.new(self)
	for message: String in catalog.validate(): push_error(message)
	cow_data = catalog.building_for("cow_barn")
	create_preview()
	


func _process(_delta: float) -> void:
	update_preview()
	update_selection_outline()


func _notification(what: int) -> void:
	if what in [NOTIFICATION_APPLICATION_PAUSED, NOTIFICATION_APPLICATION_FOCUS_OUT]:
		placement_finger = -1
		click_pending = false

func _input(event: InputEvent) -> void:
	if event is InputEventScreenTouch and (not event.pressed or event.canceled) and event.index == placement_finger:
		placement_finger = -1
		get_viewport().set_input_as_handled()

func _unhandled_input(event: InputEvent) -> void:
	if MobileRuntime.emulated_mouse(event):
		return
	var ui := get_parent().get_node_or_null("UI")
	if ui != null and is_instance_valid(ui.overlay) and ui.overlay.visible:
		click_pending = false
		return
	if MobileRuntime.enabled() and placement_mode_active:
		if event is InputEventScreenTouch and event.pressed and placement_finger < 0:
			placement_finger = event.index
			touch_preview = event.position
			update_preview(touch_preview)
			get_viewport().set_input_as_handled()
			return
		if event is InputEventScreenDrag and event.index == placement_finger:
			touch_preview = event.position
			update_preview(touch_preview)
			get_viewport().set_input_as_handled()
			return
		if event is InputEventScreenTouch or event is InputEventScreenDrag:
			return
	if event is InputEventScreenTouch and event.canceled:
		click_pending = false
		return
	if event is InputEventScreenDrag and click_pending:
		click_dragged = click_dragged or event.position.distance_to(click_start) > 8
	if event is InputEventScreenTouch:
		if event.index != 0:
			if event.pressed: click_dragged = true
			return
		var tap := InputEventMouseButton.new()
		tap.position = event.position
		tap.pressed = event.pressed
		tap.button_index = MOUSE_BUTTON_LEFT
		_unhandled_input(tap)
		return
	if event is InputEventKey:
		if event.pressed and not event.echo:
			if event.keycode in [KEY_ENTER, KEY_KP_ENTER] and (placement_mode_active or removal_mode):
				ui.confirm_placement()
				get_viewport().set_input_as_handled()
				return
			if event.keycode == KEY_ESCAPE:
				if placement_mode_active: ui.cancel_placement()
				elif removal_mode: ui.cancel_placement()
				else: clear_selection()
				get_viewport().set_input_as_handled()
				return
			if event.keycode == KEY_1:
				select_pond()

			elif event.keycode == KEY_2:
				select_crop()

			elif event.keycode == KEY_3:
				select_large_building()

	if event is InputEventMouseMotion and click_pending:
		click_dragged = click_dragged or event.position.distance_to(click_start) > 8
	if event is InputEventMouseButton:
		if event.button_index == MOUSE_BUTTON_LEFT:
			if Input.is_key_pressed(KEY_C) or event.ctrl_pressed:
				click_pending = false
				return
			if event.pressed:
				click_start = event.position
				click_pending = true
				click_dragged = false
			elif click_pending:
				click_pending = false
				if click_dragged or event.position.distance_to(click_start) > 8:
					return
				if not placement_mode_active and not removal_mode and building_selection.select_worker_at(event.position):
					get_viewport().set_input_as_handled()
					return
				var boat: TradeBoat = get_parent().get_node("TradeBoat")
				if not placement_mode_active and not removal_mode and boat.hit_test(event.position, camera):
					get_parent().get_node("UI").open_menu("market")
					get_viewport().set_input_as_handled()
					return
				update_pointer(event.position)
				handle_left_click()


func handle_left_click() -> void:
	if removal_mode:
		stage_removal()
		return
	if not mouse_is_on_ground:
		clear_selection()
		return
	var building := grid_manager.get_building(current_grid_position) as Building
	if is_instance_valid(building):
		inspected_worker = null
		inspected_building = building
		inspected_cell = current_grid_position
		has_inspection = true
		update_selection_outline()
		if building is Crop:
			harvest_crop(building.grid_position)
	else:
		if placement_mode_active:
			clear_selection()
			place_building()
		else:
			clear_selection()

func clear_selection() -> void:
	building_selection.clear_selection()

func selection_description() -> String:
	return building_selection.selection_description()

func update_selection_outline() -> void:
	building_selection.update_selection_outline()

func pick_building(screen_position: Vector2) -> Building:
	return building_selection.pick_building(screen_position)

func update_pointer(screen_position: Vector2) -> void:
	building_selection.update_pointer(screen_position)

func select_building(data: BuildingData) -> void:
	if data == null:
		push_error("Cannot select building: BuildingData is missing.")
		return

	var replacement: String=preload("res://Scripts/Persistence/livestock_barn_migration.gd").TYPES.get(data.building_type,data.building_type)
	if replacement!=data.building_type:data=catalog.building_for(replacement)
	clear_selection()
	cancel_removals()
	preview_turn = 0
	touch_preview = Vector2.INF
	placement_finger = -1
	selected_building_data = data
	placement_mode_active = true
	
	selected_building_size = data.preview_size
	if not data.is_road and data.building_type not in ["crop", "pond", "cow", "goat", "chicken"]:
		selected_building_size.y = maxf(selected_building_size.y, preload("res://Scripts/World/world_visuals.gd").height_for(data))
	selected_building_color = data.preview_color
	selected_building_footprint = data.footprint

	update_preview_shape()
	print("Selected: ", data.display_name)


func select_pond() -> void:
	select_building(pond_data)


func select_crop() -> void:
	select_building(crop_data)


func select_large_building() -> void:
	select_building(large_building_data)

func select_mud_road() -> void:
	select_building(mud_road_data)	

func select_cow() -> void:
	select_building(cow_data)
		
func get_selected_visual_size() -> Vector3:
	return building_preview.get_selected_visual_size()

func stop_placement() -> void:
	cancel_removals()
	removal_mode = false
	placement_mode_active = false
	current_position_is_valid = false
	hide_preview()
	
	if preview_building != null:
		preview_building.visible = false

func finish_placement() -> bool:
	if is_instance_valid(transform_actions.relocating): return transform_actions.confirm()
	for entry: Dictionary in session_buildings:
		var item: Building = entry["building"]
		if is_instance_valid(item) and item.building_data.road_required and not grid_manager.has_adjacent_road(item.grid_position, item.building_data.footprint):
			get_parent().get_node("UI").notify("Add a road beside " + item.building_data.display_name + " before confirming")
			return false
	var pending := session_buildings.duplicate()
	for entry: Dictionary in pending:
		var building: Building = entry["building"]
		if is_instance_valid(building):
			building.placement_confirmed = true
			get_parent().get_node("SoloServices").construction.enqueue(building)
	session_buildings.clear()
	if not save_manager.save_game():
		for entry: Dictionary in pending:
			var building: Building = entry["building"]
			building.placement_confirmed = false
			building.set_construction({})
		session_buildings.assign(pending)
		get_parent().get_node("UI").notify("Placement could not be saved · Confirm again or cancel")
		return false
	var player: TownPlayer = get_parent().get_node("TownPlayer")
	for entry: Dictionary in pending:
		var item: Building = entry["building"]
		if not is_instance_valid(item): continue
		preload("res://Scripts/VFX/village_vfx.gd").burst(get_parent(),item.global_position,"dust")
		if player.walk_mode and player.global_position.distance_to(item.global_position) < 7.0:
			if item is Crop and not item is WoodTree:
				player.start_work("Farm_PlantSeed", item.global_position, preload("res://Scripts/Multiplayer/valley_motion.gd").PLANT_SECONDS)
			elif not item is WoodTree and not item.building_data.is_road and not item.construction.is_empty():
				player.start_work("Fixing_Kneeling", item.global_position, 5.0)
	update_all_crop_speeds()
	stop_placement()
	get_parent().get_node("UI").notify("Builder will collect reserved materials for construction")
	return true


func cancel_placement_session(save_after: bool = true) -> void:
	transform_actions.cancel()
	var refund_amount: int = 0

	for entry: Dictionary in session_buildings:
		var building: Node3D = entry["building"] as Node3D
		var grid_position: Vector2i = entry["grid_position"]
		var build_cost: int = entry["build_cost"]

		if not is_instance_valid(building):
			continue

		if building is Crop:
			remove_crop_reference(building)

		grid_manager.remove_building(grid_position)
		building.queue_free()
		refund_amount += build_cost
		inventory.refund_resources(entry.get("build_resources", {}))

	session_buildings.clear()

	if refund_amount > 0:
		inventory.add_money(refund_amount)
		print("Placement cancelled. Refunded $", refund_amount)

	update_all_crop_speeds()
	stop_placement()
	if save_after:
		save_manager.save_game()
			
func create_preview() -> void:
	building_preview.create_preview()

func update_preview_shape() -> void:
	building_preview.update_preview_shape()

func rotate_preview() -> void:
	if not placement_mode_active or selected_building_data == null or is_instance_valid(transform_actions.relocating):
		return
	set_preview_turn(preview_turn + 1)

func set_preview_turn(turn: int) -> void:
	preview_turn = posmod(turn, 4)
	selected_building_footprint = selected_building_data.footprint
	selected_building_size = selected_building_data.preview_size
	if preview_turn % 2:
		selected_building_footprint = Vector2i(selected_building_footprint.y, selected_building_footprint.x)
		selected_building_size = Vector3(selected_building_size.z, selected_building_size.y, selected_building_size.x)
	update_preview_shape()
	update_preview()

func update_preview(pointer: Vector2 = Vector2.INF) -> void:
	if pointer == Vector2.INF and MobileRuntime.enabled() and placement_mode_active and touch_preview != Vector2.INF:
		pointer = touch_preview
	building_preview.update_preview(pointer)

func hide_preview() -> void:
	building_preview.hide_preview()

func update_preview_color() -> void:
	building_preview.update_preview_color()

func placement_problem(cell: Vector2i, data: BuildingData) -> String:
	if transform_actions != null and is_instance_valid(transform_actions.relocating): return transform_actions.problem(cell)
	if data == null: return "Choose something to build"
	var footprint := selected_building_footprint if placement_mode_active and data == selected_building_data else data.footprint
	if not grid_manager.can_place_footprint(cell, footprint): return "Needs clear space inside the farm"
	if data.road_required and not grid_manager.has_adjacent_road(cell, footprint): return "Needs a road beside the footprint (not diagonally)"
	return get_parent().get_node("FarmWork").placement_problem(cell, footprint, data.building_type)

func place_building() -> void:
	if is_instance_valid(transform_actions.relocating):
		if mouse_is_on_ground: transform_actions.stage()
		return
	
	if not placement_mode_active:
		return
	if not mouse_is_on_ground:
		return

	placement_reason = placement_problem(current_grid_position, selected_building_data)
	current_position_is_valid = placement_reason.is_empty()
	if not current_position_is_valid:
		get_parent().get_node("UI").notify(placement_reason)
		return

	if selected_building_data == null:
		print("No building data selected.")
		return

	var build_cost: int = (
		selected_building_data.build_cost
	)

	if not inventory.has_resources(selected_building_data.resource_costs):
		get_parent().get_node("UI").notify("Not enough wood for this building")
		return
	if not inventory.has_enough_money(build_cost):
		print(
			"Not enough money! Building costs $",
			build_cost
		)
		return

	var placement_successful: bool = place_selected_building()

	if placement_successful:
		inventory.spend_money(build_cost)
		inventory.spend_resources(selected_building_data.resource_costs)

func place_selected_building() -> bool:
	if not placement_problem(current_grid_position, selected_building_data).is_empty(): return false
	if selected_building_data.building_scene == null:
		push_error(
			selected_building_data.display_name
			+ " has no Building Scene assigned."
		)
		return false

	var new_building: Building = (
		selected_building_data.building_scene.instantiate()
		as Building
	)

	if new_building == null:
		push_error(
			"The selected scene's root must use building.gd "
			+ "or a script that extends Building."
		)
		return false

	new_building.setup(
		current_grid_position,
		selected_building_data
	)

	new_building.set_meta(
		"building_data",
		selected_building_data
	)

	if preview_turn != 0:
		new_building.apply_orientation(preview_turn)
	new_building.placement_confirmed = false
	get_parent().add_child(new_building)

	new_building.global_position = current_world_position
	preload("res://Scripts/World/world_visuals.gd").resize(new_building)

	var building_added: bool = (
		grid_manager.add_building_footprint(
			current_grid_position,
			selected_building_footprint,
			new_building
		)
	)

	if not building_added:
		new_building.queue_free()
		print("Could not reserve building grid cells.")
		return false

	if new_building is Crop:
		crops[current_grid_position] = new_building as Crop
	
	session_buildings.append({
	"building": new_building,
	"grid_position": current_grid_position,
	"build_cost": selected_building_data.build_cost,
	"build_resources": selected_building_data.resource_costs.duplicate(true)
})
	print(
		"Placed ",
		selected_building_data.display_name,
		" at ",
		current_grid_position
	)

	update_all_crop_speeds()

	return true

# --------------------------------------------------
# REMOVING BUILDINGS
# --------------------------------------------------

func removal_problem(building: Building) -> String:
	return building_removal.removal_problem(building)

func stage_removal() -> void:
	building_removal.stage_removal()

func refresh_removal_markers() -> void:
	building_removal.refresh_removal_markers()

func cancel_removals() -> void:
	building_removal.cancel_removals()

func confirm_removals() -> bool:
	return building_removal.confirm_removals()

func remove_building(save_after: bool = true) -> void:
	building_removal.remove_building(save_after)

func remove_crop_reference(crop_node: Node3D) -> void:
	building_removal.remove_crop_reference(crop_node)

func harvest_crop(grid_position: Vector2i) -> void:
	var crop := grid_manager.get_building(grid_position) as Crop
	if crop == null or not crop.is_finished or not crop.placement_confirmed:
		return
	var message: String = get_parent().get_node("FarmWork").offer_crop(crop)
	get_parent().get_node("UI").notify(message)

func update_all_crop_speeds() -> void:
	crop_influence.update_all_crop_speeds()

func calculate_crop_growth_speed(
	crop_position: Vector2i
) -> float:
	return crop_influence.calculate_crop_growth_speed(crop_position)

func get_distance_to_building(
	start_position: Vector2i,
	wanted_building: Node3D
) -> int:
	return crop_influence.get_distance_to_building(start_position, wanted_building)

func get_nearest_influence_multiplier(
	crop_position: Vector2i,
	wanted_influence: BuildingData.InfluenceType
) -> float:
	return crop_influence.get_nearest_influence_multiplier(crop_position, wanted_influence)

func get_ground_position(mouse_position: Vector2) -> Dictionary:
	return building_selection.get_ground_position(mouse_position)

func _exit_tree() -> void:
	crop_influence.proximity.shutdown()
