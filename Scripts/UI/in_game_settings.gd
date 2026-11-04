extends CanvasLayer
class_name InGameSettings

var game_world: Node3D
var valley_client: ValleyClientUI
var main_menu_mode := false
var root_control: Control
var shade: ColorRect
var panel: PanelContainer
var gear: Button
var hint: Label
var previously_paused := false
var music_slider: HSlider
var sfx_slider: HSlider
var labels_toggle: CheckButton
var camera_follow_toggle: CheckButton
var mouse_lock_toggle: CheckButton

var voice_section: VBoxContainer
var movement_selector: OptionButton

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	layer = 90
	root_control = Control.new()
	root_control.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root_control.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var theme := Theme.new()
	var font := SystemFont.new()
	font.font_names = PackedStringArray(["Avenir Next", "Arial"])
	theme.default_font = font
	theme.default_font_size = 17
	theme.set_color("font_color", "CheckButton", Color("315c48"))
	theme.set_color("font_hover_color", "CheckButton", Color("315c48"))
	theme.set_color("font_pressed_color", "CheckButton", Color("315c48"))
	root_control.theme = preload("res://Scripts/Multiplayer/Client/valley_retro.gd").theme() if not main_menu_mode else theme
	add_child(root_control)
	gear = button("", open)
	gear.icon = load("res://Assets/Icons/settings.svg")
	gear.expand_icon = true
	gear.add_theme_constant_override("icon_max_width", 28)
	for state in ["normal", "hover", "pressed", "focus"]:
		var box := gear.get_theme_stylebox(state).duplicate()
		box.content_margin_left = 8
		box.content_margin_right = 8
		gear.add_theme_stylebox_override(state, box)
	gear.tooltip_text = "Settings"
	gear.custom_minimum_size = Vector2(48, 48)
	root_control.add_child(gear)
	gear.visible = not main_menu_mode and valley_client == null
	shade = ColorRect.new()
	shade.color = Color(0.08, 0.14, 0.1, 0.55)
	shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root_control.add_child(shade)
	panel = PanelContainer.new()
	panel.add_theme_stylebox_override("panel", style(Color("f7f2df")))
	shade.add_child(panel)
	var stack := VBoxContainer.new()
	panel.add_child(stack)
	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	stack.add_child(scroll)
	var body := VBoxContainer.new()
	body.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	body.add_theme_constant_override("separation", 12)
	scroll.add_child(body)
	body.add_child(label("Settings", 26))
	music_slider = audio_control(body, "Music", "music_volume", 80.0)
	sfx_slider = audio_control(body, "Sound effects", "sfx_volume", 80.0)
	for category: String in ["Music", "SFX"]:
		var enabled_toggle := CheckButton.new()
		enabled_toggle.text = "Music enabled" if category == "Music" else "Sound effects enabled"
		var key := category.to_lower() + "_enabled"
		enabled_toggle.button_pressed = bool(GameSettings.read("audio", key, true))
		body.add_child(enabled_toggle)
		enabled_toggle.toggled.connect(func(value: bool):
			preference("audio", key, value)
			GameSettings.audio())
	if valley_client != null:
		voice_section = VBoxContainer.new()
		body.add_child(voice_section)
		if OS.has_feature("ios"):
			body.add_child(label("Camera view", 18))
			var view := OptionButton.new()
			for caption: String in ["Third person", "First person", "Isometric"]: view.add_item(caption)
			view.custom_minimum_size.y = 48
			valley_client.camera_mode = clampi(int(GameSettings.read("mobile", "camera_view", 0)), 0, 2)
			view.select(valley_client.camera_mode)
			view.item_selected.connect(func(index: int):
				valley_client.camera_mode = index
				preference("mobile", "camera_view", index))
			body.add_child(view)
			body.add_child(label("Movement", 18))
			var movement := OptionButton.new()
			movement_selector = movement
			for caption: String in ["Walk", "Run", "Sneak"]: movement.add_item(caption)
			movement.custom_minimum_size.y = 48
			movement.select(clampi(int(GameSettings.read("mobile", "movement_style", 0)), 0, 2))
			movement.item_selected.connect(func(index: int):
				valley_client.touch_controls.movement_style = index
				preference("mobile", "movement_style", index))
			body.add_child(movement)
			body.add_child(button("Enter Remove Mode", func():
				close()
				if valley_client.game_interface.removal.allowed() and not valley_client.game_interface.removal.active:
					valley_client.game_interface.removal.toggle()))
			add_hud_settings(body)
			body.add_child(label("Touch icons by Mas Proxy", 12))
	var graphics := OptionButton.new()
	for caption: String in ["World quality: Low", "World quality: Medium", "World quality: High"]: graphics.add_item(caption)
	graphics.select(clampi(int(GameSettings.read("display", "world_quality", 1)), 0, 2))
	body.add_child(graphics)
	graphics.item_selected.connect(func(index: int):
		preference("display", "world_quality", index)
		var world := current_world()
		if world != null: world.get_node("WorldAtmosphere").quality = index)
	if MobileRuntime.enabled():
		graphics.custom_minimum_size.y = 48
		var fps := OptionButton.new()
		fps.add_item("30 FPS", 30)
		fps.add_item("60 FPS", 60)
		fps.custom_minimum_size.y = 48
		fps.select(1 if int(GameSettings.read("mobile", "fps", 30)) == 60 else 0)
		body.add_child(fps)
		fps.item_selected.connect(func(index: int):
			preference("mobile", "fps", fps.get_item_id(index))
			MobileRuntime.apply_graphics())
		var resolution := OptionButton.new()
		for percent: int in [65, 80, 100]:
			resolution.add_item("Render scale %s%%" % percent, percent)
		resolution.custom_minimum_size.y = 48
		var saved_scale := float(GameSettings.read("mobile", "resolution_scale", [0.65, 0.8, 1.0][graphics.selected]))
		resolution.select(0 if saved_scale < 0.73 else 1 if saved_scale < 0.9 else 2)
		body.add_child(resolution)
		resolution.item_selected.connect(func(index: int):
			preference("mobile", "resolution_scale", resolution.get_item_id(index) / 100.0)
			MobileRuntime.apply_graphics())
		graphics.item_selected.connect(func(index: int):
			resolution.select(index)
			preference("mobile", "resolution_scale", resolution.get_item_id(index) / 100.0)
			MobileRuntime.apply_graphics())
		var sensitivity := OptionButton.new()
		for caption: String in ["Touch camera: Slow", "Touch camera: Normal", "Touch camera: Fast"]:
			sensitivity.add_item(caption)
		sensitivity.custom_minimum_size.y = 48
		var saved := MobileRuntime.camera_sensitivity()
		sensitivity.select(0 if saved < 0.9 else 2 if saved > 1.1 else 1)
		body.add_child(sensitivity)
		sensitivity.item_selected.connect(func(index: int):
			preference("mobile", "camera_sensitivity", [0.65, 1.0, 1.5][index]))
		var joystick := OptionButton.new()
		for pixels: int in [110, 140, 170]:
			joystick.add_item("Joystick size %s" % pixels, pixels)
		joystick.custom_minimum_size.y = 48
		var saved_size := int(GameSettings.read("mobile", "joystick_size", 140))
		joystick.select(0 if saved_size < 125 else 2 if saved_size > 155 else 1)
		body.add_child(joystick)
		joystick.item_selected.connect(func(index: int):
			preference("mobile", "joystick_size", joystick.get_item_id(index)))
	labels_toggle = CheckButton.new()
	labels_toggle.text = "Show selected worker status"
	labels_toggle.button_pressed = bool(GameSettings.read("display", "worker_labels", true))
	body.add_child(labels_toggle)
	labels_toggle.toggled.connect(func(value: bool): preference("display", "worker_labels", value))
	if OS.has_feature("pc") and DisplayServer.get_name() != "headless":
		var fullscreen := CheckButton.new()
		fullscreen.text = "Fullscreen"
		fullscreen.button_pressed = DisplayServer.window_get_mode() == DisplayServer.WINDOW_MODE_FULLSCREEN
		body.add_child(fullscreen)
		fullscreen.toggled.connect(func(value: bool):
			DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_FULLSCREEN if value else DisplayServer.WINDOW_MODE_WINDOWED)
			preference("display", "fullscreen", value))
	if not main_menu_mode:
		body.add_child(label("Camera", 18))
		camera_follow_toggle = CheckButton.new()
		camera_follow_toggle.text = "Camera follows character"
		camera_follow_toggle.button_pressed = bool(GameSettings.read("camera", "follow_character", true))
		camera_follow_toggle.focus_mode = Control.FOCUS_NONE
		body.add_child(camera_follow_toggle)
		camera_follow_toggle.toggled.connect(func(value: bool):
			preference("camera", "follow_character", value)
			if valley_client != null and valley_client.controller != null:
				valley_client.controller.camera_follow = value
				valley_client.camera_drag = false
			elif game_world != null:
				game_world.get_node("TownPlayer").camera_follow = value)
		mouse_lock_toggle = CheckButton.new()
		mouse_lock_toggle.text = "Lock mouse for camera look"
		mouse_lock_toggle.focus_mode = Control.FOCUS_NONE
		mouse_lock_toggle.button_pressed = bool(GameSettings.read("camera", "mouse_look_lock", false))
		body.add_child(mouse_lock_toggle)
		var lock_help := label("On: move the mouse to look without holding a button. Esc releases the cursor. Off: right-drag to look. First person uses mouse-look.", 12)
		lock_help.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		body.add_child(lock_help)
		mouse_lock_toggle.toggled.connect(func(value: bool):
			preference("camera", "mouse_look_lock", value)
			if valley_client != null and valley_client.controller != null:
				valley_client.controller.mouse_look_lock = value
				valley_client.camera_drag = false
			elif game_world != null:
				game_world.get_node("TownPlayer").mouse_look_lock = value)
		var camera_actions := HBoxContainer.new()
		body.add_child(camera_actions)
		for entry in [["−", 1.2], ["+", 1.0 / 1.2]]:
			var factor: float = entry[1]
			camera_actions.add_child(button(entry[0], func():
				var world := current_world()
				if world != null: world.get_node("CameraPivot").zoom_by(factor)))
		camera_actions.add_child(button("Fit village", func():
			var world := current_world()
			if world != null: world.get_node("CameraPivot").fit_town()))
	var controls := label("Controls\nMove / pan: WASD or arrows\nInteract while walking: F\nRotate view: Q / E · Zoom: wheel or pinch\nPlacement: Enter to confirm · Escape to cancel\nTouch: drag the map and use onscreen buttons", 14)
	if not main_menu_mode: controls.text = "WASD Move\nCtrl Sprint / Shift Sneak\nSpace Jump / F Use tool\nE Backpack / 1-9 or wheel Hotbar\nF5 or C Camera / G Offhand\nRight-drag: rotate third-person camera\nLeft click Use or place / Right click Cancel preview\nEscape Menu"
	if valley_client == null and not main_menu_mode: controls.text = "Walk village: WASD / arrows\nCtrl Sprint / Shift Sneak / Space Jump\nE Village inventory / 1-9 or wheel Hotbar\nF Interact or request a worker\nC / F5 Cycle camera perspectives\nRight-drag: orbit / Settings: mouse-look lock\nPlacement: Enter Confirm / Esc Cancel\nManagement: drag Pan / wheel Zoom"
	controls.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	body.add_child(button("Controls guide", func(): controls.visible = not controls.visible))
	body.add_child(controls)
	controls.hide()
	hint = label("", 14)
	hint.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	body.add_child(hint)
	stack.add_child(button("Back" if main_menu_mode else "Resume game", close))
	if not main_menu_mode: stack.add_child(button("Return to main menu", return_to_menu))
	shade.hide()
	GameSettings.audio()
	if DisplayServer.get_name() != "headless" and bool(GameSettings.read("display", "fullscreen", false)):
		DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_FULLSCREEN)
	get_viewport().size_changed.connect(resize)
	resize()
	if not main_menu_mode: preload("res://Scripts/Multiplayer/Client/valley_retro.gd").decorate(root_control)

func current_world() -> Node3D:
	return valley_client.world if is_instance_valid(valley_client) else game_world

func style(color: Color) -> StyleBoxFlat:
	var box := StyleBoxFlat.new()
	box.bg_color = color
	box.set_corner_radius_all(14)
	box.content_margin_left = 16
	box.content_margin_right = 16
	box.content_margin_top = 12
	box.content_margin_bottom = 12
	return box

func label(text: String, font_size: int) -> Label:
	var node := Label.new()
	node.text = text
	node.add_theme_font_size_override("font_size", font_size)
	node.add_theme_color_override("font_color", Color("315c48"))
	return node

func button(text: String, action: Callable) -> Button:
	var node := Button.new()
	node.text = text
	node.custom_minimum_size.y = 48
	node.add_theme_font_size_override("font_size", 17)
	node.add_theme_color_override("font_color", Color("244e3b"))
	for state in ["normal", "hover", "pressed", "focus"]:
		node.add_theme_stylebox_override(state, style(Color("e2c897") if state != "pressed" else Color("ccb07e")))
	node.pressed.connect(action)
	return node

func audio_control(body: VBoxContainer, caption: String, key: String, fallback: float) -> HSlider:
	var heading := label(caption, 17)
	body.add_child(heading)
	var slider := HSlider.new()
	var track := style(Color("d8ddc9"))
	track.content_margin_left = 0
	track.content_margin_right = 0
	track.content_margin_top = 3
	track.content_margin_bottom = 3
	slider.add_theme_stylebox_override("slider", track)
	slider.add_theme_stylebox_override("grabber_area", style(Color("6b9972")))
	slider.max_value = 100
	slider.step = 1
	slider.custom_minimum_size.y = 32
	slider.value = float(GameSettings.read("audio", key, fallback))
	body.add_child(slider)
	heading.text = "%s · %s%%" % [caption, int(slider.value)]
	slider.value_changed.connect(func(value: float):
		heading.text = "%s · %s%%" % [caption, int(value)]
		preference("audio", key, value)
		GameSettings.audio())
	return slider

func add_hud_settings(body: VBoxContainer) -> void:
	var defaults: Dictionary = preload("res://Scripts/Multiplayer/Client/valley_touch_controls.gd").HUD_DEFAULTS
	var layout := VBoxContainer.new()
	body.add_child(button("Customize HUD", func(): layout.visible = not layout.visible))
	body.add_child(layout)
	layout.hide()
	var chooser := OptionButton.new()
	var actions := ["JUMP", "USE / PLACE", "RUN", "CANCEL", "ROTATE"]
	for caption: String in ["Jump", "Interact / Place", "Sprint", "Cancel", "Rotate"]: chooser.add_item(caption)
	chooser.custom_minimum_size.y = 48
	layout.add_child(chooser)
	var sliders: Array[HSlider] = []
	for axis: String in ["Horizontal position", "Vertical position", "Button size"]:
		layout.add_child(label(axis, 12))
		var slider := HSlider.new()
		slider.custom_minimum_size.y = 44
		slider.min_value = 44 if sliders.size() == 2 else 0
		slider.max_value = 88 if sliders.size() == 2 else 1
		slider.step = 2 if sliders.size() == 2 else 0.01
		layout.add_child(slider)
		sliders.append(slider)
	var refresh := func(index: int):
		var saved: Dictionary = GameSettings.read("mobile", "action_hud", {})
		var value: Vector3 = saved.get(actions[index], defaults[actions[index]])
		for axis in range(sliders.size()): sliders[axis].set_value_no_signal(value[axis])
	chooser.item_selected.connect(refresh)
	refresh.call(0)
	for slider: HSlider in sliders:
		slider.drag_ended.connect(func(changed: bool):
			if not changed: return
			var overrides: Dictionary = valley_client.touch_controls.hud_overrides
			overrides[actions[chooser.selected]] = Vector3(sliders[0].value, sliders[1].value, sliders[2].value)
			preference("mobile", "action_hud", overrides))
	layout.add_child(button("Reset HUD to default", func():
		valley_client.touch_controls.hud_overrides.clear()
		preference("mobile", "action_hud", {})
		refresh.call(chooser.selected)))

func preference(section: String, key: String, value: Variant) -> void:
	if not GameSettings.write(section, key, value): hint.text = "Settings could not be saved. Please try again."

func opened() -> bool:
	return is_instance_valid(shade) and shade.visible

func open() -> void:
	if movement_selector != null and is_instance_valid(valley_client.touch_controls):
		movement_selector.select(valley_client.touch_controls.movement_style)
	if valley_client != null and is_instance_valid(valley_client.voice): valley_client.voice.populate(voice_section)
	if opened(): return
	if valley_client != null and valley_client.game_interface != null:
		valley_client.game_interface.close_menu(false)
		valley_client.camera_drag = false
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	if game_world != null and valley_client == null:
		game_world.get_node("UI").overlay.hide()
		game_world.get_node("SoloServices").panel.hide()
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	previously_paused = get_tree().paused
	if game_world != null and valley_client == null: get_tree().paused = true
	shade.show()
	hint.text = "Settings are saved automatically." if main_menu_mode else "Friends’ Valley keeps running. Progress is saved by the server." if valley_client != null else "Your town is paused. Progress saves automatically and before returning to the menu."
	get_viewport().gui_release_focus()
	resize()

func close() -> void:
	shade.hide()
	if valley_client != null and valley_client.controller != null: valley_client.controller.apply_mouse_mode()
	if game_world != null and valley_client == null: get_tree().paused = previously_paused
	get_viewport().gui_release_focus()
	if game_world != null and valley_client == null: game_world.get_node("TownPlayer").apply_mouse_mode()

func return_to_menu() -> bool:
	if valley_client != null:
		# An embedded test server must persist each room before disconnecting.
		if is_instance_valid(valley_client.local_server):
			for code: String in valley_client.local_server.rooms:
				if not valley_client.local_server.rooms[code].world.get_node("SaveManager").save_game():
					hint.text = "Could not save your test valley. You are still in the game; please try again."
					return false
		close()
		valley_client.leave_after_save()
		return true
	if game_world == null: return false
	var placement := game_world.get_node("BuildingPlacement")
	if placement.placement_mode_active: placement.cancel_placement_session(false)
	if placement.removal_mode: game_world.get_node("UI").toggle_removal()
	if not game_world.get_node("SaveManager").save_game():
		hint.text = "Could not save your town. You are still in the game; please try again."
		return false
	close()
	get_tree().paused = false
	get_tree().change_scene_to_file("res://Scenes/UI/MainMenu.tscn")
	return true

func resize() -> void:
	var safe := MobileRuntime.safe_rect()
	var size := safe.size
	gear.position = safe.position + Vector2(minf(259, size.x - 64), 16)
	panel.custom_minimum_size.x = minf(440, size.x - 32)
	panel.size = Vector2(minf(440, size.x - 32), minf(730, size.y - 32))
	panel.position = safe.position + (size - panel.size) / 2.0

func _process(_delta: float) -> void:
	var world := current_world()
	if world == null: return
	var ui := world.get_node_or_null("UI")
	if not main_menu_mode and valley_client == null and ui != null:
		gear.visible = not ui.overlay.visible and not opened()
	var shown := bool(labels_toggle.button_pressed)
	for worker: Node in get_tree().get_nodes_in_group("farmers"):
		if worker.get_parent() != world: continue
		if is_instance_valid(worker.status): worker.status.visible = false
		if is_instance_valid(worker.home): worker.home.home_label.visible = false

func _input(event: InputEvent) -> void:
	if opened() and event is InputEventKey and event.pressed and event.keycode == KEY_ESCAPE:
		close()
		get_viewport().set_input_as_handled()

func _exit_tree() -> void:
	if game_world != null and valley_client == null and opened(): get_tree().paused = previously_paused
