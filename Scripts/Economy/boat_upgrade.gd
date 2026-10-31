extends RefCounted

static func purchase(world: Node, person: Dictionary) -> String:
	var boat: TradeBoat = world.get_node("TradeBoat")
	if boat.state != "IDLE": return "Wait for the boat to return before upgrading."
	if boat.dock_level >= 3: return "Boat is already level 3."
	var at := Vector2(float(person.position[0]),float(person.position[1]))
	if at.distance_to(Vector2(boat.home_position.x,boat.home_position.z)) > 10.0: return "Walk to the end of the dock to upgrade the boat."
	var wallet := ValleyPersonalRules.account(world,str(person.identity))
	var price := 450*boat.dock_level
	if int(wallet.get("money",0)) < price: return "Not enough coins for this boat upgrade."
	wallet.money = int(wallet.money)-price
	boat.dock_level += 1
	if not world.get_node("SaveManager").save_game():
		boat.dock_level -= 1
		wallet.money = int(wallet.money)+price
		return "Could not save the upgrade. Your coins were returned."
	boat.update_visual(0)
	boat.changed.emit()
	return "Boat level %s · %s goods · %ss trip" % [boat.dock_level,boat.capacity(),int(boat.round_trip_seconds())]
