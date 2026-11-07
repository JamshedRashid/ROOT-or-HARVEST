extends CanvasLayer
class_name ValleyClientUI
const Library = preload("res://Scripts/Multiplayer/Client/valley_library.gd")
var village_title: LineEdit
var library_body: VBoxContainer
var lobby_form: VBoxContainer
var remembered_room := ""
var continue_code := ""
var continue_button: Button
var pending_shortcut: Dictionary = {}
var entry_gate: RefCounted
var joined_history_path := Library.HISTORY
var temporary_test_history := ""
var create_controls: Array[Control] = []
var join_controls: Array[Control] = []
var previous_quit := true
var guidance: Node
var rotation_ui: Node
var building_actions: Node
var stick_charge_started := -1
var shown_sticks: Dictionary = {}

func finish_stick_throw() -> void:
	stick_charge_started = -1
	network.forest_stick.rpc_id(1, "throw", camera_yaw)

func stick_input(pressed: bool) -> bool:
	if not session_active() or not game_interface.menu.is_empty() or gameplay_settings.opened(): return false
	var id := str(network.multiplayer.get_unique_id())
	var person: Dictionary = network.latest.get("players", {}).get(id, {})
	if int(person.get("held_stick", -1)) >= 0:
		if pressed:
			stick_charge_started = Time.get_ticks_msec()
			network.forest_stick.rpc_id(1, "charge")
		elif stick_charge_started >= 0:
			finish_stick_throw()
		return true
	if not pressed or person.is_empty(): return false
	var position: Array = person.position
	var terrain: Node3D = world.get_node("WorldAtmosphere").terrain
	if preload("res://Scripts/World/forest_sticks.gd").nearest(terrain, Vector3(position[0], person.get("motion", {}).get("y", 0.0), position[1])) < 0: return false
	network.forest_stick.rpc_id(1, "pick")
	return true
var voice: Node
var touch_controls: Node
var controller: RefCounted
var game_interface: Node
var root_control: Control
var panel: PanelContainer
var status: Label
var hud_panel: PanelContainer
var hud: VBoxContainer
var participants: Label
var address: LineEdit
var nickname: LineEdit
var room_code: LineEdit
var capacity: SpinBox
var world: Node3D
var actors: Dictionary = {}
var applied_world := 0
var send_timer := 0.0
var pad := Vector2.ZERO
var request_id := 0
var help: Label
var economy_label: Label
var professions: OptionButton
var actions_panel: PanelContainer
var store_header: HBoxContainer
var actions_body: VBoxContainer
var selected_cell := Vector2i(15, 18)
var action_status: Label
var local_container: Node
var local_server: ValleyNetwork
var test_profiles: OptionButton
var applied_layout := ""
var available_roles: Array = ValleyEconomy.ROLES.duplicate()
var camera_mode := 0
var camera_yaw := 0.0
var camera_pitch := -0.3
var camera_drag := false
var controls_expanded := false
var menu_toggle: Button
var movement_row: HBoxContainer
var compact_signature := ""
var first_person_arm: Node3D
var camera_button: Button
var lan_hosting := false
@export var starting_player_balance := 70000
@export var starting_village_balance := 70000
var host_port := 24777
var gameplay_settings: InGameSettings
@onready var network: ValleyNetwork = $".."

var valley_action_board: ValleyActionBoard = ValleyActionBoard.new(self)
var valley_local_test: ValleyLocalTest = ValleyLocalTest.new(self)
var valley_replica: ValleyReplica = ValleyReplica.new(self)

func _ready() -> void:
	if Library.test_context():
		temporary_test_history = "user://friends_valley/test-history/" + Crypto.new().generate_random_bytes(8).hex_encode() + ".json"
		joined_history_path = temporary_test_history
	previous_quit = get_tree().auto_accept_quit
	get_tree().auto_accept_quit = false
	gameplay_settings = InGameSettings.new()
	gameplay_settings.valley_client = self
	add_child(gameplay_settings)
	var helper: Node = preload("res://Scripts/UI/village_ui.gd").new()
	root_control = Control.new()
	root_control.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root_control.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var theme := Theme.new()
	var font := SystemFont.new()
	font.font_names = PackedStringArray(["Avenir Next", "Arial"])
	theme.default_font = font
	for type: String in ["LineEdit", "OptionButton"]:
		theme.set_stylebox("normal", type, helper.style(Color("e8e8d8"), 10))
		theme.set_stylebox("focus", type, helper.style(Color("d6dfcc"), 10))
		theme.set_color("font_color", type, helper.INK)
		theme.set_font_size("font_size", type, 15)
	root_control.theme = theme
	add_child(root_control)
	panel = PanelContainer.new()
	panel.add_theme_stylebox_override("panel", helper.style(helper.CREAM, 16))
	root_control.add_child(panel)
	var lobby_scroll := ScrollContainer.new()
	lobby_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	panel.add_child(lobby_scroll)
	var body := VBoxContainer.new()
	body.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	body.add_theme_constant_override("separation", 12)
	lobby_scroll.add_child(body)
	body.add_child(helper.label("HARVEST Â· Friendsâ€™ Valley", 23, helper.GREEN))
	help = helper.label("Build a village together. Create, continue, or join a friend.", 15)
	help.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	body.add_child(help)
	library_body = VBoxContainer.new()
	body.add_child(library_body)
	for title: String in ["Create New Village", "Continue Village", "Join Village", "Previously Joined Villages"]:
		var choice := title
		var main_button: Button = helper.button(title.to_upper(), func(): show_library(choice), true)
		body.add_child(main_button)
		if title == "Continue Village":
			continue_button = main_button
			continue_button.disabled = Library.latest_session(joined_history_path).is_empty()
	lobby_form = VBoxContainer.new()
	lobby_form.add_theme_constant_override("separation", 10)
	body.add_child(lobby_form)
	body = lobby_form
	var village_label: Label = helper.label("Village name", 14)
	body.add_child(village_label)
	create_controls.append(village_label)
	village_title = LineEdit.new()
	village_title.text = "My Village"
	village_title.max_length = 48
	if MobileRuntime.enabled(): village_title.custom_minimum_size.y = 48
	body.add_child(village_title)
	create_controls.append(village_title)
	for caption: String in ["Your name", "Server address", "Room code"]:
		var caption_label: Label = helper.label(caption, 14)
		body.add_child(caption_label)
		if caption != "Your name": join_controls.append(caption_label)
		var field := LineEdit.new()
		field.custom_minimum_size = Vector2(200, 48) if MobileRuntime.enabled() else Vector2(260, 42)
		field.virtual_keyboard_enabled = true
		field.max_length = 40
		body.add_child(field)
		if caption != "Your name": join_controls.append(field)
		if caption == "Your name": nickname = field; field.text = "Villager"; field.max_length = 24
		elif caption == "Server address": address = field; field.text = "127.0.0.1"
		else: room_code = field
	var capacity_label: Label = helper.label("Maximum human players Â· 2â€“6", 14)
	body.add_child(capacity_label)
	create_controls.append(capacity_label)
	capacity = SpinBox.new()
	capacity.min_value = 2
	capacity.max_value = 6
	capacity.value = 6
	capacity.custom_minimum_size.y = 42
	body.add_child(capacity)
	create_controls.append(capacity)
	for setting: String in ["Player starting balance", "Village starting balance"]:
		var balance_label: Label = helper.label(setting + " (new accounts / villages only)", 12)
		body.add_child(balance_label)
		create_controls.append(balance_label)
		var balance := SpinBox.new()
		balance.min_value = 0
		balance.max_value = 100000000
		balance.step = 100
		balance.value = starting_player_balance if setting.begins_with("Player") else starting_village_balance
		body.add_child(balance)
		create_controls.append(balance)
		var personal := setting.begins_with("Player")
		balance.value_changed.connect(func(value: float):
			if personal: starting_player_balance = int(value)
			else: starting_village_balance = int(value))
	var actions := HBoxContainer.new()
	body.add_child(actions)
	for entry: Array in [["Join valley", false]]:
		var create: bool = entry[1]
		var button: Button = helper.button(entry[0], func(): connect_room(create), true)
		button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		actions.add_child(button)
		join_controls.append(button)
	status = helper.label("Play together on the same Wi-Fi. Your progress stays saved.", 14)
	status.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	body.add_child(status)
	var host_button: Button = helper.button("Host on Wi-Fi", start_lan_host, true)
	body.add_child(host_button)
	create_controls.append(host_button)
	status.reparent(lobby_form.get_parent())
	lobby_form.hide()
	var menu_back: Button = helper.button("BACK TO WORLD SELECTION", leave)
	(lobby_form.get_parent() as VBoxContainer).add_child(menu_back)
	var lobby_body := lobby_form.get_parent()
	lobby_body.move_child(library_body, lobby_body.get_child_count() - 1)
	lobby_body.move_child(menu_back, 6)
	lobby_body.move_child(library_body, 7)
	hud = VBoxContainer.new()
	hud.add_theme_constant_override("separation", 6)
	hud_panel = PanelContainer.new()
	hud_panel.add_theme_stylebox_override("panel", helper.style(helper.CREAM, 12))
	root_control.add_child(hud_panel)
	hud_panel.add_child(hud)
	hud_panel.hide()
	participants = helper.label("", 16, helper.INK)
	participants.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	hud.add_child(participants)
	menu_toggle = helper.button("More controls", func(): controls_expanded = not controls_expanded; compact_signature = ""; update_compact_controls())
	hud.add_child(menu_toggle)
	professions = OptionButton.new()
	professions.add_item("Choose profession")
	for role: String in ValleyEconomy.ROLES: professions.add_item(role.capitalize())
	professions.item_selected.connect(func(index: int):
		if index > 0: network.select_profession.rpc_id(1, available_roles[index - 1])
		get_viewport().gui_release_focus())
	hud.add_child(professions)
	test_profiles = OptionButton.new()
	test_profiles.add_item("Test as another character")
	for role: String in ValleyEconomy.ROLES: test_profiles.add_item("Test " + role.capitalize())
	test_profiles.item_selected.connect(func(index: int):
		if index > 0: network.test_character.rpc_id(1, ValleyEconomy.ROLES[index - 1])
		get_viewport().gui_release_focus())
	test_profiles.hide()
	hud.add_child(test_profiles)
	economy_label = helper.label("", 14, helper.INK)
	economy_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	hud.add_child(economy_label)
	var row := HBoxContainer.new()
	movement_row = row
	hud.add_child(row)
	for entry: Array in [["L", Vector2.LEFT], ["â†‘", Vector2.UP], ["â†“", Vector2.DOWN], ["R", Vector2.RIGHT]]:
		var direction: Vector2 = entry[1]
		var button: Button = helper.button(entry[0], func(): pass)
		button.custom_minimum_size = Vector2(48, 44)
		button.focus_mode = Control.FOCUS_NONE
		button.button_down.connect(func(): pad = direction)
		button.button_up.connect(func(): pad = Vector2.ZERO)
		row.add_child(button)
	row.add_child(helper.button("Use Â· F", interact))
	camera_button = helper.button("Camera Â· Third person Â· C", cycle_camera)
	hud.add_child(camera_button)
	hud.add_child(helper.button("Store, inventory & village bank", open_actions))
	hud.add_child(helper.button("Place carried object", confirm_carry))
	hud.add_child(helper.button("Cancel carried object", cancel_carry))
	action_status = helper.label("", 14, helper.INK)
	action_status.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	hud.add_child(action_status)
	hud.add_child(helper.button("Leave valley", leave))
	hud.add_child(helper.button("Settings", gameplay_settings.open))
	actions_panel = PanelContainer.new()
	actions_panel.add_theme_stylebox_override("panel", helper.style(helper.CREAM, 16))
	root_control.add_child(actions_panel)
	var actions_content := VBoxContainer.new()
	actions_panel.add_child(actions_content)
	store_header = HBoxContainer.new()
	store_header.hide()
	actions_content.add_child(store_header)
	var store_title: Label = helper.label("Store", 18, helper.INK)
	store_title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	store_header.add_child(store_title)
	var close_store: Button = helper.button("×", func(): game_interface.close_menu())
	close_store.custom_minimum_size = Vector2(44, 44)
	close_store.tooltip_text = "Return to the valley"
	store_header.add_child(close_store)
	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	actions_content.add_child(scroll)
	actions_body = VBoxContainer.new()
	actions_body.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.add_child(actions_body)
	actions_panel.hide()
	hud.hide()
	helper.free()
	network.connection_status.connect(func(message: String):
		status.text = message
		action_status.text = message
		if network.local_room.is_empty():
			panel.show(); hud.hide(); hud_panel.hide()
			if entry_gate != null: entry_gate.refresh())
	network.room_updated.connect(refresh_room)
	get_viewport().size_changed.connect(layout)
	layout()
	game_interface = preload("res://Scripts/Multiplayer/Client/valley_game_interface.gd").new()
	add_child(game_interface)
	game_interface.initialize(self)
	controller = preload("res://Scripts/Multiplayer/Client/valley_controller.gd").new(self)
	guidance = preload("res://Scripts/Multiplayer/Client/valley_interaction_guide.gd").new()
	add_child(guidance)
	guidance.initialize(self)
	rotation_ui = preload("res://Scripts/Multiplayer/Client/valley_rotation_ui.gd").new()
	add_child(rotation_ui)
	rotation_ui.initialize(self)
	building_actions = preload("res://Scripts/Multiplayer/Client/valley_building_actions.gd").new()
	add_child(building_actions)
	building_actions.initialize(self)
	entry_gate = preload("res://Scripts/Multiplayer/Client/valley_entry.gd").new(self)
	voice = preload("res://Scripts/Multiplayer/Client/valley_voice.gd").new()
	add_child(voice)
	voice.initialize(self)
	touch_controls = preload("res://Scripts/Multiplayer/Client/valley_touch_controls.gd").new()
	add_child(touch_controls)
	touch_controls.initialize(self)


func layout() -> void:
	if entry_gate != null: entry_gate.refresh()
	var safe := MobileRuntime.safe_rect()
	var size := safe.size
	panel.size = Vector2(minf(520, size.x - 32), maxf(0 if MobileRuntime.enabled() else 220, size.y - 32))
	panel.position = safe.position + Vector2((size.x - panel.size.x) / 2, 16)
	hud.size = Vector2(minf(620, size.x - 32), 0)
	hud_panel.position = safe.position + safe.position + Vector2(16, 16)
	hud_panel.size = Vector2(minf(420, size.x - 32), 0)
	if movement_row != null and movement_row.get_parent() == root_control:
		movement_row.position = safe.position + Vector2(16, size.y - 76)
	if actions_panel != null:
		actions_panel.size = Vector2(minf(960 if bool(network.latest.get("world", {}).get("valley", {}).get("personal_mode", false)) else 520, size.x - 32), maxf(0 if MobileRuntime.enabled() else 220, size.y - 96))
		actions_panel.position = safe.position + safe.position + Vector2((size.x - actions_panel.size.x) / 2, 48)
		if store_header.visible:
			actions_panel.position = safe.position
			actions_panel.size = safe.size
		elif game_interface != null and game_interface.menu.begins_with("Remove "):
			actions_panel.size = Vector2(minf(760, size.x - 32), minf(360, size.y - 32))
			actions_panel.position = safe.position + safe.position + (size - actions_panel.size) / 2

func connect_room(create: bool) -> void:
	remembered_room = ""
	if controller != null: controller.reset()
	if nickname.text.strip_edges().is_empty():
		status.text = "Choose your name."
		return
	network.close()
	stop_local_test()
	lan_hosting = false
	if world != null:
		world.queue_free()
		world = null
	actors.clear()
	network.local_room = ""
	applied_layout = ""
	applied_world = 0
	network.received_snapshots = 0
	network.latest.clear()
	var error := network.connect_to_server(address.text, host_port, nickname.text, room_code.text, create, int(capacity.value))
	if error != OK: status.text = "Could not start the connection."
	get_viewport().gui_release_focus()

func refresh_room() -> void:
	if network.local_room.is_empty(): return
	if remembered_room != network.local_room and network.latest.has("world"):
		remembered_room = network.local_room
		if lan_hosting or (local_server == null and not network.connection_address.is_empty()):
			var entry := {"mode": "host" if lan_hosting else "guest", "code": network.local_room, "address": network.connection_address, "port": network.connection_port, "nickname": nickname.text, "name": network.latest.world.get("room", {}).get("name", network.local_room), "joined_at": Time.get_unix_time_from_system()}
			if not Library.record_play(entry, joined_history_path):
				status.text = "Connected, but Continue details could not be saved. Check free disk space."
			continue_button.disabled = Library.latest_session(joined_history_path).is_empty()
			if not Library.shortcuts(joined_history_path).any(func(item: Dictionary): return item.code == entry.code):
				pending_shortcut = entry
				offer_shortcut.call_deferred()
	panel.hide()
	hud_panel.show()
	hud.show()
	room_code.text = network.local_room
	var players: Dictionary = network.latest.get("players", {})
	var names: Array[String] = []
	for id: String in players: names.append(str(players[id].name) + " (" + str(players[id].get("role", "Choose profession")).capitalize() + ")")
	participants.text = "Friendsâ€™ Valley Â· " + network.local_room + "\n" + "%s/%s Â· %s" % [players.size(), network.latest.get("capacity", 6), ", ".join(names)]
	if lan_hosting:
		var addresses: Array[String] = []
		for ip: String in IP.get_local_addresses():
			if ip.is_valid_ip_address() and not ip.contains(":") and not ip.begins_with("127.") and not ip.begins_with("169.254."):
				addresses.append(ip)
		participants.text += "\nHost IP: " + ", ".join(addresses) + " Â· UDP %s" % ValleyNetwork.PORT
	if network.received_snapshots != applied_world and network.latest.has("world"):
		apply_world(network.latest.world)
		applied_world = network.received_snapshots
	var valley: Dictionary = network.latest.get("world", {}).get("valley", {})
	test_profiles.visible = bool(valley.get("local_testing", false))
	var personal_mode := bool(valley.get("personal_mode", false))
	var desired_roles: Array = ValleyPersonalRules.ROLES.duplicate() if personal_mode else ValleyEconomy.ROLES.duplicate()
	if desired_roles != available_roles:
		available_roles = desired_roles
		professions.clear()
		professions.add_item("Choose profession")
		for role: String in available_roles: professions.add_item("Dairy Farmer" if role == "dairy" else role.capitalize())
	var own_person: Dictionary = players.get(str(network.multiplayer.get_unique_id()), {})
	var account: Dictionary = valley.get("accounts", {}).get(own_person.get("identity", ""), {})
	for index: int in range(available_roles.size()):
		var role: String = available_roles[index]
		var owner_name := ""
		for person: Dictionary in valley.get("accounts", {}).values():
			if person.role == role: owner_name = str(person.name)
		var caption := "Dairy Farmer" if role == "dairy" else role.capitalize()
		if personal_mode:
			var count := 0
			for participant: Dictionary in players.values():
				if str(participant.get("role","")) == role: count += 1
			professions.set_item_text(index+1,caption+" Â· Shared (%s)" % count)
		else: professions.set_item_text(index + 1, caption + (" Â· NPC fallback" if owner_name.is_empty() else " Â· " + owner_name))
		professions.set_item_disabled(index + 1, not personal_mode and not owner_name.is_empty() and account.get("role", "") != role)
	economy_label.text = "Shared vault $%s Â· Your earnings $%s\nGathering labor $10 Â· Builder $60 Â· Boat service $25\nSelect a profession; Interact requests work and accepts its fee." % [valley.get("vault_money", 0), account.get("money", 0)]
	var selected_role: int = available_roles.find(str(account.get("role", "")))
	professions.select(selected_role + 1)
	if personal_mode:
		economy_label.text = "Village bank $%s Â· Your wallet $%s\nYour inventory: %s" % [valley.get("vault_money", 0), account.get("money", 0), str(account.get("inventory", {}))]
	if world == null: return
	for id: String in actors.keys():
		if not players.has(id) or (personal_mode and str(players[id].get("role", "")).is_empty()):
			actors[id].queue_free()
			actors.erase(id)
	for id: String in players:
		if personal_mode and str(players[id].get("role", "")).is_empty(): continue
		if actors.has(id) and actors[id].role != str(players[id].get("role", "visitor")):
			actors[id].queue_free()
			actors.erase(id)
		if not actors.has(id):
			var avatar := VoxelFarmer.new()
			avatar.role = str(players[id].get("role", "visitor"))
			world.add_child(avatar)
			avatar.set_meta("profession_terrain", world.get_node("WorldAtmosphere").terrain)
			avatar.enable_profession_visual(avatar.role)
			var spawn: Array = players[id].position
			avatar.global_position = Vector3(float(spawn[0]), world.get_node("FarmWork").height(), float(spawn[1]))
			actors[id] = avatar
		var position: Array = players[id].position
		var target := Vector3(float(position[0]), world.get_node("FarmWork").height(), float(position[1]))
		actors[id].set_meta("target", target)
		if id == str(network.multiplayer.get_unique_id()) and controller != null: controller.accept(players[id])
	update_compact_controls()
	if entry_gate != null: entry_gate.refresh()
	if game_interface != null: game_interface.sync()

func apply_world(data: Dictionary) -> void:
	if world == null:
		world = load("res://Scenes/Game/main.tscn").instantiate()
		world.name = "Replica"
		var save: Node = world.get_node("SaveManager")
		save.authoritative = false
		save.configure_world("friends_valley", network.local_room)
		network.add_child(world)
		world.get_node("UI").hide()
		world.get_node("TownPlayer").walk_mode = true
		var pivot: Node3D = world.get_node("CameraPivot")
		pivot.global_position = world.get_node("FarmWork").world(Vector2i(14, 17))
		pivot.global_position.y = 0
		pivot.camera.size = 48
	var terrain: Node3D = world.get_node("WorldAtmosphere").terrain
	var incoming: Dictionary = data.get("loose_sticks", {})
	if incoming != shown_sticks:
		shown_sticks = incoming.duplicate(true)
		for id: int in incoming:
			terrain.loose_sticks[id] = incoming[id].duplicate()
		preload("res://Scripts/World/forest_sticks.gd").display(terrain)
	var entries: Array = data.get("buildings", [])
	var keys: Array[String] = []
	for entry: Dictionary in entries: keys.append("%s:%s:%s:%s" % [entry.get("building_type", ""), entry.get("grid_x", 0), entry.get("grid_y", 0), entry.get("orientation", 0)])
	keys.sort()
	var signature := "|".join(keys)
	if signature == applied_layout:
		refresh_replica(data)
		return
	var placement: Node = world.get_node("BuildingPlacement")
	var carried: BuildingData = placement.selected_building_data if placement.placement_mode_active else null
	var carried_turn: int = placement.preview_turn
	if not valley_replica.reconcile_layout(data): return
	if carried != null:
		placement.select_building(carried)
		if carried_turn != 0: placement.set_preview_turn(carried_turn)
	applied_layout = signature
	for building: Building in world.get_node("GridManager").occupied_positions.values():
		if building is FarmerHome and not is_instance_valid(building.worker): building.spawn_worker()
	for child: Node in world.get_children():
		child.set_process(false)
		if child is Building and child.get_building_type() == "tidal_mill":
			child.replica = true
			child.set_process(true)
		if child is YardCoop or child is CowBarn or (child is MilkCow and preload("res://Scripts/Multiplayer/valley_livestock.gd").enabled(child)): child.set_process(true)
		if child is TownPlayer: child.hide()
		if not child is Camera3D: child.set_process_unhandled_input(false)
	world.get_node("DayNightCycle").set_process(false)
	world.get_node("WorldAtmosphere").set_process(true)
	world.get_node("CameraPivot").set_process(false)
	world.get_node("CameraPivot").set_process_input(false)
	world.get_node("CameraPivot").set_process_unhandled_input(false)

func _physics_process(delta: float) -> void:
	if controller != null: controller.physics(delta)

func _process(delta: float) -> void:
	if controller != null:
		controller.render(delta)
		if stick_charge_started >= 0:
			if not session_active():
				stick_charge_started = -1
			elif not game_interface.menu.is_empty() or gameplay_settings.opened():
				stick_charge_started = -1
				network.forest_stick.rpc_id(1, "cancel")
			elif Time.get_ticks_msec() - stick_charge_started >= 5000:
				finish_stick_throw()
		if world != null: update_carry_preview()
		return
	if network.local_room.is_empty() or world == null: return
	var direction := Vector2.ZERO if actions_panel.visible else pad
	if gameplay_settings.opened(): direction = Vector2.ZERO
	if get_viewport().gui_get_focus_owner() == null and not actions_panel.visible and not gameplay_settings.opened():
		direction += Vector2(float(Input.is_key_pressed(KEY_D) or Input.is_key_pressed(KEY_RIGHT)) - float(Input.is_key_pressed(KEY_A) or Input.is_key_pressed(KEY_LEFT)), float(Input.is_key_pressed(KEY_S) or Input.is_key_pressed(KEY_DOWN)) - float(Input.is_key_pressed(KEY_W) or Input.is_key_pressed(KEY_UP)))
	var camera: Camera3D = world.get_node("CameraPivot/MainCamera")
	var right := camera.global_basis.x
	right.y = 0
	var down := camera.global_basis.z
	down.y = 0
	var movement := right.normalized() * direction.x + down.normalized() * direction.y
	send_timer += delta
	if send_timer >= 0.05:
		send_timer = 0
		network.movement.rpc_id(1, Vector2(movement.x, movement.z).limit_length())
	for id: String in actors:
		var avatar: VoxelFarmer = actors[id]
		var target: Vector3 = avatar.get_meta("target", avatar.global_position)
		var moving := avatar.global_position.distance_to(target) > 0.05
		if moving:
			var heading := target - avatar.global_position
			avatar.rotation.y = atan2(heading.x, heading.z)
		avatar.global_position = avatar.global_position.move_toward(target, delta * 10)
		avatar.pose("WALKING" if moving else "IDLE", delta, 0, {})
		avatar.sickle.hide()
		avatar.stool.hide()
	update_camera()
	update_carry_preview()
	update_compact_controls()

func cycle_camera() -> void:
	camera_mode = (camera_mode + 1) % 3
	camera_button.text = "Camera Â· " + ["Third person", "First person", "Isometric"][camera_mode] + " Â· C"
	get_viewport().gui_release_focus()
	update_camera()

func update_camera() -> void:
	if controller != null: return
	if world == null: return
	var own := str(network.multiplayer.get_unique_id())
	if not actors.has(own): return
	var avatar: Node3D = actors[own]
	avatar.visible = camera_mode != 1
	var pivot: Node3D = world.get_node("CameraPivot")
	var camera: Camera3D = world.get_node("CameraPivot/MainCamera")
	pivot.global_position = avatar.global_position
	pivot.rotation = Vector3.ZERO
	if not is_instance_valid(first_person_arm):
		first_person_arm = actors[own].right_arm.duplicate() as Node3D
		camera.add_child(first_person_arm)
		first_person_arm.position = Vector3(0.4, -0.35, -0.55)
		first_person_arm.rotation = Vector3(-PI / 2, 0, 0)
		first_person_arm.scale = Vector3.ONE * 0.6
	first_person_arm.visible = camera_mode == 1
	var aim := avatar.global_position + Vector3(0, 2.1, 0)
	if camera_mode == 2:
		camera.projection = Camera3D.PROJECTION_ORTHOGONAL
		camera.size = 42
		camera.global_position = aim + Vector3(sin(camera_yaw + PI / 4) * 50, 40, cos(camera_yaw + PI / 4) * 50)
		camera.look_at(aim)
	else:
		camera.projection = Camera3D.PROJECTION_PERSPECTIVE
		camera.fov = 70
		camera.near = 0.08
		var behind := Vector3(sin(camera_yaw) * cos(minf(camera_pitch, -0.05) if camera_mode == 0 else camera_pitch), -sin(minf(camera_pitch, -0.05) if camera_mode == 0 else camera_pitch), cos(camera_yaw) * cos(minf(camera_pitch, -0.05) if camera_mode == 0 else camera_pitch))
		camera.global_position = aim + behind * (9.0 if camera_mode == 0 else 0.0)
		camera.look_at(aim if camera_mode == 0 else aim - behind)

func session_active() -> bool:
	if entry_gate != null and entry_gate.blocked: return false
	return network.is_inside_tree() and is_instance_valid(world) and not world.is_queued_for_deletion() and not network.local_room.is_empty() and network.multiplayer.multiplayer_peer != null and not network.multiplayer.multiplayer_peer is OfflineMultiplayerPeer and network.multiplayer.multiplayer_peer.get_connection_status() == MultiplayerPeer.CONNECTION_CONNECTED and network.multiplayer.get_unique_id() > 1

func interact() -> void:
	if session_active() and game_interface.menu.is_empty() and not gameplay_settings.opened():
		var id := str(network.multiplayer.get_unique_id())
		var person: Dictionary = network.latest.get("players", {}).get(id, {})
		var placement: Node = world.get_node("BuildingPlacement")
		if person.get("equipped", "") == "tool:torch" and int(person.get("held_stick", -1)) < 0 and int(person.get("motion", {}).get("seat", -1)) < 0 and not placement.placement_mode_active and not game_interface.removal.active:
			request_id += 1
			network.place_held_torch.rpc_id(1, request_id)
			return
	if guidance != null: guidance.activate()

func _unhandled_input(event: InputEvent) -> void:
	if MobileRuntime.emulated_mouse(event): return
	if building_actions != null and building_actions.handle(event):
		get_viewport().set_input_as_handled()
		return
	if game_interface != null and game_interface.handle(event):
		get_viewport().set_input_as_handled()
		return
	if controller != null and controller.handle(event):
		get_viewport().set_input_as_handled()
		return
	if gameplay_settings.opened(): return
	if world != null and not actions_panel.visible:
		var placement: Node = world.get_node("BuildingPlacement")
		if placement.placement_mode_active:
			if event is InputEventMouseButton and event.pressed and event.button_index in [MOUSE_BUTTON_LEFT, MOUSE_BUTTON_RIGHT]:
				if event.button_index == MOUSE_BUTTON_LEFT:
					update_carry_preview(event.position)
					confirm_carry()
				else: cancel_carry()
				get_viewport().set_input_as_handled()
				return
			if event is InputEventKey and event.pressed and event.keycode == KEY_ESCAPE:
				cancel_carry()
				get_viewport().set_input_as_handled()
				return
		if event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_C:
			cycle_camera()
			get_viewport().set_input_as_handled()
			return
		if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_RIGHT:
			camera_drag = event.pressed
		if event is InputEventMouseMotion and camera_drag:
			camera_yaw -= event.relative.x * 0.006
			camera_pitch = clampf(camera_pitch - event.relative.y * 0.006, -1.2, 0.5)
			get_viewport().set_input_as_handled()
		if event is InputEventScreenDrag:
			camera_yaw -= event.relative.x * 0.006
			camera_pitch = clampf(camera_pitch - event.relative.y * 0.006, -1.2, 0.5)
	if world != null and not actions_panel.visible and ((event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT and event.pressed) or (event is InputEventScreenTouch and event.pressed)):
		var camera: Camera3D = world.get_node("CameraPivot/MainCamera")
		var hit: Variant = Plane(Vector3.UP, world.get_node("FarmWork").height()).intersects_ray(camera.project_ray_origin(event.position), camera.project_ray_normal(event.position))
		if hit is Vector3:
			selected_cell = world.get_node("GridManager").world_to_grid(hit)
			action_status.text = "Land selected. Open Vault, projects & market to build here."
	if event is InputEventKey and event.keycode == KEY_F and not event.echo and stick_input(event.pressed):
		get_viewport().set_input_as_handled()
		return
	if event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_F and not actions_panel.visible:
		interact()
		get_viewport().set_input_as_handled()

func leave() -> void:
	gameplay_settings.open()
	gameplay_settings.return_to_menu()

func leave_after_save() -> void:
	network.close()
	stop_local_test()
	get_tree().change_scene_to_file("res://Scenes/UI/MainMenu.tscn")

func open_actions() -> void:
	if game_interface != null:
		game_interface.open_menu("Store")
		return
	if world != null and bool(network.latest.get("world", {}).get("valley", {}).get("personal_mode", false)):
		open_personal_actions()
		return
	valley_action_board.open_actions()

func start_lan_host() -> void:
	if village_title.text.strip_edges().is_empty() and continue_code.is_empty():
		status.text = "Choose a village name."
		return
	lan_hosting = true
	valley_local_test.start_lan_host()

func start_local_test() -> void:
	lan_hosting = false
	valley_local_test.start_local_test()

func ask_demolition(cell: Vector2i) -> void:
	valley_action_board.ask_demolition(cell)

func stop_local_test() -> void:
	valley_local_test.stop_local_test()

func _input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_TAB and controller != null:
		if controller.toggle_cursor(): get_viewport().set_input_as_handled(); return
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_RIGHT and not event.pressed:
		camera_drag = false

func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_CLOSE_REQUEST:
		if is_instance_valid(local_server):
			for code: String in local_server.rooms:
				if not local_server.rooms[code].world.get_node("SaveManager").save_game():
					gameplay_settings.open()
					gameplay_settings.hint.text = "Could not save village. Free disk space and try closing again."
					return
		get_tree().quit()
	if what == NOTIFICATION_WM_WINDOW_FOCUS_OUT:
		camera_drag = false
		pad = Vector2.ZERO
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE

func _exit_tree() -> void:
	if not temporary_test_history.is_empty():
		for suffix: String in ["", ".bak", ".tmp", ".menu", ".menu.bak", ".menu.tmp"]: DirAccess.remove_absolute(ProjectSettings.globalize_path(temporary_test_history + suffix))
	get_tree().auto_accept_quit = previous_quit
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	stop_local_test()

func refresh_replica(data: Dictionary) -> void:
	valley_replica.refresh_replica(data)

func settle_actions_layout() -> void:
	# Container minimum sizes settle after the new wrapped content is added.
	await get_tree().process_frame
	await get_tree().process_frame
	if is_inside_tree(): layout()

func open_personal_actions() -> void:
	if game_interface != null: game_interface.open_menu("Store")

func update_carry_preview(pointer_position: Vector2 = Vector2.INF) -> void:
	if not session_active(): return
	var placement: Node = world.get_node("BuildingPlacement")
	if not placement.placement_mode_active: return
	var pointer := get_viewport().get_mouse_position() if pointer_position == Vector2.INF else pointer_position
	if pointer_position == Vector2.INF and (controller.aim_locked() or (touch_controls != null and touch_controls.enabled)):
		pointer = get_viewport().get_visible_rect().size * Vector2(0.5, 0.7)
		if touch_controls != null and touch_controls.enabled and touch_controls.preview_pointer != Vector2.INF:
			pointer = touch_controls.preview_pointer
	placement.update_preview(pointer)
	selected_cell = placement.current_grid_position
	if building_actions != null and building_actions.is_moving():
		placement.current_position_is_valid = building_actions.move_problem(selected_cell).is_empty()
		placement.preview_material.albedo_color = Color(0.2,0.9,0.3,0.45) if placement.current_position_is_valid else Color(1,0.2,0.2,0.45)
		return
	var own: Dictionary = network.latest.get("players", {}).get(str(network.multiplayer.get_unique_id()), {})
	if not own.is_empty() and not ValleyPersonalRules.near(world, own, selected_cell, placement.selected_building_data.footprint): placement.current_position_is_valid = false
	if game_interface != null and bool(network.latest.get("world", {}).get("valley", {}).get("personal_mode", false)):
		if not guidance.placement_problem().is_empty(): placement.current_position_is_valid = false
	placement.preview_material.albedo_color = Color(0.2, 0.9, 0.3, 0.45) if placement.current_position_is_valid else Color(1, 0.2, 0.2, 0.45)

func confirm_carry() -> void:
	if not session_active(): return
	if building_actions != null and building_actions.is_moving():
		building_actions.confirm_move()
		return
	if controller != null: controller.swing = 0.35
	if world == null: return
	var placement: Node = world.get_node("BuildingPlacement")
	if not placement.placement_mode_active: return
	if game_interface != null and bool(network.latest.get("world", {}).get("valley", {}).get("personal_mode", false)):
		var problem: String = guidance.placement_problem()
		if not problem.is_empty():
			game_interface.notice_text = problem
			game_interface.notice_until = Time.get_ticks_msec() + 5000
			return
	if not placement.current_position_is_valid: return
	request_id += 1
	network.build.rpc_id(1, placement.selected_building_data.building_type, selected_cell, request_id, placement.preview_turn)
	# Keep the chosen item active for repeated placement; right-click/Esc ends it.
	placement.current_position_is_valid = false

func cancel_carry() -> void:
	if building_actions != null: building_actions.cancel_move()
	if world == null: return
	var placement: Node = world.get_node("BuildingPlacement")
	placement.placement_mode_active = false
	placement.hide_preview()
	get_viewport().gui_release_focus()

func update_compact_controls() -> void:
	if game_interface != null:
		game_interface.sync()
		return
	if world == null: return
	var personal := bool(network.latest.get("world", {}).get("valley", {}).get("personal_mode", false))
	if not personal: return
	var carrying: bool = world.get_node("BuildingPlacement").placement_mode_active
	var signature := str(controls_expanded) + str(carrying)
	if signature == compact_signature: return
	compact_signature = signature
	if movement_row.get_parent() != root_control:
		movement_row.reparent(root_control)
	for child: Node in hud.get_children():
		if child == participants or child == economy_label or child == menu_toggle: child.show(); continue
		if child is Button and child.text.begins_with("Store,"): child.show(); continue
		if child is Button and (child.text.begins_with("Place carried") or child.text.begins_with("Cancel carried")):
			child.visible = carrying
			continue
		child.visible = controls_expanded
	test_profiles.hide()
	menu_toggle.text = "Fewer controls" if controls_expanded else "Profession, camera & settings"
	layout()

func show_library(choice: String) -> void:
	for child: Node in library_body.get_children():
		library_body.remove_child(child)
		child.queue_free()
	for control: Control in create_controls: control.visible = choice == "Create New Village"
	for control: Control in join_controls: control.visible = choice == "Join Village"
	lobby_form.visible = choice in ["Create New Village", "Join Village"]
	if choice == "Create New Village":
		room_code.text = ""
		continue_code = ""
		status.text = "Choose a village name, then Host on Wi-Fi. Starting balances apply once."
		return
	if choice == "Join Village":
		status.text = "Enter the host's Wi-Fi address and room code, then Join valley."
		return
	if choice == "Continue Village":
		var previous := Library.latest_session(joined_history_path)
		if previous.is_empty():
			continue_button.disabled = true
			status.text = "No previous village is available yet. Create or join a village first."
			return
		resume_entry(previous)
		return
	var entries := Library.shortcuts(joined_history_path)
	var heading := Label.new()
	heading.text = "No saved shortcuts yet. Host or join a village to save one." if entries.is_empty() else "%d / 6 saved villages. Your worlds reopen as host; friends must be online." % entries.size()
	heading.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	library_body.add_child(heading)
	for entry: Dictionary in entries:
		var selected := entry.duplicate(true)
		var row := HBoxContainer.new()
		library_body.add_child(row)
		var label := Label.new()
		label.text = str(entry.get("name", entry.code))
		label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		label.clip_text = true
		label.tooltip_text = label.text
		row.add_child(label)
		var join := Button.new()
		join.text = "JOIN"
		join.custom_minimum_size = Vector2(100, 44)
		join.pressed.connect(func(): resume_entry(selected))
		row.add_child(join)
		var remove := Button.new()
		remove.text = "REMOVE"
		remove.custom_minimum_size = Vector2(120, 44)
		remove.pressed.connect(func(): confirm_remove(selected))
		row.add_child(remove)

func resume_entry(entry: Dictionary) -> void:
	room_code.text = str(entry.code)
	nickname.text = str(entry.get("nickname", "Villager"))
	host_port = int(entry.get("port", 24777))
	if entry.get("mode", "guest") == "host":
		if not Library.valid_entry(entry):
			status.text = "This saved village could not be opened. Its world data has not been changed."
			return
		continue_code = str(entry.code)
		village_title.text = str(entry.get("name", "My Village"))
		start_lan_host()
	else:
		address.text = str(entry.address)
		connect_room(false)
		status.text = "Connecting to " + str(entry.get("name", entry.code)) + ". The host must have the village open."

func confirm_remove(entry: Dictionary, after: Callable = Callable()) -> void:
	var dialog := ConfirmationDialog.new()
	dialog.title = "Remove shortcut?"
	dialog.dialog_text = "Remove " + str(entry.get("name", entry.code)) + " from quick join?\nYour village and player progress will stay saved."
	dialog.ok_button_text = "REMOVE SHORTCUT"
	root_control.add_child(dialog)
	dialog.theme = root_control.theme
	dialog.confirmed.connect(func():
		if not Library.remove_shortcut(str(entry.code), joined_history_path):
			status.text = "Could not remove shortcut. Please try again."
		elif after.is_valid(): after.call()
		else: show_library("Previously Joined Villages")
		dialog.queue_free())
	dialog.canceled.connect(dialog.queue_free)
	dialog.popup_centered(Vector2i(620, 180))

func offer_shortcut() -> void:
	if not session_active() or pending_shortcut.is_empty(): return
	game_interface.open_menu("Save village shortcut")
	game_interface.text("Save this village for quick joining later?")
	game_interface.text("Your progress is saved independently of this shortcut.")
	if Library.shortcuts(joined_history_path).size() >= Library.LIMIT:
		game_interface.text(Library.FULL_MESSAGE)
		for entry: Dictionary in Library.shortcuts(joined_history_path):
			var selected := entry.duplicate(true)
			game_interface.client.actions_body.add_child(game_interface.make_button("REMOVE " + str(entry.get("name", entry.code)), func(): confirm_remove(selected, offer_shortcut)))
	game_interface.client.actions_body.add_child(game_interface.make_button("NOT NOW", game_interface.close_menu))
	var save_button: Button = game_interface.make_button("SAVE SHORTCUT", func():
		var error := Library.save_shortcut(pending_shortcut, joined_history_path)
		if error.is_empty():
			pending_shortcut = {}
			game_interface.close_menu()
		else:
			game_interface.text(error))
	save_button.disabled = Library.shortcuts(joined_history_path).size() >= Library.LIMIT
	actions_body.add_child(save_button)
