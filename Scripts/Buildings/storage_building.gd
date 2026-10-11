extends Building
class_name StorageBuilding

var storage_label: Label3D

func _ready() -> void:
	if get_building_type() == "woodshed":
		for x: float in [-1.3, 1.3]:
			for z: float in [-1.1, 1.1]:
				FarmVisuals.box(self, Vector3(x, 0, z), Vector3(0.16, 3, 0.16), Color("80623e"))
		FarmVisuals.box(self, Vector3(0, -0.1, -1.3), Vector3(2.8, 2.7, 0.15), Color("9a784a"))
		var roof := FarmVisuals.box(self, Vector3(0, 1.55, 0), Vector3(3.4, 0.16, 3.3), Color("776c4e"))
		roof.rotation.x = 0.1
		for row: int in range(4):
			for column: int in range(4):
				FarmVisuals.box(self, Vector3(-0.9 + column * 0.6, -1.2 + row * 0.42, 0.1), Vector3(0.43, 0.34, 2.2), Color("ad8052") if (row + column) % 2 else Color("775035"))
	else:
		FarmVisuals.box(self, Vector3.ZERO, Vector3(3, 3, 2.8), Color("e2eadb"))
		FarmVisuals.box(self, Vector3(0, -0.35, 1.44), Vector3(1.25, 2.0, 0.1), Color("548b8b"))
		FarmVisuals.box(self, Vector3(0.48, -0.3, 1.51), Vector3(0.09, 0.3, 0.08), Color("e4dfbd"))
		FarmVisuals.box(self, Vector3(-1.0, 0.55, 1.45), Vector3(0.45, 0.55, 0.1), Color("94c5ca"))
		var roof := FarmVisuals.box(self, Vector3(0, 1.6, 0), Vector3(3.4, 0.16, 3.2), Color("659c99"))
		roof.rotation.x = 0.1
		for x: float in [-1.0, 1.0]:
			FarmVisuals.box(self, Vector3(x, -0.95, 1.7), Vector3(0.5, 0.9, 0.5), Color("b9d0d1"))
			FarmVisuals.box(self, Vector3(x, -0.46, 1.7), Vector3(0.55, 0.08, 0.55), Color("6d8d91"))
	make_storage_label()

func make_storage_label() -> void:
	storage_label = Label3D.new()
	storage_label.visible = false
	storage_label.position.y = 2.5
	storage_label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	storage_label.font_size = 28
	storage_label.pixel_size = 0.009
	add_child(storage_label)
	refresh_storage_label()

func refresh_storage_label() -> void:
	if not is_instance_valid(storage_label): return
	storage_label.text = building_data.display_name + " · %s slots" % building_data.storage_slots
	if not placement_confirmed: storage_label.text += "\nConfirm to open"
	elif not road_access_active(): storage_label.text += "\nNeeds road"
	else: storage_label.text += "\nConnected to village storage"

func _process(_delta: float) -> void:
	refresh_storage_label()
