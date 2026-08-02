extends Node
class_name SellingSystem


@export var inventory: Node
@export var test_item: ItemData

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

	print(
		"Sold ",
		amount,
		" ",
		item.display_name,
		" for $",
		money_earned
	)

	return true
	
func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey:
		if event.pressed and not event.echo:
			if event.keycode == KEY_S:
				sell_item(test_item, 1)
