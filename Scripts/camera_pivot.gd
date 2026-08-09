extends Node3D

@export var camera: Camera3D

@export var rotation_speed: float = 1.5
@export var keyboard_zoom_speed: float = 12.0
@export var phone_zoom_speed: float = 0.015
@export var phone_pan_speed: float = 0.0025

@export var min_zoom: float = 8.0
@export var max_zoom: float = 60.0

var touch_positions: Dictionary = {}
var previous_touch_distance: float = 0.0


func _ready() -> void:
	if camera == null:
		push_error("MainCamera is not assigned.")
		return

	camera.look_at(global_position, Vector3.UP)
	camera.size = clampf(camera.size, min_zoom, max_zoom)


func _process(delta: float) -> void:
	if camera == null:
		return

	var rotation_direction := 0.0

	if Input.is_key_pressed(KEY_Q):
		rotation_direction -= 1.0

	if Input.is_key_pressed(KEY_E):
		rotation_direction += 1.0

	rotate_y(rotation_direction * rotation_speed * delta)

	# Desktop zoom controls.
	if Input.is_key_pressed(KEY_EQUAL):
		camera.size -= keyboard_zoom_speed * delta

	if Input.is_key_pressed(KEY_MINUS):
		camera.size += keyboard_zoom_speed * delta

	clamp_camera_zoom()


func _unhandled_input(event: InputEvent) -> void:
	if camera == null:
		return

	if event is InputEventScreenTouch:
		handle_screen_touch(event)

	elif event is InputEventScreenDrag:
		handle_screen_drag(event)
		
	elif event is InputEventMouseMotion:
		if Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT):
			handle_phone_pan(event.relative)

func handle_screen_touch(event: InputEventScreenTouch) -> void:
	if event.pressed:
		touch_positions[event.index] = event.position
	else:
		touch_positions.erase(event.index)

	if touch_positions.size() != 2:
		previous_touch_distance = 0.0


func handle_screen_drag(event: InputEventScreenDrag) -> void:
	touch_positions[event.index] = event.position

	if touch_positions.size() == 1:
		handle_phone_pan(event.relative)

	elif touch_positions.size() == 2:
		handle_phone_pinch_zoom()


func handle_phone_pan(drag_amount: Vector2) -> void:
	var camera_right := camera.global_basis.x
	camera_right.y = 0.0
	camera_right = camera_right.normalized()

	var camera_forward := -camera.global_basis.z
	camera_forward.y = 0.0
	camera_forward = camera_forward.normalized()

	# Scale panning with zoom so it feels consistent.
	var pan_scale := camera.size * phone_pan_speed

	global_position += (
		camera_right * -drag_amount.x
		+ camera_forward * drag_amount.y
	) * pan_scale


func handle_phone_pinch_zoom() -> void:
	var touch_ids: Array = touch_positions.keys()

	var first_position: Vector2 = touch_positions[touch_ids[0]]
	var second_position: Vector2 = touch_positions[touch_ids[1]]

	var current_distance: float = first_position.distance_to(
		second_position
	)

	if previous_touch_distance == 0.0:
		previous_touch_distance = current_distance
		return

	var distance_change := current_distance - previous_touch_distance

	distance_change = clampf(
		distance_change,
		-30.0,
		30.0
	)

	# Fingers apart = zoom in.
	# Fingers together = zoom out.
	camera.size -= distance_change * phone_zoom_speed

	clamp_camera_zoom()
	previous_touch_distance = current_distance


func clamp_camera_zoom() -> void:
	camera.size = clampf(
		camera.size,
		min_zoom,
		max_zoom
	)
