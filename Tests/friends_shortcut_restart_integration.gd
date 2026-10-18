extends SceneTree
const Library = preload("res://Scripts/Multiplayer/Client/valley_library.gd")
var failures := 0

func check(ok: bool, message: String) -> void:
	print(("PASS: " if ok else "FAIL: ") + message)
	if not ok: failures += 1

func _initialize() -> void: run.call_deferred()

func run() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() == 2:
		var phase := int(args[0])
		var path: String = args[1]
		var entry := {"code": "restart-latest", "name": "Restart Friends", "address": "127.0.0.1", "port": 24852, "joined_at": 50}
		if phase == 1:
			check(Library.record_play(entry, path) and Library.save_shortcut(entry, path).is_empty(), "first process saves latest session and shortcut")
		elif phase == 2:
			check(Library.latest_session(path).code == entry.code and Library.shortcuts(path).size() == 1, "new Godot process restores previous session and shortcut from disk")
			check(Library.remove_shortcut(entry.code, path), "second process removes only quick-join shortcut")
		else:
			check(Library.latest_session(path).code == entry.code and Library.shortcuts(path).is_empty(), "third process preserves Continue and does not resurrect removed shortcut")
			check(Library.record_play(entry, path) and Library.shortcuts(path).is_empty(), "rejoining after process restart still requires explicit shortcut saving")
			check(Library.save_shortcut(entry, path).is_empty(), "shortcut can be saved again after process restart")
	else:
		var path := "user://friends_valley/test-history/process-restart-" + Crypto.new().generate_random_bytes(8).hex_encode() + ".json"
		for phase in range(1, 4):
			var output: Array = []
			var result := OS.execute(OS.get_executable_path(), ["--headless", "--path", ProjectSettings.globalize_path("res://"), "--script", "res://Tests/friends_shortcut_restart_integration.gd", "--", str(phase), path], output, true)
			print("".join(output))
			check(result == 0, "separate Godot process phase %d" % phase)
		for suffix: String in ["", ".bak", ".tmp", ".menu", ".menu.bak", ".menu.tmp"]: DirAccess.remove_absolute(ProjectSettings.globalize_path(path + suffix))
	print("FRIENDS SHORTCUT RESTART RESULT: %d failures" % failures)
	quit(1 if failures else 0)
