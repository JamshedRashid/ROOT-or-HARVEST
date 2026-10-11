extends Node3D
class_name VoxelLivestock
var goat: bool = false
var body: Node3D
var head: Node3D
var legs: Array[Node3D] = []
var tail: Node3D
var phase: float = 0.0

func _ready() -> void:
	body = Node3D.new()
	add_child(body)
	var coat := Color("ac9271") if goat else Color("e8e8db")
	FarmVisuals.box(body, Vector3(0, 0.97, 0), Vector3(0.76, 0.64, 1.35), coat)
	if not goat:
		FarmVisuals.box(body, Vector3(0.39, 1.02, -0.17), Vector3(0.035, 0.42, 0.55), Color("423d34"))
		FarmVisuals.box(body, Vector3(-0.39, 1.09, 0.3), Vector3(0.035, 0.32, 0.4), Color("423d34"))
	for x: float in [-0.26, 0.26]:
		for z: float in [-0.45, 0.45]:
			var leg := Node3D.new()
			leg.position = Vector3(x, 0.73, z)
			body.add_child(leg)
			FarmVisuals.box(leg, Vector3(0, -0.28, 0), Vector3(0.15, 0.56, 0.17), coat)
			FarmVisuals.box(leg, Vector3(0, -0.61, 0.03), Vector3(0.19, 0.14, 0.24), Color("403c32"))
			legs.append(leg)
	head = Node3D.new()
	head.position = Vector3(0, 1.18, 0.71)
	body.add_child(head)
	FarmVisuals.box(head, Vector3.ZERO, Vector3(0.47, 0.5, 0.5), coat)
	FarmVisuals.box(head, Vector3(0, -0.15, 0.31), Vector3(0.46, 0.24, 0.2), Color("bc8d80") if not goat else Color("c0b398"))
	for side: float in [-1.0, 1.0]:
		FarmVisuals.box(head, Vector3(side * 0.24, 0.09, 0.18), Vector3(0.035, 0.085, 0.085), Color("262b26"))
		FarmVisuals.box(head, Vector3(side * 0.34, 0.15, 0), Vector3(0.25, 0.09, 0.16), coat)
		var horn := FarmVisuals.box(head, Vector3(side * 0.18, 0.4, -0.08), Vector3(0.09, 0.32 if goat else 0.16, 0.1), Color("d5c7a5"))
		horn.rotation.x = -0.4 if goat else 0.1
	if goat:
		FarmVisuals.box(head, Vector3(0, -0.34, 0.18), Vector3(0.14, 0.2, 0.14), Color("64513e"))
	tail = Node3D.new()
	tail.position = Vector3(0, 1.05, -0.73)
	body.add_child(tail)
	FarmVisuals.box(tail, Vector3(0, -0.2, 0), Vector3(0.06, 0.4, 0.06), coat)
	FarmVisuals.box(tail, Vector3(0, -0.42, 0), Vector3(0.11, 0.15, 0.11), Color("423d34"))
	if goat:
		scale = Vector3.ONE * 0.78

func animate(delta: float, walking: bool, ready: bool) -> void:
	phase += delta * (7.0 if walking else 1.8)
	for i: int in range(legs.size()):
		legs[i].rotation.x = sin(phase + (0.0 if i in [0, 3] else PI)) * 0.42 if walking else 0.0
	body.position.y = absf(sin(phase * 2)) * 0.025 if walking else sin(phase) * 0.012
	head.rotation.x = sin(phase * 0.55) * 0.16 if not walking else 0.0
	tail.rotation.z = sin(phase * 1.4) * 0.35
	if ready:
		head.rotation.y = sin(phase * 0.5) * 0.14
