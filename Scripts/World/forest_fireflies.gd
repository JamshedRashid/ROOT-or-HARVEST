extends Node3D
## Up to five widely separated, inexpensive night-time forest patches.
const PERIOD:=55.0
const MAX_PATCHES:=5
const BUGS_PER_PATCH:=20
var bugs: Array[Sprite3D]=[]
var phases: Array[float]=[]
var heights: Array[float]=[]
var patches: Array[Dictionary]=[]
var anchor:=Vector3.ZERO
var count:=0
var epoch:=-1
var alpha:=0.0
var planned:=false
func configure() -> void:
 for i in range(MAX_PATCHES*BUGS_PER_PATCH):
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
  heights.append(1.0)
  bug.hide()
func choose(context: Node3D, observer: Vector3, next_epoch: int) -> void:
 epoch=next_epoch
 planned=false
 patches.clear()
 count=0
 var rng:=RandomNumberGenerator.new()
 rng.seed=context.seed_value+epoch*437+1027
 var terrain: Node3D=context.terrain
 var options: Array[Vector3]=[]
 for perch: Vector3 in terrain.perches:
  var angle:=rng.randf_range(0,TAU)
  var offset:=Vector3(cos(angle),0,sin(angle))*rng.randf_range(3.0,6.0)
  var at:=Vector3(perch.x,0,perch.z)+offset
  if terrain.village.grow(10).has_point(Vector2(at.x,at.z)) or at.x>terrain.village.end.x-4:continue
  at.y=terrain.height_at(at.x,at.z)
  if at.y>terrain.base_y+15 or not terrain.walkable_point(at):continue
  options.append(at)
 var desired:=rng.randi_range(4,5)
 for group in range(desired):
  var best:=-1
  var score:=-INF
  for i in range(options.size()):
   var at:=options[i]
   var distance:=INF
   for patch: Dictionary in patches:distance=minf(distance,Vector2(at.x-patch.anchor.x,at.z-patch.anchor.z).length())
   if distance<28:continue
   # First two patches favour deep forest; the others fill widely separated gaps.
   var deep: bool=not terrain.village.grow(65).has_point(Vector2(at.x,at.z))
   var observer_distance:=Vector2(at.x-observer.x,at.z-observer.z).length()
   var rank: float=rng.randf_range(0,35)
   if group==0:rank-=absf(observer_distance-32.0)*2.0
   elif group==1 and deep:rank+=200.0
   else:rank+=minf(distance,110.0)
   if rank>score:score=rank;best=i
  if best<0:break
  var amount:=rng.randi_range(16,20) if group==1 and rng.randf()<0.6 else rng.randi_range(5,10)
  patches.append({"anchor":options[best],"count":amount,"alpha":0.0})
  count+=amount
 for i in range(bugs.size()):
  phases[i]=rng.randf_range(0,TAU)
  # Alternate low and higher flight bands, with a slow vertical drift in both.
  heights[i]=rng.randf_range(0.7,1.7) if i%3==0 else rng.randf_range(2.0,4.8)
 planned=not patches.is_empty()
 if planned:anchor=patches[0].anchor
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
 if next_epoch!=epoch:choose(context,observer,next_epoch)
 # Use signed solar elevation: sunlight() clamps dusk/night/dawn to zero.
 var elevation:=sin(float(context.get_parent().get_node("DayNightCycle").day_fraction)*TAU)
 var night:=smoothstep(0.35,0.55,-elevation)
 alpha=0
 for group in range(patches.size()):
  var patch: Dictionary=patches[group]
  var window:=fposmod(time+group*9,PERIOD)
  var visit:=smoothstep(0,3,window)*(1-smoothstep(50,55,window))
  var distance:=1-smoothstep(55,85,observer.distance_to(patch.anchor))
  var target:=night*visit*distance*(1-smoothstep(0.3,0.65,float(context.rain)))
  patch.alpha=lerpf(float(patch.alpha),target,1-exp(-delta*1.1)) if night>0.0 else 0.0
  alpha=maxf(alpha,float(patch.alpha))
 for i in range(bugs.size()):
  var group:=i/BUGS_PER_PATCH
  var local:=i%BUGS_PER_PATCH
  var bug:=bugs[i]
  bug.visible=night>0.0 and group<patches.size() and local<int(patches[group].count) and float(patches[group].alpha)>0.005
  if not bug.visible:continue
  var patch: Dictionary=patches[group]
  var phase:=phases[i]
  var radius:=3.0+local*0.39
  var drift:=Vector3(sin(time*0.18+phase)*radius+cos(time*0.09+phase)*0.6,0,cos(time*0.14+phase)*radius)
  var at: Vector3=patch.anchor+drift
  at.y=context.terrain.height_at(at.x,at.z)+heights[i]+sin(time*0.32+phase)*0.5
  bug.global_position=at
  bug.frame=(i%2)*4+posmod(floori(time*3+phase),4)
  var pulse:=0.55+0.45*pow(0.5+0.5*sin(time*1.1+phase),2)
  bug.modulate=Color(1,1,1,float(patch.alpha)*pulse)
  bug.scale=Vector3.ONE*(0.7+local%5*0.06)
