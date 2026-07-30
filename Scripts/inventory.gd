extends Node

signal money_changed(new_amount: int)

@export var starting_money: int = 5000

var money: int
var wheat: int = 0


func _ready() -> void:
	money = starting_money
	print("Starting money: $", money)
	money_changed.emit(money)

func add_wheat(amount: int) -> void:
	wheat += amount
	print("Wheat: ", wheat)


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
