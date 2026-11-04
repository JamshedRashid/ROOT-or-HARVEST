extends Node

var client: ValleyClientUI
var crosshair: Label
var outline: Node3D
var material: StandardMaterial3D
var target_cell := Vector2i(-1, -1)
var tick := 0.0
var target_hint := ""
var seat_action := ""
var candidates: Dictionary = {}

func initialize(context: ValleyClientUI) -> void:
	client = context
	crosshair = Label.new()
	crosshair.text = "+"
	crosshair.mouse_filter = Control.MOUSE_FILTER_IGNORE
	crosshair.add_theme_font_size_override("font_size", 16)
	crosshair.add_theme_color_override("font_shadow_color", Color.BLACK)
	crosshair.add_theme_constant_override("shadow_offset_x", 1)
	crosshair.add_theme_constant_override("shadow_offset_y", 1)
	client.root_control.add_child(crosshair)
	var preview := preload("res://Scripts/Multiplayer/Client/valley_supply_preview.gd").new()
	preview.name = "SupplyRangePreview"
	preview.client = client
	add_child(preview)

func ensure_outline() -> void:
	if is_instance_valid(outline): return
	outline = Node3D.new()
	outline.name = "InteractionHighlight"
	client.world.add_child(outline)
	material = StandardMaterial3D.new()
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.albedo_color = Color("f6dd7e")
	for index in range(4):
		var edge := MeshInstance3D.new()
		edge.mesh = BoxMesh.new()
		edge.material_override = material
		outline.add_child(edge)

func _process(delta: float) -> void:
	var active: bool = client.session_active() and client.game_interface.menu.is_empty() and not client.gameplay_settings.opened()
	crosshair.visible = active and (client.controller.aim_locked() or (client.touch_controls != null and client.touch_controls.enabled))
	crosshair.position = client.get_viewport().get_visible_rect().size / 2 - Vector2(8, 8)
	if not active:
		target_hint = ""
		seat_action = ""
		if is_instance_valid(outline): outline.hide()
		return
	if client.world.get_node("BuildingPlacement").placement_mode_active:
		if is_instance_valid(outline): outline.hide()
		return
	tick += delta
	if tick < 0.06: return
	tick = 0
	refresh_target()
	if OS.has_feature("ios"):
		var own_id := str(client.network.multiplayer.get_unique_id())
		var own: Dictionary = client.network.latest.get("players", {}).get(own_id, {})
		seat_action = ""
		if not own.is_empty():
			if int(own.get("motion", {}).get("seat", -1)) >= 0:
				seat_action = "Stand"
			elif nearest_seat(own) >= 0:
				seat_action = "Sit"

func refresh_target(pointer_override: Vector2 = Vector2.INF, allow_nearby: bool = true) -> void:
	target_cell = Vector2i(-1, -1)
	target_hint = ""
	if not client.session_active(): return
	ensure_outline()
	var camera: Camera3D = client.world.get_node("CameraPivot/MainCamera")
	var pointer: Vector2 = client.get_viewport().get_visible_rect().size / 2 if (client.controller.aim_locked() or (client.touch_controls != null and client.touch_controls.enabled)) else client.get_viewport().get_mouse_position()
	if pointer_override != Vector2.INF: pointer = pointer_override
	var origin := camera.project_ray_origin(pointer)
	var direction := camera.project_ray_normal(pointer)
	var nearest := 100.0
	var grid: GridManager = client.world.get_node("GridManager")
	var seen := {}
	for value: Variant in grid.occupied_positions.values():
		if not is_instance_valid(value) or value.is_queued_for_deletion() or seen.has(value.get_instance_id()): continue
		var building: Building = value
		seen[building.get_instance_id()] = true
		var first := grid.grid_to_world(building.grid_position)
		var extent := Vector3(building.building_data.footprint.x * grid.cell_size, maxf(0.2 if building.building_data.is_road else 1.0, float(building.get_meta("visual_height", building.building_data.preview_size.y))), building.building_data.footprint.y * grid.cell_size)
		var low := Vector3(first.x - grid.cell_size / 2, client.world.get_node("FarmWork").height(), first.z - grid.cell_size / 2)
		var hit: Variant = AABB(low, extent).intersects_ray(origin, direction)
		if not building is Crop and not building is WoodTree:
			var inverse:=building.global_transform.affine_inverse()
			hit=FarmWork.prop_bounds(building).intersects_ray(inverse*origin,inverse.basis*direction)
			if hit is Vector3:hit=building.to_global(hit)
		if hit is Vector3:
			var distance := origin.distance_to(hit)
			if distance < nearest:
				nearest = distance
				target_cell = building.grid_position
	var target: Building = grid.get_building(target_cell)
	if allow_nearby and not is_instance_valid(target) and not client.game_interface.removal.active:
		var own: Dictionary = client.network.latest.get("players", {}).get(str(client.network.multiplayer.get_unique_id()), {})
		var closest := 7.0
		for value: Variant in grid.occupied_positions.values():
			if not (preload("res://Scripts/Multiplayer/valley_storage.gd").is_storage(value) or (value is Building and not value.construction.is_empty())) or own.is_empty(): continue
			var point: Vector3 = value.global_position
			var distance := Vector2(float(own.position[0]) - point.x, float(own.position[1]) - point.z).length()
			if distance < closest and value.is_operational():
				closest = distance; target = value; target_cell = value.grid_position
	if not is_instance_valid(target):
		outline.hide()
		if client.game_interface.removal.active:
			target_hint = "Point at a crop, building or road."
			return
		var own: Dictionary = client.network.latest.get("players", {}).get(str(client.network.multiplayer.get_unique_id()), {})
		var position: Array = own.get("position", [0.0, 0.0])
		if int(own.get("motion", {}).get("seat", -1))>=0: target_hint="F Stand up · WASD to leave seat"
		elif client.world.get_node("WorldAtmosphere").nearest_seat(Vector3(position[0], 0, position[1]))>=0: target_hint="F Sit and enjoy the view"
		else:
			var dock: Vector3=client.world.get_node("TradeBoat").home_position
			if Vector2(position[0]-dock.x,position[1]-dock.z).length()<=10: target_hint="F Trade Depot · Sell goods with the Boatman"
		return
	client.selected_cell = target_cell
	var description := describe(target)
	target_hint = description.text
	material.albedo_color = Color("ef6658") if client.game_interface.removal.active else Color("8fdd81") if bool(description.allowed) else Color("dc9676")
	var size := Vector2(target.building_data.footprint.x * grid.cell_size, target.building_data.footprint.y * grid.cell_size)
	var first := grid.grid_to_world(target_cell)
	outline.global_position = Vector3(first.x + (size.x - grid.cell_size) / 2, client.world.get_node("FarmWork").height() + 0.12, first.z + (size.y - grid.cell_size) / 2)
	outline.rotation.y=0
	if not target is Crop and not target is WoodTree:
		var bounds:=FarmWork.prop_bounds(target)
		size=Vector2(bounds.size.x,bounds.size.z)+Vector2.ONE*0.08
		var center: Vector3=target.to_global(bounds.get_center())
		outline.global_position.x=center.x
		outline.global_position.z=center.z
		outline.rotation.y=target.global_rotation.y
	for index in range(4):
		var edge: MeshInstance3D = outline.get_child(index)
		edge.mesh.size = Vector3(size.x, 0.08, 0.08) if index < 2 else Vector3(0.08, 0.08, size.y)
		edge.position = Vector3(0, 0, size.y / 2 * (-1 if index == 0 else 1)) if index < 2 else Vector3(size.x / 2 * (-1 if index == 2 else 1), 0, 0)
	outline.show()

func describe(building: Building) -> Dictionary:
	if client.game_interface.removal.active: return client.game_interface.removal.describe(building)
	var title := building.building_data.display_name
	var own: Dictionary = client.network.latest.get("players", {}).get(str(client.network.multiplayer.get_unique_id()), {})
	if own.is_empty(): return {"text": "Waiting for player state", "allowed": false, "action": ""}
	if not ValleyPersonalRules.near(client.world, own, building.grid_position, building.building_data.footprint): return {"text": title + " · Walk closer", "allowed": false, "action": ""}
	if not building.construction.is_empty():
		if bool(building.construction.get("manual_assembly",false)): return {"text": title + " · Building · %ss remaining" % ceili(maxf(0,float(building.construction.duration)-float(building.construction.elapsed))), "allowed": false, "action": ""}
		return {"text": title + " · F / click: Deliver reserved materials and build", "allowed": true, "action": "construction"}
	if preload("res://Scripts/Multiplayer/valley_storage.gd").is_storage(building):
		return {"text": title + " · F / click: STORE / TAKE" if building.is_operational() else title + " · Under construction", "allowed": building.is_operational(), "action": "storage"}
	if building is ProductionBuilding and not preload("res://Scripts/Multiplayer/valley_livestock.gd").enabled(building):
		return {"text": title + " · F / click: Open production", "allowed": true, "action": "production"}
	var account: Dictionary = client.game_interface.own()
	var role: String = account.get("role", "")
	var equipped: String = account.get("equipped", "")
	var owner: String = client.network.latest.get("world", {}).get("valley", {}).get("owners", {}).get("%s,%s" % [building.grid_position.x, building.grid_position.y], "")
	if not owner.is_empty() and owner != str(own.get("identity", "")) and not building.building_data.drinking_water_source and not ValleyPersonalRules.shared_harvest(building) and not preload("res://Scripts/Multiplayer/valley_livestock.gd").enabled(building): return {"text": title + " · Belongs to another player", "allowed": false, "action": ""}
	if building.building_data.drinking_water_source and equipped in ["tool:pail", "tool:watering", "well_water"]: return {"text": title + " · F / click: Fill water", "allowed": true, "action": "care"}
	var work: FarmWork = client.world.get_node("FarmWork")
	if role == "farmer" and equipped == "tool:watering" and building is Crop: return {"text": title + " · F / click: Water field", "allowed": true, "action": "care"}
	if (preload("res://Scripts/Multiplayer/valley_livestock.gd").enabled(building) or (role == "dairy" and building.building_data.needs_drinking_water)) and not work.ready(building) and equipped in ["tool:pail", "tool:watering", "animal_feed", "well_water"]: return {"text": title + " · F / click: Give water or feed", "allowed": true, "action": "care"}
	if bool(client.network.latest.get("world", {}).get("valley", {}).get("personal_mode", false)) and ValleyPersonalRules.store_role(building.building_data) != role: return {"text": title + " · Needs " + ValleyPersonalRules.store_role(building.building_data).capitalize(), "allowed": false, "action": ""}
	if building is CowBarn and role == "dairy": return {"text": title + " · F / click: Manage barn", "allowed": true, "action": "barn"}
	if work.ready(building): return {"text": title + " · F / click: " + ("Chop wood" if building is WoodTree else "Harvest" if building is Crop else "Collect"), "allowed": true, "action": "gather"}
	return {"text": title + " · " + ("Growing / not ready" if building is Crop or building is WoodTree else "Not ready · check road, water and production"), "allowed": false, "action": ""}

func nearest_seat(own: Dictionary) -> int:
	var position: Array = own.get("position", [0.0, 0.0])
	var height := float(own.get("motion", {}).get("y", 0.0))
	return client.world.get_node("WorldAtmosphere").nearest_seat(Vector3(position[0], height, position[1]))

func activate(pointer_click: bool = false, pointer_override: Vector2 = Vector2.INF) -> void:
	if not client.session_active() or not client.game_interface.menu.is_empty() or client.gameplay_settings.opened(): return
	var own_id := str(client.network.multiplayer.get_unique_id())
	var own: Dictionary = client.network.latest.get("players", {}).get(own_id, {})
	var position: Array = own.get("position", [0.0, 0.0])
	var atmosphere: Node3D = client.world.get_node("WorldAtmosphere")
	var seat := nearest_seat(own)
	if not pointer_click and (int(own.get("motion", {}).get("seat", -1))>=0 or seat>=0):
		client.network.request_seat.rpc_id(1, seat)
		return
	client.network.swing_arm.rpc_id(1)
	client.controller.swing = 0.35
	refresh_target(pointer_override)
	var building: Building = client.world.get_node("GridManager").get_building(target_cell)
	if not is_instance_valid(building):
		var dock: Vector3 = client.world.get_node("TradeBoat").home_position
		var camera: Camera3D = client.world.get_node("CameraPivot/MainCamera")
		var pointer := client.get_viewport().get_visible_rect().size / 2 if client.controller.aim_locked() else client.get_viewport().get_mouse_position()
		if pointer_override != Vector2.INF: pointer = pointer_override
		if Vector2(position[0]-dock.x, position[1]-dock.z).length() <= 10 and (not pointer_click or client.world.get_node("TradeBoat").hit_test(pointer,camera)):
			client.game_interface.open_menu("Market")
			return
		if str(client.game_interface.own().get("equipped", "")) == "tool:hoe": client.game_interface.open_menu("Store")
		else: notify("Aim at a tree, field or animal facility. Use the crosshair in first person.")
		return
	var description := describe(building)
	if not bool(description.allowed): notify(description.text); return
	if description.action == "construction":
		client.request_id += 1
		var nonce: String = client.network.latest.get("world",{}).get("valley",{}).get("session_nonce","")
		client.network.help_construction.rpc_id(1,building.grid_position,client.request_id,nonce)
		return
	if description.action == "production":
		client.game_interface.open_production(building.grid_position)
		return
	if building is CowBarn and client.game_interface.own().get("role", "") == "dairy" and (description.action == "barn" or pointer_click):
		client.game_interface.open_menu("Barn", building)
		return
	if description.action == "storage":
		client.game_interface.open_storage(building.grid_position)
		return
	client.request_id += 1
	if atmosphere.audio!=null:
		atmosphere.audio.interact.global_position=building.global_position
		atmosphere.audio.interact.play()
	if description.action == "care": client.network.use_tool.rpc_id(1, building.grid_position, client.request_id)
	else: client.network.request_gather.rpc_id(1, building.grid_position, client.request_id)

func notify(message: String) -> void:
	client.game_interface.notice_text = message
	client.game_interface.notice_until = Time.get_ticks_msec() + 4500

func placement_problem() -> String:
	if not client.session_active(): return "Waiting for connection to the village"
	if client.building_actions != null and client.building_actions.is_moving(): return client.building_actions.move_problem(client.selected_cell)
	var placement: Node = client.world.get_node("BuildingPlacement")
	var data: BuildingData = placement.selected_building_data
	var own: Dictionary = client.network.latest.get("players", {}).get(str(client.network.multiplayer.get_unique_id()), {})
	var error := ValleyPersonalRules.placement_problem(client.world, own, data, client.selected_cell, client.game_interface.own(), client.network.latest.get("players", {}).values(), placement.preview_turn)
	if not error.is_empty(): return error
	var key := data.get_instance_id()
	if not candidates.has(key):
		var candidate: Building = data.building_scene.instantiate()
		candidate.building_data = data
		candidates[key] = candidate
	var services: SoloServices = client.world.get_node("SoloServices")
	if services.construction.needs_builder(candidates[key]) and services.yard() == null: return "Build an adjacent-road Builder Hut before constructing this item."
	return ""

func _exit_tree() -> void:
	for candidate: Node in candidates.values():
		if is_instance_valid(candidate): candidate.free()
