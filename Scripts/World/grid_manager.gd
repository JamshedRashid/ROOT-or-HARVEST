extends Node
class_name GridManager
signal occupancy_changed(cells: Array)


# Drag the visible ground MeshInstance3D here in the Inspector.
@export var ground: MeshInstance3D

# Distance between the centre of one placement cell and the next.
# A 3-unit building inside a 4-unit cell leaves a 1-unit total gap.
@export var cell_size: float = 4.0


# Calculated automatically from the ground mesh.
var grid_dimensions: Vector2i = Vector2i.ZERO
var ground_size: Vector2 = Vector2.ZERO


# Grid cell -> building occupying that cell.
var occupied_positions: Dictionary = {}


func _ready() -> void:
	refresh_grid_from_ground()


# --------------------------------------------------
# GRID SETUP
# --------------------------------------------------

func refresh_grid_from_ground() -> void:
	if ground == null:
		push_error(
			"GridManager: Assign the ground node in the Inspector."
		)
		return

	if ground.mesh == null:
		push_error(
			"GridManager: The assigned ground has no mesh."
		)
		return

	if cell_size <= 0.0:
		push_error(
			"GridManager: Cell size must be greater than zero."
		)
		return

	# For predictable grid calculations, the ground should not
	# be resized using its Transform Scale.
	if not ground.scale.is_equal_approx(Vector3.ONE):
		push_warning(
			"GridManager: Ground scale should be (1, 1, 1). "
			+ "Change the mesh Size instead of the node Scale."
		)

	if ground.mesh is PlaneMesh:
		var plane_mesh := ground.mesh as PlaneMesh

		ground_size = Vector2(
			plane_mesh.size.x,
			plane_mesh.size.y
		)

	elif ground.mesh is BoxMesh:
		var box_mesh := ground.mesh as BoxMesh

		ground_size = Vector2(
			box_mesh.size.x,
			box_mesh.size.z
		)

	else:
		push_error(
			"GridManager: Ground must use a PlaneMesh or BoxMesh."
		)
		return

	grid_dimensions = Vector2i(
		floori(ground_size.x / cell_size),
		floori(ground_size.y / cell_size)
	)

	validate_grid_setup()

	print(
		"Grid ready | Ground: ",
		ground_size,
		" | Cells: ",
		grid_dimensions,
		" | Cell size: ",
		cell_size
	)


func validate_grid_setup() -> void:
	if grid_dimensions.x <= 0 or grid_dimensions.y <= 0:
		push_error(
			"GridManager: The ground is too small for the current cell size."
		)
		return

	var remaining_x: float = fmod(
		ground_size.x,
		cell_size
	)

	var remaining_z: float = fmod(
		ground_size.y,
		cell_size
	)

	if not is_zero_approx(remaining_x):
		push_warning(
			"GridManager: Ground width is not evenly divisible "
			+ "by cell size. Some edge space will remain unused."
		)

	if not is_zero_approx(remaining_z):
		push_warning(
			"GridManager: Ground depth is not evenly divisible "
			+ "by cell size. Some edge space will remain unused."
		)


# --------------------------------------------------
# GRID CONVERSION
# --------------------------------------------------

func world_to_grid(world_position: Vector3) -> Vector2i:
	if ground == null:
		return Vector2i(-1, -1)

	var local_position: Vector3 = ground.to_local(
		world_position
	)

	var grid_x: int = floori(
		(local_position.x + ground_size.x / 2.0)
		/ cell_size
	)

	var grid_z: int = floori(
		(local_position.z + ground_size.y / 2.0)
		/ cell_size
	)

	return Vector2i(grid_x, grid_z)


func grid_to_world(grid_position: Vector2i) -> Vector3:
	if ground == null:
		return Vector3.ZERO

	var local_position := Vector3(
		-ground_size.x / 2.0
		+ cell_size / 2.0
		+ grid_position.x * cell_size,
		0.0,
		-ground_size.y / 2.0
		+ cell_size / 2.0
		+ grid_position.y * cell_size
	)

	return ground.to_global(local_position)


func is_inside_grid(grid_position: Vector2i) -> bool:
	return (
		grid_position.x >= 0
		and grid_position.x < grid_dimensions.x
		and grid_position.y >= 0
		and grid_position.y < grid_dimensions.y
	)


# --------------------------------------------------
# BUILDING FOOTPRINTS
# --------------------------------------------------

# Returns every cell required by a building.
# A crop with footprint (1, 1) uses one cell.
# A house with footprint (2, 2) uses four cells.
func get_footprint_cells(
	origin: Vector2i,
	footprint: Vector2i = Vector2i.ONE
) -> Array[Vector2i]:
	var cells: Array[Vector2i] = []

	for x_offset: int in range(footprint.x):
		for z_offset: int in range(footprint.y):
			cells.append(
				origin + Vector2i(x_offset, z_offset)
			)

	return cells


func can_place_footprint(
	origin: Vector2i,
	footprint: Vector2i = Vector2i.ONE
) -> bool:
	if footprint.x <= 0 or footprint.y <= 0:
		return false

	var required_cells: Array[Vector2i] = (
		get_footprint_cells(origin, footprint)
	)

	for cell: Vector2i in required_cells:
		if not is_inside_grid(cell):
			return false

		if is_position_occupied(cell):
			return false

	return true


# --------------------------------------------------
# OCCUPANCY
# --------------------------------------------------

func is_position_occupied(
	grid_position: Vector2i
) -> bool:
	return occupied_positions.has(grid_position)


func get_building(
	grid_position: Vector2i
) -> Node3D:
	return occupied_positions.get(
		grid_position,
		null
	) as Node3D


# Kept for compatibility with your current 1 × 1 buildings.
func add_building(
	grid_position: Vector2i,
	building: Node3D
) -> void:
	add_building_footprint(
		grid_position,
		Vector2i.ONE,
		building
	)


func add_building_footprint(
	origin: Vector2i,
	footprint: Vector2i,
	building: Node3D
) -> bool:
	if building == null:
		push_error(
			"GridManager: Cannot add a null building."
		)
		return false

	if not can_place_footprint(origin, footprint):
		return false

	var required_cells: Array[Vector2i] = (
		get_footprint_cells(origin, footprint)
	)

	for cell: Vector2i in required_cells:
		occupied_positions[cell] = building

	building.set_meta("grid_origin", origin)
	building.set_meta("grid_footprint", footprint)
	occupancy_changed.emit(required_cells)

	return true


func remove_building(
	grid_position: Vector2i
) -> Node3D:
	var building: Node3D = get_building(
		grid_position
	)

	if building == null:
		return null

	# Remove every occupied cell belonging to this building.
	var cells_to_remove: Array[Vector2i] = []

	for occupied_cell: Vector2i in occupied_positions.keys():
		if occupied_positions[occupied_cell] == building:
			cells_to_remove.append(occupied_cell)

	for cell: Vector2i in cells_to_remove:
		occupied_positions.erase(cell)

	var work := get_parent().get_node_or_null("FarmWork")
	if work != null and building is Building: work.forget_building(building)
	occupancy_changed.emit(cells_to_remove)
	return building


func get_all_positions() -> Array:
	return occupied_positions.keys()

func has_adjacent_road(origin: Vector2i, footprint: Vector2i, confirmed_only: bool = false, ignored: Building = null) -> bool:
	for cell: Vector2i in get_footprint_cells(origin, footprint):
		for step in [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN]:
			var neighbor: Vector2i = cell + step
			if neighbor.x >= origin.x and neighbor.x < origin.x + footprint.x and neighbor.y >= origin.y and neighbor.y < origin.y + footprint.y:
				continue
			var road := get_building(neighbor) as Building
			if is_instance_valid(road) and not road.is_queued_for_deletion() and road != ignored and road.building_data.is_road and (road.is_operational() or not confirmed_only):
				return true
	return false

func road_dependents(road: Building) -> Array[Building]:
	var result: Array[Building] = []
	for item: Building in occupied_positions.values():
		if not is_instance_valid(item) or item.is_queued_for_deletion() or item.legacy_road_exempt or not item.building_data.road_required or result.has(item):
			continue
		if not has_adjacent_road(item.grid_position, item.building_data.footprint, item.placement_confirmed, road):
			# Only a directly adjacent supporting road is relevant.
			for cell: Vector2i in get_footprint_cells(item.grid_position, item.building_data.footprint):
				if (cell - road.grid_position).length_squared() == 1:
					result.append(item)
					break
	return result
