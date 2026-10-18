extends VBoxContainer
const Rules = preload("res://Scripts/Multiplayer/valley_storage.gd")
const Retro = preload("res://Scripts/Multiplayer/Client/valley_retro.gd")
var interface: Node
var cell: Vector2i
var storage_type := ""
var mode := "store"
var selected := ""
var quantity: SpinBox
var rows: VBoxContainer
var heading: Label
var capacity_label: Label
var selected_label: Label
var status: Label
var selected_button: Button
var all_button: Button
var signature := ""
var pending := false
var refresh_pending := false
var elapsed := 0.0

func label(value: String) -> Label:
	var node := Label.new()
	node.text = value
	node.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	add_child(node)
	return node

func initialize(owner_interface: Node, at: Vector2i) -> void:
	interface = owner_interface; cell = at
	var building: Building = interface.client.world.get_node("GridManager").get_building(cell)
	if not Rules.is_storage(building): label("Storage is unavailable."); return
	storage_type = building.get_building_type()
	heading = label(building.building_data.display_name + " · Shared village storage")
	capacity_label = label("")
	var tabs := HBoxContainer.new()
	add_child(tabs)
	for option: String in ["store", "take"]:
		var chosen := option
		tabs.add_child(interface.make_button(option.to_upper(), func():
			mode = chosen; selected = ""; signature = ""; schedule_refresh()))
	label("STORE moves eligible backpack goods here. TAKE is available to every profession. All applies to this storage category.")
	var item_scroll := ScrollContainer.new()
	item_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	item_scroll.custom_minimum_size.y = 260
	add_child(item_scroll)
	rows = VBoxContainer.new()
	rows.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	item_scroll.add_child(rows)
	selected_label = label("Select an item")
	quantity = SpinBox.new()
	quantity.rounded = true; quantity.min_value = 1; quantity.max_value = 1; quantity.step = 1; quantity.value = 1
	quantity.custom_minimum_size.y = 44
	add_child(quantity)
	var actions := HBoxContainer.new(); add_child(actions)
	selected_button = interface.make_button("Store Selected", func(): send(false))
	all_button = interface.make_button("Store All", func(): send(true))
	actions.add_child(selected_button); actions.add_child(all_button)
	status = label("Select STORE or TAKE, choose an item, then enter an exact quantity.")
	interface.client.network.connection_status.connect(on_status)
	refresh()

func on_status(message: String) -> void:
	if not message.begins_with("Storage:"): return
	pending = false
	status.text = message.trim_prefix("Storage: ")
	signature = ""; schedule_refresh()

func schedule_refresh() -> void:
	if refresh_pending: return
	refresh_pending = true
	refresh.call_deferred()

func _process(delta: float) -> void:
	if interface == null or rows == null or interface.menu != "Storage": return
	elapsed += delta
	if elapsed < 0.15: return
	elapsed = 0
	var state: Dictionary = interface.client.network.latest.get("world", {}).get("valley", {})
	var player: Dictionary = interface.client.network.latest.get("players", {}).get(str(interface.client.network.multiplayer.get_unique_id()), {})
	var target: Building = interface.client.world.get_node("GridManager").get_building(cell)
	var presence := str(target.get_instance_id()) + str(target.construction) if is_instance_valid(target) else "removed"
	var next := str(player.get("position", [])) + presence + str(interface.own()) + str(state.get("goods", {})) + str(state.get("storage", {})) + mode
	if next != signature: signature = next; schedule_refresh()

func refresh() -> void:
	refresh_pending = false
	if not is_instance_valid(interface) or not interface.client.session_active() or rows == null: return
	for child: Node in rows.get_children(): rows.remove_child(child); child.queue_free()
	var building: Building = interface.client.world.get_node("GridManager").get_building(cell)
	var own: Dictionary = interface.own()
	var player: Dictionary = interface.client.network.latest.get("players", {}).get(str(interface.client.network.multiplayer.get_unique_id()), {})
	var usable := Rules.is_storage(building) and building.get_building_type() == storage_type and building.is_operational() and not player.is_empty() and ValleyPersonalRules.near(interface.client.world, player, cell, building.building_data.footprint)
	selected_button.disabled = true; all_button.disabled = true
	if not usable:
		capacity_label.text = "Storage unavailable or out of reach. Return to the village and approach it again."
		return
	var state: Dictionary = interface.client.network.latest.get("world", {}).get("valley", {})
	var kind: String = building.building_data.storage_category
	var usage: Dictionary = state.get("storage", {}).get(kind, {})
	capacity_label.text = "%s · %s / %s stored · %s reserved" % [mode.to_upper(), usage.get("used", 0), usage.get("capacity", 0), usage.get("reserved", 0)]
	var source: Dictionary = own.get("inventory", {}) if mode == "store" else state.get("goods", {})
	var catalog: GameCatalog = interface.client.world.get_node("BuildingPlacement").catalog
	var eligible := 0
	var selected_count := 0
	var selected_eligible := false
	for item: ItemData in catalog.produce:
		var amount := int(source.get(item.item_id, 0))
		if amount <= 0 or (mode == "take" and not Rules.accepts(building, item)): continue
		var allowed := Rules.accepts(building, item) and (mode == "take" or Rules.deposit_role(item, str(own.get("role", ""))))
		if mode == "store" and not building.road_access_active(): allowed = false
		if allowed: eligible += 1
		var id := item.item_id
		var button: Button = interface.make_button(item.display_name + "   × " + str(amount), func():
			selected = id; quantity.value = 1; schedule_refresh())
		button.icon = Retro.pixel_icon(item.icon)
		button.expand_icon = true
		button.add_theme_constant_override("icon_max_width", 32)
		button.disabled = not allowed or pending
		button.tooltip_text = "Select quantity" if allowed else "Different storage category or profession required"
		if selected == id:
			selected_count = amount; selected_eligible = allowed
			button.add_theme_stylebox_override("normal", Retro.box(Color("46553c"), true))
		rows.add_child(button)
	if rows.get_child_count() == 0:
		var empty := Label.new(); empty.text = "No goods available."; rows.add_child(empty)
	quantity.max_value = maxi(1, selected_count)
	selected_label.text = "Selected: " + (catalog.item_for(selected).display_name if catalog.item_for(selected) != null else "None")
	selected_button.text = "Store Selected" if mode == "store" else "Take Selected"
	all_button.text = "Store All" if mode == "store" else "Take All"
	selected_button.disabled = pending or not selected_eligible or selected_count <= 0
	all_button.disabled = pending or eligible == 0

func send(everything: bool) -> void:
	if pending or not interface.client.session_active(): return
	quantity.apply()
	pending = true
	selected_button.disabled = true; all_button.disabled = true
	interface.client.request_id += 1
	var nonce: String = interface.client.network.latest.get("world", {}).get("valley", {}).get("session_nonce", "")
	interface.client.network.storage_transfer.rpc_id(1, cell, storage_type, mode + ("_all" if everything else "_selected"), selected, int(quantity.value), interface.client.request_id, nonce)
	status.text = "Saving transfer…"
