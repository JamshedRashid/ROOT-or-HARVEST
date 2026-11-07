extends Node

const Retro = preload("res://Scripts/Multiplayer/Client/valley_retro.gd")
var client: ValleyClientUI
var menu := ""
var removal: Node
var backpack_page := 0
var storage_cell := Vector2i(-1, -1)
var production_cell := Vector2i(-1, -1)
var trade_view: TradeScreen
var overlay: ColorRect
var bar: HBoxContainer
var quick: HBoxContainer
var money: Label
var bank_label: Label
var balances: HBoxContainer
var selected_label: Label
var prompt: Label
var selected := 0
var signature := ""
var backpack_signature := ""
var bindings: Array = []
var pending_layout := false
var hotbar_render_pending := false
var equip_pending := false
var pending_equipment_id := ""
var bank_amount := 1
var item_choice := ""
var notice_text := ""
var notice_until := 0

func initialize(context: ValleyClientUI) -> void:
	client = context
	client.network.connection_status.connect(func(message: String):
		if message.begins_with("Joined") or message.begins_with("Connecting") or message.begins_with("Dedicated"): return
		notice_text = message
		notice_until = Time.get_ticks_msec() + 5000)
	client.root_control.theme = Retro.theme()
	Retro.decorate(client.panel)
	client.gameplay_settings.root_control.theme = Retro.theme()
	Retro.decorate(client.gameplay_settings.root_control)
	overlay = ColorRect.new()
	overlay.color = Color(0, 0, 0, 0.5)
	overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	client.root_control.add_child(overlay)
	client.root_control.move_child(overlay, client.actions_panel.get_index())
	overlay.hide()
	bar = HBoxContainer.new()
	bar.add_theme_constant_override("separation", 3)
	client.root_control.add_child(bar)
	quick = HBoxContainer.new()
	quick.add_theme_constant_override("separation", 5)
	client.root_control.add_child(quick)
	for entry: Array in [["S", "Store"], ["E", "Backpack"], ["B", "Village bank"], ["P", "Profession"], ["O", "Settings"], ["L", "Multiplayer lobby"]]:
		var target: String = entry[1]
		if OS.has_feature("ios") and target == "Multiplayer lobby": continue
		var button := make_button("", func(): open_menu(target))
		var icon_name: String = {"Store": "market", "Backpack": "sacks", "Wallet": "coin", "Village bank": "home", "Missions": "tutorial_hand", "Profession": "harvest_emblem", "Settings": "settings", "Multiplayer lobby": "home"}[target]
		button.icon = Retro.pixel_icon(load("res://Assets/Icons/%s.svg" % icon_name))
		button.expand_icon = true
		button.add_theme_constant_override("icon_max_width", 30)
		button.tooltip_text = "Wallet / Sell at Trade Depot" if target == "Wallet" else target
		button.custom_minimum_size = Vector2(52, 48)
		if OS.has_feature("ios"): preload("res://Scripts/Multiplayer/Client/valley_touch_controls.gd").style_iphone_button(button)
		quick.add_child(button)
	removal = preload("res://Scripts/Multiplayer/Client/valley_removal_ui.gd").new()
	add_child(removal)
	removal.initialize(client)
	balances = HBoxContainer.new()
	balances.add_theme_constant_override("separation", 8)
	client.root_control.add_child(balances)
	var coin := TextureRect.new()
	coin.texture = Retro.pixel_icon(load("res://Assets/Icons/coin.svg"))
	coin.custom_minimum_size = Vector2(24, 24)
	coin.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	coin.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	balances.add_child(coin)
	money = Label.new()
	money.add_theme_font_size_override("font_size", 12)
	balances.add_child(money)
	var treasury := TextureRect.new()
	treasury.texture = Retro.pixel_icon(load("res://Assets/Icons/home.svg"))
	treasury.tooltip_text = "Village treasury"
	treasury.custom_minimum_size = Vector2(24, 24)
	treasury.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	treasury.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	balances.add_child(treasury)
	bank_label = Label.new()
	balances.add_child(bank_label)
	selected_label = Label.new()
	selected_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	selected_label.add_theme_font_size_override("font_size", 10)
	client.root_control.add_child(selected_label)
	prompt = Label.new()
	for label: Label in [money, bank_label, selected_label, prompt]:
		label.add_theme_color_override("font_shadow_color", Color("17231c"))
		label.add_theme_constant_override("shadow_offset_x", 1)
		label.add_theme_constant_override("shadow_offset_y", 1)
	prompt.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	prompt.add_theme_font_size_override("font_size", 10)
	client.root_control.add_child(prompt)
	set_process(true)
	sync()

func own() -> Dictionary:
	var player: Dictionary = client.network.latest.get("players", {}).get(str(client.network.multiplayer.get_unique_id()), {})
	return client.network.latest.get("world", {}).get("valley", {}).get("accounts", {}).get(player.get("identity", ""), {})

func make_button(text: String, callback: Callable) -> Button:
	if menu == "Production":
		return preload("res://Scripts/Multiplayer/Client/valley_product_cards.gd").button(client.world.get_node("UI"),text,func(): if client.session_active(): callback.call())
	var button := Button.new()
	button.text = text
	button.custom_minimum_size.y = 42
	button.focus_mode = Control.FOCUS_NONE
	button.pressed.connect(func():
		if client.session_active(): callback.call())
	return button

func text(value: String) -> void:
	var label := Label.new()
	label.text = value
	if menu in ["Store","Production"]: label.add_theme_color_override("font_color", Color("2f614d"))
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	client.actions_body.add_child(label)

func sync() -> void:
	if not is_instance_valid(client): return
	# The replica's Solo UI must remain hidden, including newly-created CanvasLayers.
	if client.world != null:
		for node: Node in client.world.get_children():
			if node is CanvasLayer: node.hide()
	client.hud_panel.hide()
	client.hud.hide()
	client.movement_row.hide()
	var playing := client.session_active()
	if OS.has_feature("mobile") and client.touch_controls == null:
		if client.movement_row.get_parent() != client.root_control: client.movement_row.reparent(client.root_control)
		client.movement_row.visible = playing and menu.is_empty() and not client.gameplay_settings.opened()
		client.movement_row.position = Vector2(16, client.get_viewport().get_visible_rect().size.y - 180)
	bar.visible = playing and menu.is_empty() and not client.gameplay_settings.opened()
	quick.visible = playing and menu.is_empty() and not client.gameplay_settings.opened()
	balances.visible = quick.visible
	selected_label.visible = quick.visible
	prompt.visible = quick.visible
	if not playing:
		# Idle lobby frames must not release focus or cancel a button press.
		# Close stale gameplay UI only on an actual transition back to the lobby.
		if not menu.is_empty() or overlay.visible or client.actions_panel.visible: close_menu()
		return
	var account := own()
	var valley: Dictionary = client.network.latest.get("world", {}).get("valley", {})
	money.text = str(account.get("money", 0))
	bank_label.text = str(valley.get("vault_money", 0))
	var inventory_signature := str(account.get("inventory", {})) + str(account.get("role", "")) + str(account.get("loadout", []))
	var next_signature := inventory_signature + str(account.get("equipped", "")) + str(client.get_viewport().get_visible_rect().size.x < 620)
	if signature != next_signature:
		signature = next_signature
		bindings = slots(account)
		for index in range(mini(9, bindings.size())):
			if str(bindings[index].get("id", "")) == str(account.get("equipped", "")) and not str(account.get("equipped", "")).is_empty(): selected = index; break
		render_hotbar()
		if menu == "Backpack" and not pending_layout and backpack_signature != inventory_signature: open_menu("Backpack")
		backpack_signature = inventory_signature
	var carrying: bool = client.world.get_node("BuildingPlacement").placement_mode_active
	prompt.text = "PLACE MORE: left click / Enter   DONE: right click / Esc" if carrying else "E Backpack   F Use   Shift Sprint   Ctrl Crouch   Space Jump   C Camera   Tab Mouse"
	if client.building_actions != null and client.building_actions.is_moving(): prompt.text = "MOVE: click / tap new location or Enter · Cancel: right click / Esc"
	if not carrying and client.guidance != null:
		prompt.text = str(client.guidance.target_hint) if not str(client.guidance.target_hint).is_empty() else preload("res://Scripts/Multiplayer/Client/valley_starter_missions.gd").next_hint(account)
	if notice_until > Time.get_ticks_msec(): prompt.text = notice_text
	if carrying and bool(valley.get("personal_mode", false)):
		var problem: String = client.guidance.placement_problem()
		if not problem.is_empty(): prompt.text = problem
		elif not client.world.get_node("BuildingPlacement").current_position_is_valid: prompt.text = "Aim down at clear land within reach to place this item."
	prompt.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	var safe := MobileRuntime.safe_rect()
	var size := safe.size
	var toolbar_width: float = minf(52,floorf((size.x-49)/6))
	for button: Button in quick.get_children():
		if button.custom_minimum_size.x != toolbar_width: button.custom_minimum_size = Vector2(toolbar_width,48)
	bar.position = safe.position + Vector2((size.x - bar.size.x) / 2, size.y - 66)
	quick.position = safe.position + Vector2(size.x - quick.size.x - 12, 12 if OS.has_feature("ios") or size.x >= 900 else 48)
	balances.position = safe.position + Vector2(12, 16)
	selected_label.text = str(bindings[selected].get("id", "")).trim_prefix("tool:").replace("_", " ").capitalize() if bindings.size() > selected else ""
	selected_label.position = safe.position + Vector2(16, size.y - 116)
	selected_label.size.x = size.x - 32
	prompt.position = safe.position + Vector2(16, size.y - 94)
	prompt.size.x = size.x - 32

func open_storage(cell: Vector2i) -> void:
	storage_cell = cell
	open_menu("Storage")

func open_production(cell: Vector2i) -> void:
	var building: Building = client.world.get_node("GridManager").get_building(cell)
	if is_instance_valid(building) and preload("res://Scripts/Multiplayer/valley_livestock.gd").enabled(building): return
	if not is_instance_valid(building) or not building.is_operational():
		client.guidance.notify("Finish construction first · Click / F to deliver reserved materials.")
		return
	production_cell = cell
	open_menu("Production")

func close_menu(restore_mouse: bool = true) -> void:
	if is_instance_valid(trade_view):
		trade_view.hide()
		trade_view.queue_free()
		trade_view = null
	menu = ""
	client.actions_panel.hide()
	client.store_header.hide()
	overlay.hide()
	client.camera_drag = false
	client.get_viewport().gui_release_focus()
	if restore_mouse and client.controller != null: client.controller.apply_mouse_mode()
	else: Input.mouse_mode = Input.MOUSE_MODE_VISIBLE

func open_menu(name: String, barn: CowBarn = null) -> void:
	if not client.session_active(): return
	if name == "Store" and client.building_actions != null and client.building_actions.is_moving(): client.cancel_carry()
	close_menu(false)
	# Publish menu state before closing settings, which reevaluates capture.
	menu = name
	client.gameplay_settings.close()
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	client.pad = Vector2.ZERO
	client.actions_panel.add_theme_stylebox_override("panel", client.world.get_node("UI").style(Color("f7f3e5"), 22) if name == "Store" else client.world.get_node("UI").style(Color("8bcede"),24,Color("427e9e")) if name == "Production" else Retro.box(Color("202e26")))
	if name in ["Wallet", "Market"]:
		overlay.show()
		trade_view = TradeScreen.new()
		trade_view.ui = client.world.get_node("UI")
		trade_view.valley_client = client
		client.root_control.add_child(trade_view)
		trade_view.open()
		return
	if name == "Settings":
		client.gameplay_settings.open()
		Retro.decorate(client.gameplay_settings.root_control)
		return
	for child: Node in client.actions_body.get_children():
		client.actions_body.remove_child(child)
		child.queue_free()
	var iphone_store := name == "Store" and OS.has_feature("ios")
	client.store_header.visible = iphone_store
	if not iphone_store:
		client.actions_body.add_child(make_button("< Back to village", close_menu))
		if name != "Production": text(name.to_upper())
	var account := own()
	var role: String = account.get("role", "")
	match name:
		"Voice": client.voice.populate(client.actions_body)
		"Store":
			if bool(client.network.latest.get("world", {}).get("valley", {}).get("personal_mode", false)):
				preload("res://Scripts/Multiplayer/Client/valley_store.gd").populate(client, client.world.get_node("UI"), client.world.get_node("BuildingPlacement").catalog, role)
			else:
				client.valley_action_board.open_actions()
		"Barn":
			if is_instance_valid(barn):
				var management := preload("res://Scripts/UI/cow_barn_shop.gd").new()
				client.actions_body.add_child(management)
				management.setup(client.world.get_node("UI"), client, "", barn)
		"Backpack": backpack()
		"Production":
			var screen := preload("res://Scripts/Multiplayer/Client/valley_production_view.gd").new()
			client.actions_body.add_child(screen)
			screen.initialize(self, production_cell)
		"Storage":
			var screen := preload("res://Scripts/Multiplayer/Client/valley_storage_view.gd").new()
			client.actions_body.add_child(screen)
			screen.initialize(self, storage_cell)
		"Wallet", "Village bank": banking(name)
		"Missions":
			text("Profession: " + ("Dairy Farmer" if role == "dairy" else role.capitalize()))
			for objective: Dictionary in preload("res://Scripts/Multiplayer/Client/valley_starter_missions.gd").steps(account):
				text(("[x] " if objective.complete else "[ ] ") + str(objective.title))
				text(str(objective.detail))
		"Profession":
			text("Current: " + role.capitalize())
			for option: String in client.available_roles:
				var chosen := option
				client.actions_body.add_child(make_button("Dairy Farmer" if chosen == "dairy" else chosen.capitalize(), func():
					client.network.select_profession.rpc_id(1, chosen)
					close_menu()))
		"Multiplayer lobby":
			text("Game version · " + ValleyNetwork.GAME_VERSION)
			text(client.participants.text)
			text("Room: " + client.network.local_room)
			client.actions_body.add_child(make_button("Leave village", client.leave))
	overlay.show()
	client.actions_panel.show()
	client.layout()
	if name != "Production": Retro.decorate(client.actions_body, name == "Store")
	client.settle_actions_layout()

func slots(account: Dictionary) -> Array:
	var available: Array = []
	for tool: String in preload("res://Scripts/Multiplayer/valley_loadout.gd").tools(str(account.get("role", ""))): available.append({"id": tool, "offset": 0})
	for id: String in account.get("inventory", {}):
		for offset in range(0, int(account.inventory[id]), 64): available.append({"id": id, "offset": offset})
	var remaining: Dictionary = {}
	for entry: Dictionary in available: remaining[str(entry.id) + ":" + str(entry.offset)] = entry
	var result: Array = []
	var empty_slots: Array[int] = []
	var saved: Array = account.get("loadout", [])
	for entry: Variant in saved:
		var key := str(entry.get("id", "")) + ":" + str(int(entry.get("offset", 0))) if entry is Dictionary else ""
		if remaining.has(key): result.append(remaining[key]); remaining.erase(key)
		else: empty_slots.append(result.size()); result.append({})
	var empty_index := 0
	for entry: Dictionary in available:
		var key := str(entry.id) + ":" + str(entry.offset)
		if not remaining.has(key): continue
		if empty_index < empty_slots.size():
			result[empty_slots[empty_index]] = entry
			empty_index += 1
		else: result.append(entry)
	while result.size() < 36: result.append({})
	return result

func render_hotbar() -> void:
	if hotbar_render_pending: return
	hotbar_render_pending = true
	apply_hotbar.call_deferred()

func apply_hotbar() -> void:
	hotbar_render_pending = false
	if not is_instance_valid(bar): return
	for node: Node in bar.get_children():
		bar.remove_child(node)
		node.queue_free()
	for index in range(9): bar.add_child(slot_button(index, true))

func slot_button(index: int, hot: bool) -> Control:
	var slot := preload("res://Scripts/Multiplayer/Client/valley_inventory_slot.gd").new()
	slot.interface = self
	slot.slot_index = index
	var slot_size := 34 if client.get_viewport().get_visible_rect().size.x < 620 else 48
	slot.custom_minimum_size = Vector2(slot_size, slot_size)
	slot.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	var entry: Dictionary = bindings[index] if index < bindings.size() else {}
	var id: String = entry.get("id", "")
	var caption := str(index + 1) if hot else ""
	var count := 0
	if not id.is_empty():
		count = 1 if id.begins_with("tool:") else mini(64, maxi(0, int(own().get("inventory", {}).get(id, 0)) - int(entry.get("offset", 0))))
		var catalog: GameCatalog = client.world.get_node("BuildingPlacement").catalog
		var item := catalog.item_for(id)
		var icon_path := "res://Assets/Icons/%s.svg" % {"tool:sickle": "crop", "tool:axe": "wood", "tool:hammer": "home", "tool:pail": "milk", "tool:rod": "fish", "tool:hoe": "crop", "tool:watering": "water_drop"}.get(id, "coin")
		var icon: Texture2D = item.icon if item != null else load("res://Assets/Previews/fire_torch.png" if id == "tool:torch" else icon_path)
		if id.begins_with("tool:"): slot.icon = preload("res://Scripts/Multiplayer/Client/valley_tool_visuals.gd").icon(id)
		elif icon != null: slot.icon = Retro.pixel_icon(icon)
		caption += "\n" + str(count)
		item_choice = id if hot and index == selected else item_choice
	var slot_texture: Texture2D = slot.icon
	slot.icon = null
	slot.text = ""
	var picture := TextureRect.new()
	picture.texture = slot_texture
	picture.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	picture.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	picture.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	picture.offset_left = 6
	picture.offset_top = 6
	picture.offset_right = -6
	picture.offset_bottom = -6
	picture.mouse_filter = Control.MOUSE_FILTER_IGNORE
	slot.add_child(picture)
	if hot:
		var number := Label.new()
		number.text = str(index + 1)
		number.add_theme_font_size_override("font_size", 8)
		number.position = Vector2(3, 3)
		number.mouse_filter = Control.MOUSE_FILTER_IGNORE
		slot.add_child(number)
	if count > 0:
		var quantity := Label.new()
		quantity.text = str(count)
		quantity.add_theme_font_size_override("font_size", 9)
		quantity.position = Vector2(slot_size - 12 - (9 if count >= 10 else 0), slot_size - 12)
		quantity.mouse_filter = Control.MOUSE_FILTER_IGNORE
		slot.add_child(quantity)
	slot.tooltip_text = id.trim_prefix("tool:").replace("_", " ")
	slot.expand_icon = true
	slot.add_theme_constant_override("icon_max_width", 24)
	slot.add_theme_font_size_override("font_size", 9)
	slot.add_theme_stylebox_override("normal", Retro.box(Color("354334"), hot and selected == index))
	slot.pressed.connect(func():
		if hot: select_slot(index)
		else: item_choice = id)
	return slot

func select_slot(index: int) -> void:
	if not client.session_active(): return
	selected = posmod(index, 9)
	var id: String = bindings[selected].get("id", "") if selected < bindings.size() else ""
	pending_equipment_id = id
	if not equip_pending:
		equip_pending = true
		send_equipment.call_deferred()
	render_hotbar()

func send_equipment() -> void:
	equip_pending = false
	if not client.session_active(): return
	var id: String = pending_equipment_id
	client.network.equip_item.rpc_id(1, id)

func backpack() -> void:
	text("Drag slots to rearrange. Bottom row is your hotbar. Stacks hold 64.")
	var grid := GridContainer.new()
	grid.columns = 9
	grid.add_theme_constant_override("h_separation", 3)
	grid.add_theme_constant_override("v_separation", 3)
	client.actions_body.add_child(grid)
	var pages := maxi(1, ceili(float(bindings.size() - 9) / 27.0))
	backpack_page = clampi(backpack_page, 0, pages - 1)
	if pages > 1:
		text("Unlimited backpack · Page %s / %s" % [backpack_page + 1, pages])
		var navigation := HBoxContainer.new()
		client.actions_body.add_child(navigation)
		navigation.add_child(make_button("Previous page", func(): backpack_page = maxi(0, backpack_page - 1); open_menu("Backpack")))
		navigation.add_child(make_button("Next page", func(): backpack_page = mini(pages - 1, backpack_page + 1); open_menu("Backpack")))
	for index in range(9 + backpack_page * 27, mini(bindings.size(), 9 + (backpack_page + 1) * 27)): grid.add_child(slot_button(index, false))
	client.actions_body.add_child(HSeparator.new())
	var hotbar := HBoxContainer.new()
	hotbar.add_theme_constant_override("separation", 3)
	client.actions_body.add_child(hotbar)
	for index in range(9): hotbar.add_child(slot_button(index, true))

func swap_slots(first: int, second: int) -> void:
	if not client.session_active(): return
	if first < 0 or second < 0 or first >= bindings.size() or second >= bindings.size(): return
	var previous: Dictionary = bindings[first]
	bindings[first] = bindings[second]
	bindings[second] = previous
	pending_layout = true
	client.network.arrange_inventory.rpc_id(1, bindings)
	# This only reorders references; resource counts always come from the server.
	open_menu("Backpack")
	render_hotbar()
	pending_layout = false

func banking(name: String) -> void:
	var valley: Dictionary = client.network.latest.get("world", {}).get("valley", {})
	text("Wallet: $%s    Treasury: $%s" % [own().get("money", 0), valley.get("vault_money", 0)])
	var amount := SpinBox.new()
	amount.min_value = 1
	amount.max_value = 100000
	amount.value = bank_amount
	amount.value_changed.connect(func(value: float): bank_amount = int(value))
	client.actions_body.add_child(amount)
	var goods := OptionButton.new()
	goods.add_item("Select goods")
	goods.set_item_metadata(0, "")
	for id: String in own().get("inventory", {}):
		goods.add_item(id.replace("_", " ") + " x" + str(own().inventory[id]))
		goods.set_item_metadata(goods.item_count - 1, id)
	client.actions_body.add_child(goods)
	for action: String in (["sell"] if name == "Wallet" else ["deposit", "withdraw", "supply"]):
		var operation := action
		client.actions_body.add_child(make_button({"sell": "Sell selected goods", "deposit": "Deposit money", "withdraw": "Withdraw money (creator)", "supply": "Donate selected goods"}[operation], func():
			client.request_id += 1
			client.network.personal_transaction.rpc_id(1, operation, str(goods.get_item_metadata(goods.selected)), int(amount.value), client.request_id)
			close_menu()))
	# Existing creator allocations remain available in the banking screen.
	if name == "Village bank":
		var targets := OptionButton.new()
		for identity: String in valley.get("accounts", {}):
			targets.add_item(str(valley.accounts[identity].name))
			targets.set_item_metadata(targets.item_count - 1, identity)
		client.actions_body.add_child(targets)
		var supplies := OptionButton.new()
		supplies.add_item("Money")
		supplies.set_item_metadata(0, "")
		for item: ItemData in client.world.get_node("BuildingPlacement").catalog.produce:
			supplies.add_item(item.display_name + " x" + str(valley.get("goods", {}).get(item.item_id, 0)))
			supplies.set_item_metadata(supplies.item_count - 1, item.item_id)
		client.actions_body.add_child(supplies)
		client.actions_body.add_child(make_button("Allocate money to selected player (creator)", func():
			if targets.selected < 0: return
			client.request_id += 1
			client.network.personal_transaction.rpc_id(1, "allocate_money" if supplies.selected == 0 else "allocate_goods", str(supplies.get_item_metadata(supplies.selected)), int(amount.value), client.request_id, str(targets.get_item_metadata(targets.selected)))
			close_menu()))

func _process(_delta: float) -> void:
	sync()
	if overlay.visible and not client.actions_panel.visible and not is_instance_valid(trade_view): close_menu()
	if menu == "Settings" and not client.gameplay_settings.opened(): close_menu()
	if not menu.is_empty() or client.world == null: return
	if client.camera_mode == 1 and Input.mouse_mode != Input.MOUSE_MODE_CAPTURED and not client.gameplay_settings.opened():
		# Capture only after explicit camera/menu input, never on lost window focus.
		pass

func handle(event: InputEvent) -> bool:
	if client.rotation_ui != null and client.rotation_ui.handle(event): return true
	if removal != null and removal.handle(event): return true
	if not client.session_active(): return false
	if event is InputEventKey and event.pressed and not event.echo:
		if event.keycode == KEY_E:
			if menu == "Backpack": close_menu()
			else: open_menu("Backpack")
			return true
		if event.keycode == KEY_ESCAPE:
			if not menu.is_empty(): close_menu()
			elif client.world.get_node("BuildingPlacement").placement_mode_active: client.cancel_carry()
			else: open_menu("Settings")
			return true
		if menu.is_empty() and event.keycode >= KEY_1 and event.keycode <= KEY_9:
			select_slot(event.keycode - KEY_1)
			return true
	if menu.is_empty() and event is InputEventMouseButton and event.pressed and event.button_index in [MOUSE_BUTTON_WHEEL_UP, MOUSE_BUTTON_WHEEL_DOWN]:
		select_slot(selected + (1 if event.button_index == MOUSE_BUTTON_WHEEL_DOWN else -1))
		return true
	return false
