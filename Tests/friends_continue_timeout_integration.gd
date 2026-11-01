extends SceneTree
var failures := 0
func check(ok: bool, message: String) -> void:
 print(("PASS: " if ok else "FAIL: ") + message)
 if not ok: failures += 1
func _initialize() -> void: run.call_deferred()
func run() -> void:
 var client := ValleyNetwork.new()
 root.add_child(client)
 var statuses: Array[String] = []
 client.connection_status.connect(func(message: String): statuses.append(message))
 client.connection_deadline = Time.get_ticks_msec() - 1
 client.begin_world_load()
 client._process(0)
 check(client.preparing_world and client.connection_deadline > Time.get_ticks_msec() + 110000, "Accepted host gets a separate load budget even after connection budget elapsed")
 check(not statuses.back().contains("unavailable"), "Slow world loading does not report host unavailable")
 client.room_reply(true, "Joined", "test-room")
 check(client.connection_deadline == 0 and not client.preparing_world, "Successful join clears loading deadline")
 client.local_room = ""
 client.begin_world_load()
 client.close()
 check(client.connection_deadline == 0 and not client.preparing_world, "Closing cancels pending deadlines before retry")
 var count := statuses.size()
 client._process(0)
 check(statuses.size() == count, "Closed session cannot emit a stale timeout")
 client.begin_world_load()
 client.connection_deadline = Time.get_ticks_msec() - 1
 client._process(0)
 check(statuses.back().contains("prepare this village") and client.connection_deadline == 0, "Unresponsive loading still has a bounded, accurate error")
 client.free()
 var lobby: ValleyNetwork=load("res://Scenes/Multiplayer/FriendsValley.tscn").instantiate()
 root.add_child(lobby)
 lobby.connect_to_server("127.0.0.1",24999,"Retry tester","test-room",false)
 var ui: ValleyClientUI=lobby.get_node("ClientUI")
 check(not ui.session_active() and not ui.game_interface.removal.allowed(),"Connecting peer does not enable removal or query an inactive unique ID")
 lobby.close()
 root.remove_child(lobby)
 lobby.close()
 check(lobby.peer==null and lobby.connection_deadline==0,"Repeated close after tree detach is safe and clears peer")
 lobby.free()
 print("CONTINUE TIMEOUT RESULT: %s failures" % failures)
 quit(1 if failures else 0)
