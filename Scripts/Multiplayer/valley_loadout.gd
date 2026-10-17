extends RefCounted

const TOOLS := {"farmer": ["tool:hoe", "tool:watering", "tool:sickle"], "woodcutter": ["tool:axe"], "builder": ["tool:hammer"], "dairy": ["tool:pail"], "fisherman": ["tool:rod"], "trader": ["tool:rod"]}

static func tools(role: String) -> Array:
	return TOOLS.get(role, [])

static func valid_item(account: Dictionary, id: String) -> bool:
	return id.is_empty() or tools(str(account.get("role", ""))).has(id) or int(account.get("inventory", {}).get(id, 0)) > 0

static func arrange(account: Dictionary, layout: Array) -> bool:
	if layout.size() > 4096: return false
	var seen: Dictionary = {}
	for entry: Variant in layout:
		if not entry is Dictionary: return false
		if entry.is_empty(): continue
		if entry.size() != 2 or not entry.has("id") or not entry.has("offset"): return false
		var id := str(entry.id)
		var offset := int(entry.offset)
		if not valid_item(account, id) or id.is_empty() or offset < 0 or offset % 64 != 0: return false
		if id.begins_with("tool:") and offset != 0: return false
		if not id.begins_with("tool:") and offset >= int(account.get("inventory", {}).get(id, 0)): return false
		var key := id + ":" + str(offset)
		if seen.has(key): return false
		seen[key] = true
	account["loadout"] = layout.duplicate(true)
	return true
