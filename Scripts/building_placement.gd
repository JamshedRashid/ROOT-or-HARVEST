extends Node3D


@export var camera: Camera3D
@export var pond_data: BuildingData
@export var crop_data: BuildingData
@export var large_building_data: BuildingData

@onready var inventory: Node = $"../Inventory"
@onready var grid_manager: GridManager = $"../GridManager"

var crop_scene: PackedScene = preload("res://Scenes/Crop.tscn")

# Grid position -> Crop node
var crops: Dictionary = {}

var preview_building: MeshInstance3D
var preview_material: StandardMaterial3D

var current_grid_position: Vector2i = Vector2i.ZERO
var current_world_position: Vector3 = Vector3.ZERO

var mouse_is_on_ground: bool = false
var current_position_is_valid: bool = false

var selected_building_type: String = "crop"
var selected_building_size: Vector3 = Vector3(3.0, 0.6, 3.0)
var selected_building_color: Color = Color(0.2, 0.8, 0.2)

# For now, every building occupies one grid cell.
# Later this will come from BuildingData.
var selected_building_footprint: Vector2i = Vector2i.ONE

var selected_building_data: BuildingData


func _ready() -> void:
	create_preview()
	select_crop()


func _process(_delta: float) -> void:
	update_preview()


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey:
		if event.pressed and not event.echo:
			if event.keycode == KEY_1:
				select_pond()

			elif event.keycode == KEY_2:
				select_crop()

			elif event.keycode == KEY_3:
				select_large_building()

	if event is InputEventMouseButton and event.pressed:
		if event.button_index == MOUSE_BUTTON_LEFT:
			handle_left_click()

		elif event.button_index == MOUSE_BUTTON_RIGHT:
			remove_building()


func handle_left_click() -> void:
	if not mouse_is_on_ground:
		return

	if grid_manager.is_position_occupied(
		current_grid_position
	):
		var building: Node3D = grid_manager.get_building(
			current_grid_position
		)

		if building == null:
			return

		var building_type: String = building.get_meta(
			"building_type",
			"unknown"
		)

		if building_type == "crop":
			harvest_crop(current_grid_position)
		else:
			print("This is not a crop.")

	else:
		place_building()


# --------------------------------------------------
# BUILDING SELECTION
# --------------------------------------------------

func select_pond() -> void:
	selected_building_type = "pond"
	selected_building_data = pond_data

	selected_building_size = Vector3(
		3.0,
		0.4,
		3.0
	)

	if selected_building_data != null:
		selected_building_footprint = selected_building_data.footprint
	else:
		selected_building_footprint = Vector2i.ONE
		
	selected_building_color = Color(0.1, 0.4, 1.0)

	update_preview_shape()
	print("Selected: Pond")


func select_crop() -> void:
	selected_building_type = "crop"
	selected_building_data = crop_data

	selected_building_size = Vector3(
		3.0,
		0.6,
		3.0
	)

	if selected_building_data != null:
		selected_building_footprint = selected_building_data.footprint
	else:
		selected_building_footprint = Vector2i.ONE
		
	selected_building_color = Color(0.2, 0.8, 0.2)

	update_preview_shape()
	print("Selected: Crop")


func select_large_building() -> void:
	selected_building_type = "large_building"
	selected_building_data = large_building_data

	selected_building_size = Vector3(
		3.0,
		3.0,
		3.0
	)

	if selected_building_data != null:
		selected_building_footprint = selected_building_data.footprint
	else:
		selected_building_footprint = Vector2i.ONE

	selected_building_color = Color(0.5, 0.5, 0.5)

	update_preview_shape()
	print("Selected: Large Building")

func get_selected_visual_size() -> Vector3:
	var extra_x: float = (
		(selected_building_footprint.x - 1)
		* grid_manager.cell_size
	)

	var extra_z: float = (
		(selected_building_footprint.y - 1)
		* grid_manager.cell_size
	)

	return Vector3(
		selected_building_size.x + extra_x,
		selected_building_size.y,
		selected_building_size.z + extra_z
	)
	
# --------------------------------------------------
# PREVIEW
# --------------------------------------------------

func create_preview() -> void:
	preview_building = MeshInstance3D.new()

	preview_material = StandardMaterial3D.new()
	preview_material.transparency = (
		BaseMaterial3D.TRANSPARENCY_ALPHA
	)

	preview_material.shading_mode = (
		BaseMaterial3D.SHADING_MODE_UNSHADED
	)

	add_child(preview_building)

	update_preview_shape()
	preview_building.visible = false


func update_preview_shape() -> void:
	if preview_building == null:
		return

	var preview_mesh := BoxMesh.new()

	preview_mesh.size = get_selected_visual_size()
	preview_mesh.material = preview_material

	preview_building.mesh = preview_mesh


func update_preview() -> void:
	if camera == null:
		hide_preview()
		return

	if grid_manager == null:
		hide_preview()
		return

	var mouse_position: Vector2 = (
		get_viewport().get_mouse_position()
	)

	var result: Dictionary = get_ground_position(
		mouse_position
	)

	if result.is_empty():
		hide_preview()
		return

	var hit_position: Vector3 = result.position

	current_grid_position = grid_manager.world_to_grid(
		hit_position
	)

	# Reject positions outside the automatically calculated grid.
	if not grid_manager.is_inside_grid(
		current_grid_position
	):
		hide_preview()
		return

	mouse_is_on_ground = true
	preview_building.visible = true

	var snapped_position: Vector3 = (
		grid_manager.grid_to_world(
			current_grid_position
		)
	)

	var visual_size: Vector3 = get_selected_visual_size()

	var footprint_offset_x: float = (
		(selected_building_footprint.x - 1)
		* grid_manager.cell_size
		/ 2.0
	)

	var footprint_offset_z: float = (
		(selected_building_footprint.y - 1)
		* grid_manager.cell_size
		/ 2.0
	)

	var building_y: float = visual_size.y / 2.0

	current_world_position = Vector3(
		snapped_position.x + footprint_offset_x,
		hit_position.y + building_y,
		snapped_position.z + footprint_offset_z
	)

	# global_position keeps placement correct even if this
	# BuildingPlacement node is moved later.
	preview_building.global_position = (
		current_world_position
	)

	current_position_is_valid = (
		grid_manager.can_place_footprint(
			current_grid_position,
			selected_building_footprint
		)
	)

	update_preview_color()


func hide_preview() -> void:
	mouse_is_on_ground = false
	current_position_is_valid = false

	if preview_building != null:
		preview_building.visible = false


func update_preview_color() -> void:
	if preview_material == null:
		return

	if current_position_is_valid:
		preview_material.albedo_color = Color(
			selected_building_color.r,
			selected_building_color.g,
			selected_building_color.b,
			0.45
		)
	else:
		preview_material.albedo_color = Color(
			1.0,
			0.1,
			0.1,
			0.45
		)


# --------------------------------------------------
# PLACING BUILDINGS
# --------------------------------------------------

func place_building() -> void:
	if not mouse_is_on_ground:
		return

	if not current_position_is_valid:
		print("Cannot place here!")
		return

	if selected_building_data == null:
		print("No building data selected.")
		return

	var build_cost: int = (
		selected_building_data.build_cost
	)

	if not inventory.has_enough_money(build_cost):
		print(
			"Not enough money! Building costs $",
			build_cost
		)
		return

	var placement_successful: bool = false

	if selected_building_type == "crop":
		placement_successful = place_crop()
	else:
		placement_successful = place_simple_building()

	if placement_successful:
		inventory.spend_money(build_cost)


func place_crop() -> bool:
	var new_crop: Crop = (
		crop_scene.instantiate() as Crop
	)

	if new_crop == null:
		push_error("Could not create Crop scene.")
		return false

	new_crop.set_meta(
		"building_type",
		"crop"
	)
	new_crop.set_meta(
		"building_data",
		selected_building_data
	)

	get_parent().add_child(new_crop)

	new_crop.global_position = current_world_position

	new_crop.setup(current_grid_position)

	var building_added: bool = (
		grid_manager.add_building_footprint(
			current_grid_position,
			selected_building_footprint,
			new_crop
		)
	)

	if not building_added:
		new_crop.queue_free()
		print("Could not reserve crop grid cells.")
		return false

	crops[current_grid_position] = new_crop

	print(
		"Placed crop at: ",
		current_grid_position
	)

	update_all_crop_speeds()

	return true


func place_simple_building() -> bool:
	var new_building := MeshInstance3D.new()
	var box_mesh := BoxMesh.new()

	box_mesh.size = get_selected_visual_size()

	var building_material := StandardMaterial3D.new()

	building_material.albedo_color = (
		selected_building_color
	)

	box_mesh.material = building_material

	new_building.mesh = box_mesh

	new_building.set_meta(
		"building_type",
		selected_building_type
	)
	
	new_building.set_meta(
		"building_data",
		selected_building_data
	)

	get_parent().add_child(new_building)

	new_building.global_position = (
		current_world_position
	)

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

	print(
		"Placed ",
		selected_building_type,
		" at ",
		current_grid_position
	)

	update_all_crop_speeds()

	return true


# --------------------------------------------------
# REMOVING BUILDINGS
# --------------------------------------------------

func remove_building() -> void:
	if not mouse_is_on_ground:
		return

	if not grid_manager.is_position_occupied(
		current_grid_position
	):
		print("There is no building here.")
		return

	var building: Node3D = grid_manager.get_building(
		current_grid_position
	)

	if building == null:
		return

	var building_type: String = building.get_meta(
		"building_type",
		"unknown"
	)

	if building_type == "crop":
		remove_crop_reference(building)

	grid_manager.remove_building(
		current_grid_position
	)

	building.queue_free()

	print(
		"Removed ",
		building_type,
		" from ",
		current_grid_position
	)

	update_all_crop_speeds()


func remove_crop_reference(crop_node: Node3D) -> void:
	var crop_position_to_remove: Variant = null

	for crop_position: Vector2i in crops.keys():
		if crops[crop_position] == crop_node:
			crop_position_to_remove = crop_position
			break

	if crop_position_to_remove != null:
		crops.erase(crop_position_to_remove)


# --------------------------------------------------
# CROP HARVESTING
# --------------------------------------------------

func harvest_crop(grid_position: Vector2i) -> void:
	var building: Node3D = grid_manager.get_building(
		grid_position
	)

	if building == null:
		print("Crop was not found.")
		return

	if not building is Crop:
		print("This building is not a crop.")
		return

	var crop: Crop = building as Crop
	var harvested: bool = crop.try_harvest()

	if harvested:
		var harvested_crop_data: CropData = crop.get_crop_data()

		if harvested_crop_data == null:
			push_error("Harvested crop has no CropData.")
			return

		var resource_name: String = (
			harvested_crop_data.produced_resource
		)

		var harvest_amount: int = (
			harvested_crop_data.harvest_amount
		)

		inventory.add_resource(
			resource_name,
			harvest_amount
		)

		print(
			"Added ",
			harvest_amount,
			" ",
			resource_name,
			" to inventory."
		)


# --------------------------------------------------
# CROP SPEED SYSTEM
# --------------------------------------------------

func update_all_crop_speeds() -> void:
	for crop_position: Vector2i in crops.keys():
		var crop: Crop = crops[crop_position] as Crop

		if crop == null:
			continue

		var new_speed: float = (
			calculate_crop_growth_speed(
				crop_position
			)
		)

		crop.set_growth_speed(new_speed)


func calculate_crop_growth_speed(
	crop_position: Vector2i
) -> float:
	var growth_speed: float = 1.0

	var water_multiplier: float = (
		get_nearest_influence_multiplier(
			crop_position,
			BuildingData.InfluenceType.WATER
		)
	)

	var shade_multiplier: float = (
		get_nearest_influence_multiplier(
			crop_position,
			BuildingData.InfluenceType.SHADE
		)
	)

	growth_speed *= water_multiplier
	growth_speed *= shade_multiplier

	return growth_speed


func get_nearest_building_distance(
	start_position: Vector2i,
	wanted_type: String
) -> int:
	var nearest_distance: int = 999

	for building_position: Vector2i in (
		grid_manager.get_all_positions()
	):
		var building: Node3D = (
			grid_manager.get_building(
				building_position
			)
		)

		if building == null:
			continue

		var building_type: String = building.get_meta(
			"building_type",
			"unknown"
		)

		if building_type != wanted_type:
			continue

		var distance: int = (
			abs(
				start_position.x
				- building_position.x
			)
			+ abs(
				start_position.y
				- building_position.y
			)
		)

		if distance < nearest_distance:
			nearest_distance = distance

	return nearest_distance

func get_distance_to_building(
	start_position: Vector2i,
	wanted_building: Node3D
) -> int:
	var nearest_distance: int = 999

	for occupied_position: Vector2i in (
		grid_manager.get_all_positions()
	):
		var building: Node3D = grid_manager.get_building(
			occupied_position
		)

		if building != wanted_building:
			continue

		var distance: int = (
			abs(start_position.x - occupied_position.x)
			+ abs(start_position.y - occupied_position.y)
		)

		if distance < nearest_distance:
			nearest_distance = distance

	return nearest_distance
	
func get_nearest_influence_multiplier(
	crop_position: Vector2i,
	wanted_influence: BuildingData.InfluenceType
) -> float:
	var nearest_distance: int = 999
	var nearest_multiplier: float = 1.0
	var checked_buildings: Dictionary = {}

	for occupied_position: Vector2i in (
		grid_manager.get_all_positions()
	):
		var building: Node3D = grid_manager.get_building(
			occupied_position
		)

		if building == null:
			continue

		var building_id: int = building.get_instance_id()

		if checked_buildings.has(building_id):
			continue

		checked_buildings[building_id] = true

		var building_data: BuildingData = building.get_meta(
			"building_data",
			null
		) as BuildingData

		if building_data == null:
			continue

		if building_data.influence_type != wanted_influence:
			continue

		var distance: int = get_distance_to_building(
			crop_position,
			building
		)

		# Array element 0 represents distance 1.
		var multiplier_index: int = distance - 1

		if multiplier_index < 0:
			continue

		if multiplier_index >= building_data.influence_multipliers.size():
			continue

		if distance < nearest_distance:
			nearest_distance = distance
			nearest_multiplier = (
				building_data.influence_multipliers[
					multiplier_index
				]
			)

	return nearest_multiplier
	
# --------------------------------------------------
# MOUSE RAY
# --------------------------------------------------

func get_ground_position(
	mouse_position: Vector2
) -> Dictionary:
	var ray_origin: Vector3 = (
		camera.project_ray_origin(
			mouse_position
		)
	)

	var ray_direction: Vector3 = (
		camera.project_ray_normal(
			mouse_position
		)
	)

	var ray_end: Vector3 = (
		ray_origin + ray_direction * 1000.0
	)

	var query := (
		PhysicsRayQueryParameters3D.create(
			ray_origin,
			ray_end
		)
	)

	return (
		get_world_3d()
		.direct_space_state
		.intersect_ray(query)
	)
