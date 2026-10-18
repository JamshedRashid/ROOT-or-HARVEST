extends Building
class_name WoodTree
var growth_progress: float = 1.0
var regrowth_time: float = 75.0
var wood_yield: int = 4
var canopy: Node3D
var cut_phase: float = 0.0
var visual_size: float = 1.0

func _ready() -> void:
	canopy = Node3D.new()
	add_child(canopy)
	match building_data.building_type:
		"bamboo":
			regrowth_time = 45.0
			wood_yield = 2
			for i: int in range(5):
				var x: float = (i - 2) * 0.28
				FarmVisuals.box(canopy, Vector3(x, 1.3, 0), Vector3(0.11, 2.6, 0.11), Color("667b3c"))
				for y: float in [0.7, 1.2, 1.7, 2.2]:
					FarmVisuals.box(canopy, Vector3(x, y, 0), Vector3(0.15, 0.05, 0.15), Color("a7b366"))
				FarmVisuals.box(canopy, Vector3(x, 2.1, 0), Vector3(0.7, 0.15, 0.6), Color("4c7743"))
		"rain_tree":
			regrowth_time = 90.0
			wood_yield = 5
			FarmVisuals.box(canopy, Vector3(0, 1.1, 0), Vector3(0.4, 2.2, 0.4), Color("80603f"))
			FarmVisuals.box(canopy, Vector3(0, 2.5, 0), Vector3(3.0, 0.65, 2.7), Color("3b694b"))
			FarmVisuals.box(canopy, Vector3(0.4, 2.9, 0), Vector3(2.0, 0.4, 1.8), Color("547b4c"))
		_:
			FarmVisuals.box(canopy, Vector3(0, 1.0, 0), Vector3(0.35, 2.0, 0.35), Color("856242"))
			for at: Vector3 in [Vector3(0, 2.2, 0), Vector3(-0.7, 1.8, 0.2), Vector3(0.7, 1.9, -0.1)]:
				FarmVisuals.box(canopy, at, Vector3(1.35, 1.0, 1.2), Color("527747"))
			for at: Vector3 in [Vector3(-0.5, 1.7, 0.8), Vector3(0.6, 2.0, 0.65)]:
				FarmVisuals.box(canopy, at, Vector3(0.15, 0.2, 0.15), Color("c5a450"))
	FarmVisuals.box(self, Vector3(0, 0.13, 0), Vector3(0.5, 0.26, 0.5), Color("8a6a45"))
	update_visual()

func _process(delta: float) -> void:
	if not placement_confirmed or growth_progress >= 1.0:
		return
	growth_progress = minf(1.0, growth_progress + environmental_delta(delta) / regrowth_time)
	update_visual()

func update_visual() -> void:
	canopy.scale = Vector3(1.0, 3.0 + fposmod(grid_position.x * 0.17 + grid_position.y * 0.13, 0.6), 1.0) * maxf(0.1, growth_progress) * visual_size
	set_meta("visual_height", 10.0 * visual_size)
	canopy.rotation.z = sin(cut_phase * TAU * 4.0) * 0.05

func ready_for_wood() -> bool:
	return placement_confirmed and growth_progress >= 1.0

func try_chop() -> int:
	if not ready_for_wood():
		return 0
	growth_progress = 0.0
	cut_phase = 0.0
	update_visual()
	return wood_yield

func show_cut_progress(progress: float) -> void:
	cut_phase = progress
	update_visual()

func reset_cut_visual() -> void:
	cut_phase = 0.0
	update_visual()

func harvest_goods() -> Dictionary:
	var goods := {"wood": wood_yield}
	return goods
