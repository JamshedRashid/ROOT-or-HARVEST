extends RefCounted

static func steps(account: Dictionary) -> Array[Dictionary]:
	var role: String = account.get("role", "")
	var inventory: Dictionary = account.get("inventory", {})
	var missions: Dictionary = account.get("missions", {})
	var collected: int = missions.get("collected-role:" + role, 0)
	var placed: int = missions.get("placed:" + role, 0)
	var sold: int = missions.get("sold:" + role, 0)
	var donated := 0
	for key: String in missions:
		if key.begins_with("supplied:"): donated += int(missions[key])
	var result: Array[Dictionary] = []
	match role:
		"farmer":
			result.append(step("Get field materials", "Wheat needs 1 personal wood and $50. Ask a Woodcutter, allocate village stock as creator, or collect wood before switching back to Farmer.", int(inventory.get("wood", 0)) > 0 or placed > 0 or collected > 0))
			result.append(step("Place your first field", "Open Store > Fields. Aim at nearby clear land; the preview explains any missing requirement. Left click or Enter places it.", placed > 0))
			result.append(step("Harvest a ready crop", "Equip the sickle. Look at a mature field and press F or left click. Produce goes into your backpack.", collected > 0))
			result.append(step("Sell your first produce", "Open the coin icon for Trade Depot, choose your produce, then Sell. Boatman takes up to 10 goods per trip and credits your wallet when the sale finishes.", sold > 0))
		"woodcutter":
			result.append(step("Collect your first wood", "Equip the axe in slot 1. Approach a mature tree, aim at it and press F or left click.", collected > 0))
			result.append(step("Collect three wood", "Ready trees regrow after chopping. Wood remains in your backpack when you switch professions.", collected >= 3))
			result.append(step("Help the village", "Village bank > Donate selected goods moves your own wood into village storage. It does not duplicate it.", donated > 0))
			result.append(step("Sell some wood", "Trade Depot (coin icon) > choose wood > Sell. Wait for Boatman to finish the sale. Keep personal wood for your own store purchases.", sold > 0))
		"builder":
			result.append(step("Get building materials", "Ask a Woodcutter for wood through the village stock. The creator can allocate existing stock in Village bank.", int(inventory.get("wood", 0)) > 0 or placed > 0))
			result.append(step("Place a road or building", "Open Store. Buildings may need an adjacent road and Builder Hut; the preview names any blocker.", placed > 0))
			result.append(step("Contribute to the treasury", "Village bank > Deposit moves your personal money into the shared treasury.", int(missions.get("deposited", 0)) > 0))
		"dairy":
			result.append(step("Care for animals", "Equip your pail, fill it at a drinking well, then deliver water to an animal facility. Animal feed can also be equipped from your backpack.", int(missions.get("care:dairy", 0)) > 0 or collected > 0))
			result.append(step("Collect an animal product", "Aim at a ready animal facility and press F. Milk, eggs and other products remain personal.", collected > 0))
			result.append(step("Sell an animal product", "Open Trade Depot (coin icon), choose your animal product and Sell. Proceeds arrive when Boatman finishes the sale.", sold > 0))
		"fisherman", "trader":
			result.append(step("Complete your profession's service", "Use the existing fishing, dock and river-market service controls. Your saved profession and boat progression remain available.", int(missions.get(role, 0)) > 0))
		_:
			result.append(step("Choose a profession", "Open Profession and choose Farmer, Woodcutter, Builder or Dairy Farmer. Your wallet and gathered resources are retained when switching.", false))
	return result

static func step(title: String, detail: String, complete: bool) -> Dictionary:
	return {"title": title, "detail": detail, "complete": complete}

static func next_hint(account: Dictionary) -> String:
	for entry: Dictionary in steps(account):
		if not entry.complete: return "First tasks: " + str(entry.title) + " · Open Missions for help"
	return "Starter tasks complete · Help your friends grow the village"
