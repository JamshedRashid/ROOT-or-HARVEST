extends Node
var client: ValleyClientUI
var active := false
var button: Button

func initialize(context: ValleyClientUI) -> void:
	client = context
	button = client.game_interface.make_button("", toggle)
	button.icon = client.game_interface.Retro.pixel_icon(load("res://Assets/Icons/remove.svg"))
	button.expand_icon = true
	button.add_theme_constant_override("icon_max_width", 24)
	button.custom_minimum_size = Vector2(40, 36)
	button.toggle_mode = true
	button.tooltip_text = "Remove crops, buildings and roads · R · Matching profession · Any player’s items"
	add_child(button)
	button.hide()

func allowed() -> bool:
	if not client.session_active(): return false
	var own: Dictionary = client.network.latest.get("players", {}).get(str(client.network.multiplayer.get_unique_id()), {})
	return not str(own.get("identity", "")).is_empty()

func _process(_delta: float) -> void:
	if not client.session_active(): active = false
	elif client.world.get_node("BuildingPlacement").placement_mode_active: active = false
	button.disabled = not allowed()
	button.set_pressed_no_signal(active)
	if active and client.game_interface.menu.is_empty():
		client.game_interface.prompt.text = "REMOVE MODE · Aim at an item, click / F to review · R / right click / Esc to exit"
		client.game_interface.prompt.position.y = client.get_viewport().get_visible_rect().size.y - 170
		if OS.has_feature("ios"):
			var safe := MobileRuntime.safe_rect()
			var prompt: Label = client.game_interface.prompt
			prompt.text = "Remove mode · Tap Interact to review · Cancel to exit"
			prompt.position = Vector2(safe.position.x + safe.size.x * 0.25, safe.end.y - 157)
			prompt.size.x = safe.size.x * 0.5
		var message: String = client.game_interface.notice_text if client.game_interface.notice_until > Time.get_ticks_msec() else client.guidance.target_hint
		if not message.is_empty(): client.game_interface.prompt.text += "\n" + message

func toggle() -> void:
	if not client.session_active(): return
	if not allowed(): client.guidance.notify("Waiting for your player identity."); return
	active = not active
	if active: client.cancel_carry()
	client.get_viewport().gui_release_focus()

func describe(building: Building) -> Dictionary:
	var title := building.building_data.display_name
	var own: Dictionary = client.network.latest.get("players", {}).get(str(client.network.multiplayer.get_unique_id()), {})
	var error := ValleyPersonalRules.removal_profession_problem(building.building_data,str(client.game_interface.own().get("role","")))
	if error.is_empty():
		if not ValleyPersonalRules.near(client.world, own, building.grid_position, building.building_data.footprint): error = "Walk closer"
		else: error = client.world.get_node("BuildingPlacement").removal_problem(building)
	return {"text": title + " · " + ("Click / F: review removal" if error.is_empty() else error), "allowed": error.is_empty(), "action": "remove"}

func review(building: Building) -> void:
	if not is_instance_valid(building): client.guidance.notify("Point at a crop, building or road first."); return
	var description := describe(building)
	if not description.allowed: client.guidance.notify(description.text); return
	var cell := building.grid_position
	var token := ""
	for entry: Dictionary in client.network.latest.get("world", {}).get("buildings", []):
		if Vector2i(int(entry.grid_x), int(entry.grid_y)) == cell: token = str(entry.get("removal_token", "")); break
	if token.is_empty(): client.guidance.notify("Waiting for this item to synchronize. Try again shortly."); return
	var title := building.building_data.display_name
	client.game_interface.open_menu("Remove " + title + "?")
	client.game_interface.text("This removes the selected " + title + ". Nothing changes until you confirm.")
	if building is ProductionBuilding and preload("res://Scripts/Multiplayer/valley_livestock.gd").enabled(building) and not building.manual_orders.is_empty():
		client.game_interface.text("Old animal orders will be settled: unused ingredients and cancelled batch inputs return to their contributors; completed products return to their owners.")
	client.game_interface.text("Existing refunds go to the shared village bank and storage. Completed items return half their cost; construction follows its existing cancellation rules.")
	client.actions_body.add_child(client.game_interface.make_button("CANCEL · KEEP ITEM", client.game_interface.close_menu))
	client.actions_body.add_child(client.game_interface.make_button("CONFIRM REMOVAL", func():
		client.request_id += 1
		client.network.demolish.rpc_id(1, cell, client.request_id, token)
		client.game_interface.close_menu()))

func handle(event: InputEvent) -> bool:
	if not client.session_active() or not client.game_interface.menu.is_empty() or client.gameplay_settings.opened(): return false
	if event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_R:
		toggle(); return true
	if not active: return false
	if (event is InputEventKey and event.pressed and event.keycode == KEY_ESCAPE) or (event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_RIGHT):
		active = false; return true
	if (event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_F) or (event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT):
		client.guidance.refresh_target()
		review(client.world.get_node("GridManager").get_building(client.guidance.target_cell))
		return true
	return false
