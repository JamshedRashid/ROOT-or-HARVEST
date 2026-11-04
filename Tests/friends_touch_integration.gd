extends "res://Tests/friends_save_continue_integration.gd"

func touch(index: int, position: Vector2, pressed: bool) -> void:
	var event := InputEventScreenTouch.new()
	event.index = index
	event.position = position
	event.pressed = pressed
	root.push_input(event)
	await process_frame

func run() -> void:
	test_port = 24868
	root.size = Vector2i(1280,720)
	var host := launch(false)
	await wait_join(host)
	code = host.local_room
	host.select_profession.rpc_id(1,"farmer")
	var ui: ValleyClientUI = host.get_node("ClientUI")
	for attempt in range(200):
		await create_timer(0.02).timeout
		if ui.session_active(): break
	await create_timer(0.15).timeout
	ui.game_interface.close_menu()
	var controls: Node = ui.touch_controls
	controls.enabled = true
	await process_frame
	await process_frame
	var center: Vector2 = controls.stick.get_global_rect().get_center()
	await touch(0,center+Vector2(55,0),true)
	check(ui.pad.x > 0.5,"touch joystick moves without keyboard input")
	await touch(1,Vector2(720,220),true)
	var before: float = ui.camera_yaw
	var drag := InputEventScreenDrag.new()
	drag.index = 1
	drag.position = Vector2(750,210)
	drag.relative = Vector2(30,-10)
	root.push_input(drag)
	await process_frame
	check(ui.camera_yaw != before and ui.pad.x > 0.5,"a second finger looks while the first keeps moving")
	await touch(6,Vector2(900,235),true)
	var zoom_before: float = controls.zoom
	var yaw_before: float = ui.camera_yaw
	drag.index = 6
	drag.position = Vector2(955,235)
	drag.relative = Vector2(55,0)
	root.push_input(drag)
	await process_frame
	check(controls.zoom < zoom_before and is_equal_approx(ui.camera_yaw,yaw_before) and ui.pad.x > 0.5,"pinch zoom leaves yaw and joystick alone")
	await touch(6,Vector2(955,235),false)
	await touch(2,controls.actions.JUMP.get_global_rect().get_center(),true)
	check(controls.jump and ui.pad.x > 0.5,"third finger can hold Jump while moving and looking")
	await touch(3,controls.actions.RUN.get_global_rect().get_center(),true)
	await touch(3,controls.actions.RUN.get_global_rect().get_center(),false)
	check(controls.sprint,"touch sprint toggles without holding Ctrl")
	await touch(2,controls.actions.JUMP.get_global_rect().get_center(),false)
	await touch(0,center,false)
	await touch(1,Vector2(750,210),false)
	check(not controls.jump and ui.pad == Vector2.ZERO and controls.look_finger == -1,"releasing fingers clears movement and jump")
	var slot_point: Vector2 = ui.game_interface.bar.get_child(1).get_global_rect().get_center()
	await touch(4,slot_point,true)
	await touch(4,slot_point,false)
	check(ui.game_interface.selected == 1,"touch hotbar selection uses the existing inventory")
	await touch(5,ui.voice.speaker_button.get_global_rect().get_center(),true)
	await touch(5,ui.voice.speaker_button.get_global_rect().get_center(),false)
	check(ui.game_interface.menu == "Voice" and not controls.layer.visible and not controls.sprint,"touch speaker opens one menu and clears held movement")
	var back: Button = ui.actions_body.get_child(0)
	check(back.text == "< Back to village","voice panel includes a touch-sized return button")
	back.pressed.emit()
	await process_frame
	check(ui.game_interface.menu.is_empty() and not ui.actions_panel.visible,"closing voice returns to an unobstructed game")
	root.size = Vector2i(640,360)
	await process_frame
	await process_frame
	var fits := true
	for button: Control in controls.actions.values():
		var rect := button.get_global_rect()
		fits = fits and rect.position.x >= 0 and rect.position.y >= 0 and rect.end.x <= 640 and rect.end.y <= 360
	check(fits,"touch actions fit a small landscape viewport")
	check(ui.game_interface.bar.get_child_count() == 9,"mobile controls preserve all nine existing hotbar slots")
	await stop(host)
	for suffix: String in ["", ".bak", ".bak2", ".tmp"]: DirAccess.remove_absolute(ProjectSettings.globalize_path(Library.ROOT+code+".json"+suffix))
	for suffix: String in ["", ".bak", ".tmp", ".menu", ".menu.bak", ".menu.tmp"]: DirAccess.remove_absolute(ProjectSettings.globalize_path(host_history+suffix))
	print("FRIENDS TOUCH RESULT: %d failures" % failures)
	quit(1 if failures else 0)
