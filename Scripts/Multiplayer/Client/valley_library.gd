extends RefCounted
const ROOT := "user://friends_valley/rooms/"
const HISTORY := "user://friends_valley/joined.json"

static func test_context() -> bool:
	var script: Script = Engine.get_main_loop().get_script()
	return script != null and script.resource_path.begins_with("res://Tests/")

static func parse_file(path: String) -> Variant:
	var parser := JSON.new()
	if parser.parse(FileAccess.get_file_as_string(path)) != OK: return null
	return parser.data

static func read_save(path: String, code: String) -> Dictionary:
	for suffix: String in ["", ".bak", ".bak2"]:
		if not FileAccess.file_exists(path + suffix): continue
		var data: Variant = parse_file(path + suffix)
		if data is Dictionary and data.get("world_kind", "") == "friends_valley" and data.get("room_id", "") == code and data.get("buildings") is Array and data.get("room") is Dictionary:
			return data
	return {}

static func exists(code: String) -> bool:
	for suffix: String in ["", ".bak", ".bak2"]:
		if FileAccess.file_exists(ROOT + code + ".json" + suffix): return true
	return false

static func hosted(include_test_fixtures: bool = false) -> Array:
	var result: Array = []
	if not DirAccess.dir_exists_absolute(ProjectSettings.globalize_path(ROOT)): return result
	var codes: Dictionary = {}
	for file: String in DirAccess.get_files_at(ROOT):
		var name := file.trim_suffix(".bak2").trim_suffix(".bak")
		if name.ends_with(".json"): codes[name.trim_suffix(".json")] = true
	for code: String in codes:
		var data := read_save(ROOT + code + ".json", code)
		if bool(data.get("room", {}).get("automated_test", false)) and not include_test_fixtures: continue
		result.append({"code": code, "name": data.get("room", {}).get("name", code), "saved": data.get("room", {}).get("saved_at", 0), "valid": not data.is_empty()})
	result.sort_custom(func(a: Dictionary, b: Dictionary): return float(a.saved) > float(b.saved))
	return result

static func history(path: String = HISTORY) -> Array:
	for suffix: String in ["", ".bak"]:
		if not FileAccess.file_exists(path + suffix): continue
		var data: Variant = parse_file(path + suffix)
		if data is Array:
			var valid: Array = []
			for entry: Variant in data:
				if entry is Dictionary and entry.get("code") is String and entry.get("address") is String and int(entry.get("port", 0)) > 0 and int(entry.get("port", 0)) <= 65535: valid.append(entry)
			return valid
	return []

static func remember(entry: Dictionary, path: String = HISTORY) -> bool:
	var entries := history(path)
	for index in range(entries.size()-1, -1, -1):
		if entries[index].get("code") == entry.code and entries[index].get("address") == entry.address and entries[index].get("port") == entry.port: entries.remove_at(index)
	entries.push_front(entry)
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(path.get_base_dir()))
	var file := FileAccess.open(path + ".tmp", FileAccess.WRITE)
	if file == null: return false
	file.store_string(JSON.stringify(entries)); file.flush()
	var error := file.get_error(); file.close()
	if error != OK: return false
	if FileAccess.file_exists(path):
		if DirAccess.copy_absolute(ProjectSettings.globalize_path(path), ProjectSettings.globalize_path(path + ".bak")) != OK: return false
	return DirAccess.rename_absolute(ProjectSettings.globalize_path(path + ".tmp"), ProjectSettings.globalize_path(path)) == OK


# Versioned menu metadata is separate from world saves and durable player identity.
const LIMIT := 6
const FULL_MESSAGE := "You have reached the maximum of 6 saved villages.\nRemove one to save another."

static func write_menu(state: Dictionary, path: String) -> bool:
	var target := path + ".menu"
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(target.get_base_dir()))
	var file := FileAccess.open(target + ".tmp", FileAccess.WRITE)
	if file == null: return false
	file.store_string(JSON.stringify(state)); file.flush()
	var error := file.get_error(); file.close()
	if error != OK: return false
	# A recovered backup must not be overwritten with a corrupt primary.
	if FileAccess.file_exists(target) and valid_menu(parse_file(target)):
		if DirAccess.copy_absolute(ProjectSettings.globalize_path(target), ProjectSettings.globalize_path(target + ".bak")) != OK: return false
	return DirAccess.rename_absolute(ProjectSettings.globalize_path(target + ".tmp"), ProjectSettings.globalize_path(target)) == OK

static func valid_entry(entry: Variant) -> bool:
	if not entry is Dictionary: return false
	if not entry.get("code") is String or str(entry.code).strip_edges().is_empty(): return false
	if entry.get("mode", "guest") == "host":
		return not read_save(ROOT + str(entry.code) + ".json", str(entry.code)).is_empty()
	var port: Variant = entry.get("port", 0)
	if not (port is int or port is float or (port is String and port.is_valid_int())): return false
	return entry.get("address") is String and not str(entry.address).strip_edges().is_empty() and int(port) > 0 and int(port) <= 65535

static func valid_menu(data: Variant) -> bool:
	return data is Dictionary and data.get("version") in [1, 1.0] and data.get("shortcuts") is Array and data.get("latest") is Dictionary

static func played_at(entry: Dictionary) -> float:
	var value: Variant = entry.get("joined_at", 0)
	return float(value) if value is int or value is float else 0.0

static func menu_state(path: String = HISTORY) -> Dictionary:
	for suffix: String in ["", ".bak"]:
		if not FileAccess.file_exists(path + ".menu" + suffix): continue
		var data: Variant = parse_file(path + ".menu" + suffix)
		if valid_menu(data):
			return data
	# One-time migration: preserve Continue, but start a fresh shortcut list.
	# Legacy history remains recovery metadata, never an active shortcut source again.
	var candidates := history(path)
	if path == HISTORY:
		for entry: Dictionary in hosted():
			if entry.valid: candidates.append({"mode": "host", "code": entry.code, "name": entry.name, "joined_at": entry.saved, "port": 24777, "nickname": "Villager"})
	candidates = candidates.filter(valid_entry)
	candidates.sort_custom(func(a: Dictionary, b: Dictionary): return played_at(a) > played_at(b))
	var state := {"version": 1, "latest": candidates[0] if not candidates.is_empty() else {}, "shortcuts": []}
	write_menu(state, path)
	return state

static func latest_session(path: String = HISTORY) -> Dictionary:
	var entry: Dictionary = menu_state(path).latest
	return entry if valid_entry(entry) else {}

static func shortcuts(path: String = HISTORY) -> Array:
	var result: Array = []
	var seen: Dictionary = {}
	var entries: Array = menu_state(path).shortcuts.filter(func(entry: Variant): return valid_entry(entry) and entry.get("mode", "guest") == "guest")
	entries.sort_custom(func(a: Dictionary, b: Dictionary): return played_at(a) > played_at(b))
	for entry: Variant in entries:
		if not valid_entry(entry) or entry.get("mode", "guest") != "guest": continue
		var key := str(entry.code).strip_edges().to_lower()
		if seen.has(key): continue
		seen[key] = true
		result.append(entry)
	return result

static func record_play(entry: Dictionary, path: String = HISTORY) -> bool:
	if not valid_entry(entry): return false
	var state := menu_state(path)
	state.latest = entry.duplicate(true)
	var entries := shortcuts(path)
	for index in range(entries.size()):
		if entry.get("mode", "guest") == "guest" and str(entries[index].code).to_lower() == str(entry.code).to_lower(): entries[index] = entry.duplicate(true)
	state.shortcuts = entries
	return write_menu(state, path)

static func save_shortcut(entry: Dictionary, path: String = HISTORY) -> String:
	if not valid_entry(entry) or entry.get("mode", "guest") != "guest": return "This connection cannot be saved."
	var state := menu_state(path)
	var entries := shortcuts(path)
	var key := str(entry.code).to_lower()
	var existing := entries.any(func(item: Dictionary): return str(item.code).to_lower() == key)
	if not existing and entries.size() >= LIMIT: return FULL_MESSAGE
	entries = entries.filter(func(item: Dictionary): return str(item.code).to_lower() != key)
	entries.push_front(entry.duplicate(true))
	state.shortcuts = entries
	return "" if write_menu(state, path) else "Could not save shortcut. Check free disk space and try again."

static func remove_shortcut(code: String, path: String = HISTORY) -> bool:
	var state := menu_state(path)
	state.shortcuts = shortcuts(path).filter(func(item: Dictionary): return str(item.code).to_lower() != code.to_lower())
	# Never alter latest, a world save, or player identity here.
	return write_menu(state, path)
