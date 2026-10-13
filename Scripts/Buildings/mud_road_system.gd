extends Building
class_name MudRoad

const DIRECTIONS := [Vector2i.UP, Vector2i.RIGHT, Vector2i.DOWN, Vector2i.LEFT]
var connection_mask: int = -1
var refresh_elapsed := 0.0
var road_visual: Node3D

func _ready() -> void:
	$MudRoad_Straight.hide()
	road_visual = Node3D.new()
	road_visual.name = "ConnectedRoad"
	add_child(road_visual)
	call_deferred("refresh_connections")

func _process(delta: float) -> void:
	refresh_elapsed += delta
	if refresh_elapsed >= 0.15:
		refresh_elapsed = 0.0
		refresh_connections()

func refresh_connections() -> void:
	if not is_inside_tree() or is_queued_for_deletion(): return
	var grid := get_parent().get_node_or_null("GridManager") as GridManager
	var mask := 0
	if grid != null:
		for index in range(4):
			var neighbor := grid.get_building(grid_position + DIRECTIONS[index]) as Building
			if is_instance_valid(neighbor) and not neighbor.is_queued_for_deletion() and neighbor.building_data != null and neighbor.building_data.is_road and neighbor.is_operational():
				mask |= 1 << index
	if grid != null:
		var at := grid.grid_to_world(grid_position)
		var work := get_parent().get_node_or_null("FarmWork") as FarmWork
		at.y = work.height() if work != null else at.y
		var desired := Transform3D(Basis.IDENTITY, at)
		if not road_visual.global_transform.is_equal_approx(desired): road_visual.global_transform = desired
	if mask == connection_mask: return
	connection_mask = mask
	for child in road_visual.get_children():
		road_visual.remove_child(child)
		child.queue_free()
	var cell: float = grid.cell_size if grid != null else 4.0
	var radius := cell * 0.35
	var material := StandardMaterial3D.new()
	material.albedo_color = Color("a17a55")
	material.roughness = 1.0
	var outline := PackedVector2Array()
	if mask == 0:
		# An elongated tile with gently rounded corners.
		var half := Vector2(cell * 0.46, radius)
		var rounding := cell * 0.12
		for corner in range(4):
			var angle := float(corner) * PI / 2.0
			var pivot := Vector2(half.x - rounding, half.y - rounding)
			if corner == 1 or corner == 2: pivot.x *= -1
			if corner == 2 or corner == 3: pivot.y *= -1
			for step in range(9):
				var theta := angle + float(step) * PI / 16.0
				outline.append(pivot + Vector2(cos(theta), sin(theta)) * rounding)
	else:
		for step in range(32):
			var angle := TAU * float(step) / 32.0
			outline.append(Vector2(cos(angle), sin(angle)) * radius)
		for index in range(4):
			if not mask & (1 << index): continue
			var direction: Vector2i = DIRECTIONS[index]
			var tip := Vector2(direction) * (cell * 0.5 + 0.002)
			var side := Vector2(-direction.y, direction.x) * radius
			var arm := PackedVector2Array([-side, tip - side, tip + side, side])
			var joined := Geometry2D.merge_polygons(outline, arm)
			if not joined.is_empty(): outline = joined[0]
	var triangles := Geometry2D.triangulate_polygon(outline)
	var surface := SurfaceTool.new()
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	material.cull_mode = BaseMaterial3D.CULL_DISABLED
	surface.set_material(material)
	for index in triangles:
		surface.set_normal(Vector3.UP)
		surface.add_vertex(Vector3(outline[index].x, 0.025, outline[index].y))
	var mesh := MeshInstance3D.new()
	mesh.mesh = surface.commit()
	road_visual.add_child(mesh)
