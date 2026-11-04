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
	FarmVisuals.box(self, Vector3(0, base + 0.25, 0), Vector3(3.4, 0.5, 3.3), Color("8d9090"))
	FarmVisuals.box(self, Vector3(0, base + 1.55, 0), Vector3(3.0, 2.4, 2.9), Color("e4d7ba"))
	for x in [-1.46, 1.46]:
		for z in [-1.43, 1.43]:
			FarmVisuals.box(self, Vector3(x, base + 1.55, z), Vector3(0.15, 2.5, 0.15), Color("65412c"))
	FarmVisuals.box(self, Vector3(0, base + 1.2, 1.48), Vector3(0.8, 1.55, 0.12), Color("755036"))
	for side in [-1, 1]:
		var roof := FarmVisuals.box(self, Vector3(side * 0.85, base + 3.08, 0), Vector3(2.02, 0.18, 3.48), Color("77543b"))
		roof.rotation.z = -side * 0.43
	axle = FarmVisuals.box(self, Vector3.ZERO, Vector3(4.0, 0.24, 0.24), Color("64432e"))
	wheel = Node3D.new()
	add_child(wheel)
	for index in range(12):
		var angle := index * TAU / 12.0
		var direction := Vector3(0, cos(angle), sin(angle))
		var plank := FarmVisuals.box(wheel, direction * 1.27, Vector3(0.78, 0.22, 0.66), Color("95633f"))
		plank.rotation.x = angle
		if index % 2 == 0:
			var spoke := FarmVisuals.box(wheel, direction * 0.63, Vector3(0.22, 1.28, 0.14), Color("64432e"))
			spoke.rotation.x = angle
	gauge = Label3D.new()
	gauge.position.y = base + 4.1
	gauge.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	gauge.font_size = 38
	gauge.pixel_size = 0.012
	add_child(gauge)
	refresh_visual(0.0)

func refresh_visual(delta: float) -> void:
	var terrain: Node3D = get_parent().get_node("WorldAtmosphere").terrain
	wheel.global_position = Vector3(terrain.ocean_x - 9.0, terrain.base_y + 0.75, global_position.z)
	axle.global_position = wheel.global_position - Vector3(1.95, 0, 0)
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
