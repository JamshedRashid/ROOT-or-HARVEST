extends Building
class_name DrinkingWell

func _ready() -> void:
	if building_data.visual_scene != null:
		add_child(building_data.visual_scene.instantiate())
		return
	# Village masonry well, bamboo supports and a shaded hand pulley.
	var stone := Color("b7aa87")
	for index in range(12):
		var angle := TAU * index / 12.0
		var block := FarmVisuals.box(self, Vector3(cos(angle), 0.5, sin(angle)), Vector3(0.55, 1.0, 0.32), stone)
		block.rotation.y = -angle + PI / 2.0
	var water := MeshInstance3D.new()
	var disk := CylinderMesh.new()
	disk.top_radius = 0.85
	disk.bottom_radius = 0.85
	disk.height = 0.03
	disk.radial_segments = 24
	water.mesh = disk
	var material := StandardMaterial3D.new()
	material.albedo_color = Color("559aa8")
	water.material_override = material
	water.position.y = 0.3
	add_child(water)
	for x: float in [-1.25, 1.25]:
		FarmVisuals.box(self, Vector3(x, 1.35, 0), Vector3(0.18, 2.7, 0.18), Color("8b9957"))
	FarmVisuals.box(self, Vector3(0, 2.6, 0), Vector3(2.9, 0.18, 1.9), Color("8d7252"))
	FarmVisuals.box(self, Vector3(0, 1.9, 0), Vector3(0.04, 1.25, 0.04), Color("baa67d"))
	FarmVisuals.box(self, Vector3(1.3, 0.25, 0.8), Vector3(0.45, 0.5, 0.45), Color("697f88"))
