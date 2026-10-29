extends "res://Scripts/Visuals/village_model_tools.gd"
@export var species := "sheep"
var legs: Array[Node3D] = []
var head: Node3D
var phase := 0.0
var eating_remaining := 0.0
var last_feed := 0
var last_busy := false

func group_since(first: int, at: Vector3) -> Node3D:
	var nodes := get_children().slice(first)
	var pivot := Node3D.new()
	add_child(pivot)
	pivot.position = at
	for node: Node3D in nodes: node.reparent(pivot,true)
	return pivot

func _ready() -> void:
	var sheep := species == "sheep"
	var chicken := species == "chicken"
	if sheep:
		ball(Vector3(0,0.65,0),0.4,"e9e0c7",Vector3(0.9,0.85,1.35))
		for i in range(16):
			var a := i*2.399
			ball(Vector3(sin(a)*0.26,0.67+(i%3)*0.065,cos(a)*0.37),0.14,"eee6d2")
	else:
		ball(Vector3(0,0.5,0),0.3,"eee0bd" if chicken else "6b5142",Vector3(0.85,1.1,1.25))
		for side: float in [-1,1]: ball(Vector3(side*0.26,0.51,0.05),0.2,"d8c49e" if chicken else "84644c",Vector3(0.3,0.8,1.1))
		for i in range(3 if chicken else 9):
			var a := -0.4+i*0.4 if chicken else -1.2+i*0.3
			var feather := ball(Vector3(sin(a)*0.3,0.6+cos(a)*0.3,0.3),0.12,"b49366" if chicken else "a5744a" if i%2 else "77533e",Vector3(0.6,1.8,0.3))
			feather.rotation.z = -a
	var first := get_child_count()
	if sheep:
		ball(Vector3(0,0.8,-0.48),0.17,"5c574a",Vector3(0.8,0.9,1.25))
		for side: float in [-1,1]:
			ball(Vector3(side*0.18,0.83,-0.47),0.08,"817966",Vector3(1.5,0.5,0.6))
			ball(Vector3(side*0.12,0.85,-0.59),0.025,"252b28")
	else:
		ball(Vector3(0,0.78,-0.24),0.12,"eee0bd" if chicken else "779596")
		ball(Vector3(0,0.77,-0.37),0.045,"cc9b43",Vector3(0.9,0.5,1.6))
		ball(Vector3(0,0.7,-0.31),0.045,"b74736",Vector3(0.65,1.7,0.6))
		if chicken: beam(Vector3(0,0.91,-0.24),Vector3(0.055,0.13,0.16),"bb4535")
		for side: float in [-1,1]: ball(Vector3(side*0.105,0.82,-0.28),0.022,"252b28")
	head = group_since(first,Vector3(0,0.7,-0.3))
	for side: float in [-1,1]:
		for z: float in ([-0.28,0.28] if sheep else [0.0]):
			first = get_child_count()
			var x := side*(0.2 if sheep else 0.1)
			rod(Vector3(x,0.06,z),Vector3(x,0.48,z),0.04 if sheep else 0.02,"5c574a" if sheep else "bb9452")
			beam(Vector3(x,0.04,z-0.04),Vector3(0.11,0.08,0.17),"484339" if sheep else "bb9452")
			legs.append(group_since(first,Vector3(x,0.48,z)))

func animate(delta: float, walking: bool) -> void:
	phase += delta
	var farm: Node = get_parent()
	while farm != null and not farm is Building: farm = farm.get_parent()
	if farm is Building and preload("res://Scripts/Multiplayer/valley_livestock.gd").enabled(farm):
		var busy: bool = preload("res://Scripts/Multiplayer/valley_livestock.gd").busy(farm)
		if farm.feed_stock > last_feed or (busy and not last_busy): eating_remaining = 2.5
		last_feed = farm.feed_stock
		last_busy = busy
	eating_remaining = maxf(0.0,eating_remaining-delta)
	if eating_remaining > 0: walking = false
	for i in range(legs.size()): legs[i].rotation.x = sin(phase*9+i*PI)*0.3 if walking else 0.0
	head.rotation.x = 0.0 if walking else -maxf(0.0,sin(phase*1.7))*0.65
	if eating_remaining > 0: head.rotation.x = -0.6+sin(phase*8)*0.08

func _process(delta: float) -> void:
	if species != "chicken": return
	var walking := sin(phase*0.5)>0.0
	animate(delta,walking)
	position.x = float(get_meta("yard_x",0.0))+sin(phase*0.5)*0.2
	rotation.y = PI/2 if cos(phase*0.5)>0 else -PI/2
