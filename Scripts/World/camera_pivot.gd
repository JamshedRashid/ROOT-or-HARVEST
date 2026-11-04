extends Node3D

@export var camera: Camera3D
@export var min_zoom := 8.0
@export var max_zoom := 240.0
@export var keyboard_zoom_speed := 35.0
@export var rotation_speed := 1.5
const ISO_PITCH := 35.2643897
var touch_positions: Dictionary = {}
var left_down := false
var middle_down := false
var right_down := false
var left_orbit := false
var drag_start := Vector2.ZERO
var dragging := false
var snap_target := 0.0
var snapping := false
var navigation: PanelContainer
var last_viewport := Vector2.ZERO

func _ready() -> void:
	if camera == null:
		push_error("MainCamera is not assigned.")
		return
	camera.projection = Camera3D.PROJECTION_ORTHOGONAL
	camera.keep_aspect = Camera3D.KEEP_HEIGHT
	camera.far = 2000
	# A distant orthographic eye avoids clipping the expanded town while orbiting.
	camera.position = Vector3(400, tan(deg_to_rad(ISO_PITCH)) * sqrt(2.0) * 400, 400)
	camera.look_at(global_position, Vector3.UP)
	global_position = get_parent().get_node("Ground").global_position
	global_position.y = 0
	call_deferred("finish_setup")

func finish_setup() -> void:
	build_navigation()
	fit_town()

func blocked() -> bool:
	var client := get_parent().get_parent().get_node_or_null("ClientUI") as ValleyClientUI
	if client != null and is_instance_valid(client.gameplay_settings) and client.gameplay_settings.opened(): return true
	var services := get_parent().get_node_or_null("SoloServices")
	if services != null and is_instance_valid(services.panel) and services.panel.visible: return true
	var ui := get_parent().get_node_or_null("UI")
	return ui != null and is_instance_valid(ui.overlay) and ui.overlay.visible

func _process(delta: float) -> void:
	if camera == null: return
	if $"../TownPlayer".perspective_active():
		if is_instance_valid(navigation): navigation.hide()
		return
	if is_instance_valid(navigation):
		navigation.visible = not blocked()
	var viewport := get_viewport().get_visible_rect().size
	if viewport != last_viewport:
		last_viewport = viewport
		max_zoom = minf(zoom_ceiling(), maxf(120, fitting_zoom() * 1.25))
		if is_instance_valid(navigation):
			navigation.position = Vector2(viewport.x - 126, 16)
	if blocked():
		left_down = false
		middle_down = false
		right_down = false
		dragging = false
		touch_positions.clear()
		return
	if snapping:
		rotation.y = move_toward(rotation.y, snap_target, delta * 5.5)
		if is_equal_approx(rotation.y, snap_target):
			snapping = false
			rotation.y = wrapf(rotation.y, -PI, PI)
	var keyboard_free := get_viewport().gui_get_focus_owner() == null
	if keyboard_free and Input.is_key_pressed(KEY_SHIFT):
		var direction := float(Input.is_key_pressed(KEY_E)) - float(Input.is_key_pressed(KEY_Q))
		if direction != 0: orbit(direction * rotation_speed * delta)
	var pan := Vector2(float(Input.is_key_pressed(KEY_D) or Input.is_key_pressed(KEY_RIGHT)) - float(Input.is_key_pressed(KEY_A) or Input.is_key_pressed(KEY_LEFT)), float(Input.is_key_pressed(KEY_S) or Input.is_key_pressed(KEY_DOWN)) - float(Input.is_key_pressed(KEY_W) or Input.is_key_pressed(KEY_UP)))
	if keyboard_free and not $"../TownPlayer".walk_mode and not pan.is_zero_approx(): pan_pixels(-pan.normalized() * delta * 260)
	if keyboard_free and Input.is_key_pressed(KEY_EQUAL): camera.size -= keyboard_zoom_speed * delta
	if keyboard_free and Input.is_key_pressed(KEY_MINUS): camera.size += keyboard_zoom_speed * delta
	clamp_camera_zoom()
	clamp_focus()

func _input(event: InputEvent) -> void:
	if $"../TownPlayer".perspective_active(): return
	var ui := get_parent().get_node_or_null("UI")
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_RIGHT and ui != null and is_instance_valid(ui.inspector) and ui.inspector.visible and ui.inspector.get_global_rect().has_point(event.position):
		_unhandled_input(event)
		get_viewport().set_input_as_handled()
	elif event is InputEventMouseMotion and right_down:
		_unhandled_input(event)
		get_viewport().set_input_as_handled()
	# Releases must clear drag state even when a modal/control consumes them.
	if event is InputEventMouseButton and not event.pressed:
		if event.button_index == MOUSE_BUTTON_LEFT: left_down = false
		if event.button_index == MOUSE_BUTTON_MIDDLE: middle_down = false
		if event.button_index == MOUSE_BUTTON_RIGHT: right_down = false
		if event.button_index == MOUSE_BUTTON_LEFT:
			cancel_map_click.call_deferred()
	if event is InputEventScreenTouch and not event.pressed:
		touch_positions.erase(event.index)

func _unhandled_input(event: InputEvent) -> void:
	if MobileRuntime.emulated_mouse(event):
		return
	if MobileRuntime.enabled() and (event is InputEventScreenTouch or event is InputEventScreenDrag) and $"../BuildingPlacement".placement_mode_active:
		touch_positions.clear()
		return
	if camera == null or blocked() or $"../TownPlayer".perspective_active(): return
	if $"../TownPlayer".walk_mode and event is InputEventKey and event.keycode == KEY_E and not event.shift_pressed: return
	if event is InputEventMagnifyGesture:
		cancel_map_click()
		if event.factor > 0: zoom_by(1.0 / event.factor)
		get_viewport().set_input_as_handled()
		return
	if event is InputEventPanGesture:
		cancel_map_click()
		if event.alt_pressed or event.ctrl_pressed or right_down:
			var amount: float = event.delta.x if absf(event.delta.x) > absf(event.delta.y) else event.delta.y
			orbit(-amount * 0.035)
		elif event.shift_pressed:
			pan_pixels(event.delta * 12)
		else:
			zoom_by(exp(clampf(event.delta.y * 0.035, -0.5, 0.5)))
		get_viewport().set_input_as_handled()
		return
	if event is InputEventKey and event.pressed and not event.echo:
		if event.keycode in [KEY_Q, KEY_E] and not event.shift_pressed:
			rotate_stop(-1 if event.keycode == KEY_Q else 1)
			get_viewport().set_input_as_handled()
		elif event.keycode == KEY_HOME:
			fit_town()
			get_viewport().set_input_as_handled()
	if event is InputEventMouseButton:
		if event.button_index in [MOUSE_BUTTON_LEFT, MOUSE_BUTTON_RIGHT, MOUSE_BUTTON_MIDDLE] and event.pressed:
			var focus := get_viewport().gui_get_focus_owner()
			if focus != null: focus.release_focus()
			drag_start = event.position
			dragging = false
		if event.button_index == MOUSE_BUTTON_LEFT and event.pressed:
			left_down = true
			left_orbit = event.ctrl_pressed
			if left_orbit: cancel_map_click()
		if event.button_index == MOUSE_BUTTON_RIGHT:
			right_down = event.pressed
			cancel_map_click()
			get_viewport().set_input_as_handled()
		if event.button_index == MOUSE_BUTTON_MIDDLE:
			middle_down = event.pressed
			cancel_map_click()
			get_viewport().set_input_as_handled()
		if event.pressed and event.button_index in [MOUSE_BUTTON_WHEEL_UP, MOUSE_BUTTON_WHEEL_DOWN]:
			cancel_map_click()
			zoom_by(pow(0.88 if event.button_index == MOUSE_BUTTON_WHEEL_UP else 1.0 / 0.88, clampf(event.factor, 0.01, 10)))
			get_viewport().set_input_as_handled()
	if event is InputEventMouseMotion and touch_positions.is_empty():
		if Input.is_key_pressed(KEY_C):
			cancel_map_click()
			orbit(-event.relative.x * 0.008)
			get_viewport().set_input_as_handled()
		elif right_down or middle_down or left_down:
			if not dragging and event.position.distance_to(drag_start) <= 8: return
			var movement: Vector2 = event.relative if dragging else event.position - drag_start
			dragging = true
			cancel_map_click()
			if right_down or middle_down or left_orbit:
				orbit(-movement.x * 0.008)
			else: pan_pixels(movement)
			get_viewport().set_input_as_handled()
	if event is InputEventScreenTouch and event.pressed:
		touch_positions[event.index] = event.position
	if event is InputEventScreenDrag:
		if not touch_positions.has(event.index): return
		if touch_positions.size() == 1:
			touch_positions[event.index] = event.position
			pan_pixels(event.relative * MobileRuntime.camera_sensitivity() if MobileRuntime.enabled() else event.relative)
		elif touch_positions.size() == 2:
			var keys := touch_positions.keys()
			keys.sort()
			var old_a: Vector2 = touch_positions[keys[0]]
			var old_b: Vector2 = touch_positions[keys[1]]
			touch_positions[event.index] = event.position
			var a: Vector2 = touch_positions[keys[0]]
			var b: Vector2 = touch_positions[keys[1]]
			var before := old_b - old_a
			var after := b - a
			if before.length() > 20 and after.length() > 20:
				zoom_by(before.length() / after.length())
				orbit(-wrapf(after.angle() - before.angle(), -PI, PI))
			pan_pixels((a + b - old_a - old_b) / 2.0)

func orbit(angle: float) -> void:
	if blocked(): return
	cancel_map_click()
	snapping = false
	rotation.y = wrapf(rotation.y + angle, -PI, PI)

func rotate_stop(direction: int) -> void:
	if blocked(): return
	cancel_map_click()
	var base := snap_target if snapping else rotation.y
	snap_target = (roundf(base / (PI / 2.0)) + direction) * PI / 2.0
	snapping = true

func pan_pixels(relative: Vector2) -> void:
	var height := get_viewport().get_visible_rect().size.y
	var right := camera.global_basis.x
	var forward := -camera.global_basis.z
	right.y = 0
	forward.y = 0
	var scale := camera.size / maxf(1, height)
	global_position += (-right.normalized() * relative.x + forward.normalized() * relative.y / sin(deg_to_rad(ISO_PITCH))) * scale
	clamp_focus()

func clamp_focus() -> void:
	var ground: MeshInstance3D = get_parent().get_node("Ground")
	var half: Vector3 = ground.mesh.size / 2.0
	global_position.x = clampf(global_position.x, ground.global_position.x - half.x - 6, ground.global_position.x + half.x + 14)
	global_position.z = clampf(global_position.z, ground.global_position.z - half.z - 6, ground.global_position.z + half.z + 6)
	global_position.y = 0

func fitting_zoom() -> float:
	var ground: MeshInstance3D = get_parent().get_node("Ground")
	var bounds := AABB(Vector3(ground.global_position.x - ground.mesh.size.x / 2, 0, ground.global_position.z - ground.mesh.size.z / 2), Vector3(ground.mesh.size.x + 14, 6, ground.mesh.size.z))
	var span := Vector2.ZERO
	var minimum := Vector2(INF, INF)
	var maximum := Vector2(-INF, -INF)
	for i in range(8):
		var point := camera.global_basis.inverse() * bounds.get_endpoint(i)
		minimum = minimum.min(Vector2(point.x, point.y))
		maximum = maximum.max(Vector2(point.x, point.y))
	span = maximum - minimum
	var viewport := get_viewport().get_visible_rect().size
	return maxf(span.y, span.x / maxf(0.1, viewport.x / viewport.y)) * 1.20

func fit_town() -> void:
	if blocked(): return
	var ground: MeshInstance3D = get_parent().get_node("Ground")
	global_position = ground.global_position + Vector3(7, 0, 0)
	global_position.y = 0
	var fit := fitting_zoom()
	max_zoom = minf(zoom_ceiling(), maxf(120, fit * 1.25))
	camera.size = minf(fit, max_zoom)
	clamp_focus()

func zoom_ceiling() -> float:
	# Keep all supported views inside the scenery and away from the hidden route end.
	var viewport := get_viewport().get_visible_rect().size
	return minf(640, 1600 / maxf(1, viewport.x / maxf(1, viewport.y)))

func zoom_by(factor: float) -> void:
	if blocked(): return
	camera.size *= factor
	clamp_camera_zoom()

func clamp_camera_zoom() -> void:
	camera.size = clampf(camera.size, min_zoom, max_zoom)

func build_navigation() -> void:
	var ui := get_parent().get_node("UI")
	navigation = PanelContainer.new()
	navigation.add_theme_stylebox_override("panel", ui.style(ui.CREAM, 10))
	var body := VBoxContainer.new()
	navigation.add_child(body)
	for pair in [["L90", "R90"], ["−", "+"]]:
		var row := HBoxContainer.new()
		body.add_child(row)
		for caption: String in pair:
			var action: Callable
			match caption:
				"L90": action = func(): rotate_stop(-1)
				"R90": action = func(): rotate_stop(1)
				"−": action = func(): zoom_by(1.2)
				"+": action = func(): zoom_by(1 / 1.2)
			var button: Button = ui.button(caption, action)
			button.custom_minimum_size = Vector2(38, 36)
			button.add_theme_font_size_override("font_size", 12)
			for state in ["normal", "hover", "pressed", "disabled", "focus"]:
				var box: StyleBox = button.get_theme_stylebox(state).duplicate()
				box.content_margin_left = 4
				box.content_margin_right = 4
				button.add_theme_stylebox_override(state, box)
			row.add_child(button)
	var fit: Button = ui.button("Fit town", fit_town)
	fit.custom_minimum_size = Vector2(80, 36)
	fit.add_theme_font_size_override("font_size", 13)
	body.add_child(fit)
	navigation.tooltip_text = "Left drag: pan · Right drag: orbit · Wheel: zoom\nMac: secondary/Control-click drag to orbit; pinch/scroll to zoom\nShift-scroll: pan · Option-scroll: orbit · Q/E: 90° · Home: fit\nEnter: confirm placement · Escape: cancel · Remove tool: delete"
	ui.root_control.add_child(navigation)
	navigation.position = Vector2(get_viewport().get_visible_rect().size.x - 126, 16)

func cancel_map_click() -> void:
	var placement := get_parent().get_node_or_null("BuildingPlacement")
	if placement != null:
		placement.click_pending = false
		placement.click_dragged = true

func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_WINDOW_FOCUS_OUT:
		left_down = false
		middle_down = false
		right_down = false
		dragging = false
		touch_positions.clear()
		if is_inside_tree(): cancel_map_click()
