extends RefCounted
const WOOD := "res://Assets/Models/KayKitResourceBits/"

static func supported(id: String) -> bool: return id in ["wood","oak_wood","well_water"]

static func variant(seed_value: int) -> int:
	var random := RandomNumberGenerator.new()
	random.seed = seed_value
	return random.randi_range(0,1)

static func model(name: String, scale_by: float) -> Node3D:
	var result: Node3D = load(WOOD+name+".gltf").instantiate()
	result.scale = Vector3.ONE*scale_by
	return result

static func bucket(filled: bool = false) -> Node3D:
	var root := Node3D.new()
	root.name = "MetalWaterBucket"
	var mesh: Node3D = preload("res://Assets/Models/KayKitToolsBits/bucket_metal.gltf").instantiate()
	mesh.scale = Vector3.ONE*0.5
	mesh.position.y = -0.56
	root.add_child(mesh)
	if filled:
		var water := MeshInstance3D.new()
		var disk := CylinderMesh.new()
		disk.top_radius = 0.15
		disk.bottom_radius = 0.15
		disk.height = 0.012
		disk.radial_segments = 16
		water.mesh = disk
		var material := StandardMaterial3D.new()
		material.albedo_color = Color("559bb8")
		water.material_override = material
		water.position.y = -0.25
		root.add_child(water)
	root.set_meta("filled",filled)
	return root

static func held(id: String, seed_value: int = 0) -> Node3D:
	var root := Node3D.new()
	root.name = "ResourceBitsHeld"
	root.set_meta("item",id)
	root.set_meta("variant",variant(seed_value) if id == "wood" else 0)
	if id == "wood": root.add_child(model("Wood_Log_A" if variant(seed_value) == 0 else "Wood_Log_B",0.55))
	elif id == "oak_wood": root.add_child(model("Wood_Plank_A",0.65))
	elif id == "well_water": root.add_child(bucket(true))
	return root

static func cargo(id: String, amount: int, seed_value: int) -> Node3D:
	if amount == 1: return held(id,seed_value)
	var root := Node3D.new()
	root.name = "ResourceBitsCargo"
	var mesh := model("Wood_Log_Stack" if id == "wood" else "Wood_Planks_Stack_Small",0.45)
	mesh.position.y = -0.2
	root.add_child(mesh)
	return root

static func stock(id: String, stage: int, amount: int, seed_value: int) -> Node3D:
	var root := Node3D.new()
	root.name = "TimberStock"
	root.set_meta("item",id)
	var mesh: Node3D
	if id == "wood":
		mesh = model(("Wood_Log_A" if variant(seed_value) == 0 else "Wood_Log_B") if amount <= 2 else "Wood_Log_Stack",0.44)
		if amount <= 2: mesh.position.y = 0.13
	else:
		mesh = model("Wood_Planks_Stack_Small" if stage == 1 else "Wood_Planks_Stack_Medium" if stage == 2 else "Wood_Planks_Stack_Large",0.44)
	root.add_child(mesh)
	return root

static func fill_woodshed(root: Node3D, resources: Dictionary, stage: int, ground: float, seed_value: int, other_amount: int = 0) -> void:
	var amounts := {"wood":maxi(0,int(resources.get("wood",0))),"oak_wood":maxi(0,int(resources.get("oak_wood",0)))}
	var kinds: Array[String] = []
	for id: String in amounts:
		if int(amounts[id]) > 0: kinds.append(id)
	# Other timber categories keep a generic stock model rather than disappearing.
	var other := maxi(0,other_amount)
	if other > 0: amounts["other"] = other; kinds.append("other")
	var total := int(amounts.wood)+int(amounts.oak_wood)+other
	var slots := mini(stage*3,total)
	for i in range(slots):
		# Keep each present kind visible, then apportion remaining display slots
		# to actual stock instead of showing equal piles for unequal amounts.
		var id: String = kinds[mini(i,kinds.size()-1)]
		if i >= kinds.size():
			var point := (i-kinds.size()+0.5)*total/maxi(1,slots-kinds.size())
			var accumulated := 0
			for kind: String in kinds:
				accumulated += int(amounts[kind])
				if point < accumulated: id = kind; break
		var node: Node3D
		if id == "other":
			node = MeshInstance3D.new()
			var mesh := BoxMesh.new()
			mesh.size = Vector3(0.7,0.65,1.0)
			var material := StandardMaterial3D.new()
			material.albedo_color = Color("9d7045")
			mesh.material = material
			node.mesh = mesh
			node.set_meta("item","other")
		else: node = stock(id,stage,int(amounts[id]),seed_value+i)
		node.position = Vector3((i%3-1)*0.85,ground+0.05+floori(i/3.0)*0.8,0.7)
		if id == "other": node.position.y += 0.325
		root.add_child(node)
