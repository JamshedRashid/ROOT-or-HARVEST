extends RefCounted

const Motion = preload("res://Scripts/Multiplayer/valley_motion.gd")
var client: ValleyClientUI
var sequence := 0
var pending: Array[Dictionary] = []
var predicted: Dictionary = {}
var camera_height := 2.1
var camera_fov := 70.0
var bob_phase := 0.0
var swing := 0.0
var left_arm: Node3D
var held: Node3D
var held_id := ""
var offhand := false
var camera_follow := true
var mouse_look_lock := false
var mouse_initialized := false
var cursor_released := false
var temporary_mouse_lock := false
var arm_owner := 0

func _init(context: ValleyClientUI) -> void:
	client = context
	camera_follow = bool(GameSettings.read("camera", "follow_character", true))
	mouse_look_lock = bool(GameSettings.read("camera", "mouse_look_lock", false))

func wants_mouse_lock() -> bool:
	return not (client.touch_controls != null and client.touch_controls.enabled) and (client.camera_mode == 1 or (client.camera_mode == 0 and (mouse_look_lock or temporary_mouse_lock)))

func apply_mouse_mode() -> void:
	var gameplay: bool = client.session_active() and client.game_interface.menu.is_empty() and not client.gameplay_settings.opened() and not client.world.get_node("BuildingPlacement").placement_mode_active
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED if gameplay and wants_mouse_lock() and not cursor_released else Input.MOUSE_MODE_VISIBLE

func aim_locked() -> bool:
	return wants_mouse_lock() and not cursor_released and not client.world.get_node("BuildingPlacement").placement_mode_active

func toggle_cursor() -> bool:
	if not client.session_active() or not client.game_interface.menu.is_empty() or client.gameplay_settings.opened(): return false
	if client.camera_mode == 2 or client.world.get_node("BuildingPlacement").placement_mode_active: return false
	if not wants_mouse_lock(): temporary_mouse_lock = true; cursor_released = false
	else: cursor_released = not cursor_released
	client.camera_drag = false
	client.get_viewport().gui_release_focus()
	apply_mouse_mode()
	return true

func movement_yaw(movement: Vector3) -> float:
	if int(predicted.get("seat", -1))>=0: return float(predicted.get("yaw", client.camera_yaw))
	if camera_follow or client.camera_mode == 1: return client.camera_yaw
	if movement.length_squared() > 0.001: return atan2(-movement.x, -movement.z)
	return float(predicted.get("yaw", client.camera_yaw))

func reset() -> void:
	mouse_initialized = false
	cursor_released = false
	temporary_mouse_lock = false
	pending.clear()
	predicted.clear()
	sequence = 0
	arm_owner = 0
	held_id = ""
	if is_instance_valid(client.first_person_arm): client.first_person_arm.free()
	if is_instance_valid(left_arm): left_arm.free()
	held = null

func accept(person: Dictionary) -> void:
	var previous_seat: int = int(predicted.get("seat",-1))
	offhand = bool(person.get("offhand", false))
	var processed: int = person.get("motion", {}).get("processed_input", 0)
	var previous_action := int(predicted.get("action_serial", 0))
	predicted = person.duplicate(true)
	predicted.merge(person.get("motion", {}), true)
	if client.camera_mode == 1 and Motion.work_locked(predicted) and int(predicted.action_serial) != previous_action:
		client.camera_yaw = float(predicted.work_yaw)
	for index in range(pending.size() - 1, -1, -1):
		if int(pending[index].seq) <= processed: pending.remove_at(index)
	for command: Dictionary in pending:
		apply_command(predicted, command)
		Motion.step(client.world, predicted, command.delta, walking_speed())
	if int(predicted.get("seat",-1)) >= 0 and int(predicted.seat) != previous_seat: client.camera_yaw = float(predicted.yaw)

func walking_speed() -> float:
	var account: Dictionary = client.game_interface.own()
	return 8.75 if int(account.get("upgrades", {}).get("boots", 0)) > 0 else 7.0

func apply_command(state: Dictionary, command: Dictionary) -> void:
	state.direction = [command.direction.x, command.direction.y]
	if command.direction.length_squared()>0.01 or command.jump: state.erase("seat")
	var seated: bool = int(state.get("seat",-1)) >= 0
	if not seated: state["yaw"] = command.yaw
	state["sprint"] = command.sprint and not seated
	state["sneak"] = command.sneak and not seated
	state["jump"] = command.jump
	state["input_sequence"] = command.seq

func physics(delta: float) -> void:
	if client.world == null or client.network.local_room.is_empty() or predicted.is_empty(): return
	if client.network.multiplayer.get_unique_id() <= 1 or client.network.multiplayer.multiplayer_peer is OfflineMultiplayerPeer: return
	var active: bool = client.session_active() and client.game_interface.menu.is_empty() and not client.gameplay_settings.opened() and DisplayServer.window_is_focused()
	if DisplayServer.get_name() == "headless": active = client.session_active() and client.game_interface.menu.is_empty() and not client.gameplay_settings.opened()
	var direction := Vector2.ZERO
	if active and client.get_viewport().gui_get_focus_owner() == null:
		direction = client.pad + Vector2(float(Input.is_key_pressed(KEY_D)) - float(Input.is_key_pressed(KEY_A)), float(Input.is_key_pressed(KEY_S)) - float(Input.is_key_pressed(KEY_W)))
	var right := Vector3(cos(client.camera_yaw), 0, -sin(client.camera_yaw))
	var back := Vector3(sin(client.camera_yaw), 0, cos(client.camera_yaw))
	var movement := right * direction.x + back * direction.y
	sequence += 1
	var command := {"seq": sequence, "direction": Vector2(movement.x, movement.z).limit_length(), "yaw": movement_yaw(movement), "sprint": active and (Input.is_key_pressed(KEY_SHIFT) or (client.touch_controls != null and client.touch_controls.sprint)), "sneak": active and (Input.is_key_pressed(KEY_CTRL) or (client.touch_controls != null and client.touch_controls.sneak)), "jump": active and (Input.is_key_pressed(KEY_SPACE) or (client.touch_controls != null and client.touch_controls.jump)), "delta": delta}
	client.network.player_input.rpc_id(1, sequence, command.direction, command.yaw, command.sprint, command.sneak, command.jump, clampf(-client.camera_pitch*0.25,-0.22,0.22) if active else 0.0, clampf(wrapf(client.camera_yaw-float(predicted.get("yaw",0.0)),-PI,PI),-0.65,0.65) if active else 0.0, swing if active else 0.0)
	apply_command(predicted, command)
	Motion.step(client.world, predicted, delta, walking_speed())
	pending.append(command)
	if pending.size() > 120: pending.pop_front()

func render(delta: float) -> void:
	if not client.session_active(): return
	if not mouse_initialized:
		mouse_initialized = true
		apply_mouse_mode()
	var players: Dictionary = client.network.latest.get("players", {})
	var own := str(client.network.multiplayer.get_unique_id())
	for id: String in client.actors:
		if not is_instance_valid(client.actors[id]) or client.actors[id].is_queued_for_deletion(): continue
		var avatar: VoxelFarmer = client.actors[id]
		var person: Dictionary = players.get(id, {})
		var motion: Dictionary = person.get("motion", {})
		if id == own and not predicted.is_empty(): motion = predicted
		var position: Array = predicted.position if id == own and not predicted.is_empty() else person.get("position", [avatar.position.x, avatar.position.z])
		var target := Vector3(float(position[0]), float(motion.get("y", client.world.get_node("FarmWork").height())), float(position[1]))
		var seated: bool = int(motion.get("seat",-1)) >= 0
		avatar.global_position = target if seated else avatar.global_position.lerp(target, 1.0 - exp(-22 * delta))
		var velocity: Array = motion.get("velocity", [0, 0])
		var speed := Vector2(float(velocity[0]), float(velocity[1])).length()
		var yaw: float = float(motion.get("yaw", avatar.rotation.y - PI)) + PI
		if speed > 0.1: yaw = atan2(float(velocity[0]), float(velocity[1]))
		if Motion.work_locked(motion):
			avatar.rotation.y = float(motion.work_yaw) + PI
		else:
			avatar.rotation.y = yaw if seated else lerp_angle(avatar.rotation.y, yaw, 1.0 - exp(-16 * delta))
		var state := "WALKING" if speed > 0.1 else "IDLE"
		avatar.pose(state, delta * (1.45 if bool(motion.get("running", false)) else 0.45 if bool(motion.get("sneak", false)) else 1), 0, {})
		avatar.stool.hide()
		if int(motion.get("seat", -1))>=0:
			avatar.rig.position.y = 0.1
			avatar.left_leg.rotation.x=-PI/2
			avatar.right_leg.rotation.x=-PI/2
			avatar.left_knee.rotation.x=PI/2
			avatar.right_knee.rotation.x=PI/2
		avatar.rig.position.y -= 0.35 if not seated and bool(motion.get("sneak", false)) else 0
		if not seated and bool(motion.get("sneak", false)):
			avatar.torso.rotation.x = 0.15
			avatar.left_leg.rotation.x = -0.95 + sin(avatar.phase) * 0.1 if speed > 0.1 else -0.95
			avatar.right_leg.rotation.x = -0.95 - sin(avatar.phase) * 0.1 if speed > 0.1 else -0.95
			avatar.left_knee.rotation.x = 2.0
			avatar.right_knee.rotation.x = 2.0
		if not seated and not bool(motion.get("grounded", true)):
			avatar.left_leg.rotation.x = -0.25
			avatar.right_leg.rotation.x = 0.25
		var stool_pose: bool=int(motion.get("seat",-1))>=1000
		var head_pitch: float=float(motion.get("look_pitch",0.0)) if stool_pose else 0.0
		var head_yaw: float=float(motion.get("look_yaw",0.0)) if stool_pose else 0.0
		if stool_pose and id==own:
			head_pitch=clampf(-client.camera_pitch*0.25,-0.22,0.22)
			head_yaw=clampf(wrapf(client.camera_yaw-float(motion.get("yaw",0.0)),-PI,PI),-0.65,0.65)
		avatar.head.rotation.x=lerpf(avatar.head.rotation.x,head_pitch,1-exp(-8*delta))
		avatar.head.rotation.y=lerp_angle(avatar.head.rotation.y,head_yaw,1-exp(-8*delta))
		var action: float = motion.get("swing", 0)
		if stool_pose:action=maxf(action,float(motion.get("seat_gesture",0.0)))
		if id == own: action = maxf(action, swing)
		if action > 0:
			var active_arm: Node3D = avatar.left_arm if bool(person.get("offhand", false)) else avatar.right_arm
			active_arm.rotation.x = -1.1 + sin(action * 18) * 0.7
		var equipped: String = "forest_stick" if int(person.get("held_stick", -1)) >= 0 else person.get("equipped", "")
		var account: Dictionary = client.network.latest.get("world",{}).get("valley",{}).get("accounts",{}).get(str(person.get("identity","")),{})
		avatar.set_meta("resource_visual_seed",str(person.get("identity",id)).hash()+int(account.get("inventory",{}).get("wood",0)))
		avatar.set_axe_variant(int(person.get("axe_variant",0)))
		avatar.set_watering_variant(int(person.get("watering_variant",0)) if str(person.get("role",""))=="farmer" and equipped=="tool:watering" else 0)
		show_tools(avatar, equipped)
		var hand: Node3D = avatar.left_elbow if bool(person.get("offhand", false)) else avatar.right_elbow
		for model: Node3D in [avatar.axe, avatar.sickle, avatar.hammer, avatar.fishing_rod, avatar.get_meta("hoe")]:
			if model.get_parent() != hand: model.reparent(hand, false)
		if equipped in ["tool:pail", "tool:watering"]:
			if avatar.water_pail.get_parent() != hand: avatar.water_pail.reparent(hand, false)
			avatar.water_pail.position = Vector3(0, -0.35, 0.15)
		var resource: Node = avatar.get_meta("equipped_resource") if avatar.has_meta("equipped_resource") else null
		if is_instance_valid(resource) and resource.get_parent() != hand:
			resource.reparent(hand, false)
			resource.position = Vector3(0, -0.4, 0.2)
		if is_instance_valid(avatar.profession_visual):
			var prop: Node3D = resource
			for tool: Node3D in [avatar.axe, avatar.sickle, avatar.hammer, avatar.fishing_rod, avatar.water_pail, avatar.get_meta("hoe")]:
				if tool.visible: prop = tool
			avatar.profession_visual.update_motion(delta, motion, speed > 0.1, equipped, action, avatar.role)
			avatar.profession_visual.update_seated_look(head_pitch, head_yaw, delta)
			avatar.profession_visual.show_prop(prop, prop != null and prop == resource, bool(person.get("offhand", false)))
		if id == own:
			if arm_owner != avatar.get_instance_id():
				arm_owner = avatar.get_instance_id()
				if is_instance_valid(client.first_person_arm): client.first_person_arm.free()
				if is_instance_valid(left_arm): left_arm.free()
			update_camera(avatar, motion, delta, equipped)
	swing = maxf(0, swing - delta)

func show_tools(avatar: VoxelFarmer, id: String) -> void:
	avatar.axe.visible = id == "tool:axe"
	avatar.sickle.visible = id == "tool:sickle"
	var hoe: Node3D = avatar.get_meta("hoe") if avatar.has_meta("hoe") else null
	if not is_instance_valid(hoe):
		hoe = preload("res://Scripts/Multiplayer/Client/valley_tool_visuals.gd").hoe()
		hoe.name = "Hoe"
		hoe.position = Vector3(0, -0.35, 0.1)
		avatar.right_elbow.add_child(hoe)
		avatar.set_meta("hoe", hoe)
	hoe.visible = id == "tool:hoe"
	avatar.hammer.visible = id == "tool:hammer"
	avatar.milk_pail.hide()
	avatar.water_pail.visible = id in ["tool:pail", "tool:watering"]
	avatar.fishing_rod.visible = id == "tool:rod"
	var previous: Node = avatar.get_meta("equipped_resource") if avatar.has_meta("equipped_resource") else null
	var variant := preload("res://Scripts/Characters/resource_bits_visuals.gd").variant(int(avatar.get_meta("resource_visual_seed",0))) if id == "wood" else 0
	if is_instance_valid(previous) and (str(previous.get_meta("item", "")) != id or int(previous.get_meta("variant",0)) != variant):
		# Clear the owner reference before disposal; render() reads it this frame.
		avatar.remove_meta("equipped_resource")
		previous.get_parent().remove_child(previous)
		previous.queue_free()
		previous = null
	if not is_instance_valid(previous) and not id.is_empty() and not id.begins_with("tool:"):
		var item: ItemData = client.world.get_node("BuildingPlacement").catalog.item_for(id)
		if id == "forest_stick":
			var branch := preload("res://Scripts/World/forest_sticks.gd").model()
			branch.set_meta("item", id)
			avatar.right_elbow.add_child(branch)
			avatar.set_meta("equipped_resource", branch)
		elif item != null:
			var resource: Node3D
			if preload("res://Scripts/Characters/resource_bits_visuals.gd").supported(id):
				resource = preload("res://Scripts/Characters/resource_bits_visuals.gd").held(id,int(avatar.get_meta("resource_visual_seed",0)))
			else:
				var sprite := Sprite3D.new()
				sprite.texture = item.icon
				sprite.pixel_size = 0.45 / maxf(1,item.icon.get_width())
				resource = sprite
			resource.name = "EquippedResource"
			resource.position = Vector3(0,-0.4,0.2)
			resource.set_meta("item",id)
			avatar.right_elbow.add_child(resource)
			avatar.set_meta("equipped_resource",resource)

func update_camera(avatar: VoxelFarmer, motion: Dictionary, delta: float, equipped: String) -> void:
	var camera: Camera3D = client.world.get_node("CameraPivot/MainCamera")
	var pivot: Node3D = client.world.get_node("CameraPivot")
	var zoom: float = client.touch_controls.zoom if client.touch_controls != null and client.touch_controls.enabled else 1.0
	avatar.visible = client.camera_mode != 1
	pivot.global_position = avatar.global_position
	pivot.rotation = Vector3.ZERO
	camera_height = lerpf(camera_height, 1.7 if bool(motion.get("sneak", false)) else 2.1, 1 - exp(-14 * delta))
	camera_fov = lerpf(camera_fov, 78.0 if bool(motion.get("running", false)) else 70.0, 1 - exp(-9 * delta))
	var velocity: Array = motion.get("velocity", [0, 0])
	var speed := Vector2(float(velocity[0]), float(velocity[1])).length()
	bob_phase += delta * minf(speed, 10) * 1.8
	var bob := sin(bob_phase * 2) * minf(speed / 7, 1) * 0.025 if bool(motion.get("grounded", true)) else 0.0
	# Keep walking bob on the hands, not the camera, so the view stays steady.
	var aim := avatar.global_position + Vector3(0, camera_height, 0)
	var behind := Vector3(sin(client.camera_yaw) * cos(client.camera_pitch), -sin(client.camera_pitch), cos(client.camera_yaw) * cos(client.camera_pitch))
	if client.camera_mode == 2:
		camera.projection = Camera3D.PROJECTION_ORTHOGONAL
		camera.size = 42 * zoom
		camera.global_position = aim + Vector3(sin(client.camera_yaw + PI / 4) * 50, 40, cos(client.camera_yaw + PI / 4) * 50)
		camera.look_at(aim)
	else:
		camera.projection = Camera3D.PROJECTION_PERSPECTIVE
		camera.fov = clampf(camera_fov * zoom, 45.0, 95.0) if client.camera_mode == 1 else camera_fov
		camera.near = 0.05
		var goal := aim + behind * (8.0 * zoom if client.camera_mode == 0 else 0.0)
		if client.camera_mode == 0:
			var hit := client.world.get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(aim, goal))
			if not hit.is_empty(): goal = hit.position + hit.normal * 0.25
		camera.global_position = goal
		camera.look_at(aim if client.camera_mode == 0 else aim - behind)
	if not is_instance_valid(client.first_person_arm):
		client.first_person_arm = avatar.right_arm.duplicate() as Node3D
		strip_tools(client.first_person_arm)
		camera.add_child(client.first_person_arm)
		client.first_person_arm.scale = Vector3(0.9, 1.1, 0.9)
		client.first_person_arm.rotation = Vector3(-1.05, 0, PI + 0.15)
		left_arm = avatar.left_arm.duplicate() as Node3D
		strip_tools(left_arm)
		camera.add_child(left_arm)
		left_arm.rotation = Vector3(-1.05, 0, PI - 0.15)
		left_arm.scale = Vector3(0.9, 1.1, 0.9)
	client.first_person_arm.visible = client.camera_mode == 1
	left_arm.visible = client.camera_mode == 1 and offhand and not equipped.is_empty()
	client.first_person_arm.position = Vector3(0.6 + sin(bob_phase) * 0.015, -1.05 + bob - sin(swing * 12) * 0.12, -0.3)
	left_arm.position = Vector3(-0.6, -1.05 + bob, -0.3)
	var visual_key := equipped+str(preload("res://Scripts/Characters/resource_bits_visuals.gd").variant(int(avatar.get_meta("resource_visual_seed",0)))) if equipped == "wood" else equipped
	if equipped=="tool:axe": visual_key+=str(avatar.axe.get_meta("variant",0))
	if equipped=="tool:watering": visual_key+=str(avatar.water_pail.get_meta("variant",0))
	if visual_key != held_id or (not equipped.is_empty() and not is_instance_valid(held)):
		held_id = visual_key
		if is_instance_valid(held):
			var old_hand_item := held
			held = null
			old_hand_item.get_parent().remove_child(old_hand_item)
			old_hand_item.queue_free()
		var source: Node3D = avatar.axe if equipped == "tool:axe" else avatar.hammer if equipped == "tool:hammer" else avatar.get_meta("hoe", null) if equipped == "tool:hoe" else avatar.sickle if equipped == "tool:sickle" else avatar.water_pail if equipped in ["tool:pail", "tool:watering"] else avatar.fishing_rod if equipped == "tool:rod" else null
		if source != null:
			held = source.duplicate()
			held.position = Vector3(0.03, -0.8, 0.1)
			held.rotation.z = PI
			# Axe visual roots use a downward carry pose; turn it forward in camera space.
			if equipped == "tool:axe":
				held.rotation.x = PI
				# Camera carry is independent of the third-person horizontal pose.
				held.get_child(0).rotation = Vector3(PI, -PI/2, 0)
			client.first_person_arm.add_child(held)
			held.show()
		elif equipped == "forest_stick":
			held = preload("res://Scripts/World/forest_sticks.gd").model()
			client.first_person_arm.add_child(held)
			held.position = Vector3(0, -0.72, 0.06)
		elif equipped == "tool:torch":
			held = avatar.profession_visual.make_torch()
			client.first_person_arm.add_child(held)
			held.position = Vector3(0, -0.72, 0.06)
			held.rotation.x = PI / 2.0
		elif preload("res://Scripts/Characters/resource_bits_visuals.gd").supported(equipped):
			held = preload("res://Scripts/Characters/resource_bits_visuals.gd").held(equipped,int(avatar.get_meta("resource_visual_seed",0)))
			client.first_person_arm.add_child(held)
			held.position = Vector3(0,-0.7,0.1)
			held.rotation.z = PI
		elif not equipped.is_empty():
			var item: ItemData = client.world.get_node("BuildingPlacement").catalog.item_for(equipped)
			if item != null:
				var sprite := Sprite3D.new()
				sprite.texture = item.icon
				sprite.pixel_size = 0.28 / maxf(1, item.icon.get_width())
				held = sprite
				client.first_person_arm.add_child(held)
				held.position = Vector3(0, -0.7, 0.1)
	if is_instance_valid(held):
		var hand: Node3D = left_arm if offhand else client.first_person_arm
		if held.get_parent() != hand: held.reparent(hand, false)

func strip_tools(arm: Node3D) -> void:
	for child: Node in arm.get_children():
		if child is Sprite3D: child.free()
		elif child is Node3D and not child is MeshInstance3D:
			for tool: Node in child.get_children():
				if tool is Node3D and not tool is MeshInstance3D: tool.free()

func handle(event: InputEvent) -> bool:
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_RIGHT and not event.pressed:
		client.camera_drag = false
	if not client.session_active() or not client.game_interface.menu.is_empty() or client.gameplay_settings.opened(): return false
	if event is InputEventKey and event.pressed and not event.echo:
		if event.keycode in [KEY_F5, KEY_C]:
			client.camera_mode = (client.camera_mode + 1) % 3
			apply_mouse_mode()
			return true
		if event.keycode == KEY_ENTER:
			client.confirm_carry()
			swing = 0.35
			return true
		if event.keycode == KEY_G:
			offhand = not offhand
			client.network.equip_offhand.rpc_id(1, offhand)
			return true
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_RIGHT and client.camera_mode != 1 and not client.world.get_node("BuildingPlacement").placement_mode_active:
		client.camera_drag = event.pressed
		return true
	if event is InputEventMouseMotion and (Input.mouse_mode == Input.MOUSE_MODE_CAPTURED or client.camera_drag):
		client.camera_yaw -= event.relative.x * 0.003
		client.camera_pitch = clampf(client.camera_pitch - event.relative.y * 0.003, -1.45, 1.45)
		return true
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		swing = 0.35
		if not client.world.get_node("BuildingPlacement").placement_mode_active:
			var camera: Camera3D = client.world.get_node("CameraPivot/MainCamera")
			var pointer: Vector2 = client.get_viewport().get_visible_rect().size / 2 if aim_locked() else event.position
			var target: Variant = Plane(Vector3.UP, client.world.get_node("FarmWork").height()).intersects_ray(camera.project_ray_origin(pointer), camera.project_ray_normal(pointer))
			if target is Vector3: client.selected_cell = client.world.get_node("GridManager").world_to_grid(target)
			client.guidance.activate(true)
			return true
	return false
