extends Node3D
class_name Building
var environment_state: Dictionary = {}
var environment_efficiency := 1.0
var environment_paused := false

func environmental_delta(delta: float) -> float:
	return 0.0 if environment_paused else delta * environment_efficiency


@export var building_data: BuildingData

var construction: Dictionary = {}
var construction_visual_initialized := false
var construction_visual: Node3D

var placement_confirmed: bool = true
var legacy_road_exempt: bool = false
var drinking_water: int = 0:
	set(value):
		if drinking_water == value: return
		drinking_water=value
		if is_inside_tree():
			var placement := get_parent().get_node_or_null("BuildingPlacement") as VillagePlacement
			if placement != null and placement.crop_influence.proximity.initialized and building_data != null:
				placement.crop_influence.proximity.apply(self)
var livestock_suppliers: Dictionary = {}
var livestock_source_key := ""
var livestock_scan_clock := 0.0
var feed_stock: int = 0
var orientation := 0
var base_footprint := Vector2i.ONE

var grid_position: Vector2i = Vector2i.ZERO


func setup(
	new_grid_position: Vector2i,
	new_building_data: BuildingData
) -> void:
	grid_position = new_grid_position
	building_data = new_building_data
	if building_data != null: base_footprint = building_data.footprint
	if building_data != null and (building_data.drinking_water_source or building_data.building_type == "feed_mill"):
		livestock_source_key = ("water:" if building_data.drinking_water_source else "feed:")+Crypto.new().generate_random_bytes(12).hex_encode()

	if building_data == null:
		push_warning("No BuildingData assigned to " + name)
		return

	set_meta(
		"building_type",
		building_data.building_type
	)

	set_meta(
		"grid_position",
		grid_position
	)

	print(
		building_data.display_name,
		" setup at ",
		grid_position
	)


func get_building_type() -> String:
	if building_data == null:
		return "unknown"

	return building_data.building_type


func interact() -> void:
	if building_data == null:
		return

	print("Interacted with: ", building_data.display_name)


func remove_from_game() -> void:
	queue_free()

func road_access_active() -> bool:
	if building_data == null or not building_data.road_required or legacy_road_exempt:
		return true
	var grid: GridManager = get_parent().get_node_or_null("GridManager") if is_inside_tree() else null
	return grid != null and grid.has_adjacent_road(grid_position, building_data.footprint, true)

func road_status() -> String:
	if not building_data.road_required:
		return ""
	if legacy_road_exempt:
		return "Existing building: road optional (legacy)"
	return "Road connected" if road_access_active() else "Needs a road beside its footprint"

func is_operational() -> bool:
	return placement_confirmed and construction.is_empty() and not is_queued_for_deletion()

func set_construction(data: Dictionary) -> void:
	if construction_visual_initialized and construction == data: return
	construction = data.duplicate(true)
	if not is_inside_tree(): return
	construction_visual_initialized = true
	for child: Node in get_children():
		if not child is Node3D or child == construction_visual: continue
		if not child.has_meta("construction_visible"): child.set_meta("construction_visible", child.visible)
		child.visible = bool(child.get_meta("construction_visible")) if construction.is_empty() else false
	refresh_construction_visual()
	if construction.is_empty(): preload("res://Scripts/World/world_visuals.gd").resize(self)
	if is_inside_tree():
		var grid := get_parent().get_node_or_null("GridManager") as GridManager
		if grid != null: grid.occupancy_changed.emit(grid.get_footprint_cells(grid_position,building_data.footprint))

func refresh_construction_visual() -> void:
	if is_instance_valid(construction_visual):
		remove_child(construction_visual)
		construction_visual.queue_free()
	construction_visual = null
	if construction.is_empty(): return
	construction_visual = Node3D.new()
	add_child(construction_visual)
	var ground: float = get_parent().get_node("FarmWork").height() - global_position.y
	var half := Vector3(building_data.footprint.x * 1.8, 0, building_data.footprint.y * 1.8)
	if building_data.is_road:
		FarmVisuals.box(construction_visual, Vector3(0, ground + 0.035, 0), Vector3(3.4, 0.045, 2.6), Color("c5aa7a"))
		for x: float in [-1.65, 1.65]:
			for z: float in [-1.25, 1.25]:
				FarmVisuals.box(construction_visual, Vector3(x, ground + 0.25, z), Vector3(0.12, 0.5, 0.12), Color("d9b86d"))
		if int(construction.delivered.get("wood", 0)) > 0:
			FarmVisuals.box(construction_visual, Vector3(0, ground + 0.16, 0), Vector3(1.8, 0.24, 0.3), Color("a57b43"))
		return
	for x: float in [-half.x, half.x]:
		for z: float in [-half.z, half.z]:
			FarmVisuals.box(construction_visual, Vector3(x, ground + 1.2, z), Vector3(0.12, 2.4, 0.12), Color("b89b58"))
	for side: float in [-1, 1]:
		FarmVisuals.box(construction_visual, Vector3(0, ground + 0.5, side * half.z), Vector3(half.x * 2, 0.1, 0.1), Color("d7bb79"))
		FarmVisuals.box(construction_visual, Vector3(side * half.x, ground + 0.5, 0), Vector3(0.1, 0.1, half.z * 2), Color("d7bb79"))
	for i: int in range(mini(6, int(construction.delivered.get("wood", 0)))):
		FarmVisuals.box(construction_visual, Vector3(-half.x * 0.4, ground + 0.12 + i * 0.14, 0), Vector3(1.8, 0.13, 0.25), Color("a57b43"))
	if int(construction.delivered.get("rope", 0)) > 0:
		FarmVisuals.box(construction_visual, Vector3(half.x * 0.4, ground + 0.2, 0), Vector3(0.65, 0.4, 0.65), Color("dfbe74"))

func construction_status() -> String:
	if construction.is_empty(): return ""
	var parts: Array[String] = []
	for id: String in building_data.resource_costs:
		parts.append("%s/%s %s delivered" % [construction.delivered.get(id, 0), building_data.resource_costs[id], id.replace("_", " ")])
	var services := get_parent().get_node("SoloServices")
	return String.chr(10).join(parts) + "\n" + (services.construction.message if services.construction.target == self else "Queued for builder") + "\n%ss building work remaining" % ceili(float(construction.duration) - float(construction.elapsed))

func apply_orientation(value: int) -> void:
	orientation = posmod(value, 4)
	rotation.y = -orientation * PI / 2.0
	var footprint := Vector2i(base_footprint.y, base_footprint.x) if orientation % 2 else base_footprint
	if building_data.footprint != footprint:
		building_data = building_data.duplicate()
		building_data.footprint = footprint
	set_meta("building_data", building_data)

func local_cell(offset: Vector2i) -> Vector2i:
	match orientation:
		1: return grid_position + Vector2i(base_footprint.y - 1 - offset.y, offset.x)
		2: return grid_position + Vector2i(base_footprint.x - 1 - offset.x, base_footprint.y - 1 - offset.y)
		3: return grid_position + Vector2i(offset.y, base_footprint.x - 1 - offset.x)
	return grid_position + offset

func entrance_cell() -> Vector2i:
	return local_cell(Vector2i(0, 2) if get_building_type() == "builder_yard" else Vector2i(0, 1))
