extends Node

signal money_changed(new_amount: int)
signal resource_changed(resource_name: String, new_amount: int)
@export var starting_money: int = 5000

var money: int
var resources: Dictionary = {
	"wheat": 0
}


func _ready() -> void:
	money = starting_money
	print("Starting money: $", money)
	money_changed.emit(money)

func add_resource(
	resource_name: String,
	amount: int
) -> void:
	if amount <= 0:
		push_warning("Resource amount must be greater than zero.")
		return

	if not resources.has(resource_name):
		resources[resource_name] = 0

	resources[resource_name] += amount
	resource_changed.emit(resource_name, resources[resource_name])
	print(
		resource_name.capitalize(),
		": ",
		resources[resource_name]
	)

func get_resource_amount(
	resource_name: String
) -> int:
	return resources.get(resource_name, 0)
	
func remove_resource(
	resource_name: String,
	amount: int
) -> bool:
	if amount <= 0:
		push_warning("Resource amount must be greater than zero.")
		return false

	if get_resource_amount(resource_name) < amount:
		print("Not enough ", resource_name, " to remove.")
		return false

	resources[resource_name] -= amount
	resource_changed.emit(resource_name, resources[resource_name])
	print(
		resource_name.capitalize(),
		": ",
		resources[resource_name]
	)

	return true
		
func has_enough_money(amount: int) -> bool:
	return money >= amount


func spend_money(amount: int) -> bool:
	if not has_enough_money(amount):
		print("Not enough money!")
		return false

	money -= amount
	print("Remaining money: $", money)
	money_changed.emit(money)
	return true


func add_money(amount: int) -> void:
	money += amount
	print("Money: $", money)
	money_changed.emit(money)

func add_wheat(amount: int) -> void:
	add_resource("wheat", amount)
