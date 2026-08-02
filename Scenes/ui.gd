extends CanvasLayer

@onready var building_placement: Node = $"../BuildingPlacement"
@onready var inventory: Node = $"../Inventory"
@onready var money_label: Label = $BuildMenu/MenuLayout/MoneyLabel
@onready var crop_button: Button = $BuildMenu/MenuLayout/Buttons/CropButton
@onready var pond_button: Button = $BuildMenu/MenuLayout/Buttons/PondButton
@onready var large_building_button: Button = $BuildMenu/MenuLayout/Buttons/LargeBuildingButton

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
	
func _ready() -> void:
	inventory.money_changed.connect(_on_money_changed)
	_on_money_changed(inventory.money)
	update_selected_button("crop")
	$BuildMenu.hide()
	$PlacementControls.hide()
	
func _on_money_changed(new_amount: int) -> void:
	money_label.text = "Money: $" + str(new_amount)

func update_selected_button(selected_type: String) -> void:
	crop_button.button_pressed = selected_type == "crop"
	pond_button.button_pressed = selected_type == "pond"
	large_building_button.button_pressed = selected_type == "large_building"


func _on_shop_button_pressed() -> void:
	$BuildMenu.visible = not $BuildMenu.visible # Replace with function body.
	


func _on_done_button_pressed() -> void:
	building_placement.finish_placement()
	$PlacementControls.hide()


func _on_cancel_button_pressed() -> void:
	building_placement.cancel_placement_session()
	$PlacementControls.hide()
