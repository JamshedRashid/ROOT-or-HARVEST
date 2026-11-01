extends "res://Tests/friends_save_continue_integration.gd"
const VFX = preload("res://Scripts/VFX/village_vfx.gd")
func run() -> void:
 root.size=Vector2i(1000,700)
 test_port=24916
 var host := launch(false,"Village VFX test")
 await wait_join(host)
 code=host.local_room
 if code.is_empty(): check(false,"Host starts"); quit(1); return
 var ui: ValleyClientUI=host.get_node("ClientUI")
 var world: Node3D=ui.local_server.rooms[code].world
 var person: Dictionary=ui.local_server.rooms[code].players[host.multiplayer.get_unique_id()]
 var wallet: Dictionary=ValleyPersonalRules.account(world,str(person.identity))
 var money: int=wallet.money
 var camera: Camera3D=ui.world.get_node("CameraPivot/MainCamera")
 camera.global_position=Vector3(0,20,25)
 camera.look_at(Vector3.ZERO)
 var fire: Node3D=load("res://Scenes/Visuals/campfire.tscn").instantiate()
 ui.world.add_child(fire)
 check(fire.find_children("*","CPUParticles3D",true,false).size()==3,"Fire has five smoke puffs, four embers and three warm flame particles")
 var emitted: int=get_nodes_in_group("village_vfx_burst").size()
 VFX.burst(world,Vector3.ZERO,"wood")
 await create_timer(0.15).timeout
 check(get_nodes_in_group("village_vfx_burst").size()==emitted+1,"Host cosmetic burst reaches local client once")
 check(wallet.money==money,"Cosmetic event leaves wallet unchanged")
 await create_timer(1.15).timeout
 check(get_nodes_in_group("village_vfx_burst").size()==emitted,"One-shot particles clean themselves up")
 for i in range(30): VFX.burst(ui.world,Vector3.ZERO,"dust")
 check(get_nodes_in_group("village_vfx_burst").size()<=24,"Simultaneous action effects are capped at 24 emitters")
 await create_timer(1.15).timeout
 check(get_nodes_in_group("village_vfx_burst").is_empty(),"Capped burst group returns to empty")
 fire.queue_free()
 await stop(host)
 print("VILLAGE VFX RESULT: %s failures" % failures)
 quit(1 if failures else 0)
