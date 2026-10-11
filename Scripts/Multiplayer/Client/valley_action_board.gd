extends RefCounted
class_name ValleyActionBoard

# Focused implementation; the scene node retains the public API and state.
var ctx: ValleyClientUI

func _init(context: ValleyClientUI) -> void:
	ctx = context

func open_actions() -> void:
	if ctx.world == null: return
	for child: Node in ctx.actions_body.get_children(): child.free()
	var helper: Node = ctx.world.get_node("UI")
	ctx.actions_body.add_child(helper.button("Close · Return to village", func(): ctx.actions_panel.hide()))
	var valley: Dictionary = ctx.network.latest.get("world", {}).get("valley", {})
	var goods: Dictionary = valley.get("goods", {})
	var lines: Array[String] = ["SHARED VAULT · $" + str(valley.get("vault_money", 0))]
	lines.append(ctx.world.get_node("Inventory").storage_summary())
	for id: String in goods:
		if int(goods[id]) > 0: lines.append("%s %s" % [goods[id], id.replace("_", " ")])
	var stock: Label = helper.label(String.chr(10).join(lines), 15)
	stock.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	ctx.actions_body.add_child(stock)
	var catalog: GameCatalog = ctx.world.get_node("BuildingPlacement").catalog
	var choice := OptionButton.new()
	choice.fit_to_longest_item = false
	choice.custom_minimum_size.x = 260
	for item: BuildingData in catalog.buildings:
		choice.add_item("%s · $%s + $60 labor" % [item.display_name, item.build_cost])
		choice.set_item_metadata(choice.item_count - 1, item.building_type)
	ctx.actions_body.add_child(helper.label("BUILD ON SELECTED LAND · tap clear land first", 14))
	ctx.actions_body.add_child(choice)
	var material: Label = helper.label("", 14)
	material.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	ctx.actions_body.add_child(material)
	var update_cost := func(index: int):
		var data := catalog.building_for(str(choice.get_item_metadata(index)))
		var parts: Array[String] = []
		for id: String in data.resource_costs: parts.append(str(data.resource_costs[id]) + " " + id.replace("_", " "))
		material.text = "Materials: " + (", ".join(parts) if not parts.is_empty() else "none") + " · Builder labor $60"
	choice.item_selected.connect(update_cost)
	update_cost.call(0)
	ctx.actions_body.add_child(helper.button("Accept quote · Build here", func():
		ctx.request_id += 1
		ctx.network.build.rpc_id(1, str(choice.get_item_metadata(choice.selected)), ctx.selected_cell, ctx.request_id)
		ctx.actions_panel.hide()))
	ctx.actions_body.add_child(helper.label("PROJECTS · Shared materials plus quoted labor", 14))
	for id: String in ["dock"]:
		var offer: Dictionary = ctx.world.get_node("SoloServices").quote(id)
		var caption := "Accept quote · " + id.capitalize()
		var cost: Label = helper.label("$%s project + $%s labor · %s wood · %s rope" % [offer.money, 25 if id == "repair" else 60, offer.resources.get("wood", 0), offer.resources.get("rope", 0)], 14)
		cost.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		ctx.actions_body.add_child(cost)
		var button: Button = helper.button(caption, func():
			ctx.request_id += 1
			ctx.network.commission.rpc_id(1, id, ctx.request_id)
			ctx.actions_panel.hide())
		button.add_theme_font_size_override("font_size", 12)
		ctx.actions_body.add_child(button)
	var boat: TradeBoat = ctx.world.get_node("TradeBoat")
	ctx.actions_body.add_child(helper.label("RIVER MARKET · Wanted: " + boat.demand_item().replace("_", " ") + " (+50%)", 14))
	var item_choice := OptionButton.new()
	item_choice.fit_to_longest_item = false
	item_choice.custom_minimum_size.x = 260
	for item: ItemData in catalog.produce:
		item_choice.add_item(item.display_name)
		item_choice.set_item_metadata(item_choice.item_count - 1, item.item_id)
	ctx.actions_body.add_child(item_choice)
	var amount := SpinBox.new()
	amount.min_value = 1
	amount.max_value = boat.capacity()
	amount.value = 1
	ctx.actions_body.add_child(amount)
	var offer_choice := OptionButton.new()
	offer_choice.fit_to_longest_item = false
	offer_choice.custom_minimum_size.x = 260
	offer_choice.add_item("Steady wholesale · normal price")
	offer_choice.add_item("Demand buyer · wanted +50%, others −20%")
	ctx.actions_body.add_child(offer_choice)
	var quote: Label = helper.label("", 14)
	quote.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	ctx.actions_body.add_child(quote)
	var update_quote := func(_value: Variant = null):
		var item := catalog.item_for(str(item_choice.get_item_metadata(item_choice.selected)))
		quote.text = "Sell: $%s to vault · Import: $%s from vault%s · $25 service pay after return." % [boat.quoted_price(item, "demand" if offer_choice.selected == 1 else "wholesale") * int(amount.value), item.buy_price * int(amount.value), " (unavailable)" if item.buy_price <= 0 else ""]
	item_choice.item_selected.connect(update_quote)
	offer_choice.item_selected.connect(update_quote)
	amount.value_changed.connect(update_quote)
	update_quote.call()
	for buying: bool in [false, true]:
		ctx.actions_body.add_child(helper.button("Accept quote · Import supplies" if buying else "Accept quote · Sell vault goods", func():
			ctx.request_id += 1
			ctx.network.trade.rpc_id(1, str(item_choice.get_item_metadata(item_choice.selected)), int(amount.value), "demand" if offer_choice.selected == 1 else "wholesale", buying, ctx.request_id)
			ctx.actions_panel.hide()))
	var own_identity: String = ctx.network.latest.get("players", {}).get(str(ctx.network.multiplayer.get_unique_id()), {}).get("identity", "")
	if valley.get("owner", "") == own_identity or bool(valley.get("local_testing", false)):
		ctx.actions_body.add_child(helper.button("Creator only · Remove selected building", func():
			ctx.ask_demolition.call_deferred(ctx.selected_cell)))
	ctx.actions_body.add_child(helper.label("PERSONAL ACCOUNTS · separate from shared vault", 14))
	for identity: String in valley.get("accounts", {}):
		var person: Dictionary = valley.accounts[identity]
		ctx.actions_body.add_child(helper.label("%s · Earnings $%s" % [person.name, person.money], 14))
	var personal: Dictionary = valley.get("accounts", {}).get(own_identity, {})
	var personal_role: String = personal.get("role", "")
	if personal_role in ValleyEconomy.ROLES:
		ctx.actions_body.add_child(helper.label("PERSONAL UPGRADES · paid only from your earnings", 14))
		for option: String in (["boat", "boots", "repair"] if personal_role == "trader" else ["tools", "boots"]):
			var level: int = personal.get("upgrades", {}).get(personal_role + ":tools" if option == "tools" else option, 0)
			if (option != "boat" and option != "repair" and level >= 1) or (option == "boat" and level >= 2): continue
			var price := 200 * (level + 1)
			if option == "repair": price = 50 + 3 * catalog.item_for("wood").sell_price
			var caption := "Boat equipment level %s · $%s personal · Faster sailing" % [level + 1, price] if option == "boat" else "Boat repair · $%s personal (includes 3 vault wood)" % price if option == "repair" else "%s · $%s personal · 25%% %s" % [option.capitalize(), price, "faster work" if option == "tools" else "faster walking"]
			var upgrade: Button = helper.button(caption, func():
				ctx.request_id += 1
				ctx.network.personal_upgrade.rpc_id(1, option, ctx.request_id)
				ctx.actions_panel.hide())
			upgrade.add_theme_font_size_override("font_size", 12)
			ctx.actions_body.add_child(upgrade)
		var note: Label = helper.label("Every trip carries up to 20 of one good. Personal repair buys timber from village stock; its material value returns to the shared bank.", 14)
		note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		ctx.actions_body.add_child(note)
	ctx.actions_body.add_child(helper.label("RECENT LABOR PAYMENTS", 14))
	for payment: Dictionary in valley.get("ledger", []):
		var entry: Label = helper.label("%s · %s · $%s" % [payment.name, payment.task, payment.amount], 13)
		entry.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		ctx.actions_body.add_child(entry)
	ctx.actions_body.add_child(helper.label("WORKSHOP RECIPES · shared production", 14))
	var seen: Dictionary = {}
	for building: Building in ctx.world.get_node("GridManager").occupied_positions.values():
		if not building is ProductionBuilding or seen.has(building.get_instance_id()): continue
		seen[building.get_instance_id()] = true
		ctx.actions_body.add_child(helper.label(building.building_data.display_name, 14))
		for recipe: RecipeData in building.building_data.recipes:
			var cell := building.grid_position
			var recipe_id := recipe.recipe_id
			ctx.actions_body.add_child(helper.button(recipe_id.replace("_", " ").capitalize(), func():
				ctx.request_id += 1
				ctx.network.recipe.rpc_id(1, cell, recipe_id, ctx.request_id)
				ctx.actions_panel.hide()))
	ctx.actions_body.add_child(helper.label("ROLE MISSIONS & SHARED NOTES", 14))
	var own: Dictionary = ctx.network.latest.get("players", {}).get(str(ctx.network.multiplayer.get_unique_id()), {})
	var account: Dictionary = valley.get("accounts", {}).get(own.get("identity", ""), {})
	var missions: Dictionary = account.get("missions", {})
	var mission_text := "Farmer: 3 home deliveries · equipment or pond irrigation.\nWoodcutter: 3 timber jobs · equipment or renewable groves.\nDairy: 3 milk deliveries · equipment and feed production.\nFisherman: 3 catches delivered · gear and River Kitchen.\nBuilder: 3 completed structures/projects · improve the shared dock.\nTrader: 3 completed services · cargo expansion or hull maintenance."
	var mission_label: Label = helper.label(mission_text + "\nCompleted role jobs: " + str(missions), 14)
	mission_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	ctx.actions_body.add_child(mission_label)
	var mystery: Dictionary = valley.get("mystery", {})
	ctx.actions_body.add_child(helper.label("The lost ferry landing · %s/6 clues" % mystery.get("clues", {}).size(), 16))
	for role: String in ValleyEconomy.ROLES:
		if mystery.get("clues", {}).has(role):
			var clue: Label = helper.label("✓ " + ValleyEconomy.CLUES[role], 14)
			clue.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			ctx.actions_body.add_child(clue)
		else:
			ctx.actions_body.add_child(helper.button("Ask village " + role.capitalize() + " for a missing clue", func():
				ctx.network.investigate.rpc_id(1, role)
				ctx.actions_panel.hide()))
	if bool(mystery.get("solved", false)):
		var reveal: Label = helper.label("Discovery complete · The clues reveal the lost ferry landing. All six professions contributed; village experts covered missing friends.", 15)
		reveal.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		ctx.actions_body.add_child(reveal)
	if bool(valley.get("local_testing", false)):
		ctx.actions_body.add_child(helper.button("Sandbox only · Add test funds & goods", func():
			ctx.network.test_supplies.rpc_id(1)
			ctx.actions_panel.hide()))
		var test_note: Label = helper.label("Adds test funds and supplies to this isolated sandbox so you can try upgrades immediately. Normal online valleys cannot use this option.", 14)
		ctx.actions_body.add_child(test_note)
	for child: Node in ctx.actions_body.get_children():
		if child is OptionButton:
			child.clip_text = true
			child.fit_to_longest_item = false
		if child is Label:
			child.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			child.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	ctx.actions_panel.show()
	ctx.layout()
	ctx.settle_actions_layout()
	ctx.get_viewport().gui_release_focus()

func ask_demolition(cell: Vector2i) -> void:
	if ctx.world == null: return
	var building := ctx.world.get_node("GridManager").get_building(cell) as Building
	if not is_instance_valid(building):
		ctx.status.text = "Select a building in the village first."
		return
	var helper: Node = ctx.world.get_node("UI")
	for child: Node in ctx.actions_body.get_children(): child.free()
	var title: Label = helper.label("Remove " + building.building_data.display_name + "?", 20)
	title.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	ctx.actions_body.add_child(title)
	var note: Label = helper.label("Nothing changes until you confirm. Half the building's money and materials return to the village vault. Cancel keeps the building.", 15)
	note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	ctx.actions_body.add_child(note)
	ctx.actions_body.add_child(helper.button("Confirm removal", func():
		ctx.request_id += 1
		ctx.network.demolish.rpc_id(1, cell, ctx.request_id)
		ctx.actions_panel.hide()))
	ctx.actions_body.add_child(helper.button("Cancel · Keep building", func(): ctx.open_actions.call_deferred()))
	ctx.settle_actions_layout()

