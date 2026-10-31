extends SceneTree
const BASE := "res://"
var cache: Dictionary = {}
var serial := 0

func _initialize() -> void: run.call_deferred()

func part(parent: Node3D, model: String, at: Vector3, yaw: float = 0.0, size: Vector3 = Vector3.ONE) -> Node3D:
	var path := BASE + "Kit/" + model + ".gltf"
	if not cache.has(path): cache[path] = load(path)
	assert(cache[path] is PackedScene, "Missing kit piece: " + path)
	var node: Node3D = cache[path].instantiate()
	serial += 1
	node.name = model + "_" + str(serial)
	parent.add_child(node)
	node.position = at
	node.rotation.y = yaw
	node.scale = size
	return node

func box(parent: Node3D, at: Vector3, size: Vector3, color: Color, title: String) -> void:
	var node := MeshInstance3D.new()
	node.name = title
	var mesh := BoxMesh.new()
	mesh.size = size
	var material := StandardMaterial3D.new()
	material.albedo_color = color
	material.roughness = 0.95
	mesh.material = material
	node.mesh = mesh
	node.position = at
	parent.add_child(node)

func wall(parent: Node3D, at: Vector3, yaw: float, style: String, opening: String) -> void:
	var group := Node3D.new()
	parent.add_child(group)
	group.position = at
	group.rotation.y = yaw
	var model := "Wall_" + style + "_Straight"
	if opening == "door": model = "Wall_" + style + "_Door_Round"
	elif opening == "window": model = "Wall_" + style + "_Window_Wide_Round"
	part(group, model, Vector3.ZERO)
	if opening == "window": part(group,"Window_Wide_Round1",Vector3.ZERO)
	elif opening == "door":
		part(group,"DoorFrame_Round_WoodDark",Vector3.ZERO)
		part(group,"Door_2_Round",Vector3(-0.54,0,0))

func house(parent: Node3D, at: Vector3, width: int, depth: int, levels: int, stone: bool = false) -> Node3D:
	var group := Node3D.new()
	group.name = "House"
	parent.add_child(group)
	group.position = at
	for level in range(levels):
		var style := "UnevenBrick" if stone and level == 0 else "Plaster"
		for side in [-1,1]:
			for i in range(width / 2):
				var x := -width * 0.5 + 1 + i * 2
				var opening := "window" if i % 2 == 0 else ""
				if side == 1 and level == 0 and i == int(width / 4): opening = "door"
				wall(group,Vector3(x,level*3,side*depth*0.5),PI if side == 1 else 0.0,style,opening)
			for i in range(depth / 2):
				wall(group,Vector3(side*width*0.5,level*3,-depth*0.5+1+i*2),PI*0.5 if side == -1 else -PI*0.5,style,"window" if i % 2 == 0 else "")
		for x in [-width*0.5,width*0.5]:
			for z in [-depth*0.5,depth*0.5]: part(group,"Corner_Exterior_Wood",Vector3(x,level*3,z))
		for x in range(width/2):
			for z in range(depth/2): part(group,"Floor_WoodDark",Vector3(-width*0.5+1+x*2,level*3,-depth*0.5+1+z*2))
	var roof := "Roof_RoundTiles_%sx%s" % [width,depth]
	part(group,roof,Vector3(0,levels*3,0))
	for side in [-1,1]: part(group,"Roof_Front_Brick"+str(width),Vector3(0,levels*3,side*depth*0.5),PI if side == 1 else 0.0)
	return group

func custom_building(data: Dictionary) -> Node3D:
	var root_node := Node3D.new()
	root_node.name = str(data.id).to_pascal_case()
	var w := int(data.width)
	var d := int(data.depth)
	var levels := int(data.levels)
	var feature := str(data.feature)
	house(root_node,Vector3.ZERO,w,d,levels,true)
	part(root_node,"Prop_Chimney",Vector3(w*0.28,levels*3+0.8,-d*0.22),0,Vector3(0.7,0.9,0.7))
	part(root_node,"Prop_Vine1",Vector3(-w*0.36,2.8,d*0.5+0.14),PI)
	if feature == "wing":
		house(root_node,Vector3(w*0.5+2,0,1),4,4,1,true)
	elif feature == "tower":
		var tower := house(root_node,Vector3(-w*0.5-2,0,-1),4,4,3,true)
		# Replace the tower's ordinary roof with the kit's tall turret cap.
		for child: Node in tower.get_children():
			if str(child.name).begins_with("Roof_"): tower.remove_child(child); child.free()
		part(tower,"Roof_Tower_RoundTiles",Vector3(0,9,0),0,Vector3(1,0.55,1))
	elif feature in ["porch","canopy","loading","market"]:
		var side := feature == "canopy"
		var x := w*0.5+1.8 if side else 0.0
		var z := 0.0 if side else d*0.5+1.6
		var cover := part(root_node,"Roof_RoundTiles_4x4",Vector3(x,2.4,z),0,Vector3(0.75,0.5,0.6))
		cover.name = "CoveredPorch"
		for dx in [-1.3,1.3]:
			for dz in [-1.0,1.0]: part(root_node,"Corner_Exterior_Wood",Vector3(x+dx,0,z+dz),0,Vector3(0.7,0.84,0.7))
	elif feature == "balcony":
		for i in range(w/2):
			part(root_node,"Floor_WoodDark",Vector3(-w*0.5+1+i*2,3,d*0.5+1))
			part(root_node,"Balcony_Cross_Straight",Vector3(-w*0.5+1+i*2,3,d*0.5+1))
		for side in [-1,1]: part(root_node,"Balcony_Cross_Straight",Vector3(side*(w*0.5-1),3,d*0.5+1),side*PI*0.5)
	elif feature == "kiln":
		house(root_node,Vector3(w*0.5+2,0,-1),4,4,1,true)
		part(root_node,"Prop_Chimney2",Vector3(w*0.5+2,3.4,-1))
	var crate_count := 5 if feature in ["loading","canopy","market"] else 2
	for i in range(crate_count): part(root_node,"Prop_Crate",Vector3(w*0.5+0.8+(i%2)*1.1,(i/2)*0.75,d*0.5-1-(i%2)*0.4),i*0.4,Vector3.ONE*0.75)
	if feature in ["loading","tower"]: part(root_node,"Prop_Wagon",Vector3(-w*0.5-1,0,d*0.5+1),PI*0.5,Vector3.ONE*0.8)
	for i in range(w/2): part(root_node,"Floor_UnevenBrick",Vector3(-w*0.5+1+i*2,-0.02,d*0.5+1))
	return root_node

func mark_owned(node: Node, owner_root: Node) -> void:
	for child: Node in node.get_children():
		child.owner = owner_root
		if child.scene_file_path.is_empty(): mark_owned(child,owner_root)

func run() -> void:
	var entries: Array = JSON.parse_string(FileAccess.get_file_as_string(BASE+"collection.json"))
	DirAccess.make_dir_recursive_absolute(BASE+"Buildings")
	for data: Dictionary in entries:
		var model: Node3D
		if data.has("asset"):
			model = Node3D.new()
			model.name = str(data.id).to_pascal_case()
			var instance: Node3D = load(BASE+"KayKit/"+str(data.asset)).instantiate()
			model.add_child(instance)
		else: model = custom_building(data)
		model.set_meta("preview_only",true)
		model.set_meta("proposed_building_type",data.purpose)
		model.set_meta("purpose",data.description)
		model.set_meta("source_pack",data.pack)
		mark_owned(model,model)
		var scene := PackedScene.new()
		assert(scene.pack(model) == OK)
		assert(ResourceSaver.save(scene,BASE+str(data.scene)) == OK)
		print("BUILT ",data.number," ",data.title)
		model.free()
	print("BUILD COLLECTION: ",entries.size()," scenes saved; no catalog or gameplay references changed.")
	quit()
