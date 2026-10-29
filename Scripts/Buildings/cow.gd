extends Building
class_name MilkCow

@export var milk_interval: float = 45.0
var feed_exempt: bool = false
var feed_reserved: bool = false
var milk_progress: float = 0.0
var milk_ready: bool = false
var milk_label: Label3D
var cow_visual: Node3D
var milk_item_id: String = "milk"
var pickup: MeshInstance3D
var production_phase: float = 0.0
var yard_target: Vector3 = Vector3(2, 0, 0)
var wait_remaining: float = 1.0
var previous_feed := 0
var previous_reserved := false
var eating_remaining := 0.0

func _ready() -> void:
	var goat_shed := building_data.building_type == "goat_shed"
	FarmVisuals.hut(self, Vector3(-2, 0, 0), 2.5 if goat_shed else 3.0, Color("a78861") if goat_shed else Color("dcc5a0"), Color("899079") if goat_shed else Color("91583c"))
	for i in range(3):
		FarmVisuals.box(self, Vector3(-3.15, 0.4 + i * 0.27, 1.5), Vector3(0.45, 0.23, 0.42), Color("a8ad69") if goat_shed else Color("d2b35c"))
	if goat_shed and not preload("res://Scripts/Multiplayer/valley_livestock.gd").enabled(self):
		FarmVisuals.box(self, Vector3(2.8, 0.18, 0.7), Vector3(0.8, 0.36, 0.7), Color("929581"))
	FarmVisuals.box(self, Vector3(2, 0.025, 0), Vector3(3.8, 0.05, 3.6), Color("8d9961"))
	for x: float in [0.2, 3.8]:
		for z: float in [-1.8, 0.0, 1.8]:
			FarmVisuals.box(self, Vector3(x, 0.55, z), Vector3(0.1, 1.1, 0.1), Color("b4945e"))
		for y: float in [0.4, 0.8]:
			FarmVisuals.box(self, Vector3(x, y, 0), Vector3(0.08, 0.08, 3.6), Color("b4945e"))
	for z: float in [-1.8, 1.8]:
		for y: float in [0.4, 0.8]:
			FarmVisuals.box(self, Vector3(2, y, z), Vector3(3.6, 0.08, 0.08), Color("b4945e"))
	cow_visual = VoxelLivestock.new()
	cow_visual.goat = building_data.building_type == "goat_shed"
	if cow_visual.goat:
		milk_item_id = "goat_milk"
		milk_interval = 50.0
	add_child(cow_visual)
	cow_visual.position = Vector3(2, 0, 0)
	# Fixed collection marker by the left shed wall, outside the yard.
	pickup = FarmVisuals.box(self, Vector3(-2, 0.2, 1.65), Vector3(0.7, 0.4, 0.45), Color("eee8d8"))
	milk_label = Label3D.new()
	milk_label.visible = false
	milk_label.position = Vector3(-2, 3.8, 1.5)
	milk_label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	milk_label.pixel_size = 0.01
	milk_label.font_size = 34
	add_child(milk_label)
	add_child(LivestockWaterMarker.new())

func _process(delta: float) -> void:
	if preload("res://Scripts/Multiplayer/valley_livestock.gd").enabled(self):
		if is_operational(): update_animal_motion(delta)
		preload("res://Scripts/Multiplayer/valley_livestock.gd").tick(self,delta)
		return
	if not is_operational():
		milk_label.text = "Confirm to start"
		return
	# Living animals keep moving even while production waits for feed or water.
	update_animal_motion(delta)
	if not road_access_active():
		milk_label.text = "Needs road"
		return
	if not milk_ready and not LivestockWater.supplied(self):
		milk_label.text = LivestockWater.status(self)
		return
	if not milk_ready and not feed_exempt and not feed_reserved:
		var save: Node = get_parent().get_node("SaveManager")
		if save.loading or not get_parent().get_node("BuildingPlacement").session_buildings.is_empty(): return
		if feed_stock < 1:
			milk_label.text = "Waiting for animal feed"
			return
		feed_stock -= 1
		feed_reserved = true
		if not save.save_game():
			feed_stock += 1
			feed_reserved = false
		return
	if not milk_ready:
		milk_progress = minf(milk_progress + environmental_delta(delta), milk_interval)
		milk_ready = milk_progress >= milk_interval
		if milk_ready: LivestockWater.consume(self)
	milk_label.text = "MILK READY • pickup" if milk_ready else "Milk in %ss" % ceili(milk_interval - milk_progress)
	milk_label.modulate = Color("fbe4a1") if milk_ready else Color.WHITE

func update_animal_motion(delta: float) -> void:
	if preload("res://Scripts/Multiplayer/valley_livestock.gd").enabled(self) and (feed_stock > previous_feed or (feed_reserved and not previous_reserved)):
		eating_remaining = 2.5
		wait_remaining = maxf(wait_remaining,2.5)
	previous_feed = feed_stock
	previous_reserved = feed_reserved
	eating_remaining = maxf(0.0,eating_remaining-delta)
	production_phase += delta
	pickup.position.y = 0.2 + (sin(production_phase * 3.0) * 0.05 if milk_ready else 0.0)
	var walking := false
	if wait_remaining > 0.0:
		wait_remaining -= delta
	else:
		var direction := yard_target - cow_visual.position
		direction.y = 0.0
		if direction.length() < 0.08:
			wait_remaining = randf_range(1.5, 3.5)
			yard_target = Vector3(randf_range(1.5, 2.5), 0, randf_range(-0.25, 0.25)) if preload("res://Scripts/Multiplayer/valley_livestock.gd").enabled(self) else Vector3(randf_range(1.3, 2.7), 0, randf_range(-0.4, 0.4))
		else:
			walking = true
			cow_visual.position = cow_visual.position.move_toward(yard_target, delta * 0.6)
			cow_visual.rotation.y = lerp_angle(cow_visual.rotation.y, atan2(direction.x, direction.z), minf(1.0, delta * 5.0))
	cow_visual.animate(delta, walking, milk_ready)
	if preload("res://Scripts/Multiplayer/valley_livestock.gd").enabled(self) and not walking: cow_visual.head.rotation.x = maxf(0.0,sin(production_phase))*0.65
	if eating_remaining > 0: cow_visual.head.rotation.x = 0.55+sin(production_phase*8)*0.08

func try_collect_milk() -> bool:
	if not is_operational() or not road_access_active() or not milk_ready:
		return false
	milk_ready = false
	feed_exempt = false
	feed_reserved = false
	milk_progress = 0.0
	livestock_suppliers.clear()
	return true
