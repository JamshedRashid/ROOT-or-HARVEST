extends Node3D

# Decorative only: no physics, Building instances, occupancy or resource jobs.
const WORLD_SPAN := 8192.0
var batches: Dictionary = {}
var clearing: Rect2
var river_x: float
var surface_y: float
var rng := RandomNumberGenerator.new()

func _ready() -> void:
	rng.seed = 4102026
	var ground: MeshInstance3D = get_parent().get_node("Ground")
	var center := ground.global_position
	var half: Vector3 = ground.mesh.size / 2
	clearing = Rect2(Vector2(center.x - half.x, center.z - half.z), Vector2(half.x, half.z) * 2)
	river_x = center.x + half.x + 6
	surface_y = center.y + half.y - 0.02
	# Two huge grass slabs leave a real channel for the continuous river.
	var west := center.x - WORLD_SPAN / 2
	var east := center.x + WORLD_SPAN / 2
	var left_edge := river_x - 5
	var right_edge := river_x + 5
	FarmVisuals.box(self, Vector3((west + left_edge) / 2, surface_y - 0.10, center.z), Vector3(left_edge - west, 0.2, WORLD_SPAN), Color(0.36, 0.48, 0.27))
	FarmVisuals.box(self, Vector3((east + right_edge) / 2, surface_y - 0.10, center.z), Vector3(east - right_edge, 0.2, WORLD_SPAN), Color(0.36, 0.48, 0.27))
	# Narrow paths and low shrubs mark the buildable clearing, rather than a board.
	for z: float in [clearing.position.y - 1.5, clearing.end.y + 1.5]:
		FarmVisuals.box(self, Vector3(center.x, surface_y + 0.025, z), Vector3(half.x * 2 + 4, 0.025, 1.4), Color("9b9869"))
	FarmVisuals.box(self, Vector3(clearing.position.x - 1.5, surface_y + 0.025, center.z), Vector3(1.4, 0.025, half.z * 2 + 4), Color("9b9869"))
	for i in range(2000):
		var radius := rng.randf_range(96, 300) if i < 380 else rng.randf_range(300, 1800)
		var angle := rng.randf_range(0, TAU)
		var at := Vector3(center.x + cos(angle) * radius, surface_y, center.z + sin(angle) * radius)
		if clearing.grow(14).has_point(Vector2(at.x, at.z)) or absf(at.x - river_x) < 13: continue
		var h := rng.randf_range(3.2, 7.4)
		instance_box("trunks", at + Vector3(0, h * 0.40, 0), Vector3(0.45, h * 0.8, 0.45), Color("715337"))
		instance_box("leaves", at + Vector3(0, h * 0.8, 0), Vector3(h * 0.60, h * 0.38, h * 0.60), Color("3a663f"))
		instance_box("tops", at + Vector3(0, h * 1.03, 0), Vector3(h * 0.40, h * 0.30, h * 0.40), Color("4f7c46"))
	for i in range(500):
		var side := -1.0 if i % 2 else 1.0
		var at := Vector3(river_x + side * rng.randf_range(6.0, 8.3), surface_y, center.z + rng.randf_range(-1800, 1800))
		instance_box("reeds", at + Vector3(0, 0.7, 0), Vector3(0.15, rng.randf_range(1.0, 1.8), 0.15), Color("82945b"))
	for i in range(55):
		var at := Vector3(center.x + rng.randf_range(-800, 800), surface_y, center.z + rng.randf_range(-800, 800))
		var r := rng.randf_range(20, 50)
		if clearing.grow(r + 18).has_point(Vector2(at.x, at.z)) or absf(at.x - river_x) < r + 15: continue
		add_mound(at, r, rng.randf_range(2, 7))
	for i in range(90):
		var at := Vector3(center.x + rng.randf_range(-260, 260), surface_y, center.z + rng.randf_range(-260, 260))
		if clearing.grow(16).has_point(Vector2(at.x, at.z)) or absf(at.x - river_x) < 16: continue
		instance_box("shrubs", at + Vector3(0, 0.5, 0), Vector3(2.6, 1.0, 2.1), Color("6d874e"))
	for at: Vector3 in [Vector3(clearing.position.x - 28, surface_y, center.z + 10), Vector3(center.x + 12, surface_y, clearing.end.y + 30), Vector3(river_x + 36, surface_y, center.z - 20)]:
		FarmVisuals.hut(self, at, 2.5, Color("b59d76"), Color("818f8a"))
		for i in range(3):
			FarmVisuals.box(self, at + Vector3(6 + i * 3.5, 0.025, 0), Vector3(3, 0.03, 10), Color("84955b") if i % 2 else Color("718e69"))
	finish_batches()

func instance_box(key: String, at: Vector3, scale_value: Vector3, color: Color) -> void:
	if not batches.has(key): batches[key] = {"color": color, "transforms": []}
	batches[key]["transforms"].append(Transform3D(Basis.IDENTITY.scaled(scale_value), at))

func finish_batches() -> void:
	for key: String in batches:
		var mesh := BoxMesh.new()
		mesh.size = Vector3.ONE
		var material := StandardMaterial3D.new()
		material.albedo_color = batches[key]["color"]
		material.roughness = 1
		mesh.material = material
		var multimesh := MultiMesh.new()
		multimesh.transform_format = MultiMesh.TRANSFORM_3D
		multimesh.mesh = mesh
		multimesh.instance_count = batches[key]["transforms"].size()
		for i in range(multimesh.instance_count): multimesh.set_instance_transform(i, batches[key]["transforms"][i])
		var node := MultiMeshInstance3D.new()
		node.name = key.capitalize()
		node.multimesh = multimesh
		add_child(node)

func add_mound(at: Vector3, radius: float, h: float) -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in range(8):
		var a := TAU * i / 8
		var b := TAU * (i + 1) / 8
		for vertex in [Vector3(cos(a) * radius, 0, sin(a) * radius), Vector3(0, h, 0), Vector3(cos(b) * radius, 0, sin(b) * radius)]:
			st.add_vertex(vertex)
	st.generate_normals()
	var node := MeshInstance3D.new()
	node.mesh = st.commit()
	var material := StandardMaterial3D.new()
	material.albedo_color = Color("607c49")
	node.material_override = material
	node.position = at
	add_child(node)
