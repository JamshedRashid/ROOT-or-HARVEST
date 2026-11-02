extends "res://Tests/friends_save_continue_integration.gd"
func run() -> void:
 test_port=24938
 var host:=launch(false)
 await wait_join(host)
 code=host.local_room
 if code.is_empty():check(false,"Host opens");quit(1);return
 var ui: ValleyClientUI=host.get_node("ClientUI")
 var room: Dictionary=ui.local_server.rooms[code]
 var world: Node3D=room.world
 var save: Node=world.get_node("SaveManager")
 var work: FarmWork=world.get_node("FarmWork")
 var atmosphere: Node3D=world.get_node("WorldAtmosphere")
 ui.set_process(false)
 ui.set_physics_process(false)
 var stool: Building=save.create_building(save.get_building_data("farm_stool"),Vector2i(6,6),{})
 var scarecrow: Building=save.create_building(save.get_building_data("farm_scarecrow"),Vector2i(9,6),{})
 await create_timer(0.2).timeout
 for item: Building in [stool,scarecrow]:
  var bounds:=FarmWork.prop_bounds(item)
  check(not work.player_walkable(item.to_global(bounds.get_center())),"Cannot walk through "+item.get_building_type())
  var beside:=item.to_global(Vector3(bounds.end.x+0.5,0,bounds.get_center().z))
  check(work.player_walkable(beside),"Can walk beside "+item.get_building_type()+" within its reserved cell")
 var person: Dictionary=room.players[host.multiplayer.get_unique_id()]
 var index: int=atmosphere.nearest_seat(stool.global_position+Vector3(1,0,0))
 check(index>=1000 and atmosphere.valid_seat(index),"Placed stool exposes one stable seat")
 person.position=[stool.global_position.x+1,stool.global_position.z]
 host.request_seat.rpc_id(1,index)
 await create_timer(0.1).timeout
 check(int(person.get("seat",-1))==index,"F request sits on stool")
 check(Vector3(person.position[0],person.y,person.position[1]).is_equal_approx(atmosphere.seat_position(index)),"Stool seat height aligns with actual model top")
 for facing: float in [0.1,PI/2-0.1,PI+0.1,-PI/2+0.1]:
  host.request_seat.rpc_id(1,index)
  await create_timer(0.04).timeout
  person.position=[stool.global_position.x+1,stool.global_position.z]
  person.yaw=facing
  host.request_seat.rpc_id(1,index)
  await create_timer(0.04).timeout
  preload("res://Scripts/Multiplayer/valley_motion.gd").step(world,person,0.016,5.0)
  check(absf(wrapf(float(person.yaw)-snappedf(facing,PI/2),-PI,PI))<0.001,"Stool retains standing direction snapped to a quarter turn")
 var remote:=guest()
 await wait_join(remote)
 host.select_profession.rpc_id(1,"dairy")
 remote.select_profession.rpc_id(1,"farmer")
 await create_timer(0.15).timeout
 var observer: ValleyClientUI=remote.get_node("ClientUI")
 observer.set_process(false)
 observer.set_physics_process(false)
 person.position=[stool.global_position.x+1,stool.global_position.z]
 host.request_seat.rpc_id(1,index)
 await create_timer(0.05).timeout
 var original_yaw: float=person.yaw
 var original_position: Array=person.position.duplicate()
 var seq: int=int(person.get("input_sequence",0))+1000
 host.player_input.rpc_id(1,seq,Vector2.ZERO,original_yaw,false,false,false,2.0,-3.0,0.35)
 await create_timer(0.15).timeout
 check(is_equal_approx(float(person.look_pitch),0.22) and is_equal_approx(float(person.look_yaw),-0.65),"Host limits seated neck angles to natural ranges")
 check(person.position==original_position and is_equal_approx(float(person.yaw),original_yaw),"Looking leaves seat position and body direction fixed")
 ui.local_server.publish_players(code)
 await create_timer(0.15).timeout
 observer.controller.render(0.3)
 var avatar: VoxelFarmer=observer.actors[str(host.multiplayer.get_unique_id())]
 check(avatar.head.rotation.x>0.1 and avatar.head.rotation.x<=0.22 and avatar.head.rotation.y< -0.3,"Friend sees subtle replicated seated head tilt and turn")
 check(avatar.right_arm.rotation.x< -0.1,"Friend sees seated hand gesture")
 host.player_input.rpc_id(1,seq+1,Vector2.ZERO,original_yaw,false,false,false,NAN,0.0,0.0)
 await create_timer(0.04).timeout
 check(int(person.input_sequence)==seq,"Host rejects nonfinite pose input")
 person["swing"]=0.35
 person["seat_gesture"]=0.35
 for i in range(40):preload("res://Scripts/Multiplayer/valley_motion.gd").step(world,person,0.016,5.0)
 check(is_zero_approx(float(person.swing)) and is_zero_approx(float(person.seat_gesture)),"Both click and gesture timers expire while seated")
 ui.local_server.publish_players(code)
 await create_timer(0.15).timeout
 observer.controller.render(0.3)
 check(absf(avatar.right_arm.rotation.x)<0.01,"Friend sees arm return to resting pose after one click")
 var other: Dictionary=room.players[remote.multiplayer.get_unique_id()]
 other.position=[stool.global_position.x+1,stool.global_position.z]
 remote.request_seat.rpc_id(1,index)
 await create_timer(0.1).timeout
 check(int(other.get("seat",-1))<0,"Second player cannot share one stool")
 world.get_node("GridManager").remove_building(stool.grid_position)
 stool.queue_free()
 await process_frame
 preload("res://Scripts/Multiplayer/valley_motion.gd").step(world,person,0.016,5.0)
 check(int(person.get("seat",-1))<0,"Removed stool releases seated player")
 await stop_guest(remote)
 await stop(host)
 print("PROP SEATING FAILURES: ",failures)
 quit(1 if failures else 0)
