extends SceneTree
func _initialize() -> void:
	var tool: Node3D = load("res://Scripts/Visuals/village_model_tools.gd").new()
	var failures := 0
	var beam: MeshInstance3D = tool.beam(Vector3.ZERO, Vector3(3.65, 0.1, 3.65), "568346")
	var arrays: Array = beam.mesh.surface_get_arrays(0)
	var top := Vector3.ZERO
	var bottom := Vector3.ZERO
	var top_count := 0
	var bottom_count := 0
	for index in range(arrays[Mesh.ARRAY_VERTEX].size()):
		var normal: Vector3 = arrays[Mesh.ARRAY_NORMAL][index]
		if absf(normal.y) < 0.9: continue
		if arrays[Mesh.ARRAY_VERTEX][index].y > 0.049:
			top += normal; top_count += 1
		if arrays[Mesh.ARRAY_VERTEX][index].y < -0.049:
			bottom += normal; bottom_count += 1
	if top_count == 0 or top.y / top_count < 0.9: failures += 1; print("FAIL: top normals must face out/up")
	if bottom_count == 0 or bottom.y / bottom_count > -0.9: failures += 1; print("FAIL: bottom normals must face out/down")
	tool.free()
	print("MESH NORMALS RESULT: %d failures" % failures)
	quit(1 if failures else 0)
