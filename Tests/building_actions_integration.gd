extends "res://Tests/delivery_integration.gd"
func run() -> void:
 root.size = Vector2i(1280, 800)
 main = load("res://Scenes/Game/main.tscn").instantiate()
 main.get_node("SaveManager").save_path = "user://harvest-actions-test.json"
 DirAccess.remove_absolute(ProjectSettings.globalize_path(main.get_node("SaveManager").save_path))
 root.add_child(main)
 await process_frame
 save = main.get_node("SaveManager")
 placement = main.get_node("BuildingPlacement")
 work = main.get_node("FarmWork")
 inventory = main.get_node("Inventory")
 ui = main.get_node("UI")
 freeze()
 var mill := add("mill", Vector2i(16, 16)) as ProductionBuilding
 mill.enabled = false
 placement.inspected_building = mill
 placement.inspected_cell = mill.grid_position
 placement.has_inspection = true
 ui.inspector.refresh()
 check(ui.selection_actions.bar.visible and not ui.selection_actions.craft_button.disabled, "selected workshop shows working action bar")
 ui.selection_actions.craft_button.pressed.emit()
 await process_frame
 check(ui.selection_actions.recipe_panel.visible and ui.selection_actions.recipes_row.get_child_count() > 0 and not ui.sheet.visible, "Craft opens horizontal recipe cards")
 var card: Node = ui.selection_actions.recipes_row.get_child(0)
 var body: Node = card.get_child(0)
 var make: Button = body.get_child(body.get_child_count() - 1)
 make.pressed.emit()
 check(mill.enabled, "Make enables repeating selected recipe")
 ui.selection_actions.close_recipes()
 inventory.resources = {"wheat": 6, "wood": 15}
 ui.market_category = "Produce"
 ui.open_menu("market")
 ui.trade_screen.selected = placement.catalog.item_for("wheat")
 ui.trade_screen.refresh()
 check(ui.trade_screen.visible and ui.trade_screen.amount == 6, "trade offers remaining six goods")
 var boat: TradeBoat = main.get_node("TradeBoat")
 check(ui.trade_screen.profit.text == "$%s" % (boat.quoted_price(ui.trade_screen.selected, ui.trade_offer) * 6), "six goods use exact per-unit sale price")
 inventory.resources["wheat"] = 20
 ui.trade_screen.refresh()
 check(ui.trade_screen.amount == 10 and boat.capacity() == 10, "trade and actual boat cap at ten")
 root.size = Vector2i(390, 844)
 await process_frame
 ui.trade_screen.refresh()
 await process_frame
 check(ui.trade_screen.size.x <= 390 and ui.trade_screen.sell.get_global_rect().end.y <= 844, "phone trade screen keeps sale button inside viewport")
 ui.trade_screen.close()
 ui.selection_actions.open_recipes(mill)
 await process_frame
 check(ui.selection_actions.recipe_panel.size.x <= 390, "phone recipe panel fits screen width")
 ui.selection_actions.close_recipes()
 ui.market_category = "Imported supplies"
 ui.open_menu("market")
 check(ui.trade_screen.visible and not ui.sheet.visible, "old imported-supplies route now opens Trade Depot")
 check(ui.trade_screen.get_child(0).get_child(0).get_child_count() == 2, "Trade Depot header contains only title and close button")
 ui.trade_screen.selected = placement.catalog.item_for("spices")
 ui.trade_screen.refresh()
 check(ui.trade_screen.sell.text == "Order 1 spice" and not ui.trade_screen.sell.disabled, "spices remain orderable directly in Trade Depot")
 ui.trade_screen.sell.pressed.emit()
 check(boat.state != "IDLE" and boat.trade_mode == "buy" and boat.quantity == 1, "spice card starts one normal boat import without old menu")
 main.queue_free()
 await process_frame
 print("BUILDING ACTIONS RESULT: ", failures, " failures")
 quit(1 if failures else 0)
