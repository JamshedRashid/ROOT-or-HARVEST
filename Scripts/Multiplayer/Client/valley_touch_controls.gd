extends Node
## Independent finger ownership: moving never prevents looking, jumping or using tools.
var client: Node
var enabled := false
var camera_fingers: Dictionary = {}
var preview_finger := -1
var preview_pointer := Vector2.INF
var zoom := 1.0
var more_open := false
var layer: Control
var stick: Panel
var knob: Panel
var actions: Dictionary = {}
var floating_stick := OS.has_feature("ios")
var move_finger := -1
var look_finger := -1
var held: Dictionary = {}
var jump := false
var sprint := false
var sneak := false
var was_active := false
func initialize(context: Node) -> void:
	client = context
	enabled = MobileRuntime.enabled()
	layer = Control.new()
	layer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	client.root_control.add_child(layer)
	stick = Panel.new()
	var rim: StyleBoxFlat = client.game_interface.Retro.box(Color(0.12, 0.2, 0.15, 0.55))
	rim.set_corner_radius_all(85)
	stick.add_theme_stylebox_override("panel", rim)
	stick.mouse_filter = Control.MOUSE_FILTER_IGNORE
	layer.add_child(stick)
	stick.visible = not floating_stick
	knob = Panel.new()
	var thumb: StyleBoxFlat = client.game_interface.Retro.box(Color("8aa078"))
	thumb.set_corner_radius_all(23)
	knob.add_theme_stylebox_override("panel", thumb)
	knob.size = Vector2(46,46)
	knob.mouse_filter = Control.MOUSE_FILTER_IGNORE
	stick.add_child(knob)
	for title: String in ["USE / PLACE", "JUMP", "RUN", "SNEAK", "CAMERA", "CANCEL", "REMOVE", "ROTATE", "MORE"]:
		var button: Button = client.game_interface.make_button(title, func(): activate(title, true); activate(title, false))
		button.custom_minimum_size = Vector2(100,48)
		button.add_theme_font_size_override("font_size", 10)
		layer.add_child(button)
		actions[title] = button
	set_process_input(true)

func active() -> bool:
	return enabled and client.session_active() and client.game_interface.menu.is_empty() and not client.gameplay_settings.opened()

func reset() -> void:
	client.pad = Vector2.ZERO
	move_finger = -1
	stick.visible = not floating_stick
	look_finger = -1
	held.clear()
	camera_fingers.clear()
	preview_finger = -1
	more_open = false
	jump = false
	sprint = false
	sneak = false

func activate(title: String, pressed: bool) -> void:
	if title == "JUMP": jump = pressed; return
	if not pressed: return
	match title:
		"USE / PLACE":
			if client.world.get_node("BuildingPlacement").placement_mode_active: client.confirm_carry()
			elif client.game_interface.removal.active:
				client.guidance.refresh_target()
				client.game_interface.removal.review(client.world.get_node("GridManager").get_building(client.guidance.target_cell))
			else: client.interact()
		"MORE": more_open = not more_open
		"RUN": sprint = not sprint
		"SNEAK": sneak = not sneak
		"CAMERA": client.cycle_camera()
		"CANCEL":
			client.cancel_carry()
			preview_pointer = Vector2.INF
			client.game_interface.removal.active = false
		"ROTATE":
			client.world.get_node("BuildingPlacement").rotate_preview()
			client.update_carry_preview()
		"REMOVE": client.game_interface.removal.toggle()

func move_stick(point: Vector2) -> void:
	var center := stick.get_global_rect().get_center()
	client.pad = ((point - center) / (stick.size.x * 0.38)).limit_length()
	knob.position = stick.size/2-Vector2(23,23)+client.pad * (stick.size.x * 0.35)

func _input(event: InputEvent) -> void:
	if not active(): return
	if event is InputEventMouse and MobileRuntime.emulated_mouse(event):
		get_viewport().set_input_as_handled()
		return
	if event is InputEventScreenTouch:
		if not event.pressed or event.canceled:
			if event.index == move_finger:
				move_finger = -1
				client.pad = Vector2.ZERO
				stick.visible = not floating_stick
			elif camera_fingers.has(event.index):
				camera_fingers.erase(event.index)
				look_finger = -1 if camera_fingers.is_empty() else int(camera_fingers.keys()[0])
			elif event.index == preview_finger: preview_finger = -1
			elif held.has(event.index):
				var target: Variant = held[event.index]
				held.erase(event.index)
				if target is String:
					if target == "JUMP":
						activate(target, false)
					elif not event.canceled and actions[target].get_global_rect().has_point(event.position):
						activate(target, true)
				elif is_instance_valid(target) and not event.canceled and target.is_visible_in_tree() and target.get_global_rect().has_point(event.position):
					target.pressed.emit()
			else: return
			get_viewport().set_input_as_handled()
			return
		if not floating_stick and stick.get_global_rect().has_point(event.position):
			if move_finger < 0:
				move_finger = event.index
				move_stick(event.position)
			get_viewport().set_input_as_handled()
			return
		for title: String in actions:
			if actions[title].visible and actions[title].get_global_rect().has_point(event.position):
				held[event.index] = title
				if title == "JUMP":
					activate(title, true)
				get_viewport().set_input_as_handled()
				return
		for index in range(client.game_interface.bar.get_child_count()):
			if client.game_interface.bar.get_child(index).get_global_rect().has_point(event.position):
				held[event.index] = client.game_interface.bar.get_child(index)
				get_viewport().set_input_as_handled()
				return
		var toolbar: Array = client.game_interface.quick.get_children()
		toolbar.append_array([client.voice.mic_button,client.voice.speaker_button])
		for button: Button in toolbar:
			if button.is_visible_in_tree() and not button.disabled and button.get_global_rect().has_point(event.position):
				held[event.index] = button
				get_viewport().set_input_as_handled()
				return
		var safe := MobileRuntime.safe_rect()
		var midpoint := safe.get_center().x
		if floating_stick and safe.has_point(event.position) and event.position.x < midpoint:
			if move_finger < 0:
				move_finger = event.index
				stick.position = event.position - stick.size * 0.5
				stick.show()
				move_stick(event.position)
			get_viewport().set_input_as_handled()
			return
		if client.building_actions.holding and client.building_actions.touch_id >= 0:
			var first: int = client.building_actions.touch_id
			camera_fingers[first] = client.building_actions.pointer
			look_finger = first
			client.building_actions.cancelled = true
			client.building_actions.holding = false
		if camera_fingers.is_empty() and client.building_actions != null and client.building_actions.handle(event):
			get_viewport().set_input_as_handled()
			return
		var placement: Node = client.world.get_node("BuildingPlacement")
		if placement.placement_mode_active:
			if preview_finger < 0:
				preview_finger = event.index
				preview_pointer = event.position
				client.update_carry_preview(preview_pointer)
			get_viewport().set_input_as_handled()
			return
		var look_boundary := midpoint if floating_stick else safe.position.x + safe.size.x * 0.4
		if camera_fingers.size() < 2 and event.position.x >= look_boundary:
			camera_fingers[event.index] = event.position
			if look_finger < 0:
				look_finger = event.index
			get_viewport().set_input_as_handled()
	elif event is InputEventScreenDrag:
		if event.index == move_finger: move_stick(event.position)
		elif held.has(event.index):
			var target: Variant = held[event.index]
			if target != "JUMP":
				var button: Button = actions[target] if target is String else target
				if not is_instance_valid(button) or not button.get_global_rect().has_point(event.position):
					held.erase(event.index)
		elif event.index == preview_finger:
			preview_pointer = event.position
			client.update_carry_preview(preview_pointer)
		elif camera_fingers.has(event.index):
			var factor := MobileRuntime.pinch_factor(camera_fingers, event.index, event.position)
			if camera_fingers.size() == 2:
				zoom = clampf(zoom * factor, 0.65, 1.45)
			else:
				var speed := 0.004 * MobileRuntime.camera_sensitivity()
				client.camera_yaw -= event.relative.x * speed
				client.camera_pitch = clampf(client.camera_pitch - event.relative.y * speed, -1.2, 0.5)
		else: return
		get_viewport().set_input_as_handled()

func _process(_delta: float) -> void:
	var playing := active()
	layer.visible = playing
	if was_active and not playing: reset()
	was_active = playing
	if not playing: return
	var safe := MobileRuntime.safe_rect()
	var placement: Node = client.world.get_node("BuildingPlacement")
	var placing: bool = placement.placement_mode_active
	if not placing:
		preview_pointer = Vector2.INF
	actions.ROTATE.visible = placing and not client.building_actions.is_moving()
	actions.CANCEL.visible = placing or client.game_interface.removal.active
	var hint: String = client.guidance.target_hint.to_lower()
	var caption := "Interact"
	if hint.begins_with("f stand"):
		caption = "Stand"
	elif hint.begins_with("f sit"):
		caption = "Sit"
	elif "f / click: harvest" in hint:
		caption = "Harvest"
	elif "f / click: collect" in hint:
		caption = "Collect"
	elif "f / click: give water or feed" in hint:
		caption = "Feed" if client.game_interface.own().get("equipped") == "animal_feed" else "Water"
	elif "f / click: chop" in hint or "f / click: deliver" in hint:
		caption = "Use tool"
	actions["USE / PLACE"].text = "Confirm" if placing else caption
	var compact := MobileRuntime.enabled()
	actions.MORE.visible = compact and not placing
	actions.MORE.text = "Less" if more_open else "More"
	for title: String in ["RUN", "SNEAK", "REMOVE"]:
		actions[title].visible = not compact or (more_open and not placing)
	var diameter := clampf(float(GameSettings.read("mobile", "joystick_size", 140)), 110.0, 170.0)
	if move_finger < 0 or not floating_stick:
		stick.size = Vector2.ONE * diameter
	if not floating_stick:
		stick.position = Vector2(safe.position.x + 18, safe.end.y - diameter - 64)
	if move_finger < 0: knob.position = stick.size/2-Vector2(23,23)
	var index := 0
	for title: String in actions:
		var button: Button = actions[title]
		if compact and not button.visible:
			continue
		button.position = Vector2(safe.end.x-224+(index%2)*108,safe.end.y-275+(index/2)*52)
		button.size = Vector2(104,48)
		button.modulate = Color("94e884") if (title == "RUN" and sprint) or (title == "SNEAK" and sneak) or (title == "REMOVE" and client.game_interface.removal.active) else Color.WHITE
		index += 1

func _notification(what: int) -> void:
	if what in [NOTIFICATION_APPLICATION_PAUSED, NOTIFICATION_APPLICATION_FOCUS_OUT] and is_instance_valid(client):
		reset()
		if what == NOTIFICATION_APPLICATION_PAUSED and is_instance_valid(client.local_server):
			for room: Dictionary in client.local_server.rooms.values(): room.world.get_node("SaveManager").save_game()
