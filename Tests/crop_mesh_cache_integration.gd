extends SceneTree
var failures := 0
func same_vectors(a: PackedVector3Array, b: PackedVector3Array) -> bool:
	if a.size() != b.size(): return false
	for index in range(a.size()):
		# Packed-array equality compares bytes, including platform-dependent signed zero.
		if not a[index].is_equal_approx(b[index]): return false
	return true
func _initialize() -> void: run.call_deferred()
func run() -> void:
	var count := 0
	for file: String in DirAccess.get_files_at("res://Scenes/Crops/Expansion"):
		if not file.ends_with(".tscn"): continue
		var path := "res://Scenes/Crops/Expansion/" + file
		if not FileAccess.get_file_as_string(path).contains("village_crop_visual.gd"): continue
		var cached: Node3D = load(path).instantiate()
		root.add_child(cached)
		var baked: ArrayMesh = cached.get_child(0).mesh
		var original: Node3D = load(path).instantiate()
		original.baked_mesh = null
		root.add_child(original)
		var reference: ArrayMesh = original.get_child(0).mesh
		var equal := baked.get_surface_count() == reference.get_surface_count() and baked.get_aabb().is_equal_approx(reference.get_aabb())
		for surface in range(baked.get_surface_count()):
			equal = equal and baked.surface_get_array_len(surface) == reference.surface_get_array_len(surface) and baked.surface_get_array_index_len(surface) == reference.surface_get_array_index_len(surface)
			var a: PackedVector3Array = baked.surface_get_arrays(surface)[Mesh.ARRAY_VERTEX]
			var b: PackedVector3Array = reference.surface_get_arrays(surface)[Mesh.ARRAY_VERTEX]
			equal = equal and same_vectors(a, b) and same_vectors(baked.surface_get_arrays(surface)[Mesh.ARRAY_NORMAL], reference.surface_get_arrays(surface)[Mesh.ARRAY_NORMAL])
			equal = equal and baked.surface_get_arrays(surface)[Mesh.ARRAY_INDEX] == reference.surface_get_arrays(surface)[Mesh.ARRAY_INDEX]
		if not equal: failures += 1; push_error("FAIL: cached art differs: " + path)
		cached.queue_free(); original.queue_free()
		await process_frame
		count += 1
	print("CROP MESH CACHE RESULT: ", count, " original stages compared; ", failures, " failures")
	quit(1 if failures else 0)
