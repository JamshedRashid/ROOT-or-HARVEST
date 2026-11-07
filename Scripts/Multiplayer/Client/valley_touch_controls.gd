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
var iphone_controls := OS.has_feature("ios")
var move_finger := -1
var look_finger := -1
var held: Dictionary = {}
var jump := false
var sprint := false
var sneak := false
var was_active := false
var movement_style := 0
var hud_overrides: Dictionary = {}
const HUD_DEFAULTS := {
	"JUMP": Vector3(1.0, 1.0, 64),
	"RUN": Vector3(0.90, 0.87, 48),
	"USE / PLACE": Vector3(1.0, 0.70, 52),
	"CANCEL": Vector3(0.92, 0.70, 48),
	"ROTATE": Vector3(0.84, 0.70, 48),
}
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
	stick.visible = not iphone_controls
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
	if iphone_controls:
		hud_overrides = GameSettings.read("mobile", "action_hud", {})
		movement_style = clampi(int(GameSettings.read("mobile", "movement_style", 0)), 0, 2)
		for title: String in ["JUMP", "USE / PLACE", "RUN", "ROTATE", "CANCEL"]:
			var button: Button = actions[title]
			style_iphone_button(button)
			button.custom_minimum_size = Vector2(44, 44)
			button.add_theme_font_override("font", ThemeDB.fallback_font)
			button.add_theme_font_size_override("font_size", 32)
		actions.JUMP.text = "↑"
		actions.JUMP.tooltip_text = "Jump"
		actions.RUN.text = ""
		actions.RUN.icon = preload("res://Assets/Icons/MobileController/Sprint_icon.png")
		actions.RUN.tooltip_text = "Toggle sprint"
		actions.CANCEL.text = "×"
		actions.CANCEL.tooltip_text = "Cancel"
		actions.ROTATE.text = ""
		actions.ROTATE.icon = preload("res://Assets/Icons/rotate.svg")
		actions.ROTATE.tooltip_text = "Rotate"
	set_process_input(true)

static func style_iphone_button(button: Button) -> void:
	for state: String in ["normal", "hover", "pressed", "focus", "disabled"]:
		var box := StyleBoxFlat.new()
		box.bg_color = Color(0.12, 0.18, 0.16, 0.58) if state != "pressed" else Color(0.34, 0.43, 0.38, 0.8)
		box.border_color = Color(0.92, 0.98, 0.95, 0.48)
		box.set_border_width_all(2)
		box.set_corner_radius_all(32)
		box.set_content_margin_all(6)
		button.add_theme_stylebox_override(state, box)
	button.expand_icon = true
	button.add_theme_constant_override("icon_max_width", 26)

func active() -> bool:
	return enabled and client.session_active() and client.game_interface.menu.is_empty() and not client.gameplay_settings.opened()

func reset() -> void:
	client.pad = Vector2.ZERO
	move_finger = -1
	stick.visible = not iphone_controls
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
	if title == "USE / PLACE" and not client.world.get_node("BuildingPlacement").placement_mode_active and not client.game_interface.removal.active:
		if client.stick_input(pressed): return
	if not pressed: return
	match title:
		"USE / PLACE":
			if client.world.get_node("BuildingPlacement").placement_mode_active: client.confirm_carry()
			elif client.game_interface.removal.active:
				client.guidance.refresh_target()
				client.game_interface.removal.review(client.world.get_node("GridManager").get_building(client.guidance.target_cell))
			else: client.interact()
		"MORE": more_open = not more_open
		"RUN":
			if iphone_controls:
				movement_style = 0 if movement_style == 1 else 1
				GameSettings.write("mobile", "movement_style", movement_style)
			else:
				sprint = not sprint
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
				stick.visible = not iphone_controls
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
		if not iphone_controls and stick.get_global_rect().has_point(event.position):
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
		if iphone_controls and safe.has_point(event.position) and event.position.x < midpoint:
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
		var look_boundary := midpoint if iphone_controls else safe.position.x + safe.size.x * 0.4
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
	if iphone_controls:
		layout_iphone_actions(safe, placing, caption)
	var compact := MobileRuntime.enabled()
	actions.MORE.visible = compact and not placing
	actions.MORE.text = "Less" if more_open else "More"
	for title: String in ["RUN", "SNEAK", "REMOVE"]:
		actions[title].visible = not compact or (more_open and not placing)
	var diameter := clampf(float(GameSettings.read("mobile", "joystick_size", 140)), 110.0, 170.0)
	if move_finger < 0 or not iphone_controls:
		stick.size = Vector2.ONE * diameter
	if not iphone_controls:
		stick.position = Vector2(safe.position.x + 18, safe.end.y - diameter - 64)
	if move_finger < 0: knob.position = stick.size/2-Vector2(23,23)
	if iphone_controls:
		for title: String in ["MORE", "CAMERA", "SNEAK", "REMOVE"]:
			actions[title].hide()
		actions.RUN.visible = not placing and not client.game_interface.removal.active
		return
	var index := 0
	for title: String in actions:
		var button: Button = actions[title]
		if compact and not button.visible:
			continue
		button.position = Vector2(safe.end.x-224+(index%2)*108,safe.end.y-275+(index/2)*52)
		button.size = Vector2(104,48)
		button.modulate = Color("94e884") if (title == "RUN" and sprint) or (title == "SNEAK" and sneak) or (title == "REMOVE" and client.game_interface.removal.active) else Color.WHITE
		index += 1

func layout_iphone_actions(safe: Rect2, placing: bool, caption: String) -> void:
	sprint = movement_style == 1
	actions.RUN.modulate = Color("94e884") if sprint else Color.WHITE
	sneak = movement_style == 2
	var interact_button: Button = actions["USE / PLACE"]
	var removing: bool = client.game_interface.removal.active
	var seat_action: String = "" if placing or removing else client.guidance.seat_action
	interact_button.visible = placing or removing or not seat_action.is_empty() or not client.guidance.target_hint.is_empty()
	interact_button.text = "✓" if placing else seat_action
	interact_button.icon = preload("res://Assets/Icons/MobileController/Hand_icon.png") if interact_button.text.is_empty() else null
	var font_size := 32 if seat_action.is_empty() else 13
	if interact_button.get_theme_font_size("font_size") != font_size:
		interact_button.add_theme_font_size_override("font_size", font_size)
	interact_button.tooltip_text = "Confirm placement" if placing else (caption if seat_action.is_empty() else seat_action)
	for action: String in HUD_DEFAULTS:
		var layout: Vector3 = hud_overrides.get(action, HUD_DEFAULTS[action])
		var button: Button = actions[action]
		button.size = Vector2.ONE * clampf(layout.z, 44, 88)
		var area := (safe.size - Vector2(40, 112) - button.size).max(Vector2.ZERO)
		button.position = safe.position + Vector2(20, 70) + area * Vector2(layout.x, layout.y).clamp(Vector2.ZERO, Vector2.ONE)


func _notification(what: int) -> void:
	if what in [NOTIFICATION_APPLICATION_PAUSED, NOTIFICATION_APPLICATION_FOCUS_OUT] and is_instance_valid(client):
		reset()
		if what == NOTIFICATION_APPLICATION_PAUSED and is_instance_valid(client.local_server):
			for room: Dictionary in client.local_server.rooms.values(): room.world.get_node("SaveManager").save_game()
