extends Building

const PERIOD := 10.0
var wheel: Node3D
var gauge: Label3D
var axle: MeshInstance3D
var elapsed := 0.0
var wheel_angle := 0.0
var replica := false

func _ready() -> void:
	var base := -1.5
	var kit = preload("res://Scripts/Visuals/modular_village_buildings.gd")
	var house := Node3D.new()
	house.set_meta("preserve_model_proportions", true)
	add_child(house)
	kit.watermill(house, base)
	axle = FarmVisuals.box(self, Vector3.ZERO, Vector3(1.90, 0.24, 0.24), Color("64432e"))
	wheel = Node3D.new()
	add_child(wheel)
	kit.part(wheel, "Waterwheel_1", Vector3(0, -1.47, 0), Vector3(0.95, 2.94, 2.94))
	gauge = Label3D.new()
	gauge.position.y = base + 4.9
	gauge.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	gauge.font_size = 38
	gauge.pixel_size = 0.012
	add_child(gauge)

func refresh_visual(delta: float) -> void:
	var terrain: Node3D = get_parent().get_node("WorldAtmosphere").terrain
	wheel.global_position = Vector3(terrain.ocean_x - 10.12, terrain.base_y + 0.75, global_position.z)
	axle.global_position = wheel.global_position - Vector3(0.86, 0, 0)
	axle.global_rotation = Vector3.ZERO
	wheel_angle = fposmod(wheel_angle + delta * 0.75, TAU)
	wheel.global_rotation = Vector3(wheel_angle, 0, 0)
	var inventory: Node = get_parent().get_node("Inventory")
	gauge.text = "Energy  %s\n%s%s" % [inventory.get_resource_amount("energy"), "■".repeat(floori(elapsed)), "□".repeat(10 - floori(elapsed))]

func _process(delta: float) -> void:
	if not is_operational(): return
	if replica:
		refresh_visual(delta)
		return
	elapsed += delta
	if elapsed >= PERIOD:
		elapsed -= PERIOD
		var inventory: Node = get_parent().get_node("Inventory")
		inventory.add_resource("energy", 1)
	refresh_visual(delta)
