extends Node3D
## Five inexpensive cosmetic sprites at most, following the shared world clock.
const PERIOD:=55.0
var bugs: Array[Sprite3D]=[]
var anchor:=Vector3.ZERO
var phases: Array[float]=[]
var count:=0
var epoch:=-1
var alpha:=0.0
var planned:=false

func configure() -> void:
 for i in range(5):
  var bug:=Sprite3D.new()
  bug.texture=preload("res://Assets/VFX/EdgeLoopRepeat/fireflies.png")
  bug.hframes=4
  bug.vframes=2
  bug.pixel_size=0.018
  bug.billboard=BaseMaterial3D.BILLBOARD_ENABLED
  bug.shaded=false
  bug.no_depth_test=false
  bug.texture_filter=BaseMaterial3D.TEXTURE_FILTER_NEAREST
  bug.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
  add_child(bug)
  bugs.append(bug)
  phases.append(i*2.399)
  bug.hide()

func choose(context: Node3D, observer: Vector3, next_epoch: int) -> void:
 epoch=next_epoch
 planned=false
 var rng:=RandomNumberGenerator.new()
 rng.seed=context.seed_value+epoch*437+1027
 var terrain: Node3D=context.terrain
 var options: Array[Vector3]=[]
 for perch: Vector3 in terrain.perches:
  var at:=Vector3(perch.x,0,perch.z)
  if terrain.village.grow(5).has_point(Vector2(at.x,at.z)) or at.x>terrain.village.end.x-4:continue
  if Vector2(at.x-observer.x,at.z-observer.z).length()>24:continue
  at.y=terrain.height_at(at.x,at.z)
  if at.y>terrain.base_y+15 or not terrain.walkable_point(at):continue
  options.append(at)
 if options.is_empty():return
 anchor=options[rng.randi_range(0,options.size()-1)]+Vector3(1.7,0,0)
 var roll:=rng.randf()
 count=rng.randi_range(4,5) if roll<0.23 else rng.randi_range(2,3)
 for i in range(5):phases[i]=rng.randf_range(0,TAU)
 planned=true

func tick(context: Node3D, delta: float) -> void:
 var observer: Vector3=context.get_parent().get_node("CameraPivot/MainCamera").global_position
 var client: Node=context.get_parent().get_parent().get_node_or_null("ClientUI")
 if client!=null and client.session_active():
  var own:=str(client.network.multiplayer.get_unique_id())
  if client.actors.has(own):observer=client.actors[own].global_position
 else:
  var player: Node3D=context.get_parent().get_node("TownPlayer")
  if player.walk_mode:observer=player.global_position
 var time: float=context.elapsed
 var next_epoch:=floori(time/PERIOD)
 if not planned or next_epoch!=epoch or observer.distance_to(anchor)>38:choose(context,observer,next_epoch)
 var light: float=context.get_parent().get_node("DayNightCycle").sunlight()
 var night:=1-smoothstep(0.02,0.2,light)
 var window:=fmod(time,PERIOD)
 var visit:=smoothstep(0,5,window)*(1-smoothstep(34,43,window))
 var distance:=1-smoothstep(18,30,observer.distance_to(anchor))
 var target:=night*visit*distance*(1-smoothstep(0.3,0.65,float(context.rain))) if planned else 0.0
 alpha=lerpf(alpha,target,1-exp(-delta*1.1))
 for i in range(bugs.size()):
  var bug:=bugs[i]
  bug.visible=planned and i<count and alpha>0.005
  if not bug.visible:continue
  var phase:=phases[i]
  var drift:=Vector3(sin(time*0.18+phase)*2.3+cos(time*0.09+phase)*0.6,0,cos(time*0.14+phase)*2.1)
  var at:=anchor+drift
  at.y=context.terrain.height_at(at.x,at.z)+0.8+(sin(time*0.32+phase)+1)*0.5
  bug.global_position=at
  bug.frame=(i%2)*4+posmod(floori(time*3+phase),4)
  var pulse:=0.55+0.45*pow(0.5+0.5*sin(time*1.1+phase),2)
  bug.modulate=Color(1,1,1,alpha*pulse)
  bug.scale=Vector3.ONE*(0.7+i*0.06)
