extends Control
class_name BuildingActions

var ui: VillageUI
var bar: PanelContainer
var portrait: Button
var craft_button: Button
var rotate_button: Button
var remove_button: Button
var relocate_button: Button
var recipe_panel: PanelContainer
var recipe_status: Label
var recipe_scroll: ScrollContainer
var recipes_row: HBoxContainer
var factory: ProductionBuilding
var pulse := 0.0

func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	bar = PanelContainer.new()
	bar.add_theme_stylebox_override("panel", ui.style(Color("e5eee5"), 20, Color("77b4c6")))
	add_child(bar)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 8)
	bar.add_child(row)
	portrait = ui.button("", func():
		var item: Building = ui.placement.inspected_building
		if item is FarmerHome and is_instance_valid(item.worker): ui.notify(item.worker.status.text)
		elif item is ProductionBuilding: ui.notify(item.production_status()))
	portrait.custom_minimum_size = Vector2(52, 70)
	portrait.expand_icon = true
	portrait.icon = load("res://Assets/Portraits/farmer.svg")
	row.add_child(portrait)
	craft_button = action(row, "Craft", "res://Assets/Icons/build.svg", func(): open_recipes(ui.placement.inspected_building))
	rotate_button = action(row, "Rotate", "res://Assets/Icons/rotate.svg", func(): ui.placement.transform_actions.rotate(ui.placement.inspected_building); ui.inspector.refresh(); refresh())
	remove_button = action(row, "Remove", "res://Assets/Icons/remove.svg", ui.sell_selected_building)
	relocate_button = action(row, "Relocate", "res://Assets/Icons/relocate.svg", func(): ui.placement.transform_actions.begin(ui.placement.inspected_building); ui.sync_placement())
	make_recipe_panel()
	refresh()

func blue_button(button: Button) -> void:
	for state: String in ["normal", "hover", "pressed"]:
		button.add_theme_stylebox_override(state, ui.style(Color("498fe4") if state == "normal" else Color("3578c7"), 14))
		button.add_theme_color_override("font_" + ("color" if state == "normal" else state + "_color"), Color.WHITE)

func action(row: Control, caption: String, icon: String, callback: Callable) -> Button:
	var button := ui.button("", callback)
	button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	button.custom_minimum_size = Vector2(58, 70)
	for state: String in ["normal", "hover", "pressed", "disabled", "focus"]:
		var box: StyleBox = button.get_theme_stylebox(state).duplicate()
		box.content_margin_left = 5
		box.content_margin_right = 5
		button.add_theme_stylebox_override(state, box)
	var body := VBoxContainer.new()
	body.name = "ActionBody"
	body.mouse_filter = Control.MOUSE_FILTER_IGNORE
	body.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	body.alignment = BoxContainer.ALIGNMENT_CENTER
	button.add_child(body)
	var picture := TextureRect.new()
	picture.texture = load(icon) if ResourceLoader.exists(icon) else load("res://Assets/Icons/build.svg")
	picture.custom_minimum_size = Vector2(28, 28)
	picture.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	picture.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	picture.mouse_filter = Control.MOUSE_FILTER_IGNORE
	body.add_child(picture)
	var label := ui.label(caption, 12)
	label.name = "Caption"
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	body.add_child(label)
	row.add_child(button)
	return button

func worker_role(item: Building) -> String:
	if not item.building_data.worker_role.is_empty(): return item.building_data.worker_role
	if item is MilkCow: return "dairy"
	if item is WoodTree: return "woodcutter"
	if item is FishingPond: return "fisherman"
	return "farmer"

func refresh() -> void:
	var size := get_viewport().get_visible_rect().size
	bar.position = Vector2((size.x - minf(620, size.x - 32)) / 2, size.y - 116)
	bar.size = Vector2(minf(620, size.x - 32), 96)
	var item: Building = ui.placement.inspected_building
	bar.visible = is_instance_valid(item) and not item.is_queued_for_deletion() and ui.placement.has_inspection and not ui.overlay.visible and not ui.placement.placement_mode_active and not ui.placement.removal_mode
	ui.normal_actions.visible = not ui.overlay.visible and not bar.visible and not ui.placement.placement_mode_active and not ui.placement.removal_mode
	if not bar.visible: return
	portrait.icon = load("res://Assets/Portraits/" + worker_role(item) + ".svg")
	portrait.tooltip_text = "Worker · " + worker_role(item).capitalize()
	craft_button.disabled = not item is ProductionBuilding or not item.is_operational()
	rotate_button.disabled = not ui.placement.transform_actions.busy_problem(item).is_empty()
	relocate_button.disabled = rotate_button.disabled or ui.inventory.money < ui.placement.transform_actions.fee(item)
	relocate_button.tooltip_text = "Relocate · $%s · Choose destination, Confirm or Cancel" % ui.placement.transform_actions.fee(item)
	remove_button.get_node("ActionBody/Caption").text = "Remove\n+$%s" % int(item.building_data.build_cost / 2)
	relocate_button.get_node("ActionBody/Caption").text = "Relocate\n$%s" % ui.placement.transform_actions.fee(item)
	remove_button.tooltip_text = "Remove · Refund $%s · Confirmation required" % int(item.building_data.build_cost / 2)

func make_recipe_panel() -> void:
	recipe_panel = PanelContainer.new()
	recipe_panel.add_theme_stylebox_override("panel", ui.style(Color("8bcede"), 24, Color("427e9e")))
	ui.overlay.add_child(recipe_panel)
	var body := VBoxContainer.new()
	body.add_theme_constant_override("separation", 10)
	recipe_panel.add_child(body)
	var header := HBoxContainer.new()
	body.add_child(header)
	var title := ui.label("Craft", 28, Color("244777"))
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	header.add_child(title)
	header.add_child(ui.button("Pause / Resume", func(): if is_instance_valid(factory): factory.set_enabled(not factory.enabled)))
	header.add_child(ui.button("×", close_recipes))
	recipe_status = ui.label("", 14)
	recipe_status.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	body.add_child(recipe_status)
	recipe_scroll = ScrollContainer.new()
	recipe_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	recipe_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_SHOW_ALWAYS
	recipe_scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_AUTO
	body.add_child(recipe_scroll)
	recipes_row = HBoxContainer.new()
	recipes_row.add_theme_constant_override("separation", 18)
	recipe_scroll.add_child(recipes_row)
	recipe_panel.hide()

func open_recipes(item: Building) -> void:
	if not item is ProductionBuilding: return
	factory = item
	ui.sheet.hide()
	if is_instance_valid(ui.gameplay_settings): ui.gameplay_settings.gear.hide()
	for child: Node in recipes_row.get_children(): recipes_row.remove_child(child); child.queue_free()
	var recipes: Array[Dictionary] = []
	for recipe: RecipeData in factory.building_data.recipes: recipes.append({"id": recipe.recipe_id, "inputs": recipe.inputs, "outputs": recipe.outputs, "duration": recipe.duration, "alternatives": recipe.input_alternatives})
	if recipes.is_empty(): recipes.append(factory.active_recipe())
	for recipe: Dictionary in recipes:
		var card := PanelContainer.new()
		var windmill := factory.get_building_type() == "mill"
		card.custom_minimum_size = Vector2(clampf((get_viewport().get_visible_rect().size.x - 96) / 3, 300, 390) if windmill else 300, 430)
		card.add_theme_stylebox_override("panel", ui.style(Color.WHITE if windmill else Color("edf4e9"), 22, Color("548da3")))
		recipes_row.add_child(card)
		var body := VBoxContainer.new()
		body.add_theme_constant_override("separation", 14)
		card.add_child(body)
		var item_id: String = str(recipe.outputs.keys()[0])
		var product := ui.catalog.item_for(item_id)
		var title := ui.label(product.display_name if product != null else item_id.capitalize(), 25, Color("b56d42"))
		title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		title.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		if windmill:
			var header := PanelContainer.new()
			header.add_theme_stylebox_override("panel", ui.style(Color("f1e375"), 14))
			title.add_theme_color_override("font_color", Color("c96a42"))
			header.add_child(title)
			body.add_child(header)
		else: body.add_child(title)
		var preview := TextureRect.new()
		preview.texture = product.icon if product != null else null
		preview.custom_minimum_size = Vector2(0, 120)
		preview.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		preview.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		body.add_child(preview)
		var time := ui.label("◷ " + ("%s secs" % int(recipe.duration) if windmill else BuildingEffects.timer(float(recipe.duration))), 21, Color("2695b3"))
		time.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		body.add_child(time)
		var ingredient_panel := PanelContainer.new()
		ingredient_panel.add_theme_stylebox_override("panel", ui.style(Color("c9eef0"), 18))
		body.add_child(ingredient_panel)
		var ingredients := VBoxContainer.new()
		ingredients.add_theme_constant_override("separation", 10)
		ingredient_panel.add_child(ingredients)
		for id: String in recipe.inputs:
			var row := HBoxContainer.new()
			ingredients.add_child(row)
			var source := ui.catalog.item_for(id)
			var picture := TextureRect.new()
			picture.texture = source.icon if source != null else null
			picture.custom_minimum_size = Vector2(30, 30)
			picture.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
			picture.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
			row.add_child(picture)
			var amount := ui.label("%s %s" % [recipe.inputs[id], source.display_name if source != null else id], 22 if windmill else 18)
			if recipe.get("alternatives", {}).has(id):
				amount.text = "%s Cotton Yarn or Wool Yarn" % recipe.inputs[id]
			amount.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			amount.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			row.add_child(amount)
		var note := ui.label("Produces " + factory.goods_text(recipe.outputs), 14)
		note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		body.add_child(note)
		var make := ui.button("Make", func(): factory.start_recipe(str(recipe.id)); recipe_status.text = factory.production_status(), true)
		blue_button(make)
		make.disabled = not ui.save_manager.authoritative
		body.add_child(make)
	ui.overlay.show()
	recipe_panel.show()
	ui.inspector.refresh()
	ui.inspector.glass.hide()
	resize_recipe()
	recipe_status.text = factory.production_status()
	refresh()

func resize_recipe() -> void:
	var size := get_viewport().get_visible_rect().size
	recipe_panel.position = Vector2(16, 72)
	recipe_panel.size = Vector2(size.x - 32, size.y - 96)

func close_recipes() -> void:
	recipe_panel.hide()
	ui.overlay.hide()
	ui.sheet.show()
	if is_instance_valid(ui.gameplay_settings): ui.gameplay_settings.gear.show()
	refresh()

func _process(delta: float) -> void:
	pulse += delta
	if pulse < 0.2: return
	pulse = 0
	refresh()
	if recipe_panel.is_visible_in_tree():
		resize_recipe()
		if is_instance_valid(factory) and factory.is_inside_tree() and not factory.is_queued_for_deletion():
			recipe_status.text = factory.production_status()
		else:
			close_recipes()
