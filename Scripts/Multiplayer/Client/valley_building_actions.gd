extends Node
const HOLD_SECONDS := 2.0
var client: ValleyClientUI
var panel: PanelContainer
var title: Label
var holding := false
var triggered := false
var cancelled := false
var held_time := 0.0
var pointer := Vector2.ZERO
var start_pointer := Vector2.ZERO
var touch_id := -1
var selected_cell := Vector2i(-1,-1)
var selected_token := ""
var moving_cell := Vector2i(-1,-1)
var moving_token := ""
var moving_turn := 0
var last_touch_msec := -1000
var pending_move_request := -1
var pending_begin_request := -1
var origin_ready := false

func initialize(context: ValleyClientUI) -> void:
	client = context
	panel = PanelContainer.new()
	panel.name = "BuildingHoldMenu"
	client.root_control.add_child(panel)
	var column := VBoxContainer.new()
	panel.add_child(column)
	var heading := HBoxContainer.new()
	column.add_child(heading)
	title = Label.new()
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	heading.add_child(title)
	heading.add_child(client.game_interface.make_button("×",close))
	var row := HBoxContainer.new()
	column.add_child(row)
	for entry: Array in [["ROTATE",rotate_selected],["REMOVE",remove_selected],["MOVE",move_selected]]:
		var button: Button = client.game_interface.make_button(entry[0],entry[1])
		button.custom_minimum_size = Vector2(90,52)
		row.add_child(button)
	var torch_button: Button = client.game_interface.make_button("PICK UP", pickup_torch)
	torch_button.name = "PickupTorch"
	torch_button.custom_minimum_size = Vector2(90, 52)
	row.add_child(torch_button)
	panel.hide()

func pickup_torch() -> void:
	var item := selected()
	if item == null or item.get_building_type() != "fire_torch": return
	client.request_id += 1
	client.network.pickup_torch.rpc_id(1, selected_cell, selected_token, client.request_id)
	close()

func close() -> void:
	panel.hide()
	if client.game_interface.menu == "Building actions": client.game_interface.menu = ""

func pick(at: Vector2) -> Building:
	client.guidance.refresh_target(at,false)
	return client.world.get_node("GridManager").get_building(client.guidance.target_cell)

func _process(delta: float) -> void:
	if client == null or not client.session_active():
		holding = false
		if panel != null: close()
		return
	if panel.visible:
		if client.game_interface.menu != "Building actions": close(); return
		panel.reset_size()
		var size := client.get_viewport().get_visible_rect().size
		panel.position = Vector2(maxf(4,(size.x-panel.size.x)/2),maxf(4,size.y-panel.size.y-125))
	if not holding or cancelled or triggered: return
	if not client.game_interface.menu.is_empty() or client.world.get_node("BuildingPlacement").placement_mode_active:
		cancelled = true
		return
	held_time += delta
	client.game_interface.notice_text = "Hold to manage building · %s%%" % mini(100,int(held_time/HOLD_SECONDS*100))
	client.game_interface.notice_until = Time.get_ticks_msec()+150
	if held_time < HOLD_SECONDS: return
	var item := pick(pointer)
	if not is_instance_valid(item) or item.grid_position != selected_cell: cancelled = true; return
	var record: Dictionary = client.rotation_ui.record(selected_cell)
	if str(record.get("removal_token","")) != selected_token: cancelled = true; return
	triggered = true
	title.text = item.building_data.display_name
	panel.find_child("PickupTorch", true, false).visible = item.get_building_type() == "fire_torch"
	client.game_interface.menu = "Building actions"
	client.controller.cursor_released = true
	client.camera_drag = false
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	panel.show()

func _input(event: InputEvent) -> void:
	if event is InputEventScreenTouch: last_touch_msec = Time.get_ticks_msec()
	if not holding: return
	var release: bool = (event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT and not event.pressed and touch_id < 0) or (event is InputEventScreenTouch and event.index == touch_id and (not event.pressed or event.canceled))
	if event is InputEventMouseMotion and touch_id < 0:
		pointer = event.position
		if pointer.distance_to(start_pointer)>16: cancelled = true
		get_viewport().set_input_as_handled()
	elif event is InputEventScreenDrag and event.index == touch_id:
		pointer = event.position
		if pointer.distance_to(start_pointer)>24:
			cancelled = true
			if not triggered and client.touch_controls != null and client.touch_controls.enabled:
				holding = false
				client.touch_controls.look_finger = touch_id
				client.touch_controls.camera_fingers[touch_id] = event.position
				client.camera_yaw -= event.relative.x*0.004
				client.camera_pitch = clampf(client.camera_pitch-event.relative.y*0.004,-1.2,0.5)
		get_viewport().set_input_as_handled()
	if release:
		holding = false
		if not triggered and not cancelled and not (event is InputEventScreenTouch and event.canceled): client.guidance.activate(true,pointer)
		get_viewport().set_input_as_handled()

func handle(event: InputEvent) -> bool:
	if not client.session_active(): return false
	if event is InputEventMouseButton and Time.get_ticks_msec()-last_touch_msec < 500: return true
	if panel.visible:
		if event is InputEventKey and event.pressed and event.keycode == KEY_ESCAPE: close(); return true
		if (event is InputEventMouseButton or event is InputEventScreenTouch) and event.pressed:
			if not panel.get_global_rect().has_point(event.position): close()
			return true
		return false
	if not MobileRuntime.enabled() and is_moving() and client.game_interface.menu.is_empty() and not client.gameplay_settings.opened() and event is InputEventScreenTouch and event.pressed:
		client.update_carry_preview(event.position)
		confirm_move()
		return true
	if not client.game_interface.menu.is_empty() or client.gameplay_settings.opened() or client.game_interface.removal.active or client.world.get_node("BuildingPlacement").placement_mode_active: return false
	var press: bool = (event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT and event.pressed) or (event is InputEventScreenTouch and event.pressed)
	if not press: return false
	if holding: cancelled = true; return true
	pointer = client.get_viewport().get_visible_rect().size/2 if client.controller.aim_locked() and event is InputEventMouseButton else event.position
	var item := pick(pointer)
	if not is_instance_valid(item): return false
	selected_cell = item.grid_position
	selected_token = str(client.rotation_ui.record(selected_cell).get("removal_token",""))
	if selected_token.is_empty(): return false
	start_pointer = pointer
	touch_id = event.index if event is InputEventScreenTouch else -1
	held_time = 0.0
	holding = true
	triggered = false
	cancelled = false
	return true

func selected() -> Building:
	var item: Building = client.world.get_node("GridManager").get_building(selected_cell)
	if not is_instance_valid(item) or str(client.rotation_ui.record(selected_cell).get("removal_token","")) != selected_token: return null
	return item

func rotate_selected() -> void:
	close()
	var item := selected()
	if item != null: client.rotation_ui.request_at(selected_cell,selected_token,item.orientation)

func remove_selected() -> void:
	close()
	var item := selected()
	if item != null: client.game_interface.removal.review(item)

func move_selected() -> void:
	close()
	var item := selected()
	if item == null: return
	var issue := ValleyPersonalRules.removal_profession_problem(item.building_data,str(client.game_interface.own().get("role","")))
	if not issue.is_empty(): client.guidance.notify(issue.replace("Removal","Moving")); return
	if not item.is_operational(): client.guidance.notify("Finish construction before moving."); return
	var own: Dictionary = client.network.latest.get("players",{}).get(str(client.network.multiplayer.get_unique_id()),{})
	if not ValleyPersonalRules.near(client.world,own,item.grid_position,item.building_data.footprint): client.guidance.notify("Walk closer before moving this building."); return
	moving_cell = selected_cell
	moving_token = selected_token
	moving_turn = item.orientation
	origin_ready = false
	client.request_id += 1
	pending_begin_request = client.request_id
	var nonce: String = client.network.latest.get("world",{}).get("valley",{}).get("session_nonce","")
	client.network.begin_move_building.rpc_id(1,moving_cell,moving_turn,moving_token,pending_begin_request,nonce)
	client.controller.cursor_released = true
	client.world.get_node("BuildingPlacement").select_building(item.building_data)
	client.controller.apply_mouse_mode()
	var fee: int = client.world.get_node("BuildingPlacement").transform_actions.fee(item)
	client.guidance.notify("MOVE · Choose clear land, then click / tap or Enter · $%s · Right click / Esc cancels" % fee)

func is_moving() -> bool:
	return not moving_token.is_empty()

func move_problem(cell: Vector2i) -> String:
	var item: Building = client.world.get_node("GridManager").get_building(moving_cell)
	if item == null or str(client.rotation_ui.record(moving_cell).get("removal_token","")) != moving_token: return "This building changed. Cancel and select it again."
	var own: Dictionary = client.network.latest.get("players",{}).get(str(client.network.multiplayer.get_unique_id()),{})
	if not ValleyPersonalRules.near(client.world,own,cell,item.building_data.footprint): return "Walk closer to the destination."
	var actions: BuildingTransform = client.world.get_node("BuildingPlacement").transform_actions
	actions.relocating = item
	var issue := actions.problem(cell,moving_turn)
	actions.cancel()
	return issue

func confirm_move() -> void:
	if pending_move_request >= 0: return
	if not origin_ready: client.guidance.notify("Waiting for the host to approve moving this building."); return
	var cell: Vector2i = client.world.get_node("BuildingPlacement").current_grid_position
	var issue := move_problem(cell)
	if not issue.is_empty(): client.guidance.notify(issue); return
	client.request_id += 1
	pending_move_request = client.request_id
	var nonce: String = client.network.latest.get("world",{}).get("valley",{}).get("session_nonce","")
	client.network.move_building.rpc_id(1,moving_cell,cell,moving_turn,moving_token,client.request_id,nonce)
	client.guidance.notify("Placing building · Waiting for the host…")

func receive_begin(request: int, accepted: bool, message: String) -> void:
	if request != pending_begin_request or not is_moving(): return
	pending_begin_request = -1
	origin_ready = accepted
	if not accepted: client.cancel_carry(); client.guidance.notify(message)

func receive_move(request: int, accepted: bool, message: String) -> void:
	if request != pending_move_request: return
	pending_move_request = -1
	if accepted: client.cancel_carry()
	client.guidance.notify(message)

func cancel_move() -> void:
	moving_cell = Vector2i(-1,-1)
	moving_token = ""
	pending_move_request = -1
	pending_begin_request = -1
	origin_ready = false

func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_WINDOW_FOCUS_OUT:
		holding = false
		if panel != null: close()
