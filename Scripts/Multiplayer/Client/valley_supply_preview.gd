extends Node3D
const Animals = preload("res://Scripts/Multiplayer/valley_livestock.gd")
var client: ValleyClientUI
var labels: Array[Label3D] = []
var links: Array[MeshInstance3D] = []
var signature := ""

func _process(_delta: float) -> void:
	if client == null or not client.session_active() or client.world == null:
		hide()
		return
	var placement: VillagePlacement = client.world.get_node("BuildingPlacement")
	var data: BuildingData = placement.selected_building_data
	if not placement.placement_mode_active or data == null or (not data.drinking_water_source and data.building_type != "feed_mill"):
		hide()
		return
	show()
	var farms := Animals.allocations(client.world,data,placement.current_grid_position)
	var next := str(placement.current_grid_position)+str(data.building_type)+str(placement.current_position_is_valid)
	for farm: Building in farms: next += str(farm.get_instance_id())
	if next == signature: return
	signature = next
	for node in get_children(): remove_child(node); node.queue_free()
	labels.clear()
	links.clear()
	var origin: Vector3 = client.world.get_node("FarmWork").world(placement.current_grid_position)
	var half_cell: float = client.world.get_node("GridManager").cell_size*0.5
	origin += Vector3((data.footprint.x-1)*half_cell,0.3,(data.footprint.y-1)*half_cell)
	var color := Color("71e4c7") if placement.current_position_is_valid else Color("ed9c62")
	var title := caption("AUTO %s · %s/3 FARMS" % ["WATER" if data.drinking_water_source else "FEED",farms.size()],origin+Vector3.UP*4,color)
	labels.append(title)
	for farm: Building in farms:
		var end: Vector3 = farm.global_position
		end.y = origin.y
		var line := MeshInstance3D.new()
		var mesh := CylinderMesh.new()
		mesh.top_radius = 0.035
		mesh.bottom_radius = 0.035
		mesh.height = maxf(0.1,origin.distance_to(end))
		mesh.radial_segments = 6
		line.mesh = mesh
		var material := StandardMaterial3D.new()
		material.albedo_color = color
		material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		line.material_override = material
		add_child(line)
		line.global_position = (origin+end)*0.5
		if origin.distance_to(end)>0.01:
			line.look_at(end,Vector3.UP)
			line.rotate_object_local(Vector3.RIGHT,PI/2)
		links.append(line)
		labels.append(caption("+1 %s / CYCLE" % ("WATER" if data.drinking_water_source else "FEED"),end+Vector3.UP*3,color))

func caption(text: String, at: Vector3, color: Color) -> Label3D:
	var label := Label3D.new()
	label.text = text
	label.font_size = 36
	label.pixel_size = 0.008
	label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	label.modulate = color
	add_child(label)
	label.global_position = at
	return label
