extends SceneTree
var client: Node
var seconds := 0.0
var duration := 4.0
var room := "network-integration-room"
var create := false
var capacity := 6
var expected_count := 1
var expect_full := false
var move := false
var start_position: Array = []
var greatest_count := 0
var with_ui := false
var ui_checked := false
var profession_requested := false
func _initialize() -> void:
 start.call_deferred()
func start() -> void:
 var port := 24777
 var player_name := "Test player"
 for argument: String in OS.get_cmdline_user_args():
  if argument.begins_with("--port="): port = int(argument.trim_prefix("--port="))
  if argument.begins_with("--room="): room = argument.trim_prefix("--room=")
  if argument.begins_with("--name="): player_name = argument.trim_prefix("--name=")
  if argument.begins_with("--duration="): duration = float(argument.trim_prefix("--duration="))
  if argument.begins_with("--count="): expected_count = int(argument.trim_prefix("--count="))
  if argument.begins_with("--capacity="): capacity = int(argument.trim_prefix("--capacity="))
  if argument == "--create": create = true
  if argument == "--full": expect_full = true
  if argument == "--move": move = true
  if argument == "--ui": with_ui = true
 client = load("res://Scenes/Multiplayer/FriendsValley.tscn").instantiate() if with_ui else load("res://Scripts/Multiplayer/valley_network.gd").new()
 client.name = "Valley"
 client.identity_token = Crypto.new().generate_random_bytes(32).hex_encode()
 root.add_child(client)
 client.connection_status.connect(func(message: String): print("STATUS: " + message))
 var error: Error = client.connect_to_server("127.0.0.1", port, player_name, room, create, capacity)
 if error != OK: quit(1)
func _process(delta: float) -> bool:
 seconds += delta
 if not client.local_room.is_empty() and not expect_full and not profession_requested:
  profession_requested = true
  client.select_profession.rpc_id(1, "builder" if create else "farmer")
 if with_ui and not ui_checked and client.get_node("ClientUI").world != null:
  client.get_node("ClientUI").open_actions()
  client.get_node("ClientUI").actions_panel.hide()
  ui_checked = true
 greatest_count = maxi(greatest_count, client.latest.get("players", {}).size())
 if not client.local_room.is_empty() and move:
  var own: Dictionary = client.latest.get("players", {}).get(str(client.multiplayer.get_unique_id()), {})
  if not own.is_empty() and start_position.is_empty(): start_position = own.position.duplicate()
  client.movement.rpc_id(1, Vector2.RIGHT)
 if seconds < duration: return false
 var good: bool = not client.denied.is_empty() if expect_full else client.local_room == room and client.received_snapshots > 0 and greatest_count == expected_count
 if with_ui: good = good and ui_checked
 if move and not expect_full:
  var own: Dictionary = client.latest.get("players", {}).get(str(client.multiplayer.get_unique_id()), {})
  good = good and not start_position.is_empty() and not own.is_empty() and float(own.position[0]) > float(start_position[0]) + 1
 print("NETWORK CLIENT RESULT: " + ("PASS" if good else "FAIL") + " max_peers=" + str(greatest_count) + " peers=" + str(client.latest.get("players", {}).size()) + " snapshots=" + str(client.received_snapshots))
 client.close()
 quit(0 if good else 1)
 return false
