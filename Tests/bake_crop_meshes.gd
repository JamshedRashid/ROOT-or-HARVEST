extends SceneTree
## Rebuild existing procedural art into compressed mesh resources; no gameplay nodes run.
func _initialize() -> void: run.call_deferred()
func run() -> void:
	var destination := "res://Assets/Generated/Crops"
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(destination))
	var shared_texture: ImageTexture
	var count := 0
	for filename: String in DirAccess.get_files_at("res://Scenes/Crops/Expansion"):
		if not filename.ends_with(".tscn"): continue
		var path := "res://Scenes/Crops/Expansion/" + filename
		var source := FileAccess.get_file_as_string(path)
		if not source.contains("village_crop_visual.gd"): continue
		# Remove baked properties temporarily in memory when rebuilding existing caches.
		var node: Node3D = load(path).instantiate()
		node.baked_mesh = null
		root.add_child(node)
		var meshes := node.find_children("*", "MeshInstance3D", true, false)
		if meshes.size() != 1: push_error("Expected one merged mesh: " + path); quit(1); return
		var mesh: ArrayMesh = meshes[0].mesh
		for surface in range(mesh.get_surface_count()):
			var material := mesh.surface_get_material(surface) as StandardMaterial3D
			if material == null or not material.albedo_texture is NoiseTexture2D: continue
			if shared_texture == null:
				var noise: NoiseTexture2D = material.albedo_texture
				var image: Image = noise.get_image()
				while image == null:
					await process_frame
					image = noise.get_image()
				shared_texture = ImageTexture.create_from_image(image)
				var texture_path := destination + "/surface_noise.res"
				if ResourceSaver.save(shared_texture, texture_path, ResourceSaver.FLAG_COMPRESS) != OK: quit(1); return
				shared_texture.take_over_path(texture_path)
			material.albedo_texture = shared_texture
		var resource_path := destination + "/" + filename.trim_suffix(".tscn") + ".res"
		if ResourceSaver.save(mesh, resource_path, ResourceSaver.FLAG_COMPRESS) != OK: quit(1); return
		var lines := source.split("\n")
		var revised := PackedStringArray()
		for line: String in lines:
			if line.contains('id="baked_mesh"') or line.begins_with("baked_mesh ="): continue
			if line.begins_with("[node "): revised.append('[ext_resource type="ArrayMesh" path="' + resource_path + '" id="baked_mesh"]')
			revised.append(line)
			if line.begins_with("script ="): revised.append('baked_mesh = ExtResource("baked_mesh")')
		var file := FileAccess.open(path, FileAccess.WRITE)
		file.store_string("\n".join(revised)); file.close()
		node.queue_free()
		await process_frame
		count += 1
	print("BAKED CROP STAGES: ", count)
	quit()
