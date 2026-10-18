extends SceneTree
const Library = preload("res://Scripts/Multiplayer/Client/valley_library.gd")
var failures := 0
var path := "user://friends_valley/test-history/shortcuts-" + Crypto.new().generate_random_bytes(8).hex_encode() + ".json"

func check(ok: bool, message: String) -> void:
	print(("PASS: " if ok else "FAIL: ") + message)
	if not ok: failures += 1

func entry(index: int) -> Dictionary:
	return {"code": "village-" + str(index), "name": "Village " + str(index), "address": "127.0.0.1", "port": 24852, "joined_at": index, "mode": "guest"}

func _initialize() -> void: run.call_deferred()

func run() -> void:
	check(Library.latest_session(path).is_empty(), "no previous village disables continuation")
	for suffix: String in [".menu", ".menu.bak"]: DirAccess.remove_absolute(ProjectSettings.globalize_path(path + suffix))
	check(Library.remember(entry(1), path) and Library.remember(entry(2), path), "prepare isolated legacy history")
	var legacy_duplicate := entry(2)
	legacy_duplicate.address = "192.168.0.22"
	Library.remember(legacy_duplicate, path)
	check(Library.history(path).size() == 3, "legacy fixture contains duplicate village at different address")
	check(Library.shortcuts(path).is_empty() and Library.latest_session(path).code == "village-2", "one-time cleanup clears legacy shortcuts and preserves latest valid village")
	for index in range(6): check(Library.save_shortcut(entry(index), path).is_empty(), "explicitly save slot %d" % (index + 1))
	var before := Library.shortcuts(path).duplicate(true)
	check(Library.record_play(entry(6), path), "Continue records an unsaved seventh village")
	check(Library.save_shortcut(entry(6), path) == Library.FULL_MESSAGE and Library.shortcuts(path) == before, "seventh shortcut is rejected without automatic eviction")
	var moved := entry(2)
	moved.address = "192.168.0.2"
	moved.joined_at = 20
	check(Library.record_play(moved, path) and Library.save_shortcut(moved, path).is_empty(), "existing village can update its endpoint even at six slots")
	check(Library.shortcuts(path).size() == 6 and Library.shortcuts(path)[0].code == moved.code and Library.shortcuts(path)[0].address == moved.address, "deduplicate by village identity and sort most recently played first")
	var latest := Library.latest_session(path).duplicate(true)
	check(Library.remove_shortcut(moved.code, path) and Library.shortcuts(path).size() == 5 and Library.latest_session(path) == latest, "remove only shortcut and preserve independent Continue")
	check(Library.record_play(moved, path) and Library.shortcuts(path).size() == 5, "manual reconnect does not silently resave a removed shortcut")
	check(Library.save_shortcut(moved, path).is_empty() and Library.shortcuts(path).size() == 6, "player can explicitly save shortcut again after rejoining")
	var state := Library.menu_state(path)
	check(Library.menu_state(path) == state, "restart reloads saved shortcuts instead of repeating cleanup")
	var file := FileAccess.open(path + ".menu", FileAccess.WRITE)
	file.store_string("interrupted write"); file.close()
	check(not Library.latest_session(path).is_empty(), "recover menu metadata from backup")
	check(Library.record_play(entry(7), path) and Library.valid_menu(Library.parse_file(path + ".menu.bak")), "writing after recovery preserves a valid backup instead of copying the corrupt primary")
	for suffix: String in ["", ".bak", ".tmp", ".menu", ".menu.bak", ".menu.tmp"]: DirAccess.remove_absolute(ProjectSettings.globalize_path(path + suffix))
	print("FRIENDS SHORTCUTS RESULT: %d failures" % failures)
	quit(1 if failures else 0)
