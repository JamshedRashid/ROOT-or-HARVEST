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
