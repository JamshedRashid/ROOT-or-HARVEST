extends SceneTree
func _initialize() -> void:
 start.call_deferred()
func start() -> void:
 var server: Node = load("res://Scripts/Multiplayer/valley_network.gd").new()
 server.name = "Valley"
 root.add_child(server)
 var port := 24777
 for argument: String in OS.get_cmdline_user_args():
  if argument == "--automated-test": server.automated_test = true
  if argument.begins_with("--port="): port = int(argument.trim_prefix("--port="))
 var error: Error = server.listen(port)
 if error != OK:
  push_error("SERVER FAILED: " + str(error))
  quit(1)
 else: print("VALLEY SERVER READY: " + str(port))
