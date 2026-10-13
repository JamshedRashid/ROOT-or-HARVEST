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
		# Storehouse: green walls, red trim, pale corrugated tin, open goods bay.
		FarmVisuals.box(self, Vector3(0, -1.45, 0), Vector3(3.2, 0.15, 3.1), Color("b7ab7c"))
		FarmVisuals.box(self, Vector3(0, 0, -1.25), Vector3(3, 2.8, 0.2), Color("176b4b"))
		for x: float in [-1.4, 1.4]:
			FarmVisuals.box(self, Vector3(x, 0, 0), Vector3(0.2, 2.8, 2.8), Color("176b4b"))
			FarmVisuals.box(self, Vector3(x, 0, 1.45), Vector3(0.18, 2.9, 0.15), Color("c64842"))
		FarmVisuals.box(self, Vector3(0, 1.2, 1.4), Vector3(2.9, 0.4, 0.15), Color("176b4b"))
		FarmVisuals.box(self, Vector3(0, 1.5, 0), Vector3(3.3, 0.16, 3.2), Color("ece5cd"))
		for x: float in [-1.2, -0.6, 0, 0.6, 1.2]:
			FarmVisuals.box(self, Vector3(x, 1.62, 0), Vector3(0.09, 0.07, 3.2), Color("a8b6a8"))
		for at: Vector3 in [Vector3(-0.7, -0.9, -0.3), Vector3(0.3, -0.9, -0.7), Vector3(-0.6, -0.15, -0.5)]:
			FarmVisuals.box(self, at, Vector3(0.7, 0.7, 0.7), Color("b2935b"))
		FarmVisuals.box(self, Vector3(0, -1.5, 1.7), Vector3(1.8, 0.12, 0.6), Color("aaa999"))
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
	if storage_label.visible: refresh_storage_label()
