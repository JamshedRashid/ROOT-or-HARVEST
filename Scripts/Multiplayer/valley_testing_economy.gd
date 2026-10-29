extends RefCounted
## Temporary, explicit testing balance. Solo resources are never mutated.
const ENABLED := true
const COIN_GRANT := 1000000
const GRANT_KEY := "testing_coins_20261030"

static func price(original: int) -> int:
	if original >= 10000: return 2000
	if original >= 1500: return 1500
	if original >= 300: return 100
	if original > 50: return 50
	return original

static func grant(save: Node, accounts: Dictionary) -> void:
	if not ENABLED or not save.authoritative or save.world_kind != "friends_valley" or not bool(save.room_metadata.get("personal_mode",false)): return
	for identity: String in accounts:
		var account: Dictionary = accounts[identity]
		if bool(account.get(GRANT_KEY,false)): continue
		var current := maxi(0,int(account.get("money",0)))
		account.money = current+mini(COIN_GRANT,9223372036854775807-current)
		account[GRANT_KEY] = true

static func catalog(world: Node) -> void:
	if not ENABLED or world.has_meta("testing_price_catalog"): return
	var placement: Node = world.get_node("BuildingPlacement")
	var original: GameCatalog = placement.catalog
	var copy: GameCatalog = original.duplicate(false)
	copy.buildings = []
	copy.produce = []
	copy._indexed_produce_size = -1
	for item: ItemData in original.produce:
		var cheap: ItemData = item.duplicate(false)
		cheap.buy_price = price(item.buy_price)
		cheap.sell_price = price(item.sell_price)
		if cheap.buy_price > 0: cheap.sell_price = mini(cheap.sell_price,cheap.buy_price)
		copy.produce.append(cheap)
	for building: BuildingData in original.buildings:
		var cheap: BuildingData = building.duplicate(false)
		cheap.build_cost = price(building.build_cost)
		if cheap is CropData and cheap.produced_item != null: cheap.produced_item = copy.item_for(cheap.produced_item.item_id)
		copy.buildings.append(cheap)
	placement.catalog = copy
	world.get_node("UI").catalog = copy
	world.set_meta("testing_price_catalog",true)
