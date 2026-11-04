extends RefCounted

static func height_for(data: BuildingData) -> float:
	if data == null or data is CropData or data.is_road or data.building_type in ["crop","pond","cow","goat","chicken"]: return 0.0
	if data.building_scene == null: return 0.0
	return 7.5 if data.building_type in ["windmill","silo"] else 5.6

static func resize(building: Building) -> void:
	if preload("res://Scripts/Multiplayer/valley_livestock.gd").enabled(building):
		building.set_meta("visual_height",4.0)
		return
	if building is Crop and building.crop_data != null and building.crop_data.visual_profile != null and building.crop_data.visual_profile.ground_rooted:
		var ground: float = building.get_parent().get_node("FarmWork").height()
		for stage: Node3D in [building.stage_1, building.stage_2, building.stage_3, building.stage_4]:
			stage.position.y = ground - building.global_position.y
	if building is WoodTree and is_instance_valid(building.canopy):
		building.canopy.position.y = building.get_parent().get_node("FarmWork").height() - building.global_position.y
	if building.has_meta("world_scaled") or not building.construction.is_empty() or building is Crop or building is WoodTree or building is FishingPond or building is MilkCow: return
	building.set_meta("world_scaled",true)
	var target=height_for(building.building_data)
	if target<=0: return
	var visuals: Array[Node3D]=[]
	for child: Node in building.get_children():
		if child is Node3D and not child is Label3D and not child is CollisionObject3D and child!=building.construction_visual and child.name!="VisibleStock" and not child is VoxelFarmer: visuals.append(child)
	var bounds=AABB()
	var found=false
	for visual: Node3D in visuals:
		var meshes: Array[Node]=visual.find_children("*","MeshInstance3D",true,false)
		if visual is MeshInstance3D: meshes.append(visual)
		for node: MeshInstance3D in meshes:
			if node.mesh==null: continue
			var box: AABB=(building.global_transform.affine_inverse()*node.global_transform)*node.get_aabb()
			bounds=box if not found else bounds.merge(box)
			found=true
	if not found or bounds.size.y<1.0: return
	var grid: GridManager=building.get_parent().get_node("GridManager")
	var factor=Vector3(minf(1.2,building.base_footprint.x*grid.cell_size*0.92/maxf(0.1,bounds.size.x)),maxf(1.0,target/bounds.size.y),minf(1.2,building.base_footprint.y*grid.cell_size*0.92/maxf(0.1,bounds.size.z)))
	# Selected authored models are already fitted to their saved grid footprint.
	# Preserve their scale; the wrapper below still grounds them on the terrain.
	for visual: Node3D in visuals:
		if bool(visual.get_meta("preserve_model_proportions",false)):
			factor = Vector3.ONE
			break
	var wrapper=Node3D.new()
	wrapper.name="WorldScaleVisual"
	building.add_child(wrapper)
	for visual: Node3D in visuals: visual.reparent(wrapper,false)
	wrapper.scale=factor
	wrapper.position.y=building.get_parent().get_node("FarmWork").height()-building.global_position.y-bounds.position.y*factor.y
	building.set_meta("visual_height",bounds.size.y*factor.y)

static func storage_stage(building: StorageBuilding) -> int:
	var inventory: Node=building.get_parent().get_node("Inventory")
	var kind: String=building.building_data.storage_category
	if kind.is_empty(): return 0
	var used: int=inventory.storage_used(kind)
	return 0 if used<=0 else clampi(ceili(float(used)/maxi(1,inventory.storage_capacity(kind))*4),1,4)

static func storage(building: StorageBuilding) -> void:
	var stage=storage_stage(building)
	var existing=building.get_node_or_null("VisibleStock")
	if building.get_building_type() == "woodshed":
		if existing != null:
			building.remove_child(existing)
			existing.queue_free()
		building.set_meta("fill_stage", stage)
		return
	if existing!=null: existing.visible=building.is_operational()
	var inventory: Node = building.get_parent().get_node("Inventory")
	var signature := str(stage)
	if building.building_data.storage_category == "wood": signature += str(inventory.resources)
	if str(building.get_meta("fill_signature","")) == signature: return
	building.set_meta("fill_signature",signature)
	building.set_meta("fill_stage",stage)
	var old=building.get_node_or_null("VisibleStock")
	if old!=null: building.remove_child(old); old.queue_free()
	var root=Node3D.new()
	root.name="VisibleStock"
	building.add_child(root)
	var y: float=building.get_parent().get_node("FarmWork").height()-building.global_position.y
	var kind: String=building.building_data.storage_category
	if kind=="crops":
		# Exterior grain sight-glass: visible without entering the opaque silo.
		FarmVisuals.box(root,Vector3(0,y+2.3,1.25),Vector3(0.7,4.4,0.12),Color("353e3e"))
		if stage>0: FarmVisuals.box(root,Vector3(0,y+stage*0.52,1.34),Vector3(0.55,stage*1.04,0.14),Color("dcb76b"))
	elif kind == "wood":
		var other_amount := 0
		for id: String in inventory.resources:
			if id not in ["wood","oak_wood"] and inventory.storage_kind(id) == "wood": other_amount += maxi(0,int(inventory.resources[id]))
		preload("res://Scripts/Characters/resource_bits_visuals.gd").fill_woodshed(root,inventory.resources,stage,y,building.grid_position.x*997+building.grid_position.y,other_amount)
	else:
		for row in range(stage):
			for column in range(3):
				var at=Vector3((column-1)*0.85,y+0.48+row*0.95,0.7)
				FarmVisuals.box(root,at,Vector3(0.72,0.83,1.65 if kind=="wood" else 0.72),Color("9d7045") if kind=="wood" else Color("b9a06b"))
	root.visible=building.is_operational()
