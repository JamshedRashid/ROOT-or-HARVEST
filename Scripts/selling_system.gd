extends Node
class_name SellingSystem


@export var inventory: Node
@export var test_item: ItemData

@onready var save_manager: Node = $"../SaveManager"


func sell_item(item: ItemData, amount: int) -> bool:
	if inventory == null:
		push_error("SellingSystem has no Inventory assigned.")
		return false

	if item == null:
		push_error("Cannot sell: ItemData is missing.")
		return false

	if amount <= 0:
		push_warning("Sell amount must be greater than zero.")
		return false

	if not inventory.remove_resource(item.item_id, amount):
		return false

	var money_earned: int = item.sell_price * amount
	inventory.add_money(money_earned)

	save_manager.save_game()

	print(
		"Sold ",
		amount,
		" ",
		item.display_name,
		" for $",
		money_earned,
		" and autosaved."
	)

	return true
