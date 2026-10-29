extends Node
## Independent finger ownership: moving never prevents looking, jumping or using tools.
var client: Node
var enabled := OS.has_feature("mobile")
var layer: Control
var stick: Panel
var knob: Panel
var actions: Dictionary = {}
var move_finger := -1
var look_finger := -1
var held: Dictionary = {}
var jump := false
var sprint := false
var sneak := false
var was_active := false
var previous_scale := Vector2i.ZERO
var previous_scale_mode := 0
var previous_scale_aspect := 0
var scaled_window := false

func initialize(context: Node) -> void:
	client = context
	if OS.has_feature("mobile"):
		var window := get_window()
		previous_scale = window.content_scale_size
		previous_scale_mode = window.content_scale_mode
		previous_scale_aspect = window.content_scale_aspect
		window.content_scale_size = Vector2i(1280,720)
		window.content_scale_mode = Window.CONTENT_SCALE_MODE_CANVAS_ITEMS
		window.content_scale_aspect = Window.CONTENT_SCALE_ASPECT_EXPAND
		scaled_window = true
	layer = Control.new()
	layer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	client.root_control.add_child(layer)
	stick = Panel.new()
	stick.add_theme_stylebox_override("panel", client.game_interface.Retro.box(Color(0.12,0.2,0.15,0.7)))
	stick.mouse_filter = Control.MOUSE_FILTER_IGNORE
	layer.add_child(stick)
	knob = Panel.new()
	knob.add_theme_stylebox_override("panel", client.game_interface.Retro.box(Color("8aa078")))
	knob.size = Vector2(46,46)
	knob.mouse_filter = Control.MOUSE_FILTER_IGNORE
	stick.add_child(knob)
	for title: String in ["USE / PLACE", "JUMP", "RUN", "SNEAK", "CAMERA", "CANCEL", "REMOVE"]:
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
	look_finger = -1
	held.clear()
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
		"RUN": sprint = not sprint
		"SNEAK": sneak = not sneak
		"CAMERA": client.cycle_camera()
		"CANCEL": client.cancel_carry(); client.game_interface.removal.active = false
		"REMOVE": client.game_interface.removal.toggle()

func move_stick(point: Vector2) -> void:
	var center := stick.get_global_rect().get_center()
	client.pad = ((point-center)/65.0).limit_length()
	knob.position = stick.size/2-Vector2(23,23)+client.pad*60

func _input(event: InputEvent) -> void:
	if not active(): return
	if event is InputEventScreenTouch:
		if not event.pressed:
			if event.index == move_finger: move_finger = -1; client.pad = Vector2.ZERO
			elif event.index == look_finger: look_finger = -1
			elif held.has(event.index): activate(str(held[event.index]), false); held.erase(event.index)
			else: return
			get_viewport().set_input_as_handled()
			return
		if stick.get_global_rect().has_point(event.position) and move_finger < 0:
			move_finger = event.index
			move_stick(event.position)
			get_viewport().set_input_as_handled()
			return
		for title: String in actions:
			if actions[title].get_global_rect().has_point(event.position):
				held[event.index] = title
				activate(title, true)
				get_viewport().set_input_as_handled()
				return
		for index in range(client.game_interface.bar.get_child_count()):
			if client.game_interface.bar.get_child(index).get_global_rect().has_point(event.position):
				client.game_interface.select_slot(index)
				get_viewport().set_input_as_handled()
				return
		var toolbar: Array = client.game_interface.quick.get_children()
		toolbar.append_array([client.voice.mic_button,client.voice.speaker_button])
		for button: Button in toolbar:
			if button.get_global_rect().has_point(event.position):
				button.pressed.emit()
				get_viewport().set_input_as_handled()
				return
		if client.building_actions != null and client.building_actions.handle(event):
			get_viewport().set_input_as_handled()
			return
		var size := get_viewport().get_visible_rect().size
		if look_finger < 0 and event.position.x > size.x*0.4 and event.position.y > 110 and event.position.y < size.y-90:
			look_finger = event.index
			get_viewport().set_input_as_handled()
	elif event is InputEventScreenDrag:
		if event.index == move_finger: move_stick(event.position)
		elif event.index == look_finger:
			client.camera_yaw -= event.relative.x*0.004
			client.camera_pitch = clampf(client.camera_pitch-event.relative.y*0.004,-1.2,0.5)
		else: return
		get_viewport().set_input_as_handled()

func _process(_delta: float) -> void:
	var playing := active()
	layer.visible = playing
	if was_active and not playing: reset()
	was_active = playing
	if not playing: return
	var size := get_viewport().get_visible_rect().size
	stick.position = Vector2(18,size.y-255)
	stick.size = Vector2(170,170)
	if move_finger < 0: knob.position = stick.size/2-Vector2(23,23)
	var index := 0
	for title: String in actions:
		var button: Button = actions[title]
		button.position = Vector2(size.x-224+(index%2)*108,size.y-300+(index/2)*52)
		button.size = Vector2(104,48)
		button.modulate = Color("94e884") if (title == "RUN" and sprint) or (title == "SNEAK" and sneak) or (title == "REMOVE" and client.game_interface.removal.active) else Color.WHITE
		index += 1

func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_PAUSED and is_instance_valid(client):
		reset()
		if is_instance_valid(client.local_server):
			for room: Dictionary in client.local_server.rooms.values(): room.world.get_node("SaveManager").save_game()

func _exit_tree() -> void:
	if scaled_window:
		var window := get_window()
		window.content_scale_size = previous_scale
		window.content_scale_mode = previous_scale_mode
		window.content_scale_aspect = previous_scale_aspect
