extends Node
class_name MobileRuntime

var last_safe_rect := Rect2()

static func enabled() -> bool:
	return OS.has_feature("mobile") or "--mobile-preview" in OS.get_cmdline_user_args() or (
		OS.has_feature("editor") and bool(ProjectSettings.get_setting("friends_valley/mobile_preview", false))
	)

func _ready() -> void:
	if not enabled():
		set_process(false)
		return
	var window := get_window()
	window.content_scale_size = Vector2i(800, 420)
	window.content_scale_mode = Window.CONTENT_SCALE_MODE_CANVAS_ITEMS
	window.content_scale_aspect = Window.CONTENT_SCALE_ASPECT_EXPAND
	apply_graphics()

func _process(_delta: float) -> void:
	var current := safe_rect()
	if current != last_safe_rect:
		last_safe_rect = current
		get_viewport().size_changed.emit()

static func safe_rect() -> Rect2:
	var viewport := (Engine.get_main_loop() as SceneTree).root
	var visible := viewport.get_visible_rect()
	if not OS.has_feature("mobile"):
		return visible
	var native := DisplayServer.get_display_safe_area()
	if native.size.x <= 0 or native.size.y <= 0:
		return visible
	var inverse := viewport.get_screen_transform().affine_inverse()
	var safe := visible.intersection(Rect2(inverse * Vector2(native.position), inverse.basis_xform(Vector2(native.size))))
	if safe.size.x <= 0.0 or safe.size.y <= 0.0:
		safe = visible
	var keyboard := DisplayServer.virtual_keyboard_get_height()
	if keyboard > 0:
		var inset := inverse.basis_xform(Vector2(0, keyboard)).y
		safe.size.y = maxf(96.0, minf(safe.end.y, visible.end.y - inset) - safe.position.y)
	return safe

static func apply_graphics() -> void:
	if not enabled():
		return
	var quality := clampi(int(GameSettings.read("display", "world_quality", 1)), 0, 2)
	var default_scale: float = [0.65, 0.8, 1.0][quality]
	(Engine.get_main_loop() as SceneTree).root.scaling_3d_scale = clampf(float(GameSettings.read("mobile", "resolution_scale", default_scale)), 0.5, 1.0)
	Engine.max_fps = 60 if int(GameSettings.read("mobile", "fps", 30)) == 60 else 30

static func camera_sensitivity() -> float:
	return clampf(float(GameSettings.read("mobile", "camera_sensitivity", 1.0)), 0.5, 2.0)

static func pinch_factor(points: Dictionary, index: int, position: Vector2) -> float:
	var previous: Vector2 = points[index]
	points[index] = position
	if points.size() != 2:
		return 1.0
	for other: int in points:
		if other != index:
			var anchor: Vector2 = points[other]
			var before := previous.distance_to(anchor)
			var after := position.distance_to(anchor)
			if before >= 16.0 and after >= 16.0:
				return clampf(before / after, 0.8, 1.25)
	return 1.0

static func emulated_mouse(event: InputEvent) -> bool:
	return enabled() and event is InputEventMouse and event.device == InputEvent.DEVICE_ID_EMULATION
