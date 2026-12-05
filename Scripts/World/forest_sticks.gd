extends RefCounted

const MODEL = preload("res://Assets/Models/StylizedNature/SM_Branch_01.fbx")
const REACH := 2.25
const MAX_CHARGE := 5.0

static func model() -> Node3D:
	var branch: Node3D = MODEL.instantiate()
	var bounds := AABB()
	var has_bounds := false
	for part: MeshInstance3D in branch.find_children("*", "MeshInstance3D", true, false):
		var box: AABB = preload("res://Scripts/World/stylized_forest.gd").relative_transform(part, branch) * part.get_aabb()
		bounds = bounds.merge(box) if has_bounds else box
		has_bounds = true
	var pivot := Node3D.new()
	pivot.add_child(branch)
	var factor := 0.85 / maxf(0.01, bounds.size[bounds.size.max_axis_index()])
	branch.scale *= factor
	branch.position -= Vector3(bounds.get_center().x, bounds.position.y, bounds.get_center().z) * factor
	return pivot

static func nearest(terrain: Node3D, feet: Vector3) -> int:
	var result := -1
	var distance := REACH
	for id: int in terrain.loose_sticks:
		var entry: Dictionary = terrain.loose_sticks[id]
		if not str(entry.get("owner", "")).is_empty() or Time.get_ticks_msec() < int(entry.get("land_at", 0)): continue
		var next := feet.distance_to(entry.point)
		if next < distance:
			distance = next
			result = id
	return result

static func land(terrain: Node3D, entry: Dictionary, feet: Vector3, yaw: float, held: float) -> void:
	var reach := lerpf(2.0, 14.0, clampf(held / MAX_CHARGE, 0.0, 1.0))
	var forward := Vector3(-sin(yaw), 0, -cos(yaw))
	var end := feet
	for step in range(1, ceili(reach * 4.0) + 1):
		var candidate := feet + forward * minf(float(step) * 0.25, reach)
		candidate.y = terrain.height_at(candidate.x, candidate.z)
		if candidate.x > terrain.village.end.x or not terrain.walkable_point(candidate): break
		end = candidate
	entry["flight_from"] = feet + Vector3.UP * 1.15
	entry["point"] = end
	entry["owner"] = ""
	entry["land_at"] = Time.get_ticks_msec() + 550

static func display(terrain: Node3D) -> void:
	if DisplayServer.get_name() == "headless": return
	for id: int in terrain.loose_sticks:
		var entry: Dictionary = terrain.loose_sticks[id]
		var node: Node3D = terrain.stick_visuals.get(id)
		if node == null:
			node = model()
			terrain.add_child(node)
			node.rotation.y = float(id % 37) * 0.618
			terrain.stick_visuals[id] = node
		var shown := str(entry.get("owner", "")).is_empty()
		var point: Vector3 = entry.point
		var start: Vector3 = entry.get("flight_from", point)
		if shown and not node.visible and start != point:
			node.position = start
			var tween := node.create_tween()
			tween.tween_method(func(weight: float): node.position = start.lerp(point, weight) + Vector3.UP * sin(weight * PI) * 1.25, 0.0, 1.0, 0.55)
		elif not shown or not node.has_meta("last_ground") or node.get_meta("last_ground") != point:
			node.position = point
		node.set_meta("last_ground", point)
		node.visible = shown
