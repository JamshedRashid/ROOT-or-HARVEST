extends RefCounted
class_name BuildingPreview

# Focused implementation; the scene node retains the public API and state.
var ctx: VillagePlacement

func _init(context: VillagePlacement) -> void:
	ctx = context

func get_selected_visual_size() -> Vector3:
	var extra_x: float = (
		(ctx.selected_building_footprint.x - 1)
		* ctx.grid_manager.cell_size
	)

	var extra_z: float = (
		(ctx.selected_building_footprint.y - 1)
		* ctx.grid_manager.cell_size
	)

	return Vector3(
		ctx.selected_building_size.x + extra_x,
		ctx.selected_building_size.y,
		ctx.selected_building_size.z + extra_z
	)
	
# --------------------------------------------------
# PREVIEW
# --------------------------------------------------

func create_preview() -> void:
	ctx.preview_building = MeshInstance3D.new()

	ctx.preview_material = StandardMaterial3D.new()
	ctx.preview_material.transparency = (
		BaseMaterial3D.TRANSPARENCY_ALPHA
	)

	ctx.preview_material.shading_mode = (
		BaseMaterial3D.SHADING_MODE_UNSHADED
	)

	ctx.add_child(ctx.preview_building)

	ctx.update_preview_shape()
	ctx.preview_building.visible = false

func update_preview_shape() -> void:
	if ctx.preview_building == null:
		return

	var preview_mesh := BoxMesh.new()

	preview_mesh.size = ctx.get_selected_visual_size()
	preview_mesh.material = ctx.preview_material

	ctx.preview_building.mesh = preview_mesh

func update_preview(pointer: Vector2 = Vector2.INF) -> void:
	if ctx.preview_building == null:
		return

	if ctx.camera == null:
		ctx.hide_preview()
		return

	if ctx.grid_manager == null:
		ctx.hide_preview()
		return

	var mouse_position: Vector2 = (
		ctx.get_viewport().get_mouse_position() if pointer == Vector2.INF else pointer
	)

	var result: Dictionary = ctx.get_ground_position(
		mouse_position
	)

	if result.is_empty():
		ctx.placement_reason = "Move the preview onto the farm"
		ctx.hide_preview()
		return

	var hit_position: Vector3 = result.position

	ctx.current_grid_position = ctx.grid_manager.world_to_grid(
		hit_position
	)

	# Reject positions outside the automatically calculated grid.
	if not ctx.grid_manager.is_inside_grid(
		ctx.current_grid_position
	):
		ctx.placement_reason = "Place inside the farm boundary"
		ctx.hide_preview()
		return

	ctx.mouse_is_on_ground = true
	ctx.preview_building.visible = ctx.placement_mode_active

	var snapped_position: Vector3 = (
		ctx.grid_manager.grid_to_world(
			ctx.current_grid_position
		)
	)

	var visual_size: Vector3 = ctx.get_selected_visual_size()

	var footprint_offset_x: float = (
		(ctx.selected_building_footprint.x - 1)
		* ctx.grid_manager.cell_size
		/ 2.0
	)

	var footprint_offset_z: float = (
		(ctx.selected_building_footprint.y - 1)
		* ctx.grid_manager.cell_size
		/ 2.0
	)

	var building_y: float = visual_size.y / 2.0

	ctx.current_world_position = Vector3(
		snapped_position.x + footprint_offset_x,
		hit_position.y + (ctx.selected_building_data.preview_size.y / 2.0 if ctx.selected_building_data != null else building_y),
		snapped_position.z + footprint_offset_z
	)

	# global_position keeps placement correct even if this
	# BuildingPlacement node is moved later.
	ctx.preview_building.global_position = (
		ctx.current_world_position + Vector3(0, building_y - (ctx.selected_building_data.preview_size.y / 2.0 if ctx.selected_building_data != null else building_y), 0)
	)

	ctx.current_position_is_valid = (
		ctx.placement_mode_active
		and ctx.grid_manager.can_place_footprint(
			ctx.current_grid_position,
			ctx.selected_building_footprint
	)
)

	ctx.placement_reason = ctx.placement_problem(ctx.current_grid_position, ctx.selected_building_data) if ctx.placement_mode_active else ""
	ctx.current_position_is_valid = ctx.placement_mode_active and ctx.placement_reason.is_empty()
	ctx.update_preview_color()

func hide_preview() -> void:
	ctx.mouse_is_on_ground = false
	ctx.current_position_is_valid = false

	if ctx.preview_building != null:
		ctx.preview_building.visible = false

func update_preview_color() -> void:
	if ctx.preview_material == null:
		return

	if ctx.current_position_is_valid:
		ctx.preview_material.albedo_color = Color(
			ctx.selected_building_color.r,
			ctx.selected_building_color.g,
			ctx.selected_building_color.b,
			0.45
		)
	else:
		ctx.preview_material.albedo_color = Color(
			1.0,
			0.1,
			0.1,
			0.45
		)


# --------------------------------------------------
# PLACING BUILDINGS
# --------------------------------------------------
