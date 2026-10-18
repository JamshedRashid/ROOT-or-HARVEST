extends SceneTree
var failures := 0
func check(ok: bool, message: String) -> void:
	print(("PASS: " if ok else "FAIL: ") + message)
	if not ok: failures += 1
func _initialize() -> void: run.call_deferred()
func click(control: Control) -> void:
	# Text fields need their lobby scroll position settled before receiving a click.
	# Hotbar buttons may refresh during an await; capture their screen point immediately.
	if control is LineEdit:
		var ancestor: Node = control.get_parent()
		while ancestor != null:
			if ancestor is ScrollContainer: ancestor.ensure_control_visible(control)
			ancestor = ancestor.get_parent()
		await process_frame
		await process_frame
	var point := control.get_global_rect().get_center()
	var motion := InputEventMouseMotion.new()
	motion.position = point
	root.push_input(motion)
	await process_frame
	for pressed: bool in [true, false]:
		var event := InputEventMouseButton.new()
		event.position = point
		event.button_index = MOUSE_BUTTON_LEFT
		event.pressed = pressed
		root.push_input(event)
		await process_frame
func run() -> void:
	root.size = Vector2i(1280, 1000)
	var host: ValleyNetwork = load("res://Scenes/Multiplayer/FriendsValley.tscn").instantiate()
	root.add_child(host)
	var ui: ValleyClientUI = host.get_node("ClientUI")
	ui.host_port = 24841
	ui.show_library("Create New Village")
	await process_frame
	await process_frame
	await click(ui.nickname)
	check(root.gui_get_focus_owner() == ui.nickname, "Name field retains mouse-selected focus")
	ui.nickname.select_all()
	var typed := InputEventKey.new()
	typed.keycode = KEY_T
	typed.unicode = 116
	typed.pressed = true
	root.push_input(typed)
	await process_frame
	check(ui.nickname.text == "t", "Keyboard typing edits the selected name field")
	ui.show_library("Join Village")
	await process_frame
	await click(ui.room_code)
	for frame in range(3): await process_frame
	check(root.gui_get_focus_owner() == ui.room_code, "Room code retains mouse-selected focus")
	ui.address.grab_focus()
	for frame in range(5): await process_frame
	check(root.gui_get_focus_owner() == ui.address, "Address field retains focus across idle frames")
	ui.show_library("Create New Village")
	await process_frame
	await click(ui.capacity.get_line_edit())
	check(root.gui_get_focus_owner() == ui.capacity.get_line_edit(), "Player count field accepts mouse selection")
	var host_button: Button
	for node: Node in ui.panel.find_children("*", "Button", true, false):
		if node.text == "Host on Wi-Fi": host_button = node
	check(host_button != null, "Host button exists")
	if host_button != null:
		var scroll: ScrollContainer = ui.panel.get_child(0)
		scroll.ensure_control_visible(host_button)
		await process_frame
		await process_frame
		await click(host_button)
		for attempt in range(200):
			await create_timer(0.02).timeout
			if ui.world != null: break
		check(ui.world != null and not host.local_room.is_empty(), "Mouse click on Host starts and joins a room")
	host.close()
	ui.stop_local_test()
	host.queue_free()
	await process_frame
	print("LOBBY INPUT RESULT: %s failures" % failures)
	quit(1 if failures else 0)
