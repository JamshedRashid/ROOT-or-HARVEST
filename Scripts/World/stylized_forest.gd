extends RefCounted

const SOLID_MODELS := ["Tree_01", "Rock_01", "Branch_01"]
const ROOT := "res://Assets/Models/StylizedNature/"

static func ground(bounds: Rect2) -> ShaderMaterial:
	var material := ShaderMaterial.new()
	material.shader = preload("res://Assets/Shaders/stylized_forest_grass.gdshader")
	material.set_shader_parameter("grass", load(ROOT + "Textures/T_Landscape_Grass.png"))
	material.set_shader_parameter("village_bounds", Vector4(bounds.position.x, bounds.position.y, bounds.end.x, bounds.end.y))
	return material

static func build(terrain: Node3D, trees: Array[Transform3D]) -> void:
	var placements := {
		"Tree_01": trees,
		"Rock_01": [],
		"Branch_01": [],
		"Mushroom_01": [],
		"Plant_01": [],
		"Plant_02": [],
	}
	var rng := RandomNumberGenerator.new()
	rng.seed = 641101
	for tree in trees:
		if rng.randf() > 0.43:
			continue
		var offset := Vector3(2.8, 0, 0).rotated(Vector3.UP, rng.randf_range(0, TAU))
		var anchor := tree.origin + offset
		for kind: String in ["Rock_01", "Branch_01", "Mushroom_01", "Plant_01", "Plant_02"]:
			if rng.randf() > (0.45 if kind in ["Rock_01", "Branch_01"] else 0.8):
				continue
			var point := anchor + Vector3(rng.randf_range(-1.4, 1.4), 0, rng.randf_range(-1.4, 1.4))
			if terrain.village.grow(6).has_point(Vector2(point.x, point.z)):
				continue
			point.y = terrain.height_at(point.x, point.z)
			if not terrain.walkable_point(point):
				continue
			var size := rng.randf_range(0.75, 1.35)
			if kind == "Rock_01":
				size *= 1.65
			elif kind == "Mushroom_01":
				size *= 0.35
			placements[kind].append(Transform3D(Basis(Vector3.UP, rng.randf_range(0, TAU)).scaled(Vector3.ONE * size), point))
	var branches: Array = placements["Branch_01"]
	for index in range(branches.size() - 1, -1, -1):
		if index % 5 != 0: continue
		terrain.loose_sticks[index] = {"point": branches[index].origin, "owner": ""}
		branches.remove_at(index)
	load("res://Scripts/World/forest_sticks.gd").display(terrain)
	for kind: String in placements:
		if not placements[kind].is_empty() and (kind in SOLID_MODELS or DisplayServer.get_name() != "headless"):
			batch_model(terrain, kind, placements[kind])

static func batch_model(terrain: Node3D, kind: String, placements: Array) -> void:
	var chunks := {}
	for placement: Transform3D in placements:
		var cell := Vector2i(floori(placement.origin.x / 64.0), floori(placement.origin.z / 64.0))
		if not chunks.has(cell):
			chunks[cell] = []
		chunks[cell].append(placement)
	var model: Node3D = load(ROOT + "SM_" + kind + ".fbx").instantiate()
	var meshes := model.find_children("*", "MeshInstance3D", true, false)
	var bounds := AABB()
	var first := true
	for part: MeshInstance3D in meshes:
		var transform := relative_transform(part, model)
		var box := transform * part.get_aabb()
		bounds = box if first else bounds.merge(box)
		first = false
	var size := bounds.size.y if kind == "Tree_01" else bounds.size[bounds.size.max_axis_index()]
	var origin := Vector3(bounds.get_center().x, bounds.position.y, bounds.get_center().z)
	var normalize := Transform3D(Basis.IDENTITY, -origin).scaled(Vector3.ONE / maxf(size, 0.001))
	if kind in SOLID_MODELS:
		var footprint := Rect2()
		var has_vertex := false
		for part: MeshInstance3D in meshes:
			var local := normalize * relative_transform(part, model)
			for surface in range(part.mesh.get_surface_count()):
				var material := part.get_active_material(surface)
				if kind == "Tree_01" and material != null and "lea" in material.resource_name.to_lower():
					continue
				var vertices: PackedVector3Array = part.mesh.surface_get_arrays(surface)[Mesh.ARRAY_VERTEX]
				for vertex in vertices:
					var point := local * vertex
					if kind == "Tree_01" and point.y > 0.29:
						continue
					var planar := Vector2(point.x, point.z)
					footprint = footprint.expand(planar) if has_vertex else Rect2(planar, Vector2.ZERO)
					has_vertex = true
		if has_vertex:
			for placement: Transform3D in placements:
				var box := placement * AABB(Vector3(footprint.position.x, 0, footprint.position.y), Vector3(footprint.size.x, 0, footprint.size.y))
				terrain.add_natural_obstacle(Rect2(Vector2(box.position.x, box.position.z), Vector2(box.size.x, box.size.z)))
	if DisplayServer.get_name() == "headless":
		model.free()
		return
	for part: MeshInstance3D in meshes:
		var mesh: Mesh = part.mesh.duplicate()
		for surface in range(mesh.get_surface_count()):
			var original := part.get_active_material(surface)
			var leaf := kind == "Tree_01" and original != null and "lea" in original.resource_name.to_lower()
			if leaf:
				var foliage := ShaderMaterial.new()
				foliage.shader = preload("res://Assets/Shaders/stylized_forest_leaves.gdshader")
				foliage.set_shader_parameter("leaf_mask", load(ROOT + "Textures/Tree_01/T_TreeAlpha_02.png"))
				foliage.set_shader_parameter("sway_scale", part.get_aabb().size.length() * 0.004)
				terrain.foliage.append(foliage)
				mesh.surface_set_material(surface, foliage)
			else:
				var material := StandardMaterial3D.new()
				var texture := "Tree_01/Tree_01_lp_Tree_BaseMap.png" if kind == "Tree_01" else "All/All_lp_All_01_BaseMap.png"
				material.albedo_texture = load(ROOT + "Textures/" + texture)
				material.roughness = 0.95
				material.cull_mode = BaseMaterial3D.CULL_DISABLED
				mesh.surface_set_material(surface, material)
		var local := normalize * relative_transform(part, model)
		for cell: Vector2i in chunks:
			var positions: Array = chunks[cell]
			var center := Vector3((cell.x + 0.5) * 64.0, 0.0, (cell.y + 0.5) * 64.0)
			var instances := MultiMesh.new()
			instances.transform_format = MultiMesh.TRANSFORM_3D
			instances.mesh = mesh
			instances.instance_count = positions.size()
			for index in range(positions.size()):
				var transform: Transform3D = positions[index] * local
				transform.origin -= center
				instances.set_instance_transform(index, transform)
			var visual := MultiMeshInstance3D.new()
			visual.name = "Forest" + kind
			visual.position = center
			visual.multimesh = instances
			visual.visibility_range_end = 260.0 if kind == "Tree_01" else 100.0
			terrain.add_child(visual)
	model.free()

static func relative_transform(node: Node3D, root: Node3D) -> Transform3D:
	var result := node.transform
	var parent := node.get_parent() as Node3D
	while parent != root:
		result = parent.transform * result
		parent = parent.get_parent() as Node3D
	return root.transform * result
