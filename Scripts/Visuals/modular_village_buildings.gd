extends RefCounted

const ROOT := "res://Assets/Models/ModularVillage/"

static func part(parent: Node3D, model: String, at: Vector3, size: Vector3, yaw: float = 0.0, mirror: bool = false) -> MeshInstance3D:
	var piece := MeshInstance3D.new()
	piece.mesh = load(ROOT + model + ".obj")
	var bounds := piece.mesh.get_aabb()
	var scale := size / bounds.size
	if mirror: scale.x *= -1.0
	piece.basis = Basis(Vector3.UP, yaw) * Basis.from_scale(scale)
	piece.position = at - piece.basis * Vector3(bounds.get_center().x, bounds.position.y, bounds.get_center().z)
	parent.add_child(piece)
	return piece

static func cottage(parent: Node3D, at: Vector3, width: float, depth: float, height: float) -> void:
	part(parent, "Stucco_Block", at + Vector3(0, 0.42, 0), Vector3(width, height, depth))
	for side in [-1, 1]:
		part(parent, "Stone_Wall_1", at + Vector3(side * width / 2.0, 0, 0), Vector3(0.14, 0.48, depth))
		part(parent, "Stone_Wall_1", at + Vector3(0, 0, side * depth / 2.0), Vector3(0.14, 0.48, width), PI / 2.0)
		part(parent, "Roof_Concave_Side_Eave", at + Vector3(side * (width / 4.0 + 0.09), height + 0.30, 0), Vector3(width / 2.0 + 0.18, 1.0, depth + 0.35), 0.0, side < 0)
		for end in [-1, 1]:
			part(parent, "Wood_Post_Large", at + Vector3(side * width / 2.0, 0.42, end * depth / 2.0), Vector3(0.14, height, 0.14))
	var front := at + Vector3(0, 0, depth / 2.0)
	part(parent, "Wall_Prop_Door_Simple", front + Vector3(0, 0.18, 0.09), Vector3(0.14, 1.53, 0.78), -PI / 2.0)
	for side in [-1, 1]:
		part(parent, "Stucco_Window_Single_Wide", front + Vector3(side * width * 0.29, 0.92, 0.035), Vector3(0.13, 0.74, 0.58), -PI / 2.0)
		part(parent, "Stucco_Window_Single_Wide", at + Vector3(side * (width / 2.0 + 0.04), 0.92, 0), Vector3(0.13, 0.88, 0.9), 0.0 if side > 0 else PI)
		gable(parent, at + Vector3(0, height + 0.35, side * depth / 2.0), width)
	var beam := Vector3(width + 0.1, 0.14, 0.16)
	FarmVisuals.box(parent, front + Vector3(0, height + 0.37, 0), beam, Color("625044"))

static func gable(parent: Node3D, at: Vector3, width: float) -> void:
	var surface := SurfaceTool.new()
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	surface.add_vertex(Vector3(-width / 2.0, 0, 0))
	surface.add_vertex(Vector3(0, 0.84, 0))
	surface.add_vertex(Vector3(width / 2.0, 0, 0))
	surface.generate_normals()
	var mesh := MeshInstance3D.new()
	mesh.mesh = surface.commit()
	var material := StandardMaterial3D.new()
	material.albedo_color = Color("ddd0b4")
	material.cull_mode = BaseMaterial3D.CULL_DISABLED
	mesh.material_override = material
	mesh.position = at
	parent.add_child(mesh)

static func workshop(building: Node3D) -> void:
	var parent := Node3D.new()
	parent.set_meta("preserve_model_proportions", true)
	building.add_child(parent)
	cottage(parent, Vector3(1.0, 0, -1.35), 3.65, 3.25, 2.75)
	part(parent, "Stucco_Window_Rounded_Narrow", Vector3(1.0, 3.18, 0.30), Vector3(0.13, 0.48, 0.45), -PI / 2.0)

	# The lower roof rises toward the cottage and leaves the work bay open.
	for x in [-3.0, -0.48]:
		for z in [-2.65, 1.45]:
			part(parent, "Stone_Wall_1", Vector3(x, 0, z), Vector3(0.4, 0.34, 0.4))
			part(parent, "Wood_Post_Large", Vector3(x, 0.28, z), Vector3(0.23, 1.95, 0.23))
	for z in [-1.83, 0.72]:
		part(parent, "Roof_Concave_Side_Eave", Vector3(-1.74, 2.16, z), Vector3(3.1, 0.86, 2.55), 0.0, true)
	for z in [-2.65, 1.45]:
		var brace := FarmVisuals.box(parent, Vector3(-2.66, 1.96, z), Vector3(0.86, 0.14, 0.15), Color("665144"))
		brace.rotation.z = PI / 4.0
	FarmVisuals.box(parent, Vector3(-1.74, 2.17, 1.45), Vector3(2.73, 0.17, 0.19), Color("665144"))
	part(parent, "Wall_Prop_Lamp", Vector3(-1.12, 1.58, 1.43), Vector3(0.25, 0.43, 0.25), -PI / 2.0)

	stone_entry(parent, Vector3(1.67, 0, 1.12))

	for i in range(3):
		part(parent, "Wood_Floor_Straight_1", Vector3(-1.9, 0.12 + i * 0.16, -0.44), Vector3(1.65, 0.15, 0.60))
	for x in [-2.33, -1.40]:
		for angle in [-0.33, 0.33]:
			var leg := FarmVisuals.box(parent, Vector3(x, 0.27, 0.97 + angle * 0.31), Vector3(0.10, 0.58, 0.10), Color("6b5040"))
			leg.rotation.x = angle
	FarmVisuals.box(parent, Vector3(-1.86, 0.56, 0.97), Vector3(1.22, 0.12, 0.19), Color("795d44"))
	for i in range(3):
		var plank := FarmVisuals.box(parent, Vector3(-0.66 + i * 0.13, 0.76, 0.05), Vector3(0.12, 1.54, 0.08), Color("b58d60"))
		plank.rotation.x = -0.24


static func stone_entry(parent: Node3D, annex: Vector3) -> void:
	# A stone entry projects forward under its own tiled awning.
	FarmVisuals.box(parent, annex + Vector3(0, 0.92, 0), Vector3(2.04, 1.84, 1.62), Color("77736a"))
	for x in [-1, 1]:
		for z in [-0.4, 0.4]:
			part(parent, "Stone_Wall_1", annex + Vector3(x * 1.02, 0, z), Vector3(0.13, 1.84, 0.81))
	for x in [-0.53, 0.53]:
		part(parent, "Stone_Wall_1", annex + Vector3(x, 0, 0.82), Vector3(0.13, 1.84, 1.07), PI / 2.0)
	part(parent, "Wall_Prop_Door_Simple", annex + Vector3(0, 0.14, 0.93), Vector3(0.15, 1.38, 0.77), -PI / 2.0)
	part(parent, "Stone_Steps", annex + Vector3(0, 0, 1.02), Vector3(0.35, 0.22, 1.04), -PI / 2.0)
	part(parent, "Roof_Concave_Side_Eave", annex + Vector3(0, 1.78, 0.10), Vector3(1.94, 0.69, 2.38), -PI / 2.0)


static func watermill(parent: Node3D, ground: float) -> void:
	cottage(parent, Vector3(0, ground, -0.46), 3.25, 2.6, 2.9)
	stone_entry(parent, Vector3(0.43, ground, 1.2))
	part(parent, "Roof_Prop_Chimney_Stone", Vector3(-0.53, ground + 3.56, -0.98), Vector3(0.46, 0.88, 0.46))
	for end in [-1, 1]:
		var facade := Vector3(0, ground, -0.46 + end * 1.31)
		part(parent, "Stucco_Window_Rounded_Narrow", facade + Vector3(0, 3.34, end * 0.04), Vector3(0.13, 0.43, 0.40), -end * PI / 2.0)
		for side in [-1, 1]:
			var brace := FarmVisuals.box(parent, facade + Vector3(side * 1.13, 3.47, 0), Vector3(0.96, 0.09, 0.12), Color("625044"))
			brace.rotation.z = -side * 0.57
	for side in [-1, 1]:
		for end in [-1, 1]:
			var brace := FarmVisuals.box(parent, Vector3(side * 1.64, ground + 1.90, -0.46 + end * 0.73), Vector3(0.11, 1.40, 0.13), Color("625044"))
			brace.rotation.x = end * 0.6
