extends Node

signal money_changed(new_amount: int)
signal resource_changed(resource_name: String, new_amount: int)
@export var starting_money: int = 5000

var money: int
var resources: Dictionary = {
	"wheat": 0,
	"milk": 0,
	"wood": 30,
	"sugarcane": 0,
	"goat_milk": 0,
	"flour": 0,
	"bread": 0
}

const STORAGE_LIMIT := 50
var storage_limit := STORAGE_LIMIT
var feed_storage_slots := 0

func storage_name(kind: String) -> String:
	return "Silo" if kind == "crops" else "Storehouse" if kind == "dairy" else "Woodshed"

func storage_capacity(kind: String) -> int:
	var capacity := storage_limit
	var feed_slots := 0
	for node: Node in get_parent().get_children():
		if node is Building and not node.is_queued_for_deletion() and node.is_operational() and node.road_access_active() and node.building_data.storage_category == kind:
			capacity += node.building_data.storage_slots
			if kind=="dairy" and node.building_data.storage_allowed_items==PackedStringArray(["animal_feed"]): feed_slots+=node.building_data.storage_slots
	if kind=="dairy": feed_storage_slots=feed_slots
	return capacity

func storage_kind(id: String) -> String:
	var placement := get_parent().get_node_or_null("BuildingPlacement")
	var item: ItemData = placement.catalog.item_for(id) if placement != null else null
	return item.storage_category if item != null else "crops"

func storage_used(kind: String) -> int:
	var used: int = get_parent().get_node("SoloServices").construction.reserved_storage(kind)
	for id: String in resources:
		if id!="nectar" and storage_kind(id) == kind: used += int(resources[id])
	return used

func harvest_goods(source: Building) -> Dictionary:
	if source is ProductionBuilding and not source.building_data.harvest_worker_role.is_empty(): return source.pending_outputs.duplicate(true)
	if source is Crop:
		var data: CropData = source.get_crop_data()
		if data != null and data.produced_item != null: return {data.produced_item.item_id: data.harvest_amount}
	if source is CowBarn:return source.harvest_products()
	if source is MilkCow: return {source.milk_item_id: source.milk_output() if source is CowBarn else 1}
	if source is WoodTree: return source.harvest_goods()
	if source is FishingPond: return {"fish": 2}
	return {}

# Reservations derive from saved cargo, targets, batches and incoming boat orders.
# This prevents two workers from claiming the same last storage slots after reload.
func storage_reserved(kind: String, except_owner: Node = null, only_item: String = "") -> int:
	var count: int = get_parent().get_node("SoloServices").construction.refund_storage_reservation(kind) if only_item.is_empty() else 0
	for node: Node in get_parent().get_children():
		if node == except_owner or node.is_queued_for_deletion(): continue
		var goods: Dictionary = {}
		if kind == "dairy" and only_item in ["","animal_feed"] and node is Building: count += node.feed_stock
		if kind == "dairy" and only_item in ["","animal_feed"] and node.is_in_group("farmers") and node.feed_delivery != null: count += node.feed_delivery.carried
		if node.is_in_group("farmers"):
			goods = node.cargo
			if goods.is_empty():
				var source: Building = node.target if is_instance_valid(node.target) else node.preferred_job if is_instance_valid(node.preferred_job) else null
				if is_instance_valid(source) and not source is ProductionBuilding: goods = harvest_goods(source)
		elif node is TradeBoat and node.state != "IDLE" and node.trade_mode == "buy": goods = {node.item_id: node.quantity}
		if node is ProductionBuilding:
			for id: String in node.pending_outputs:
				if id!="nectar" and storage_kind(id) == kind and (only_item.is_empty() or only_item==id): count += int(node.pending_outputs[id])
			for id: String in node.supplies:
				if id!="nectar" and storage_kind(id) == kind and (only_item.is_empty() or only_item==id): count += int(node.supplies[id])
			if is_instance_valid(node.supply_runner):
				for id: String in node.supply_runner.cargo:
					if id!="nectar" and storage_kind(id) == kind and (only_item.is_empty() or only_item==id): count += int(node.supply_runner.cargo[id])
			if not node.batch.is_empty(): goods = node.batch.outputs
		for id: String in goods:
			if id!="nectar" and storage_kind(id) == kind and (only_item.is_empty() or only_item==id): count += int(goods[id])
	# Workshops are children of the world, as are restored workers.
	return count

func can_store(goods: Dictionary, except_owner: Node = null, consumed: Dictionary = {}) -> bool:
	var incoming: Dictionary = {}
	var released: Dictionary = {}
	for id: String in goods:
		var kind := storage_kind(id)
		incoming[kind] = int(incoming.get(kind, 0)) + int(goods[id])
	for id: String in consumed:
		var kind := storage_kind(id)
		released[kind] = int(released.get(kind, 0)) + int(consumed[id])
	for kind: String in incoming:
		var total := storage_used(kind) + storage_reserved(kind, except_owner) - int(released.get(kind, 0)) + int(incoming[kind])
		var capacity := storage_capacity(kind)
		if total>capacity: return false
		# A trough adds feed-only capacity; crafted food cannot occupy those slots.
		if kind=="dairy":
			var feed_slots := feed_storage_slots
			if feed_slots>0:
				var feed := get_resource_amount("animal_feed")+storage_reserved(kind,except_owner,"animal_feed")+int(goods.get("animal_feed",0))-int(consumed.get("animal_feed",0))
				if total-mini(feed_slots,maxi(0,feed))>capacity-feed_slots: return false
	return true

func storage_summary() -> String:
	return "Silo crops %s/%s · Storehouse goods %s/%s · Wood %s/%s" % [storage_used("crops"), storage_capacity("crops"), storage_used("dairy"), storage_capacity("dairy"), storage_used("wood"), storage_capacity("wood")]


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

func has_resources(costs: Dictionary) -> bool:
	for id: Variant in costs:
		if get_resource_amount(str(id)) < int(costs[id]):
			return false
	return true

func spend_resources(costs: Dictionary) -> bool:
	if not has_resources(costs):
		return false
	for id: Variant in costs:
		if int(costs[id]) > 0:
			remove_resource(str(id), int(costs[id]))
	return true

func refund_resources(costs: Dictionary, fraction: float = 1.0) -> void:
	for id: Variant in costs:
		var amount := floori(int(costs[id]) * fraction)
		if amount > 0:
			add_resource(str(id), amount)
