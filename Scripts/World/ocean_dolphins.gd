extends Node3D
## One cosmetic dolphin, deterministic from the existing shared atmosphere clock.
const PERIOD := 120.0
var animal: Node3D
var model: Node3D
var animation: AnimationPlayer
var swim := ""
var splash: CPUParticles3D
var materials: Array[StandardMaterial3D]=[]

static func sighting(time: float, seed_value: int) -> Dictionary:
 var epoch:=floori(maxf(0,time)/PERIOD)
 var rng:=RandomNumberGenerator.new()
 rng.seed=seed_value+epoch*7919+481
 var start:=epoch*PERIOD+rng.randf_range(10,35)
 var duration:=rng.randf_range(8,12)
 var at:=time-start
 return {"active":at>=0 and at<duration,"age":at,"duration":duration,"start":start,"x":rng.randf_range(62,85),"z":rng.randf_range(38,60),"direction":1 if rng.randf()>0.5 else -1,"jump":rng.randf()<0.65}

func configure() -> void:
 animal=Node3D.new()
 animal.name="Dolphin"
 add_child(animal)
 model=load("res://Assets/Models/Dolphin/Dolphin.fbx").instantiate()
 animal.add_child(model)
 model.rotation.x=0.0
 model.scale=Vector3.ONE*1.15
 var texture: Texture2D=load("res://Assets/Models/Dolphin/textures/Dolphin_Albedo.png")
 for mesh: MeshInstance3D in model.find_children("*","MeshInstance3D",true,false):
  var material:=StandardMaterial3D.new()
  material.albedo_texture=texture
  material.texture_filter=BaseMaterial3D.TEXTURE_FILTER_NEAREST
  material.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
  mesh.material_override=material
  mesh.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
  materials.append(material)
 for player: AnimationPlayer in model.find_children("*","AnimationPlayer",true,false):
  animation=player
  for clip: String in player.get_animation_list():
   if clip.to_lower().ends_with("swim"):swim=clip
  animation.speed_scale=0.0
  if not swim.is_empty():animation.play(swim)
 splash=preload("res://Scripts/VFX/village_vfx.gd").emitter(self,"dirt_01",Color(0.75,0.88,0.91,0.25),6,0.5,0.20,0.65)
 splash.emitting=false
 splash.spread=65
 splash.gravity=Vector3(0,-1.5,0)
 animal.hide()

func tick(atmosphere: Node3D) -> void:
 splash.emitting=false
 var event:=sighting(atmosphere.elapsed,atmosphere.seed_value)
 animal.visible=bool(event.active) and atmosphere.rain<0.8
 if not animal.visible:return
 var progress: float=float(event.age)/float(event.duration)
 var terrain: Node3D=atmosphere.terrain
 var z: float=terrain.dock_z+float(event.z)+(progress-0.5)*34.0*float(event.direction)
 var x: float=terrain.village.end.x+float(event.x)+sin(progress*PI)*3.0
 var breach: float=sin(clampf((progress-0.38)/0.25,0,1)*PI)*1.45 if bool(event.jump) else 0.0
 var surface: float=terrain.base_y-0.12
 animal.position=Vector3(x,surface-1.05+sin(progress*PI)*0.72+breach,z)
 splash.position=Vector3(x,surface+0.05,z)
 splash.emitting=bool(event.jump) and ((progress>0.37 and progress<0.43) or (progress>0.61 and progress<0.68))
 animal.rotation.y=0 if int(event.direction)>0 else PI
 var jump_pitch: float=-cos((progress-0.38)/0.25*PI)*0.32 if bool(event.jump) and progress>0.38 and progress<0.63 else 0.0
 model.rotation.x=sin(progress*TAU)*0.09+jump_pitch
 if animation!=null and not swim.is_empty():
  var length:=animation.get_animation(swim).length
  animation.seek(fposmod(float(event.age),maxf(0.01,length)),true)
 var cycle: DayNightCycle=atmosphere.get_parent().get_node("DayNightCycle")
 var brightness:=lerpf(0.25,0.92,smoothstep(0.0,0.3,cycle.sunlight()))
 for material: StandardMaterial3D in materials:material.albedo_color=Color(brightness,brightness,brightness)
