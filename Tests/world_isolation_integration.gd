extends SceneTree
var failures := 0
var run_id := Crypto.new().generate_random_bytes(6).hex_encode()
var fixture_paths: Array[String] = []
func check(ok: bool, description: String) -> void:
 if ok: print("PASS: " + description)
 else:
  failures += 1
  push_error("FAIL: " + description)
func make_world(name: String, kind: String, id: String = "") -> Node3D:
 var world: Node3D = load("res://Scenes/Game/main.tscn").instantiate()
 world.name = name
 var save: Node = world.get_node("SaveManager")
 if kind == "friends_valley": id += "-" + run_id
 check(save.configure_world(kind, id), "valid independent world identity: " + name)
 if kind == "friends_valley": fixture_paths.append(save.save_path)
 if kind == "your_town": save.save_path = "user://harvest-world-isolation-solo.json"
 DirAccess.remove_absolute(ProjectSettings.globalize_path(save.save_path))
 root.add_child(world)
 return world
func _initialize() -> void:
 run.call_deferred()
func run() -> void:
 var solo := make_world("Solo", "your_town")
 var first := make_world("RoomOne", "friends_valley", "isolation-one-test")
 var second := make_world("RoomTwo", "friends_valley", "isolation-two-test")
 await process_frame
 await process_frame
 await process_frame
 for world: Node3D in [solo, first, second]:
  for node: Node in world.get_children(): node.set_process(false)
  for worker: Node in get_nodes_in_group("farmers"):
   if worker.get_parent() == world: worker.set_process(false)
 solo.get_node("Inventory").add_resource("wheat", 17)
 solo.get_node("Inventory").add_money(777)
 first.get_node("Inventory").add_resource("fish", 9)
 first.get_node("Inventory").spend_money(123)
 second.get_node("Inventory").add_resource("rope", 4)
 for world: Node3D in [solo, first, second]:
  check(world.get_node("SaveManager").save_game(), "independent village saves: " + world.name)
 var solo_file := FileAccess.get_file_as_string(solo.get_node("SaveManager").save_path)
 var second_file := FileAccess.get_file_as_string(second.get_node("SaveManager").save_path)
 var workers_before := 0
 for worker: Node in get_nodes_in_group("farmers"):
  if worker.get_parent() == solo or worker.get_parent() == second: workers_before += 1
 check(first.get_node("SaveManager").load_game(), "one room reloads while other worlds stay live")
 await process_frame
 var workers_after := 0
 for worker: Node in get_nodes_in_group("farmers"):
  if worker.get_parent() == solo or worker.get_parent() == second: workers_after += 1
 check(workers_before == workers_after and workers_after == 4, "room reload cannot delete NPCs in solo or another room")
 check(FileAccess.get_file_as_string(solo.get_node("SaveManager").save_path) == solo_file and FileAccess.get_file_as_string(second.get_node("SaveManager").save_path) == second_file, "room reload cannot rewrite solo or another room save")
 check(solo.get_node("Inventory").get_resource_amount("wheat") == 17 and first.get_node("Inventory").get_resource_amount("wheat") == 0 and second.get_node("Inventory").get_resource_amount("wheat") == 0, "solo items do not transfer to rooms")
 check(first.get_node("Inventory").get_resource_amount("fish") == 9 and solo.get_node("Inventory").get_resource_amount("fish") == 0 and second.get_node("Inventory").get_resource_amount("fish") == 0, "room items never transfer between worlds")
 check(solo.get_node("Inventory").money == 70777 and first.get_node("Inventory").money == 4877 and second.get_node("Inventory").money == 5000, "all three economies keep independent balances")
 var save: Node = first.get_node("SaveManager")
 var real_path: String = save.save_path
 save.save_path = solo.get_node("SaveManager").save_path
 check(not save.load_game(), "a room rejects a solo save even if given its path")
 save.save_path = second.get_node("SaveManager").save_path
 check(not save.load_game(), "a room rejects another room's identity")
 save.save_path = real_path
 check(not save.configure_world("friends_valley", "../savegame") and not save.configure_world("friends_valley", "Room/Other"), "room IDs cannot escape their save directory")
 check(save.load_game(), "rejected imports leave the original room usable")
 for world: Node3D in [solo, first, second]: world.queue_free()
 await process_frame
 for path: String in fixture_paths:
  for suffix: String in ["", ".bak", ".bak2", ".tmp"]: DirAccess.remove_absolute(ProjectSettings.globalize_path(path + suffix))
 print("WORLD ISOLATION RESULT: %d failures" % failures)
 quit(1 if failures else 0)
