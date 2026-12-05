extends RefCounted
class_name BuildingSelection

# Focused implementation; the scene node retains the public API and state.
var ctx: VillagePlacement

func _init(context: VillagePlacement) -> void:
	ctx = context

func clear_selection() -> void:
	var ui := ctx.get_parent().get_node_or_null("UI")
	if ui != null and is_instance_valid(ui.inspector):
		ui.inspector.hide()
		if is_instance_valid(ui.inspector.glass): ui.inspector.glass.hide()
	ctx.has_inspection = false
	ctx.inspected_building = null
	ctx.inspected_worker = null
	if is_instance_valid(ctx.selection_outline):
		ctx.selection_outline.hide()

func selection_description() -> String:
	if not is_instance_valid(ctx.inspected_building) or ctx.inspected_building.is_queued_for_deletion():
		return ""
	var item := ctx.inspected_building
	var title: String = item.building_data.display_name
	if not item.placement_confirmed:
		return title + " · Pending: confirm placement to activate"
	if item is Crop:
		return title + (" · Ready: farmer harvest and Silo delivery" if item.is_finished else " · Growing %s%%" % roundi(item.growth_progress * 100))
	if item is MilkCow:
		return title + (" · Milk ready for dairy keeper" if item.milk_ready else " · Next milk in %ss" % ceili(item.milk_interval - item.milk_progress))
	if item is FarmerHome:
		return title + " · " + (str(item.worker.state).capitalize() if is_instance_valid(item.worker) else "Preparing worker")
	if item is WoodTree:
		return title + (" · Ready for woodcutter" if item.ready_for_wood() else " · Regrowing %s%%" % roundi(item.growth_progress * 100))
	return title + " · Selected · Open details to sell"

func update_selection_outline() -> void:
	if is_instance_valid(ctx.inspected_worker):
		if is_instance_valid(ctx.selection_outline): ctx.selection_outline.hide()
		return
	if not ctx.has_inspection:
		if is_instance_valid(ctx.selection_outline): ctx.selection_outline.hide()
		return
	if ctx.inspected_building != null and (not is_instance_valid(ctx.inspected_building) or ctx.inspected_building.is_queued_for_deletion()):
		ctx.clear_selection()
		return
	if not is_instance_valid(ctx.selection_outline):
		ctx.selection_outline = Node3D.new()
		ctx.add_child(ctx.selection_outline)
		for i in range(4):
			var mesh := MeshInstance3D.new()
			mesh.mesh = BoxMesh.new()
			var material := StandardMaterial3D.new()
			material.albedo_color = Color("f2ca65")
			material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
			mesh.material_override = material
			ctx.selection_outline.add_child(mesh)
	var footprint: Vector2i = ctx.inspected_building.building_data.footprint if is_instance_valid(ctx.inspected_building) else Vector2i.ONE
	var width := footprint.x * ctx.grid_manager.cell_size
	var depth := footprint.y * ctx.grid_manager.cell_size
	ctx.selection_outline.global_position = ctx.grid_manager.grid_to_world(ctx.inspected_building.grid_position if is_instance_valid(ctx.inspected_building) else ctx.inspected_cell) + Vector3((footprint.x - 1) * ctx.grid_manager.cell_size / 2.0, 0.0, (footprint.y - 1) * ctx.grid_manager.cell_size / 2.0)
	ctx.selection_outline.global_position.y = ctx.get_parent().get_node("FarmWork").height() + 0.10
	ctx.selection_outline.rotation.y=0
	if is_instance_valid(ctx.inspected_building) and not ctx.inspected_building is Crop and not ctx.inspected_building is WoodTree:
		var bounds:=FarmWork.prop_bounds(ctx.inspected_building)
		width=bounds.size.x+0.08
		depth=bounds.size.z+0.08
		var center: Vector3=ctx.inspected_building.to_global(bounds.get_center())
		ctx.selection_outline.global_position.x=center.x
		ctx.selection_outline.global_position.z=center.z
		ctx.selection_outline.rotation.y=ctx.inspected_building.global_rotation.y
	for i in range(4):
		var mesh: MeshInstance3D = ctx.selection_outline.get_child(i)
		mesh.mesh.size = Vector3(width, 0.10, 0.12) if i < 2 else Vector3(0.12, 0.10, depth)
		mesh.position = Vector3(0, 0, depth / 2.0 * (-1 if i == 0 else 1)) if i < 2 else Vector3(width / 2.0 * (-1 if i == 2 else 1), 0, 0)
	ctx.selection_outline.show()

func pick_building(screen_position: Vector2) -> Building:
	return pick_visible_building(ctx.grid_manager, ctx.camera.project_ray_origin(screen_position), ctx.camera.project_ray_normal(screen_position))

static func pick_visible_building(grid: GridManager, origin: Vector3, direction: Vector3, max_distance: float = INF) -> Building:
	var nearest := max_distance
	var picked: Building
	var checked := {}
	for item: Building in grid.occupied_positions.values():
		if not is_instance_valid(item) or item.is_queued_for_deletion() or checked.has(item): continue
		checked[item] = true
		for mesh: MeshInstance3D in item.find_children("*", "MeshInstance3D", true, false):
			if mesh.mesh == null or not mesh.is_visible_in_tree(): continue
			if not preload("res://Scripts/Characters/model_walk_collision.gd").visible_mesh(mesh, item): continue
			var distance := mesh_hit_distance(mesh, origin, direction, nearest)
			if distance < nearest:
				nearest = distance
				picked = item
	# Unfinished sites can be targeted through the open space inside their stakes.
	var work: FarmWork = grid.get_parent().get_node("FarmWork")
	var ground_hit: Variant = Plane(Vector3.UP, work.height()).intersects_ray(origin, direction)
	if ground_hit is Vector3 and origin.distance_to(ground_hit) < nearest:
		var site := grid.get_building(grid.world_to_grid(ground_hit))
		if is_instance_valid(site) and not site.is_queued_for_deletion() and not site.construction.is_empty():
			return site
	return picked

static func mesh_hit_distance(mesh: MeshInstance3D, origin: Vector3, direction: Vector3, limit: float) -> float:
	if is_zero_approx(mesh.global_basis.determinant()): return INF
	var inverse := mesh.global_transform.affine_inverse()
	var local_origin := inverse * origin
	var local_direction := (inverse.basis * direction).normalized()
	var bounds := mesh.get_aabb()
	var entry: Variant = bounds.intersects_ray(local_origin, local_direction)
	if entry == null and not bounds.has_point(local_origin): return INF
	if entry is Vector3 and not bounds.has_point(local_origin) and origin.distance_to(mesh.to_global(entry)) >= limit: return INF
	var geometry := mesh.mesh
	if not geometry.has_meta("selection_faces"):
		geometry.set_meta("selection_faces", geometry.get_faces())
	var faces: PackedVector3Array = geometry.get_meta("selection_faces")
	var nearest := limit
	for i in range(0, faces.size(), 3):
		var hit: Variant = Geometry3D.ray_intersects_triangle(local_origin, local_direction, faces[i], faces[i + 1], faces[i + 2])
		if hit is Vector3:
			nearest = minf(nearest, origin.distance_to(mesh.to_global(hit)))
	return nearest

func select_worker_at(screen_position: Vector2) -> bool:
	var origin := ctx.camera.project_ray_origin(screen_position)
	var direction := ctx.camera.project_ray_normal(screen_position)
	var candidates: Array[Node3D] = []
	var nearby_building := pick_building(screen_position)
	if nearby_building != null: candidates.append(nearby_building)
	for worker: Node in ctx.get_tree().get_nodes_in_group("farmers"):
		if worker.get_parent() == ctx.get_parent() and not worker.is_queued_for_deletion(): candidates.append(worker)
	var nearest := INF
	var selected: Node3D
	for item: Node3D in candidates:
		for node: Node in item.find_children("*", "MeshInstance3D", true, false):
			var mesh := node as MeshInstance3D
			if mesh.mesh == null or not mesh.is_visible_in_tree(): continue
			var inverse := mesh.global_transform.affine_inverse()
			var hit: Variant = mesh.get_aabb().intersects_ray(inverse * origin, inverse.basis * direction)
			if hit is Vector3:
				var distance := origin.distance_to(mesh.global_transform * hit)
				if distance < nearest:
					nearest = distance
					selected = item
	if selected == null or selected is Building: return false
	clear_selection()
	ctx.inspected_worker = selected
	ctx.has_inspection = true
	return true

func update_pointer(screen_position: Vector2) -> void:
	if ctx.placement_mode_active and not ctx.removal_mode:
		# Match the green/red ground preview even when a roof overlaps its pixel.
		ctx.update_preview(screen_position)
		return
	var item := ctx.pick_building(screen_position)
	if item != null:
		var plane := Plane(Vector3.UP, ctx.get_parent().get_node("FarmWork").height())
		var hit: Variant = plane.intersects_ray(ctx.camera.project_ray_origin(screen_position), ctx.camera.project_ray_normal(screen_position))
		var cell: Vector2i = ctx.grid_manager.world_to_grid(hit) if hit is Vector3 else item.grid_position
		var footprint: Vector2i = item.building_data.footprint
		ctx.current_grid_position = Vector2i(clampi(cell.x, item.grid_position.x, item.grid_position.x + footprint.x - 1), clampi(cell.y, item.grid_position.y, item.grid_position.y + footprint.y - 1))
		ctx.mouse_is_on_ground = true
		ctx.current_position_is_valid = false
		return
	ctx.update_preview(screen_position)

# --------------------------------------------------
# BUILDING SELECTION
# --------------------------------------------------

func get_ground_position(mouse_position: Vector2) -> Dictionary:
	# Construction targets the flat farm plane, independent of roofs, road
	# colliders and camera distance. Footprint occupancy still validates the tile.
	var plane := Plane(Vector3.UP, ctx.get_parent().get_node("FarmWork").height())
	var point: Variant = plane.intersects_ray(ctx.camera.project_ray_origin(mouse_position), ctx.camera.project_ray_normal(mouse_position))
	return {"position": point} if point is Vector3 else {}
