extends Node3D
## Cosmetic sprite crow: local rendering, shared clock and deterministic visit plans.
const PERIOD:=100.0
var bird: Sprite3D
var start:=Vector3.ZERO
var destination:=Vector3.ZERO
var departure:=Vector3.ZERO
var epoch:=-1
var kind:=""
var planned:=false

func configure() -> void:
 bird=Sprite3D.new()
 bird.texture=preload("res://Assets/Models/Crow/Crow.png")
 bird.hframes=7
 bird.vframes=6
 bird.pixel_size=0.016
 bird.billboard=BaseMaterial3D.BILLBOARD_ENABLED
 bird.texture_filter=BaseMaterial3D.TEXTURE_FILTER_NEAREST
 bird.shaded=false
 bird.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
 add_child(bird)
 bird.hide()

func choose(context: Node3D, index: int) -> void:
 epoch=index
 planned=false
 var rng:=RandomNumberGenerator.new()
 rng.seed=context.seed_value+index*7823+4351
 var cycle: DayNightCycle=context.get_parent().get_node("DayNightCycle")
 var dusk:=cycle.day_fraction>0.37 and cycle.day_fraction<0.54
 var dawn:=cycle.day_fraction<0.13 or cycle.day_fraction>0.94
 var options: Array[Dictionary]=[]
 for item: Node in context.get_parent().get_children():
  if not item is Building or not item.construction.is_empty() or not item.is_operational():continue
  var bounds:=FarmWork.prop_bounds(item)
  if bounds.size.y<0.15:continue
  var at: Vector3=item.to_global(Vector3(bounds.get_center().x,bounds.end.y+0.12,bounds.get_center().z))
  if at.y>context.terrain.base_y+16:continue
  options.append({"at":at,"kind":item.get_building_type()})
 for at: Vector3 in context.terrain.perches:options.append({"at":at,"kind":"tree"})
 if (dusk or dawn) and rng.randf()<0.5:
  kind="ocean"
  var terrain: Node3D=context.terrain
  destination=Vector3(terrain.ocean_x+8,terrain.base_y+7,terrain.dock_z+rng.randf_range(-28,28))
 elif not options.is_empty():
  # Nearby landings change each visit; visible props are preferred over distant trees.
  var props: Array[Dictionary]=[]
  for option: Dictionary in options:
   if str(option.kind)!="tree":props.append(option)
  var pool: Array[Dictionary]=props if not props.is_empty() and rng.randf()<0.7 else options
  var selected: Dictionary=pool[rng.randi_range(0,pool.size()-1)]
  destination=selected.at
  kind=selected.kind
 else:return
 var angle:=rng.randf_range(0,TAU)
 start=destination+Vector3(cos(angle)*20,6,sin(angle)*20)
 departure=destination+Vector3(-cos(angle)*25,8,-sin(angle)*25)
 planned=true

func tick(context: Node3D) -> void:
 var time: float=context.elapsed
 var index:=floori(time/PERIOD)
 if not planned or epoch!=index:choose(context,index)
 var t:=fmod(time,PERIOD)
 var light: float=context.get_parent().get_node("DayNightCycle").sunlight()
 var dawn: bool=context.get_parent().get_node("DayNightCycle").day_fraction>0.94
 bird.visible=planned and t>9 and t<66 and context.rain<0.6 and (light>0.015 or dawn)
 if not bird.visible:return
 var flight:=true
 var at:=destination
 var moving:=Vector3.ZERO
 if kind=="ocean":
  var fraction:=clampf((t-9)/57.0,0,1)
  at=start.lerp(departure,fraction)+Vector3(0,sin(t*0.6)*0.35,0)
  moving=departure-start
 elif t<21:
  var fraction:=smoothstep(9,21,t)
  at=start.lerp(destination,fraction)
  at.y+=sin(fraction*PI)*1.8
  moving=destination-start
 elif t<50:
  flight=false
 elif t<66:
  var fraction:=smoothstep(50,66,t)
  at=destination.lerp(departure,fraction)
  moving=departure-destination
 bird.global_position=at
 bird.flip_h=moving.x<0 if flight else sin(epoch*2.3)<0
 # Last row holds the full wing cycle; standing/pecking frames use the top rows.
 bird.frame=35+posmod(floori(t*7),7) if flight else posmod(floori(t*2),7) if fmod(t,9)<4 else 7+posmod(floori(t*2),5)
 bird.modulate=Color(1,1,1,smoothstep(9,12,t)*(1-smoothstep(62,66,t)))
