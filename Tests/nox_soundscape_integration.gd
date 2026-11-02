extends "res://Tests/friends_save_continue_integration.gd"
func run() -> void:
 var world: Node3D=load("res://Scenes/Game/main.tscn").instantiate()
 world.get_node("SaveManager").save_path="user://nox-sound-test.json"
 root.add_child(world)
 await create_timer(0.5).timeout
 var context: Node3D=world.get_node("WorldAtmosphere")
 var audio: Node3D=context.audio
 check(audio!=null,"Rendered Solo world creates audio")
 check(root.get_node_or_null("BackgroundMusic")==null and audio.music==null,"Old soundtrack and village music fallback are disabled")
 var mix: Node=audio.soundscape
 check(mix.step.bus=="SFX","Footsteps, jump and landing share Sound effects")
 for layer: AudioStreamPlayer in mix.layers.values():check(layer.bus=="Music","Ambient layer follows Music slider")
 check(audio.thunder.bus=="Music" and audio.animals.bus=="Music" and audio.harbor.bus=="Music","Other environmental sounds follow Music")
 check(audio.interact.bus=="SFX","Direct interaction stays under Sound effects")
 audio.set_process(false)
 context.set_process(false)
 var cycle: DayNightCycle=world.get_node("DayNightCycle")
 cycle.enabled=false
 cycle.day_fraction=0.75
 context.rain=0.0
 var center: Vector3=context.terrain.center
 var woods:=center+Vector3(-90,0,0)
 for i in range(180):mix.tick(context,0.1,center,true,false)
 var village_night: float=db_to_linear(mix.layers.night.volume_db)
 for i in range(180):mix.tick(context,0.1,woods,true,false)
 check(absf(db_to_linear(mix.layers.night.volume_db)/village_night-1.04)<0.005,"Forest nighttime gain is four percent above village")
 check(mix.surface_at(world,woods)=="leaves","Forest uses leaf footsteps")
 var dock:=Vector3(context.terrain.village.end.x+8,center.y,context.terrain.dock_z)
 check(mix.surface_at(world,dock)=="wood","Dock uses wood footsteps")
 check(mix.surface_at(world,center+Vector3(-90,20,0))=="rock","High mountains use rock footsteps")
 context.rain=1.0
 for i in range(140):mix.tick(context,0.1,woods,true,false)
 check(db_to_linear(mix.layers.rain_strong.volume_db)>0.20 and db_to_linear(mix.layers.rain_calm.volume_db)<0.001,"Storm favors strong rain")
 context.rain=0.2
 for i in range(140):mix.tick(context,0.1,woods,true,false)
 check(db_to_linear(mix.layers.rain_leaves.volume_db)>0.02 and db_to_linear(mix.layers.rain_strong.volume_db)<0.001,"Light forest rain brings in leaves")
 context.rain=0.0
 cycle.day_fraction=0.45
 context.elapsed=165
 for i in range(80):mix.tick(context,0.1,woods,true,false)
 check(db_to_linear(mix.layers.meadow.volume_db)>0.03,"Post-rain sunset brings soft meadow ambience")
 check(db_to_linear(mix.layers.forest_birds.volume_db)>0.01,"Sparse post-storm bird window plays")
 context.elapsed=210
 for i in range(100):mix.tick(context,0.1,woods,true,false)
 check(db_to_linear(mix.layers.forest_birds.volume_db)<0.001,"Rare forest birds fade outside visit window")
 mix.fires.clear()
 mix.fires.append(center)
 mix.scan=100
 for i in range(50):mix.tick(context,0.1,center+Vector3(2.5,0,0),true,true)
 check(absf(db_to_linear(mix.layers.fire.volume_db)-0.12)<0.001,"Fire reaches full volume at nearby seating distance")
 for i in range(50):mix.tick(context,0.1,center+Vector3(7.5,0,0),true,false)
 check(db_to_linear(mix.layers.fire.volume_db)<0.07,"Fire fades before leaving its small area")
 mix.tick(context,0.1,center+Vector3(10.1,0,0),true,false)
 check(not mix.layers.fire.playing,"Fire cannot be heard beyond ten units and has no lingering tail")
 var before: int=world.get_node("Inventory").money
 for surface: String in ["grass","dirtyground","wood","leaves","rock","sand","gravel","mud","water","snow","tile","metal"]:
  for i in range(10):
   var key:=surface+"_walk"
   var previous: int=mix.previous_clip.get(key,-1)
   mix.play_step(surface,"walk")
   check(mix.previous_clip[key]!=previous,"No consecutive duplicate footstep: "+surface)
 mix.step.stop()
 for i in range(20):mix.tick(context,0.1,woods+Vector3(i*0.1,0,0),true,true)
 check(not mix.step.playing,"Seated player produces no footsteps")
 check(world.get_node("Inventory").money==before,"Soundscape leaves wallets unchanged")
 check(mix.layers.size()==13 and mix.clips.size()>30,"Selected ambience and surface sets loaded")
 world.queue_free()
 await process_frame
 test_port=24939
 var host:=launch(false)
 await wait_join(host)
 code=host.local_room
 host.select_profession.rpc_id(1,"farmer")
 await create_timer(0.25).timeout
 var remote:=guest()
 await wait_join(remote)
 remote.select_profession.rpc_id(1,"woodcutter")
 await create_timer(0.5).timeout
 for peer: ValleyNetwork in [host,remote]:
  var ui: ValleyClientUI=peer.get_node("ClientUI")
  var scene_audio: Node=ui.world.get_node("WorldAtmosphere").audio
  check(scene_audio!=null and scene_audio.soundscape.layers.size()==13,"Friends client loads its own local soundscape")
 await stop_guest(remote)
 await stop(host)
 print("NOX SOUNDS FAILURES: ",failures)
 quit(1 if failures else 0)
