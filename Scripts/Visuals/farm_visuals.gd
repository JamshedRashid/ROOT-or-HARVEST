extends RefCounted
class_name FarmVisuals

# Share immutable geometry and materials so repeated village parts can batch together.
static var _box_meshes: Dictionary = {}
static var _materials: Dictionary = {}

static func box(parent: Node3D, at: Vector3, size: Vector3, color: Color) -> MeshInstance3D:
	var node := MeshInstance3D.new()
	var key := [size, color]
	var mesh: BoxMesh = _box_meshes.get(key)
	if mesh == null:
		mesh = BoxMesh.new()
		mesh.size = size
		var material: StandardMaterial3D = _materials.get(color)
		if material == null:
			material = StandardMaterial3D.new()
			material.albedo_color = color
			material.roughness = 0.9
			_materials[color] = material
		mesh.material = material
		_box_meshes[key] = mesh
	node.mesh = mesh
	node.position = at
	parent.add_child(node)
	return node

static func hut(parent: Node3D, center: Vector3, width: float, color: Color, roof_color: Color = Color("ab6548")) -> void:
	box(parent, center + Vector3(0, 1.2, 0), Vector3(width, 2.4, 2.9), color)
	box(parent, center + Vector3(0, 0.9, 1.46), Vector3(0.75, 1.8, 0.05), Color("423d31"))
	var window := box(parent, center + Vector3(-width * 0.31, 1.55, 1.48), Vector3(0.55, 0.65, 0.08), Color("325d61"))
	window.add_to_group("night_windows")
	for side: float in [-1.0, 1.0]:
		var roof := box(parent, center + Vector3(0, 2.8, side * 0.8), Vector3(width + 0.5, 0.15, 1.9), roof_color)
		roof.rotation.x = side * 0.42
		for i: int in range(7):
			var rib := box(parent, center + Vector3(-width / 2.0 + i * width / 6.0, 2.9, side * 0.8), Vector3(0.025, 0.035, 1.9), Color("d59465"))
			rib.rotation.x = side * 0.42
	box(parent, center + Vector3(0, 0.15, 1.8), Vector3(1.1, 0.3, 0.6), Color("cfa97b"))
