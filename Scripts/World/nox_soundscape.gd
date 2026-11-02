extends Node
## Local-only soundscape: no resource, save or network mutations.
const ROOT := "res://Assets/Audio/NOX/"
var layers: Dictionary={}
var clips: Dictionary={}
var previous_clip: Dictionary={}
var rng:=RandomNumberGenerator.new()
var forest:=0.0
var wet_memory:=0.0
var previous_rain:=0.0
var distance_walked:=0.0
var last_feet:=Vector3.ZERO
var had_feet:=false
var grounded_before:=true
var scan:=0.0
var fires: Array[Vector3]=[]
var small_fires: Array[Vector3]=[]
var step: AudioStreamPlayer

func _ready() -> void:
 rng.randomize()
 step=AudioStreamPlayer.new()
 step.bus="SFX"
 add_child(step)
 for id: String in ["night","sea","rain_calm","rain_strong","rain_leaves","meadow","forest_birds","wind","forest_wind","stream","waterfall","cave","fire"]:
  var player:=AudioStreamPlayer.new()
  var sound: AudioStreamOggVorbis=load(ROOT+id+".ogg").duplicate()
  sound.loop=true
  player.stream=sound
  player.bus="Music"
  player.volume_db=-80
  add_child(player)
  layers[id]=player
 for surface: String in ["grass","dirtyground","wood","leaves","rock","sand","gravel","mud","water","snow","tile","metal"]:
  for action: String in ["walk","run","jump_start","jump_land"]:
   var key:=surface+"_"+action
   var variants: Array[AudioStream]=[]
   for i in range(4):
    var path:=ROOT+key+"_"+str(i)+".ogg"
    if ResourceLoader.exists(path):variants.append(load(path))
   if not variants.is_empty():clips[key]=variants

func gain(id: String, amount: float, delta: float) -> void:
 var player: AudioStreamPlayer=layers[id]
 var level:=lerpf(db_to_linear(player.volume_db),amount,1-exp(-delta*(3.0 if id=="fire" else 0.8)))
 if id=="fire" and amount<=0:level=0.0
 player.volume_db=linear_to_db(maxf(level,0.00001))
 if level>0.0002 and not player.playing:player.play()
 elif level<=0.0002 and amount<=0:player.stop()

func surface_at(world: Node3D, feet: Vector3) -> String:
 var terrain: Node3D=world.get_node("WorldAtmosphere").terrain
 if feet.x>=terrain.village.end.x and absf(feet.z-terrain.dock_z)<TradeBoat.DOCK_HALF_WIDTH:return "wood"
 var grid: GridManager=world.get_node("GridManager")
 var cell:=grid.world_to_grid(feet)
 if grid.is_inside_grid(cell):
  var item:=grid.get_building(cell)
  if item!=null and item.building_data.is_road:return "mud" if previous_rain>0.3 else "dirtyground"
  return "grass"
 if feet.y>terrain.base_y+12:return "rock"
 if feet.x>terrain.village.end.x-2:return "sand"
 return "leaves"

func play_step(surface: String, action: String) -> void:
 var key:=surface+"_"+action
 if not clips.has(key):key=surface+"_walk"
 if not clips.has(key):key="grass_walk"
 var options: Array=clips[key]
 var pick:=rng.randi_range(0,options.size()-1)
 if options.size()>1 and pick==int(previous_clip.get(key,-1)):pick=(pick+1)%options.size()
 previous_clip[key]=pick
 step.stream=options[pick]
 step.pitch_scale=rng.randf_range(0.96,1.04)
 step.volume_db=-23+rng.randf_range(-1.2,1.2)+(2 if action=="jump_land" else 0)
 step.play()

func tick(context: Node3D, delta: float, feet: Vector3, grounded: bool, seated: bool) -> void:
 var world: Node3D=context.get_parent()
 var terrain: Node3D=context.terrain
 var p:=Vector2(feet.x,feet.z)
 var rect: Rect2=terrain.village
 var outside:=maxf(maxf(rect.position.x-p.x,p.x-rect.end.x),maxf(rect.position.y-p.y,p.y-rect.end.y))
 var woods:=smoothstep(0,14,outside) if feet.x<rect.end.x-3 else 0.0
 forest=lerpf(forest,woods,1-exp(-delta*0.6))
 var rain:=clampf(float(context.rain),0,1)
 if rain>0.15:wet_memory=180.0
 else:wet_memory=maxf(0,wet_memory-delta)
 previous_rain=rain
 var cycle: DayNightCycle=world.get_node("DayNightCycle")
 var day:=smoothstep(0.01,0.2,cycle.sunlight())
 var dusk:=smoothstep(0.33,0.43,cycle.day_fraction)*(1-smoothstep(0.49,0.54,cycle.day_fraction))
 var heavy:=smoothstep(0.35,0.85,rain)
 var post:=smoothstep(0,80,wet_memory)*(1-smoothstep(0.05,0.3,rain))
 var shore:=1-smoothstep(5,70,absf(feet.x-terrain.ocean_x))
 gain("night",(1-day)*0.095*(1+forest*0.04)*(1-rain*0.65),delta)
 gain("sea",shore*lerpf(0.055,0.1,1-day),delta)
 gain("rain_calm",rain*(1-heavy)*0.22,delta)
 gain("rain_strong",rain*heavy*0.21,delta)
 gain("rain_leaves",forest*rain*(1-heavy)*0.16,delta)
 gain("meadow",day*dusk*post*lerpf(0.025,0.055,forest),delta)
 # Sparse 18-second visits, never a constant bird chorus or during storms/night.
 var rare:=smoothstep(0,3,fmod(context.elapsed+67,230))*(1-smoothstep(14,18,fmod(context.elapsed+67,230)))
 gain("forest_birds",forest*day*post*rare*0.065,delta)
 gain("wind",lerpf(0.025,0.055,rain)*(1-forest*0.6),delta)
 gain("forest_wind",forest*lerpf(0.035,0.065,rain),delta)
 gain("waterfall",(1-smoothstep(8,52,feet.distance_to(terrain.waterfall)))*0.15,delta)
 gain("stream",(1-smoothstep(5,28,feet.distance_to(terrain.waterfall+Vector3(12,-6,10))))*0.08,delta)
 var cave:=0.0
 for wall: Rect2 in terrain.cave_bounds:
  cave=maxf(cave,1-smoothstep(0,9,p.distance_to(wall.get_center())))
 gain("cave",cave*0.055,delta)
 scan-=delta
 if scan<=0:
  scan=1.0
  fires.clear()
  small_fires.clear()
  for item: Node in world.get_children():
   if item is Building and item.is_operational():
    if item.get_building_type()=="campfire":fires.append(item.global_position)
    elif item.get_building_type() in ["fire_oven","fire_forge","fire_torch"]:small_fires.append(item.global_position)
 var fire_gain:=0.0
 for at: Vector3 in fires:fire_gain=maxf(fire_gain,pow(1-smoothstep(2.8,10.0,Vector2(feet.x-at.x,feet.z-at.z).length()),2)*0.12)
 for at: Vector3 in small_fires:fire_gain=maxf(fire_gain,(1-smoothstep(0.7,3.0,Vector2(feet.x-at.x,feet.z-at.z).length()))*0.025)
 gain("fire",fire_gain,delta)
 var traveled:=feet.distance_to(last_feet) if had_feet else 0.0
 var surface:=surface_at(world,feet)
 if had_feet and not seated:
  if grounded and not grounded_before:play_step(surface,"jump_land");distance_walked=0
  elif not grounded and grounded_before:play_step(surface,"jump_start");distance_walked=0
  elif grounded and traveled<1.5:
   distance_walked+=traveled
   var speed:=traveled/maxf(0.001,delta)
   if traveled>0.002 and distance_walked>=(1.65 if speed>6 else 1.3):
    play_step(surface,"run" if speed>6 else "walk")
    distance_walked=0
 else:distance_walked=0
 grounded_before=grounded
 had_feet=true
 last_feet=feet
