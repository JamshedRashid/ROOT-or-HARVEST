extends Building
class_name FarmerHome

var worker: Node3D
var restored_worker: Dictionary = {}
var home_label: Label3D

func _ready() -> void:
	var role: String = building_data.worker_role
	if get_building_type() == "farmer_home":
		var cottage := Node3D.new()
		cottage.set_meta("preserve_model_proportions", true)
		add_child(cottage)
		preload("res://Scripts/Visuals/modular_village_buildings.gd").cottage(cottage, Vector3.ZERO, 3.0, 2.9, 2.25)
	elif building_data.visual_scene != null:
		add_child(building_data.visual_scene.instantiate())
	else:
		FarmVisuals.hut(self, Vector3.ZERO, 2.5 if role == "woodcutter" else 3.0, Color("a47b4f") if role == "woodcutter" else Color("eee3c5") if role == "dairy" else Color("ded1a8"), Color("51716a") if role == "woodcutter" else Color("798fa0") if role == "dairy" else Color("ab6548"))
		if role == "woodcutter":
			for y in range(7):
				FarmVisuals.box(self, Vector3(0, 0.2 + y * 0.32, 1.47), Vector3(2.5, 0.025, 0.035), Color("6e5034"))
			for i in range(4):
				FarmVisuals.box(self, Vector3(-1.4, 0.2 + (i / 2) * 0.28, 0.1 + (i % 2) * 0.38), Vector3(0.35, 0.25, 1.6), Color("805732"))
			FarmVisuals.box(self, Vector3(0.9, 0.55, 1.62), Vector3(0.07, 0.95, 0.07), Color("614a30"))
			FarmVisuals.box(self, Vector3(1.05, 0.95, 1.62), Vector3(0.32, 0.2, 0.1), Color("a1b5b8"))
		elif role == "fisherman":
			# Bamboo drying frame, woven net, and a raised fish-sorting bench.
			for x: float in [-1.3, 1.3]:
				FarmVisuals.box(self, Vector3(x, 1.35, 1.65), Vector3(0.09, 2.7, 0.09), Color("947047"))
			FarmVisuals.box(self, Vector3(0, 2.6, 1.65), Vector3(2.7, 0.09, 0.09), Color("b59d60"))
			for i: int in range(12):
				FarmVisuals.box(self, Vector3(-1.1 + i * 0.2, 1.6, 1.68), Vector3(0.025, 1.65, 0.025), Color("94b1a9"))
			for i: int in range(8):
				FarmVisuals.box(self, Vector3(0, 0.8 + i * 0.22, 1.68), Vector3(2.2, 0.025, 0.025), Color("94b1a9"))
			FarmVisuals.box(self, Vector3(-1.1, 0.6, -0.15), Vector3(0.6, 0.15, 1.8), Color("527d86"))
		elif role == "dairy":
			for x: float in [-1.1, 1.1]:
				FarmVisuals.box(self, Vector3(x, 0.4, 1.65), Vector3(0.45, 0.8, 0.45), Color("c9d8d8"))
				FarmVisuals.box(self, Vector3(x, 0.82, 1.65), Vector3(0.5, 0.08, 0.5), Color("718986"))
			FarmVisuals.box(self, Vector3(0.7, 2.3, 1.55), Vector3(1.15, 0.35, 0.08), Color("4a7878"))
		else:
			for x: float in [-1.0, 1.0]:
				FarmVisuals.box(self, Vector3(x, 0.25, 1.7), Vector3(0.6, 0.5, 0.5), Color("c3a566"))
	home_label = Label3D.new()
	home_label.visible = false
	home_label.text = building_data.display_name
	home_label.position.y = 4.0
	home_label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	home_label.pixel_size = 0.01
	home_label.font_size = 34
	add_child(home_label)

func door_cell() -> Vector2i:
	# Worker homes can occupy multiple tiles; the doorway must clear the footprint.
	return local_cell(Vector2i(0, building_data.footprint.y))

func _process(_delta: float) -> void:
	if is_operational() and road_access_active() and not is_instance_valid(worker):
		spawn_worker()

func spawn_worker() -> void:
	# Preserve legacy in-flight deliveries; new personal villages use real players.
	var save: Node = get_parent().get_node_or_null("SaveManager")
	if save != null and save.world_kind == "friends_valley" and ValleyPersonalRules.enabled(get_parent()) and restored_worker.get("state", "RESTING") == "RESTING" and restored_worker.get("cargo", {}).is_empty(): return
	if not is_inside_tree() or is_queued_for_deletion() or not is_operational():
		return
	worker = Node3D.new()
	worker.set_script(load("res://Scripts/Characters/farmer.gd"))
	worker.home = self
	worker.role = building_data.worker_role
	get_parent().add_child(worker)
	if building_data.worker_move_speed>0: worker.move_speed=building_data.worker_move_speed
	var work: FarmWork = get_parent().get_node("FarmWork")
	worker.global_position = work.world(door_cell())
	if restored_worker.has("position"):
		var saved: Array = restored_worker["position"]
		if saved.size() == 2:
			var location := Vector3(float(saved[0]), work.height(), float(saved[1]))
			if work.walkable(work.grid.world_to_grid(location)):
				worker.global_position = location
	worker.restore(restored_worker)
	restored_worker.clear()

func worker_save() -> Dictionary:
	if not is_instance_valid(worker):
		return restored_worker.duplicate(true)
	return worker.save_state()

func _exit_tree() -> void:
	if is_instance_valid(worker):
		worker.release_job()
		worker.queue_free()
