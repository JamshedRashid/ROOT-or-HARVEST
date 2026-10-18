extends RefCounted
var client: ValleyClientUI
var panel: PanelContainer
var blocked := false
var backdrop: ColorRect

func _init(context: ValleyClientUI) -> void:
	client = context
	backdrop = ColorRect.new()
	backdrop.color = Color("151e19")
	backdrop.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	client.root_control.add_child(backdrop)
	backdrop.hide()
	panel = PanelContainer.new()
	panel.custom_minimum_size = Vector2(minf(540, client.get_viewport().get_visible_rect().size.x - 32), 420)
	panel.size = panel.custom_minimum_size
	panel.add_theme_stylebox_override("panel", preload("res://Scripts/Multiplayer/Client/valley_retro.gd").box(Color("202e26")))
	client.root_control.add_child(panel)
	var body := VBoxContainer.new()
	body.add_theme_constant_override("separation", 14)
	panel.add_child(body)
	var heading := Label.new()
	heading.text = "CHOOSE YOUR PROFESSION"
	body.add_child(heading)
	var caption := Label.new()
	caption.text = "Choose your work before entering the village.\nYou will start outside your profession's building."
	caption.custom_minimum_size.x = minf(480, client.get_viewport().get_visible_rect().size.x - 72)
	caption.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	body.add_child(caption)
	for role: String in ValleyPersonalRules.ROLES:
		var chosen := role
		var button := Button.new()
		button.text = "DAIRY FARMER" if role == "dairy" else role.to_upper()
		button.custom_minimum_size.y = 48
		button.pressed.connect(func(): client.network.select_profession.rpc_id(1, chosen))
		body.add_child(button)
	var back := Button.new()
	back.text = "BACK TO WORLD SELECTION"
	back.pressed.connect(client.leave)
	body.add_child(back)
	panel.hide()

func refresh() -> void:
	var previous := blocked
	var state: Dictionary = client.network.latest.get("world", {}).get("valley", {})
	blocked = not client.network.local_room.is_empty() and bool(state.get("personal_mode", false)) and str(client.game_interface.own().get("role", "")).is_empty()
	panel.visible = blocked
	backdrop.visible = blocked
	var size := client.get_viewport().get_visible_rect().size
	panel.size = Vector2(minf(600, size.x - 32), 420)
	panel.position = (size - panel.size) / 2
	if is_instance_valid(client.world): client.world.visible = not blocked
	if blocked:
		client.panel.hide()
		client.hud_panel.hide()
		if not previous: client.game_interface.close_menu()
		client.pad = Vector2.ZERO
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	elif previous and not client.pending_shortcut.is_empty(): client.offer_shortcut.call_deferred()
