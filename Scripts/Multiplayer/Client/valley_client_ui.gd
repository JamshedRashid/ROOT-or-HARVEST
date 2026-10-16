extends CanvasLayer
class_name ValleyClientUI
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
var gameplay_settings: InGameSettings
@onready var network: ValleyNetwork = $".."

var valley_action_board: ValleyActionBoard = ValleyActionBoard.new(self)
var valley_local_test: ValleyLocalTest = ValleyLocalTest.new(self)
var valley_replica: ValleyReplica = ValleyReplica.new(self)

func _ready() -> void:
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
	body.add_child(helper.label("HARVEST · Friends’ Valley", 23, helper.GREEN))
	help = helper.label("Host a village on this Wi-Fi, or enter your host’s local IP and room code to join.", 15)
	help.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	body.add_child(help)
	for caption: String in ["Your name", "Server address", "Room code (leave blank to create)"]:
		body.add_child(helper.label(caption, 14))
		var field := LineEdit.new()
		field.custom_minimum_size = Vector2(260, 42)
		field.max_length = 40
		body.add_child(field)
		if caption == "Your name": nickname = field; field.text = "Villager"; field.max_length = 24
		elif caption == "Server address": address = field; field.text = "127.0.0.1"
		else: room_code = field
	body.add_child(helper.label("Maximum human players · 2–6", 14))
	capacity = SpinBox.new()
	capacity.min_value = 2
	capacity.max_value = 6
	capacity.value = 6
	capacity.custom_minimum_size.y = 42
	body.add_child(capacity)
	var actions := HBoxContainer.new()
	body.add_child(actions)
	for entry: Array in [["Create valley", true], ["Join valley", false]]:
		var create: bool = entry[1]
		var button: Button = helper.button(entry[0], func(): connect_room(create), true)
		button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		actions.add_child(button)
	status = helper.label("For Wi-Fi play, one Mac or PC selects Host on Wi-Fi. Friends enter its IP address and room code.", 14)
	status.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	body.add_child(status)
	body.add_child(helper.button("Host on Wi-Fi", start_lan_host, true))
	body.add_child(helper.button("Test valley alone · All six characters", start_local_test, true))
	body.add_child(helper.button("Back to world selection", leave))
	body.add_child(helper.button("Settings", gameplay_settings.open))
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
	for entry: Array in [["L", Vector2.LEFT], ["↑", Vector2.UP], ["↓", Vector2.DOWN], ["R", Vector2.RIGHT]]:
		var direction: Vector2 = entry[1]
		var button: Button = helper.button(entry[0], func(): pass)
		button.custom_minimum_size = Vector2(48, 44)
		button.focus_mode = Control.FOCUS_NONE
		button.button_down.connect(func(): pad = direction)
		button.button_up.connect(func(): pad = Vector2.ZERO)
		row.add_child(button)
	row.add_child(helper.button("Use · E", interact))
	camera_button = helper.button("Camera · Third person · C", cycle_camera)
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
	var scroll := ScrollContainer.new()
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	actions_panel.add_child(scroll)
	actions_body = VBoxContainer.new()
	actions_body.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.add_child(actions_body)
	actions_panel.hide()
	hud.hide()
	helper.free()
	network.connection_status.connect(func(message: String):
		status.text = message
		action_status.text = message
		if network.local_room.is_empty(): panel.show(); hud.hide(); hud_panel.hide())
	network.room_updated.connect(refresh_room)
	get_viewport().size_changed.connect(layout)
	layout()

func layout() -> void:
	var size := get_viewport().get_visible_rect().size
	panel.size = Vector2(minf(520, size.x - 32), maxf(220, size.y - 32))
	panel.position = Vector2((size.x - panel.size.x) / 2, 16)
	hud.size = Vector2(minf(620, size.x - 32), 0)
	hud_panel.position = Vector2(16, 16)
	hud_panel.size = Vector2(minf(420, size.x - 32), 0)
	if movement_row != null and movement_row.get_parent() == root_control:
		movement_row.position = Vector2(16, size.y - 76)
	if actions_panel != null:
		actions_panel.size = Vector2(minf(520, size.x - 32), maxf(220, size.y - 96))
		actions_panel.position = Vector2((size.x - actions_panel.size.x) / 2, 48)

func connect_room(create: bool) -> void:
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
	var error := network.connect_to_server(address.text, ValleyNetwork.PORT, nickname.text, room_code.text, create, int(capacity.value))
	if error != OK: status.text = "Could not start the connection."
	get_viewport().gui_release_focus()

func refresh_room() -> void:
	if network.local_room.is_empty(): return
	panel.hide()
	hud_panel.show()
	hud.show()
	room_code.text = network.local_room
	var players: Dictionary = network.latest.get("players", {})
	var names: Array[String] = []
	for id: String in players: names.append(str(players[id].name) + " (" + str(players[id].get("role", "Choose profession")).capitalize() + ")")
	participants.text = "Friends’ Valley · " + network.local_room + "\n" + "%s/%s · %s" % [players.size(), network.latest.get("capacity", 6), ", ".join(names)]
	if lan_hosting:
		var addresses: Array[String] = []
		for ip: String in IP.get_local_addresses():
			if ip.is_valid_ip_address() and not ip.contains(":") and not ip.begins_with("127.") and not ip.begins_with("169.254."):
				addresses.append(ip)
		participants.text += "\nHost IP: " + ", ".join(addresses) + " · UDP %s" % ValleyNetwork.PORT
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
		professions.set_item_text(index + 1, role.capitalize() + (" · NPC fallback" if owner_name.is_empty() else " · " + owner_name))
		professions.set_item_disabled(index + 1, not personal_mode and not owner_name.is_empty() and account.get("role", "") != role)
	economy_label.text = "Shared vault $%s · Your earnings $%s\nGathering labor $10 · Builder $60 · Boat service $25\nSelect a profession; Interact requests work and accepts its fee." % [valley.get("vault_money", 0), account.get("money", 0)]
	var selected_role: int = available_roles.find(str(account.get("role", "")))
	professions.select(selected_role + 1)
	if personal_mode:
		economy_label.text = "Village bank $%s · Your wallet $%s\nYour inventory: %s" % [valley.get("vault_money", 0), account.get("money", 0), str(account.get("inventory", {}))]
	if world == null: return
	for id: String in actors.keys():
		if not players.has(id):
			actors[id].queue_free()
			actors.erase(id)
	for id: String in players:
		if actors.has(id) and actors[id].role != str(players[id].get("role", "visitor")):
			actors[id].queue_free()
			actors.erase(id)
		if not actors.has(id):
			var avatar := VoxelFarmer.new()
			avatar.role = str(players[id].get("role", "visitor"))
			world.add_child(avatar)
			var spawn: Array = players[id].position
			avatar.global_position = Vector3(float(spawn[0]), world.get_node("FarmWork").height(), float(spawn[1]))
			actors[id] = avatar
		var position: Array = players[id].position
		var target := Vector3(float(position[0]), world.get_node("FarmWork").height(), float(position[1]))
		actors[id].set_meta("target", target)
	update_compact_controls()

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
	if not world.get_node("SaveManager").load_data(data): return
	if carried != null: placement.select_building(carried)
	applied_layout = signature
	for building: Building in world.get_node("GridManager").occupied_positions.values():
		if building is FarmerHome and not is_instance_valid(building.worker): building.spawn_worker()
	for child: Node in world.get_children():
		child.set_process(false)
		if child is TownPlayer: child.hide()
		if not child is Camera3D: child.set_process_unhandled_input(false)
	world.get_node("DayNightCycle").set_process(true)
	world.get_node("CameraPivot").set_process(false)
	world.get_node("CameraPivot").set_process_input(false)
	world.get_node("CameraPivot").set_process_unhandled_input(false)

func _process(delta: float) -> void:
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
	camera_button.text = "Camera · " + ["Third person", "First person", "Isometric"][camera_mode] + " · C"
	get_viewport().gui_release_focus()
	update_camera()

func update_camera() -> void:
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

func interact() -> void:
	get_viewport().gui_release_focus()
	if world == null: return
	var own := str(network.multiplayer.get_unique_id())
	if not actors.has(own): return
	var nearest: Building
	var distance := 7.5
	var work: FarmWork = world.get_node("FarmWork")
	for building: Building in work.grid.occupied_positions.values():
		if work.ready(building):
			var d: float = building.global_position.distance_to(actors[own].global_position)
			if d < distance: distance = d; nearest = building
	if nearest != null:
		request_id += 1
		network.request_gather.rpc_id(1, nearest.grid_position, request_id)

func _unhandled_input(event: InputEvent) -> void:
	if gameplay_settings.opened(): return
	if world != null and not actions_panel.visible:
		var placement: Node = world.get_node("BuildingPlacement")
		if placement.placement_mode_active:
			if event is InputEventMouseButton and event.pressed and event.button_index in [MOUSE_BUTTON_LEFT, MOUSE_BUTTON_RIGHT]:
				if event.button_index == MOUSE_BUTTON_LEFT: confirm_carry()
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
	if event is InputEventKey and event.pressed and not event.echo and event.keycode in [KEY_E, KEY_F]:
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
	if world != null and bool(network.latest.get("world", {}).get("valley", {}).get("personal_mode", false)):
		open_personal_actions()
		return
	valley_action_board.open_actions()

func start_lan_host() -> void:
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
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_RIGHT and not event.pressed:
		camera_drag = false

func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_WINDOW_FOCUS_OUT:
		camera_drag = false
		pad = Vector2.ZERO

func _exit_tree() -> void:
	stop_local_test()

func refresh_replica(data: Dictionary) -> void:
	valley_replica.refresh_replica(data)

func settle_actions_layout() -> void:
	# Container minimum sizes settle after the new wrapped content is added.
	await get_tree().process_frame
	await get_tree().process_frame
	if is_inside_tree(): layout()

func open_personal_actions() -> void:
	for child: Node in actions_body.get_children(): child.free()
	var helper: Node = world.get_node("UI")
	var valley: Dictionary = network.latest.world.valley
	var own: Dictionary = network.latest.get("players", {}).get(str(network.multiplayer.get_unique_id()), {})
	var account: Dictionary = valley.get("accounts", {}).get(own.get("identity", ""), {})
	var role: String = account.get("role", "")
	actions_body.add_child(helper.button("Close · Return to village", func(): actions_panel.hide()))
	actions_body.add_child(helper.label("Your wallet $%s · Village bank $%s" % [account.get("money", 0), valley.get("vault_money", 0)], 18))
	actions_body.add_child(helper.label("YOUR INVENTORY · " + str(account.get("inventory", {})), 14))
	actions_body.add_child(helper.label("%s STORE" % ("Dairy Farmer" if role == "dairy" else role.capitalize()), 18))
	var catalog: GameCatalog = world.get_node("BuildingPlacement").catalog
	var choice := OptionButton.new()
	choice.fit_to_longest_item = false
	for data: BuildingData in catalog.buildings:
		if not ValleyPersonalRules.allowed(data, role): continue
		choice.add_item("%s · $%s · %s" % [data.display_name, data.build_cost, str(data.resource_costs)])
		choice.set_item_metadata(choice.item_count - 1, data.building_type)
	actions_body.add_child(choice)
	var carry: Button = helper.button("Carry preview · Pay when placed", func():
		if choice.selected < 0: return
		world.get_node("BuildingPlacement").select_building(catalog.building_for(str(choice.get_item_metadata(choice.selected))))
		actions_panel.hide()
		get_viewport().gui_release_focus())
	carry.disabled = choice.item_count == 0
	actions_body.add_child(carry)
	actions_body.add_child(helper.label("Walk with your preview; use Place or left-click to confirm. Right-click cancels. Most buildings need a road. Builder construction uses the existing Builder Hut.", 14))
	var goods_choice := OptionButton.new()
	goods_choice.fit_to_longest_item = false
	for id: String in account.get("inventory", {}):
		if int(account.inventory[id]) <= 0: continue
		goods_choice.add_item("%s × %s" % [account.inventory[id], id.replace("_", " ")])
		goods_choice.set_item_metadata(goods_choice.item_count - 1, id)
	actions_body.add_child(goods_choice)
	var amount := SpinBox.new()
	amount.min_value = 1
	amount.max_value = 100000
	amount.value = 1
	actions_body.add_child(helper.label("Amount · goods or money", 14))
	actions_body.add_child(amount)
	for action: String in ["sell", "supply", "deposit", "withdraw"]:
		if action == "withdraw" and valley.get("owner", "") != own.get("identity", ""): continue
		var caption: String = {"sell": "Sell goods to your wallet", "supply": "Donate goods to village", "deposit": "Deposit money in village bank", "withdraw": "Withdraw bank funds · Creator"}[action]
		var button: Button = helper.button(caption, func():
			if action in ["sell", "supply"] and goods_choice.selected < 0: return
			request_id += 1
			network.personal_transaction.rpc_id(1, action, str(goods_choice.get_item_metadata(goods_choice.selected)) if goods_choice.selected >= 0 else "", int(amount.value), request_id)
			actions_panel.hide())
		button.disabled = action in ["sell", "supply"] and goods_choice.item_count == 0
		actions_body.add_child(button)
	if valley.get("owner", "") == own.get("identity", ""):
		actions_body.add_child(helper.label("CREATOR · Allocate existing village money or materials", 14))
		var recipient := OptionButton.new()
		recipient.fit_to_longest_item = false
		for identity: String in valley.get("accounts", {}):
			recipient.add_item(str(valley.accounts[identity].name))
			recipient.set_item_metadata(recipient.item_count - 1, identity)
		actions_body.add_child(recipient)
		var supply := OptionButton.new()
		supply.fit_to_longest_item = false
		supply.add_item("Money from village bank")
		supply.set_item_metadata(0, "")
		for item: ItemData in catalog.produce:
			supply.add_item(item.display_name + " · " + str(valley.get("goods", {}).get(item.item_id, 0)))
			supply.set_item_metadata(supply.item_count - 1, item.item_id)
		actions_body.add_child(supply)
		actions_body.add_child(helper.button("Give selected amount to player", func():
			if recipient.selected < 0: return
			request_id += 1
			network.personal_transaction.rpc_id(1, "allocate_money" if supply.selected == 0 else "allocate_goods", str(supply.get_item_metadata(supply.selected)), int(amount.value), request_id, str(recipient.get_item_metadata(recipient.selected)))
			actions_panel.hide()))
	var goal: int = valley.get("mission_goals", {}).get(role, 1 if role == "builder" else 10)
	var progress: int = account.get("missions", {}).get("placed:builder" if role == "builder" else "collected-role:" + role, 0)
	var mission_caption := "Place a village building" if role == "builder" else "Collect products as " + ("Dairy Farmer" if role == "dairy" else role.capitalize())
	actions_body.add_child(helper.label("YOUR MISSION · %s\n%s/%s · %s\nSupply donations: %s" % [mission_caption, mini(progress, goal), goal, "Complete" if progress >= goal else "In progress", str(account.get("missions", {}))], 14))
	for building: Building in world.get_node("GridManager").occupied_positions.values():
		if not building is ProductionBuilding or not ValleyPersonalRules.allowed(building.building_data, role): continue
		if building.grid_position != selected_cell: continue
		for recipe: RecipeData in building.building_data.recipes:
			var recipe_id := recipe.recipe_id
			var cell := building.grid_position
			actions_body.add_child(helper.button("Run recipe · " + recipe_id.replace("_", " "), func():
				request_id += 1
				network.recipe.rpc_id(1, cell, recipe_id, request_id)
				actions_panel.hide()))
	for child: Node in actions_body.get_children():
		if child is Label:
			child.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			child.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		if child is OptionButton: child.clip_text = true
	actions_panel.show()
	layout()
	settle_actions_layout()
	get_viewport().gui_release_focus()

func update_carry_preview() -> void:
	var placement: Node = world.get_node("BuildingPlacement")
	if not placement.placement_mode_active: return
	var pointer := get_viewport().get_mouse_position()
	if camera_mode == 1 or OS.has_feature("mobile"):
		pointer = get_viewport().get_visible_rect().size * Vector2(0.5, 0.7)
	placement.update_preview(pointer)
	selected_cell = placement.current_grid_position
	var own: Dictionary = network.latest.get("players", {}).get(str(network.multiplayer.get_unique_id()), {})
	if not own.is_empty() and not ValleyPersonalRules.near(world, own, selected_cell, placement.selected_building_data.footprint): placement.current_position_is_valid = false
	placement.preview_material.albedo_color = Color(0.2, 0.9, 0.3, 0.45) if placement.current_position_is_valid else Color(1, 0.2, 0.2, 0.45)

func confirm_carry() -> void:
	if world == null: return
	var placement: Node = world.get_node("BuildingPlacement")
	if not placement.placement_mode_active or not placement.current_position_is_valid: return
	request_id += 1
	network.build.rpc_id(1, placement.selected_building_data.building_type, selected_cell, request_id)
	cancel_carry()

func cancel_carry() -> void:
	if world == null: return
	var placement: Node = world.get_node("BuildingPlacement")
	placement.placement_mode_active = false
	placement.hide_preview()
	get_viewport().gui_release_focus()

func update_compact_controls() -> void:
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
