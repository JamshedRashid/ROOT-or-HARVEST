extends Building
class_name StorageBuilding

var storage_label: Label3D

func _ready() -> void:
	if get_building_type() == "woodshed":
		var model: Node3D = preload("res://Assets/Models/BraintideShed/Shed001.fbx").instantiate()
		model.set_meta("preserve_model_proportions", true)
		add_child(model)
		var bounds := AABB()
		for mesh: MeshInstance3D in model.find_children("*", "MeshInstance3D", true, false):
			var box := (global_transform.affine_inverse() * mesh.global_transform) * mesh.get_aabb()
			bounds = box if bounds.size == Vector3.ZERO else bounds.merge(box)
			var material := StandardMaterial3D.new()
			material.albedo_texture = preload("res://Assets/Models/BraintideShed/Palette.png")
			material.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
			mesh.material_override = material
		if bounds.size.length_squared() > 0:
			var factor := minf(2.9 / maxf(bounds.size.x, bounds.size.z), 2.35 / bounds.size.y)
			model.scale *= factor
			model.position = Vector3(-bounds.get_center().x * factor, -1.5 - bounds.position.y * factor, -bounds.get_center().z * factor)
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
	storage_label.text = building_data.display_name + " Â· %s slots" % building_data.storage_slots
	if not placement_confirmed: storage_label.text += "\nConfirm to open"
	elif not road_access_active(): storage_label.text += "\nNeeds road"
	else: storage_label.text += "\nConnected to village storage"

func _process(_delta: float) -> void:
	if storage_label.visible: refresh_storage_label()
