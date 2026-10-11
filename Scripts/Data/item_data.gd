extends Resource
class_name ItemData


@export var item_id: String = ""
@export var display_name: String = ""
@export var sell_price: int = 0
@export var buy_price: int = 0
@export var icon: Texture2D
@export_enum("crops", "dairy", "wood") var storage_category := "crops"
