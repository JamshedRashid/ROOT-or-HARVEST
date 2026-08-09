extends Node


const SAVE_PATH: String = "user://savegame.json"

@onready var inventory: Node = $"../Inventory"
@onready var grid_manager: GridManager = $"../GridManager"
@onready var building_placement: Node3D = $"../BuildingPlacement"

func _ready() -> void:
	print("SaveManager ready.")

	if FileAccess.file_exists(SAVE_PATH):
		load_game.call_deferred()


# --------------------------------------------------
# SAVE
# --------------------------------------------------

func save_game() -> void:
	var saved_buildings: Array[Dictionary] = []
	var checked_buildings: Dictionary = {}

	for occupied_position: Vector2i in grid_manager.get_all_positions():
		var building: Building = (
			grid_manager.get_building(occupied_position)
			as Building
		)

		if building == null:
			continue

		var building_id: int = building.get_instance_id()

		# Multi-cell buildings appear in several occupied cells.
		# Save each actual building only once.
		if checked_buildings.has(building_id):
			continue

		checked_buildings[building_id] = true

		var building_save_data: Dictionary = {
			"building_type": building.get_building_type(),
			"grid_x": building.grid_position.x,
			"grid_y": building.grid_position.y,
			"position_y": building.global_position.y
		}

		if building is Crop:
			var crop: Crop = building as Crop

			building_save_data["growth_progress"] = (
				crop.growth_progress
			)

		saved_buildings.append(building_save_data)

	var save_data: Dictionary = {
		"money": inventory.money,
		"resources": inventory.resources.duplicate(true),
		"buildings": saved_buildings
	}

	var save_file: FileAccess = FileAccess.open(
		SAVE_PATH,
		FileAccess.WRITE
	)

	if save_file == null:
		push_error("Could not create the save file.")
		return

	save_file.store_string(
		JSON.stringify(save_data, "\t")
	)

	print("Game saved successfully.")


# --------------------------------------------------
# TEMPORARY TEST CONTROLS
# --------------------------------------------------

func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey:
		if event.pressed and not event.echo:
			if event.keycode == KEY_F9:
				save_game()

			elif event.keycode == KEY_F10:
				load_game()


# --------------------------------------------------
# LOAD
# --------------------------------------------------

func load_game() -> void:
	if not FileAccess.file_exists(SAVE_PATH):
		print("No save file found.")
		return

	var save_file: FileAccess = FileAccess.open(
		SAVE_PATH,
		FileAccess.READ
	)

	if save_file == null:
		push_error("Could not open the save file.")
		return

	var json_text: String = save_file.get_as_text()
	var parsed_data: Variant = JSON.parse_string(json_text)

	if not parsed_data is Dictionary:
		push_error("Save file contains invalid data.")
		return

	var save_data: Dictionary = parsed_data as Dictionary

	load_inventory(save_data)
	load_buildings(save_data)

	building_placement.update_all_crop_speeds()

	print("Game loaded successfully.")


# --------------------------------------------------
# LOAD INVENTORY
# --------------------------------------------------

func load_inventory(save_data: Dictionary) -> void:
	inventory.money = int(
		save_data.get(
			"money",
			inventory.starting_money
		)
	)

	var saved_resources: Variant = save_data.get(
		"resources",
		{"wheat": 0}
	)

	if saved_resources is Dictionary:
		inventory.resources = (
			saved_resources as Dictionary
		).duplicate(true)
	else:
		inventory.resources = {
			"wheat": 0
		}

	inventory.money_changed.emit(inventory.money)

	for resource_name: Variant in inventory.resources.keys():
		var resource_name_string: String = str(
			resource_name
		)

		inventory.resource_changed.emit(
			resource_name_string,
			int(inventory.resources[resource_name])
		)


# --------------------------------------------------
# LOAD BUILDINGS
# --------------------------------------------------

func load_buildings(save_data: Dictionary) -> void:
	var saved_buildings: Array = save_data.get(
		"buildings",
		[]
	)

	for saved_entry: Variant in saved_buildings:
		if not saved_entry is Dictionary:
			continue

		var building_save_data: Dictionary = (
			saved_entry as Dictionary
		)

		var building_type: String = str(
			building_save_data.get(
				"building_type",
				""
			)
		)

		var data: BuildingData = get_building_data(
			building_type
		)

		if data == null:
			push_warning(
				"Unknown saved building type: "
				+ building_type
			)
			continue

		if data.building_scene == null:
			push_warning(
				"No scene assigned for: "
				+ building_type
			)
			continue

		var grid_position := Vector2i(
			int(building_save_data.get("grid_x", 0)),
			int(building_save_data.get("grid_y", 0))
		)

		if not grid_manager.can_place_footprint(
			grid_position,
			data.footprint
		):
			push_warning(
				"Could not load building at "
				+ str(grid_position)
			)
			continue

		var building: Building = (
			data.building_scene.instantiate()
			as Building
		)

		if building == null:
			push_warning(
				"Saved building scene must extend Building."
			)
			continue

		building.setup(
			grid_position,
			data
		)

		building.set_meta(
			"building_data",
			data
		)

		get_parent().add_child(building)

		var base_position: Vector3 = (
			grid_manager.grid_to_world(grid_position)
		)

		var ground_surface_y: float = (
			grid_manager.ground.global_position.y
		)

		if grid_manager.ground.mesh is BoxMesh:
			var ground_mesh: BoxMesh = (
				grid_manager.ground.mesh as BoxMesh
			)

			ground_surface_y += (
				ground_mesh.size.y / 2.0
			)

		# New saves contain the exact original height.
		# The calculated height is only for older save files.
		var saved_y: float = float(
			building_save_data.get(
				"position_y",
				ground_surface_y
				+ data.preview_size.y / 2.0
			)
		)

		building.global_position = Vector3(
			base_position.x
			+ (data.footprint.x - 1)
			* grid_manager.cell_size / 2.0,

			saved_y,

			base_position.z
			+ (data.footprint.y - 1)
			* grid_manager.cell_size / 2.0
		)

		var added: bool = (
			grid_manager.add_building_footprint(
				grid_position,
				data.footprint,
				building
			)
		)

		if not added:
			building.queue_free()
			continue

		if building is Crop:
			var crop: Crop = building as Crop

			crop.growth_progress = clampf(
				float(
					building_save_data.get(
						"growth_progress",
						0.0
					)
				),
				0.0,
				1.0
			)

			crop.is_finished = (
				crop.growth_progress >= 1.0
			)

			crop.update_visual()

			building_placement.crops[
				grid_position
			] = crop


# --------------------------------------------------
# BUILDING DATA LOOKUP
# --------------------------------------------------

func get_building_data(
	building_type: String
) -> BuildingData:
	match building_type:
		"crop":
			return building_placement.crop_data

		"pond":
			return building_placement.pond_data

		"large_building":
			return building_placement.large_building_data

		"mud_road", "mud-road":
			return building_placement.mud_road_data

		"cow":
			return building_placement.cow_data

		_:
			return null
