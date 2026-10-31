extends PanelContainer
class_name TradeScreen

var ui: VillageUI
var valley_client: ValleyClientUI
var pending_until := 0
var selected: ItemData
var sidebar: VBoxContainer
var body_row: HBoxContainer
var right: VBoxContainer
var product_row: HBoxContainer
var product_panel: PanelContainer
var offer_panel: PanelContainer
var picture: TextureRect
var product_name: Label
var quantity_label: Label
var profit: Label
var travel: Label
var sell: Button
var trip: Label
var amount := 0
var signature := ""
var pulse := 0.0
var compact := false
var heading: Label
var close_button: Button
var boat_upgrade: Button

func _ready() -> void:
	add_theme_stylebox_override("panel", ui.style(Color("8bcede"), 24, Color("467d9a")))
	var body := VBoxContainer.new()
	body.add_theme_constant_override("separation", 16)
	add_child(body)
	var header := HBoxContainer.new()
	body.add_child(header)
	var title := ui.label("Trade Depot", 28, Color("244777"))
	heading = title
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	header.add_child(title)
	close_button = ui.button("X" if valley_client != null else "×", close)
	close_button.custom_minimum_size.x = 64 if valley_client != null else 44
	if valley_client != null:
		close_button.clip_text = false
		close_button.add_theme_font_size_override("font_size", 14)
		close_button.tooltip_text = "Back to village"
	header.add_child(close_button)
	trip = ui.label("", 14)
	trip.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	body.add_child(trip)
	boat_upgrade = ui.button("Upgrade boat",upgrade_boat)
	body.add_child(boat_upgrade)
	body_row = HBoxContainer.new()
	body_row.add_theme_constant_override("separation", 18)
	body_row.size_flags_vertical = Control.SIZE_EXPAND_FILL
	body.add_child(body_row)
	var list_scroll := ScrollContainer.new()
	list_scroll.custom_minimum_size.x = 96
	list_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	body_row.add_child(list_scroll)
	sidebar = VBoxContainer.new()
	sidebar.add_theme_constant_override("separation", 12)
	list_scroll.add_child(sidebar)
	right = VBoxContainer.new()
	right.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	body_row.add_child(right)
	product_row = HBoxContainer.new()
	product_row.add_theme_constant_override("separation", 16)
	right.add_child(product_row)
	product_panel = PanelContainer.new()
	product_panel.add_theme_stylebox_override("panel", ui.style(Color("edf4e9"), 20, Color("548da3")))
	product_row.add_child(product_panel)
	var goods := VBoxContainer.new()
	goods.add_theme_constant_override("separation", 12)
	product_panel.add_child(goods)
	product_name = ui.label("Choose goods", 23)
	product_name.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	product_name.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	goods.add_child(product_name)
	picture = TextureRect.new()
	picture.custom_minimum_size = Vector2(0, 110)
	picture.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	picture.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	goods.add_child(picture)
	quantity_label = ui.label("", 20)
	quantity_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	quantity_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	goods.add_child(quantity_label)
	var note := ui.label("Ready to load your goods.
One goods type per trip.", 14)
	note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	goods.add_child(note)
	var portrait := TextureRect.new()
	portrait.texture = load("res://Assets/Portraits/fisherman.svg")
	portrait.custom_minimum_size = Vector2(0, 70)
	portrait.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	portrait.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	goods.add_child(portrait)
	offer_panel = PanelContainer.new()
	offer_panel.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	offer_panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	offer_panel.add_theme_stylebox_override("panel", ui.style(Color("edf4e9"), 20))
	product_row.add_child(offer_panel)
	var offer := VBoxContainer.new()
	offer.add_theme_constant_override("separation", 16)
	offer_panel.add_child(offer)
	var destination := ui.label("River market", 25, Color("244777"))
	destination.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	offer.add_child(destination)
	profit = ui.label("", 24, Color("8b672e"))
	offer.add_child(profit)
	travel = ui.label("", 20, Color("2695b3"))
	travel.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	offer.add_child(travel)
	sell = ui.button("Sell", func():
		if selected != null:
			if valley_client != null:
				if sell.disabled or Time.get_ticks_msec() < pending_until or not valley_client.session_active(): return
				pending_until = Time.get_ticks_msec() + 1200
				valley_client.request_id += 1
				valley_client.network.personal_transaction.rpc_id(1, "sell", selected.item_id, amount, valley_client.request_id)
				refresh()
				return
			if selected.item_id == "spices" and stock_amount("spices") == 0: ui.order_supply(selected, 1)
			else: ui.sell_produce(selected, amount)
		refresh(), true)
	ui.selection_actions.blue_button(sell)
	sell.custom_minimum_size.y = 64
	offer.add_child(sell)
	hide()

func open() -> void:
	if valley_client != null:
		show()
		signature = ""
		refresh()
		return
	ui.sheet.hide()
	if is_instance_valid(ui.gameplay_settings): ui.gameplay_settings.gear.hide()
	ui.overlay.show()
	show()
	ui.inspector.refresh()
	ui.inspector.glass.hide()
	ui.selection_actions.refresh()
	signature = ""
	refresh()

func close() -> void:
	if valley_client != null:
		valley_client.game_interface.close_menu()
		return
	hide()
	ui.overlay.hide()
	ui.sheet.show()
	if is_instance_valid(ui.gameplay_settings): ui.gameplay_settings.gear.show()
	ui.inspector.refresh()
	ui.selection_actions.refresh()

func upgrade_boat() -> void:
	if valley_client != null:
		valley_client.request_id += 1
		valley_client.network.personal_upgrade.rpc_id(1,"dock",valley_client.request_id)
	else:
		ui.get_parent().get_node("SoloServices").open_projects()

func refresh() -> void:
	var viewport := get_viewport().get_visible_rect().size
	position = Vector2(16, 16)
	size = Vector2(viewport.x - 32, viewport.y - 32)
	var small := viewport.x < 650
	heading.add_theme_font_size_override("font_size", 21 if small else 28)
	if small != compact:
		compact = small
		product_panel.reparent(right if compact else product_row)
		offer_panel.reparent(right if compact else product_row)
		if compact:
			right.move_child(product_panel, 0)
			right.move_child(offer_panel, 1)
			product_row.hide()
		else: product_row.show()
	product_panel.custom_minimum_size.x = 0 if compact else 230
	picture.custom_minimum_size.y = 70 if compact else 110
	var keys: Array[String] = []
	for item: ItemData in ui.catalog.produce:
		if can_show(item) and (stock_amount(item.item_id) > 0 or (valley_client == null and item.item_id == "spices")): keys.append(item.item_id + ":" + str(stock_amount(item.item_id)))
	if valley_client != null: keys.append(str(valley_client.game_interface.own().get("role", "")))
	var new_signature := "|".join(keys)
	if signature != new_signature:
		signature = new_signature
		for child: Node in sidebar.get_children(): sidebar.remove_child(child); child.queue_free()
		for item: ItemData in ui.catalog.produce:
			var count: int = stock_amount(item.item_id)
			if not can_show(item) or (count <= 0 and (valley_client != null or item.item_id != "spices")): continue
			if selected == null: selected = item
			var button := ui.button("", func(): selected = item; refresh())
			var content := VBoxContainer.new()
			content.mouse_filter = Control.MOUSE_FILTER_IGNORE
			content.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
			content.alignment = BoxContainer.ALIGNMENT_CENTER
			button.add_child(content)
			var icon := TextureRect.new()
			icon.texture = item.icon
			icon.custom_minimum_size = Vector2(40, 40)
			icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
			icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
			icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
			content.add_child(icon)
			var count_label := ui.label(str(count), 18)
			count_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			count_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
			content.add_child(count_label)
			button.custom_minimum_size = Vector2(74, 80)
			button.tooltip_text = item.display_name
			sidebar.add_child(button)
	reset_size()
	size = Vector2(viewport.x - 32, viewport.y - 32)
	set_deferred("size", Vector2(viewport.x - 32, viewport.y - 32))
	var boat: TradeBoat = ui.get_parent().get_node("TradeBoat")
	boat_upgrade.visible = boat.dock_level < 3
	boat_upgrade.disabled = boat.state != "IDLE"
	boat_upgrade.text = "Upgrade to level %s · %s goods · %ss trip%s" % [boat.dock_level+1,(boat.dock_level+1)*10,60-boat.dock_level*10," · $%s" % (450*boat.dock_level) if valley_client != null else " · Builder project"]
	trip.text = boat.status_text()
	if valley_client != null:
		trip.text += " · Your wallet $%s · Your goods, one shared boat" % valley_client.game_interface.own().get("money", 0)
		if valley_client.game_interface.notice_until > Time.get_ticks_msec(): trip.text += "\n" + valley_client.game_interface.notice_text
		if selected != null and (not can_show(selected) or stock_amount(selected.item_id) <= 0): selected = null
		if selected == null:
			for item: ItemData in ui.catalog.produce:
				if can_show(item) and stock_amount(item.item_id) > 0: selected = item; break
	if selected == null:
		quantity_label.text = "No goods to sell" if valley_client != null else "No goods in storage"
		product_name.text = "Choose goods"
		picture.texture = null
		profit.text = "$0"
		travel.text = ""
		sell.disabled = true
		return
	var stock: int = stock_amount(selected.item_id)
	amount = mini(boat.capacity(), stock)
	product_name.text = selected.display_name
	picture.texture = selected.icon
	quantity_label.text = "×%s · %s available" % [amount, stock]
	profit.text = "$%s" % ((selected.sell_price if valley_client != null else boat.quoted_price(selected, ui.trade_offer)) * amount)
	var seconds := boat.round_trip_seconds()
	travel.text = ("Trip: " if valley_client != null else "◷ ") + BuildingEffects.timer(seconds)
	sell.text = "Sell %s" % amount
	sell.disabled = amount <= 0 or boat.state != "IDLE" or (not ui.save_manager.authoritative if valley_client == null else not valley_client.session_active() or Time.get_ticks_msec() < pending_until)
	if valley_client == null and selected.item_id == "spices" and stock == 0:
		quantity_label.text = "No spices in storage"
		profit.text = "$%s" % selected.buy_price
		sell.text = "Order 1 spice"
		sell.disabled = ui.inventory.money < selected.buy_price or boat.state != "IDLE" or not ui.save_manager.authoritative

func _process(delta: float) -> void:
	if not is_visible_in_tree(): return
	pulse += delta
	if pulse >= 0.2: pulse = 0; refresh()

func stock_amount(id: String) -> int:
	if valley_client != null: return int(valley_client.game_interface.own().get("inventory", {}).get(id, 0))
	return ui.inventory.get_resource_amount(id)

func can_show(item: ItemData) -> bool:
	if valley_client == null: return true
	return item.sell_price > 0 and ValleyPersonalRules.item_allowed(ui.catalog, str(valley_client.game_interface.own().get("role", "")), item.item_id)
