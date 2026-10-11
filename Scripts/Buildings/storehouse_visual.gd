extends StorageBuilding

func _ready() -> void:
	for child in get_children():
		remove_child(child)
		child.queue_free()
	# Root follows the existing centered 3-unit building placement convention.
	FarmVisuals.box(self, Vector3.ZERO, Vector3(3.0, 3.0, 2.8), Color("ad8064"))
	for y in range(9):
		FarmVisuals.box(self, Vector3(0, -1.3 + y * 0.32, 1.42), Vector3(3, 0.025, 0.02), Color("795b47"))
	FarmVisuals.box(self, Vector3(0, -0.5, 1.46), Vector3(1.5, 1.9, 0.08), Color("4c6a68"))
	for x: float in [-1, 1]:
		FarmVisuals.box(self, Vector3(x, 0.7, 1.46), Vector3(0.5, 0.5, 0.09), Color("c2d1cd"))
	var roof := FarmVisuals.box(self, Vector3(0, 1.6, 0), Vector3(3.5, 0.14, 3.3), Color("516c72"))
	roof.rotation.x = 0.10
	for i in range(7):
		FarmVisuals.box(self, Vector3(-1.5 + i * 0.5, 1.71, 0), Vector3(0.025, 0.035, 3.3), Color("7e9899"))
	for x: float in [-1.1, 1.1]:
		FarmVisuals.box(self, Vector3(x, -1.1, 1.65), Vector3(0.5, 0.8, 0.5), Color("b69354"))
	make_storage_label()
