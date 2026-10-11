extends Building
class_name PondBuilding


@onready var single_visual: Node3D = $SingleVisual
@onready var l_visual: Node3D = $LVisual


func _ready() -> void:
	add_to_group("pond_buildings")
	call_deferred("refresh_all_ponds")


func setup(
	new_grid_position: Vector2i,
	new_building_data: BuildingData
) -> void:
	super.setup(new_grid_position, new_building_data)
	call_deferred("refresh_all_ponds")


func refresh_all_ponds() -> void:
	var ponds: Array[Node] = get_tree().get_nodes_in_group(
		"pond_buildings"
	)

	for node: Node in ponds:
		if node is PondBuilding:
			(node as PondBuilding).show_single()

	for node: Node in ponds:
		if node is PondBuilding:
			(node as PondBuilding).check_for_l_shape()


func show_single() -> void:
	single_visual.visible = true
	l_visual.visible = false
	l_visual.rotation_degrees = Vector3.ZERO


func check_for_l_shape() -> void:
	var grid_manager: GridManager = find_grid_manager()

	if grid_manager == null:
		return

	var east := get_pond(grid_manager, grid_position + Vector2i(1, 0))
	var west := get_pond(grid_manager, grid_position + Vector2i(-1, 0))
	var south := get_pond(grid_manager, grid_position + Vector2i(0, 1))
	var north := get_pond(grid_manager, grid_position + Vector2i(0, -1))

	if east != null and south != null:
		if is_isolated_l(grid_manager, east, south):
			activate_l(east, south, 0.0)
		return

	if west != null and south != null:
		if is_isolated_l(grid_manager, west, south):
			activate_l(west, south, 90.0)
		return

	if west != null and north != null:
		if is_isolated_l(grid_manager, west, north):
			activate_l(west, north, 180.0)
		return

	if east != null and north != null:
		if is_isolated_l(grid_manager, east, north):
			activate_l(east, north, 270.0)


func is_isolated_l(
	grid_manager: GridManager,
	first_pond: PondBuilding,
	second_pond: PondBuilding
) -> bool:
	return (
		count_pond_neighbors(grid_manager, self) == 2
		and count_pond_neighbors(grid_manager, first_pond) == 1
		and count_pond_neighbors(grid_manager, second_pond) == 1
	)


func count_pond_neighbors(
	grid_manager: GridManager,
	pond: PondBuilding
) -> int:
	var count: int = 0

	var directions: Array[Vector2i] = [
		Vector2i(1, 0),
		Vector2i(-1, 0),
		Vector2i(0, 1),
		Vector2i(0, -1)
	]

	for direction: Vector2i in directions:
		if get_pond(
			grid_manager,
			pond.grid_position + direction
		) != null:
			count += 1

	return count


func activate_l(
	first_pond: PondBuilding,
	second_pond: PondBuilding,
	rotation_y: float
) -> void:
	single_visual.visible = false
	first_pond.single_visual.visible = false
	second_pond.single_visual.visible = false

	l_visual.visible = true
	l_visual.rotation_degrees = Vector3(
		0.0,
		rotation_y,
		0.0
	)


func get_pond(
	grid_manager: GridManager,
	position: Vector2i
) -> PondBuilding:
	var building: Node3D = grid_manager.get_building(position)

	if building is PondBuilding:
		return building as PondBuilding

	return null


func find_grid_manager() -> GridManager:
	return search_for_grid_manager(get_tree().current_scene)


func search_for_grid_manager(node: Node) -> GridManager:
	if node is GridManager:
		return node as GridManager

	for child: Node in node.get_children():
		var result: GridManager = search_for_grid_manager(child)

		if result != null:
			return result

	return null
