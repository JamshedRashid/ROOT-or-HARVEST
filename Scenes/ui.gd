extends CanvasLayer

@onready var building_placement: Node = $"../BuildingPlacement"
@onready var inventory: Node = $"../Inventory"
@onready var money_label: Label = $BuildMenu/MenuLayout/MoneyLabel
@onready var crop_button: Button = $BuildMenu/MenuLayout/Buttons/CropButton
@onready var pond_button: Button = $BuildMenu/MenuLayout/Buttons/PondButton
@onready var large_building_button: Button = $BuildMenu/MenuLayout/Buttons/LargeBuildingButton
@onready var road_button: Button = $BuildMenu/MenuLayout/Buttons/RoadButton
@onready var sell_menu: PanelContainer = $SellMenu
@onready var wheat_amount_label: Label = $SellMenu/MenuLayout/WheatAmountLabel
@onready var quantity_label: Label = $SellMenu/MenuLayout/QuantityRow/QuantityLabel
@onready var save_manager: Node = $"../SaveManager"
@onready var coin_amount_label: Label = $CoinDisplay/CoinRow/CoinAmountLabel
@onready var cow_button: Button = $BuildMenu/MenuLayout/Buttons/CowButton


const WHEAT_SELL_PRICE: int = 10
var selected_sell_quantity: int = 1

func _on_crop_button_pressed() -> void:
	building_placement.select_crop()
	update_selected_button("crop")
	$BuildMenu.hide()
	$PlacementControls.show()
	
func _on_pond_button_pressed() -> void:
	building_placement.select_pond()
	update_selected_button("pond")
	$BuildMenu.hide()
	$PlacementControls.show()
	
func _on_large_building_button_pressed() -> void:
	building_placement.select_large_building()
	update_selected_button("large_building")
	$BuildMenu.hide()
	$PlacementControls.show()

func _on_road_button_pressed() -> void:
	building_placement.select_mud_road()
	update_selected_button("mud_road")
	$BuildMenu.hide()
	$PlacementControls.show()

func _on_cow_button_pressed() -> void:
	building_placement.select_cow()
	update_selected_button("cow")
	$BuildMenu.hide()
	$PlacementControls.show()
			
func _ready() -> void:
	inventory.money_changed.connect(_on_money_changed)
	_on_money_changed(inventory.money)
	
	inventory.resource_changed.connect(_on_resource_changed)
	_on_resource_changed(
		"wheat",
		inventory.get_resource_amount("wheat")
	)

	update_selected_button("crop")
	$BuildMenu.hide()
	$PlacementControls.hide()
	$SellMenu.hide()
	update_quantity_label()

func _on_money_changed(new_amount: int) -> void:
	money_label.text = "Money: $" + str(new_amount)
	coin_amount_label.text = str(new_amount)

func update_selected_button(selected_type: String) -> void:
	crop_button.button_pressed = selected_type == "crop"
	pond_button.button_pressed = selected_type == "pond"
	large_building_button.button_pressed = selected_type == "large_building"
	road_button.button_pressed = selected_type == "mud_road"
	cow_button.button_pressed = selected_type == "cow"
	
func _on_shop_button_pressed() -> void:
	$BuildMenu.visible = not $BuildMenu.visible # Replace with function body.
	


func _on_done_button_pressed() -> void:
	building_placement.finish_placement()
	$PlacementControls.hide()


func _on_cancel_button_pressed() -> void:
	building_placement.cancel_placement_session()
	$PlacementControls.hide()

func _on_resource_changed(
	resource_name: String,
	new_amount: int
) -> void:
	if resource_name == "wheat":
		wheat_amount_label.text = "Wheat available: " + str(new_amount)


func update_quantity_label() -> void:
	quantity_label.text = str(selected_sell_quantity)

func _on_minus_button_pressed() -> void:
	selected_sell_quantity = maxi(1, selected_sell_quantity - 1)
	update_quantity_label()


func _on_plus_button_pressed() -> void:
	var wheat_available: int = inventory.get_resource_amount("wheat")

	if selected_sell_quantity < wheat_available:
		selected_sell_quantity += 1
		update_quantity_label()


func _on_sell_menu_button_pressed() -> void:
	$BuildMenu.hide()
	$SellMenu.visible = not $SellMenu.visible

func _on_close_button_pressed() -> void:
	$SellMenu.hide()


func _on_sell_selected_button_pressed() -> void:
	var wheat_available: int = inventory.get_resource_amount("wheat")

	if wheat_available <= 0:
		print("No wheat available to sell.")
		return

	var amount_to_sell: int = mini(
		selected_sell_quantity,
		wheat_available
	)

	if inventory.remove_resource("wheat", amount_to_sell):
		inventory.add_money(
			amount_to_sell * WHEAT_SELL_PRICE
		)

		save_manager.save_game()

		selected_sell_quantity = 1
		update_quantity_label()

		print(
			"Sold ",
			amount_to_sell,
			" wheat and autosaved."
		)


func _on_sell_all_button_pressed() -> void:
	var wheat_available: int = inventory.get_resource_amount("wheat")

	if wheat_available <= 0:
		print("No wheat available to sell.")
		return

	if inventory.remove_resource("wheat", wheat_available):
		inventory.add_money(
			wheat_available * WHEAT_SELL_PRICE
		)

		save_manager.save_game()

		selected_sell_quantity = 1
		update_quantity_label()

		print(
			"Sold ",
			wheat_available,
			" wheat and autosaved."
		)
