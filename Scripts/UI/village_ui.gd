extends CanvasLayer
class_name VillageUI

const Retro = preload("res://Scripts/Multiplayer/Client/valley_retro.gd")
var solo_retro := false

const INK := Color("243c32")
const GREEN := Color("2f614d")
const EARTH := Color("a65338")
const CREAM := Color("f7f3e5")
const MUTED := Color("59665a")
@onready var placement: Node = $"../BuildingPlacement"
@onready var inventory: Node = $"../Inventory"
@onready var save_manager: Node = $"../SaveManager"
var catalog: GameCatalog = preload("res://Content/game_catalog.tres")
var root_control: Control
var top: PanelContainer
var footer: PanelContainer
var overlay: ColorRect
var sheet: PanelContainer
var trade_offer_picker: OptionButton
var trade_offer: String = "wholesale"
var market_filters: OptionButton
var market_category: String = "All goods"
var grid: GridContainer
var content: VBoxContainer
var sheet_title: Label
var menu_hint: Label
var sheet_note: Label
var hint: Label
var brand_title: Label
var hud_row: HBoxContainer
var brand_note: Label
var money: Label
var workers: Label
var resource_labels: Dictionary = {}
var produce_cards: Dictionary = {}
var purchase_buttons: Dictionary = {}
var shop_button: Button
var market_button: Button
var remove_button: Button
var normal_actions: HBoxContainer
var placement_actions: HBoxContainer
var confirm_action: Button
var cancel_action: Button
var more_action: Button
var mode: String = "shop"
var tabs_buttons: Array[Button] = []
var notification_text: String = ""
var notification_remaining: float = 0.0
var pulse: float = 0.0
var category: String = "All"
var categories: OptionButton
var inventory_summary: Label
var trip_status: Label
var card_panels: Dictionary = {}
var last_selected_id: String = ""
var map_inventory: Control
var building_previews: Dictionary = {}
var gameplay_settings: InGameSettings
var inspector: PanelContainer
var selection_actions: BuildingActions
var trade_screen: TradeScreen
var opening_guide: Node
var dock_link: Button


var village_hud: VillageHud = VillageHud.new(self)
var village_menu: VillageMenu = VillageMenu.new(self)
var village_layout: VillageLayout = VillageLayout.new(self)

func style(color: Color, radius: int = 16, border: Color = Color.TRANSPARENT) -> StyleBoxFlat:
	if solo_retro: return Retro.box(Color("202e26"))
	var box := StyleBoxFlat.new()
	box.bg_color = color
	box.set_corner_radius_all(radius)
	box.set_content_margin_all(16)
	box.border_color = border
	box.set_border_width_all(1 if border.a > 0 else 0)
	return box

func label(text: String, size: int = 18, color: Color = INK) -> Label:
	var node := Label.new()
	node.text = text
	node.add_theme_font_size_override("font_size", mini(size, 12) if solo_retro else size)
	node.add_theme_color_override("font_color", color)
	return node

func button(text: String, action: Callable, primary: bool = false) -> Button:
	var node := Button.new()
	node.text = text
	node.expand_icon = true
	node.add_theme_constant_override("icon_max_width", 28)
	node.add_theme_constant_override("h_separation", 8)
	node.clip_text = true
	node.custom_minimum_size = Vector2(90, 48)
	node.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	node.add_theme_font_size_override("font_size", 17)
	node.add_theme_color_override("font_color", CREAM if primary else INK)
	node.add_theme_color_override("font_hover_color", CREAM if primary else INK)
	node.add_theme_color_override("font_pressed_color", CREAM)
	node.add_theme_color_override("font_disabled_color", Color("8c9186"))
	var normal := style(GREEN if primary else Color("dec394"), 12, Color("274937") if primary else Color("977449"))
	normal.border_width_bottom = 4
	normal.shadow_color = Color(0.08, 0.13, 0.09, 0.2)
	normal.shadow_size = 3
	normal.shadow_offset = Vector2(0, 2)
	node.add_theme_stylebox_override("normal", normal)
	node.add_theme_stylebox_override("hover", style(Color("3d765d") if primary else Color("ecd5ad"), 10))
	node.add_theme_stylebox_override("pressed", style(EARTH, 10))
	node.add_theme_stylebox_override("disabled", style(Color("e4e3d8"), 10))
	node.add_theme_stylebox_override("focus", style(Color.TRANSPARENT, 10, EARTH))
	node.pressed.connect(func():
		node.pivot_offset = node.size / 2.0
		node.scale = Vector2.ONE * 0.96
		node.create_tween().tween_property(node, "scale", Vector2.ONE, 0.14).set_trans(Tween.TRANS_BACK)
		action.call())
	if solo_retro: Retro.decorate(node)
	return node

func _ready() -> void:
	solo_retro = save_manager.authoritative and save_manager.world_kind == "your_town"
	var alerts := StorageAlerts.new()
	alerts.inventory = inventory
	add_child(alerts)
	root_control = Control.new()
	root_control.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root_control.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var theme := Theme.new()
	var font := SystemFont.new()
	font.font_names = PackedStringArray(["Avenir Next", "Arial", "sans-serif"])
	theme.default_font = font
	theme.default_font_size = 18
	root_control.theme = Retro.theme() if solo_retro else theme
	add_child(root_control)
	var proximity := CropPlacementEffects.new()
	proximity.ui = self
	root_control.add_child(proximity)
	for data: BuildingData in catalog.buildings:
		var path := "res://Assets/Previews/%s.png" % data.building_type
		if ResourceLoader.exists(path):
			building_previews[data.building_type] = load(path)
	make_hud()
	make_sheet()
	inspector = preload("res://Scripts/UI/cell_inspector.gd").new()
	inspector.ui = self
	root_control.add_child(inspector)
	selection_actions = BuildingActions.new()
	selection_actions.ui = self
	root_control.add_child(selection_actions)
	trade_screen = TradeScreen.new()
	trade_screen.ui = self
	overlay.add_child(trade_screen)
	get_viewport().size_changed.connect(resize)
	inventory.money_changed.connect(func(_amount: int): refresh())
	inventory.resource_changed.connect(func(_id: String, _amount: int): refresh())
	resize()
	# Hidden shop/legacy market cards do not need periodic rebuilding during play.
	if (overlay.visible and sheet.visible) or map_inventory.visible:
		refresh()
	else:
		money.text = "$%s" % inventory.money
	sync_placement()
	var save := get_parent().get_node("SaveManager")
	if save.authoritative and save.world_kind == "your_town":
		gameplay_settings = InGameSettings.new()
		gameplay_settings.game_world = get_parent()
		add_child(gameplay_settings)
		opening_guide = preload("res://Scripts/UI/solo_opening_guide.gd").new()
		opening_guide.ui = self
		root_control.add_child(opening_guide)
		var presentation := preload("res://Scripts/UI/solo_presentation.gd").new()
		presentation.ui = self
		add_child(presentation)

func make_hud() -> void:
	village_hud.make_hud()

func make_sheet() -> void:
	village_menu.make_sheet()

func card(title: String, detail: String, icon_texture: Texture2D, large_preview: bool = false) -> VBoxContainer:
	return village_menu.card(title, detail, icon_texture, large_preview)

func open_menu(next_mode: String) -> void:
	var player := get_parent().get_node_or_null("TownPlayer")
	if player != null and is_instance_valid(player.inventory_view): player.inventory_view.panel.hide()
	if selection_actions != null: selection_actions.close_recipes()
	if trade_screen != null: trade_screen.close()
	village_menu.open_menu(next_mode)
	if next_mode == "market": trade_screen.open()
	if player != null: player.apply_mouse_mode()

func buy_building(data: BuildingData) -> void:
	if inventory.money < data.build_cost or not inventory.has_resources(data.resource_costs):
		return
	last_selected_id = data.building_type
	placement.select_building(data)
	overlay.hide()
	sync_placement()

func order_supply(item: ItemData, requested: int) -> bool:
	var sent: bool = get_parent().get_node("TradeBoat").order(item, requested)
	refresh()
	return sent

func item_source(id: String) -> String:
	if catalog.item_for(id).buy_price > 0: return "Order by river boat · $%s each to buy" % catalog.item_for(id).buy_price
	var sources: Array[String] = []
	for data: BuildingData in catalog.buildings:
		if data is CropData and data.produced_item.item_id == id: return "Farmer delivers from " + data.display_name
		if data.recipe_output == id: sources.append(data.display_name)
		for recipe: RecipeData in data.recipes:
			if recipe.outputs.has(id) and not sources.has(data.display_name): sources.append(data.display_name)
	if not sources.is_empty(): return "Made at " + ", ".join(sources)
	if id in ["milk", "goat_milk"]: return "Dairy keeper delivers to Storehouse"
	if id == "wood": return "Woodcutter delivers to Woodshed"
	if id == "fish": return "Fisherman delivers pond fish to Storehouse"
	return "Delivered produce"

func category_for(data: BuildingData) -> String:
	return data.menu_category

func sell_produce(item: ItemData, requested: int) -> bool:
	var sent: bool = get_parent().get_node("TradeBoat").dispatch(item, requested, trade_offer)
	refresh()
	return sent

func view_boat() -> void:
	var boat: TradeBoat = get_parent().get_node("TradeBoat")
	var pivot: Node3D = get_parent().get_node("CameraPivot")
	pivot.global_position = boat.home_position + Vector3(-3, 0, 0)
	pivot.camera.size = 25
	overlay.hide()

func confirm_placement() -> void:
	if placement.removal_mode: placement.confirm_removals()
	else:
		if MobileRuntime.enabled() and placement.placement_mode_active and placement.session_buildings.is_empty():
			if placement.touch_preview == Vector2.INF:
				notify("Touch the land to move the preview first.")
				return
			placement.update_preview(placement.touch_preview)
			placement.place_building()
			if placement.session_buildings.is_empty() and not placement.transform_actions.staged:
				return
		placement.finish_placement()
	sync_placement()

func cancel_placement() -> void:
	if placement.removal_mode: placement.cancel_removals()
	else: placement.cancel_placement_session()
	sync_placement()

func sell_selected_building() -> void:
	var item: Building = placement.inspected_building
	if not is_instance_valid(item) or not item.placement_confirmed: return
	var problem: String = placement.removal_problem(item)
	if not problem.is_empty():
		notify(problem)
		return
	placement.cancel_removals()
	placement.removal_mode = true
	placement.current_grid_position = item.grid_position
	placement.mouse_is_on_ground = true
	placement.stage_removal()
	sync_placement()
	inspector.refresh()

func toggle_removal() -> void:
	if placement.removal_mode: placement.cancel_removals()
	else:
		if placement.placement_mode_active: placement.cancel_placement_session()
		placement.clear_selection()
		placement.removal_mode = true
		notification_remaining = 0
	sync_placement()

func sync_placement() -> void:
	village_hud.sync_placement()
	if selection_actions != null: selection_actions.refresh()

func refresh() -> void:
	money.text = "$%s" % inventory.money
	for item: ItemData in catalog.produce:
		var amount: int = inventory.get_resource_amount(item.item_id)
		resource_labels[item.item_id].text = str(amount)
		if produce_cards.has(item.item_id):
			var nodes: Dictionary = produce_cards[item.item_id]
			var price: int = get_parent().get_node("TradeBoat").quoted_price(item, trade_offer)
			nodes["label"].text = "%s available · $%s total" % [amount, amount * price]
			nodes["quote"].text = "Sell $%s each · %s" % [price, item_source(item.item_id)]
			nodes["quantity"].max_value = get_parent().get_node("TradeBoat").capacity() if item.buy_price > 0 else maxi(1, mini(get_parent().get_node("TradeBoat").capacity(), amount))
			nodes["sell"].disabled = amount < int(nodes["quantity"].value) or get_parent().get_node("TradeBoat").state != "IDLE"
			nodes["all"].text = "Load %s" % get_parent().get_node("TradeBoat").capacity()
			nodes["all"].disabled = amount <= 0 or get_parent().get_node("TradeBoat").state != "IDLE"
			if is_instance_valid(nodes.get("order")):
				var total: int = int(nodes["quantity"].value) * item.buy_price
				nodes["order"].text = "Order %s · $%s" % [int(nodes["quantity"].value), total]
				nodes["order"].disabled = inventory.money < total or get_parent().get_node("TradeBoat").state != "IDLE" or not placement.session_buildings.is_empty()
	var inventory_text := "Money $%s · Wood %s" % [inventory.money, inventory.get_resource_amount("wood")]
	inventory_text += "\n" + inventory.storage_summary()
	inventory_text += " · Rope %s" % inventory.get_resource_amount("rope")
	if mode == "market":
		inventory_text = "Boat holds %s · Trip %ss · Hull %s%%" % [get_parent().get_node("TradeBoat").capacity(), int(get_parent().get_node("TradeBoat").round_trip_seconds()), get_parent().get_node("TradeBoat").hull_condition]
	inventory_summary.text = inventory_text
	trip_status.text = get_parent().get_node("TradeBoat").status_text()
	if mode == "market" and trade_offer == "demand" and market_category != "Imported supplies":
		var wanted: ItemData = catalog.item_for(get_parent().get_node("TradeBoat").demand_item())
		trip_status.text += " · Demand: " + wanted.display_name + " (+50%). Other goods −20%. Quotes lock on dispatch."
	for data: BuildingData in purchase_buttons:
		var enough_money: bool = inventory.money >= data.build_cost
		var enough_resources: bool = inventory.has_resources(data.resource_costs)
		purchase_buttons[data].disabled = not enough_money or not enough_resources
		var missing := ""
		for id: Variant in data.resource_costs:
			if inventory.get_resource_amount(str(id)) < int(data.resource_costs[id]):
				missing = str(id).replace("_", " ")
				break
		purchase_buttons[data].text = "Place" if enough_money and enough_resources else "Need " + missing if not enough_resources else "Need money"
		purchase_buttons[data].clip_text = false
		purchase_buttons[data].custom_minimum_size.x = 116

func _process(delta: float) -> void:
	notification_remaining = maxf(0.0, notification_remaining - delta)
	pulse += delta
	if pulse < 0.25:
		return
	pulse = 0.0
	var count := 0
	var active := 0
	var carrying := 0
	for worker: Node in get_tree().get_nodes_in_group("farmers"):
		if worker.get_parent() != get_parent(): continue
		if not worker.is_queued_for_deletion():
			count += 1
			if worker.state != "RESTING":
				active += 1
			if not worker.cargo.is_empty():
				carrying += 1
	workers.text = "%s workers · %s busy · %s carrying" % [count, active, carrying]
	refresh()
	sync_placement()
	# Settle autowrapped container minima after their first layout pass.
	resize()

func resize() -> void:
	village_layout.resize()
	if is_instance_valid(trade_screen) and trade_screen.is_visible_in_tree(): trade_screen.refresh()

func cost_text(data: BuildingData) -> String:
	var text := "$%s" % data.build_cost
	for id: Variant in data.resource_costs:
		text += " + %s %s" % [int(data.resource_costs[id]), str(id)]
	return text

func notify(message: String) -> void:
	notification_text = message
	notification_remaining = 4.0
	sync_placement()

func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_ESCAPE and overlay.visible:
		overlay.hide()
		get_viewport().set_input_as_handled()
