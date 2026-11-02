extends Node3D

var soundscape: Node
var context: Node3D
var waves: AudioStreamPlayer3D
var river: AudioStreamPlayer3D
var stream_flow: AudioStreamPlayer3D
var wind: AudioStreamPlayer
var rainfall: AudioStreamPlayer
var thunder: AudioStreamPlayer3D
var chirp: AudioStreamPlayer3D
var footsteps: AudioStreamPlayer3D
var music: AudioStreamPlayer
var last_lightning = -100.0
var thunder_due = -1.0
var bird_due = 8.0
var step_due = 0.0
var last_position = Vector3.ZERO
var animals: AudioStreamPlayer3D
var harbor: AudioStreamPlayer3D
var interact: AudioStreamPlayer3D
var animal_due = 13.0
var harbor_due = 8.0

func initialize(world: Node3D) -> void:
	context=world
	GameSettings.ensure_buses()
	waves=spatial("ocean",90,true)
	waves.position=Vector3(context.terrain.ocean_x,context.terrain.base_y,context.terrain.center.z)
	river=spatial("waterfall",55,true)
	river.position=context.terrain.waterfall
	stream_flow=spatial("waterfall",35,true)
	stream_flow.position=context.terrain.waterfall+Vector3(12,-6,10)
	stream_flow.volume_db=-25
	thunder=spatial("thunder",300,false)
	chirp=spatial("birds",40,false)
	footsteps=spatial("footsteps",16,false)
	animals=spatial("animals",42,false)
	harbor=spatial("harbor",35,false)
	harbor.global_position=context.get_parent().get_node("TradeBoat").home_position
	interact=spatial("interact",18,false)
	wind=looping("wind","SFX",-29)
	rainfall=looping("rain","SFX",-70)
	var existing: AudioStreamPlayer=get_node_or_null("/root/BackgroundMusic")
	if existing==null or not existing.playing: music=looping("music","Music",-24)
	soundscape=preload("res://Scripts/World/nox_soundscape.gd").new()
	add_child(soundscape)
	for old: Node in [waves,river,stream_flow,wind,rainfall]:old.stop()
	GameSettings.audio()

func stream(id: String,loop: bool) -> AudioStreamWAV:
	var sound: AudioStreamWAV=load("res://Assets/Audio/World/"+id+".wav").duplicate()
	if loop:
		sound.loop_mode=AudioStreamWAV.LOOP_FORWARD
		sound.loop_begin=0
		sound.loop_end=sound.data.size()/2
	return sound

func spatial(id: String,distance: float,loop: bool) -> AudioStreamPlayer3D:
	var node=AudioStreamPlayer3D.new()
	node.stream=stream(id,loop)
	node.bus="SFX"
	node.unit_size=8
	node.max_distance=distance
	node.volume_db=-18 if id!="thunder" else -12
	add_child(node)
	if loop: node.play()
	return node

func looping(id: String,bus_name: String,db: float) -> AudioStreamPlayer:
	var node=AudioStreamPlayer.new()
	node.stream=stream(id,true)
	node.bus=bus_name
	node.volume_db=db
	add_child(node)
	node.play()
	return node

func _process(delta: float) -> void:
	if context==null: return
	var camera: Camera3D=context.get_parent().get_node("CameraPivot/MainCamera")
	var position=camera.global_position
	waves.position.z=clampf(position.z,context.terrain.center.z-170,context.terrain.center.z+170)
	if context.lightning_at!=last_lightning:
		last_lightning=context.lightning_at
		if context.elapsed-last_lightning<2:
			thunder_due=last_lightning+2.5+fmod(last_lightning,3.0)
			thunder.global_position=position+Vector3(60,30,-70)
	if thunder_due>0 and context.elapsed>=thunder_due:
		thunder.play()
		thunder_due=-1
	bird_due-=delta
	if bird_due<=0:
		bird_due=9+fmod(context.elapsed*1.37,19)
		if context.rain<0.3 and context.get_parent().get_node("DayNightCycle").sunlight()>0.1:
			var visible_birds: Array[Node3D]=[]
			for bird: Node3D in context.birds:
				if bird.is_visible_in_tree(): visible_birds.append(bird)
			if not visible_birds.is_empty():
				chirp.global_position=visible_birds[int(context.elapsed)%visible_birds.size()].global_position
				chirp.pitch_scale=0.7+fmod(context.elapsed,0.8)
				chirp.play()
	animal_due-=delta
	harbor_due-=delta
	if animal_due<=0:
		animal_due=18+fmod(context.elapsed,17)
		for building: Node in context.get_parent().get_children():
			if building is Building and building.building_data.needs_drinking_water:
				animals.global_position=building.global_position
				animals.play()
				break
	if harbor_due<=0:
		harbor_due=15+fmod(context.elapsed,12)
		harbor.play()
	step_due-=delta
	var feet: Vector3=context.get_parent().get_node("TownPlayer").global_position
	var walking: bool=context.get_parent().get_node("TownPlayer").walk_mode and bool(context.get_parent().get_node("TownPlayer").motion.get("grounded",true))
	var client: Node=context.get_parent().get_parent().get_node_or_null("ClientUI")
	if client!=null and client.session_active():
		var id: String=str(client.network.multiplayer.get_unique_id())
		if client.actors.has(id): feet=client.actors[id].global_position
		walking=bool(client.controller.predicted.get("grounded",true))
	var seated:=false
	if client!=null and client.session_active():seated=int(client.controller.predicted.get("seat",-1))>=0
	else:seated=context.get_parent().get_node("TownPlayer").scenic_seat>=0 or not context.get_parent().get_node("TownPlayer").walk_mode
	soundscape.tick(context,delta,feet,walking,seated)
	last_position=feet
