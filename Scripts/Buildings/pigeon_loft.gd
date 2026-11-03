extends YardCoop
class_name PigeonLoft
var fed_day:=-1
var fed_count:=0
func flock_state() -> Dictionary:
 var result:=super.flock_state()
 result["fed_day"]=fed_day
 result["fed_count"]=fed_count
 return result
func restore_flock(data: Dictionary) -> void:
 super.restore_flock(data)
 fed_day=int(data.get("fed_day",-1))
 fed_count=clampi(int(data.get("fed_count",0)),0,LIMIT)
func needed() -> int:
 if not is_inside_tree():return flock.size()
 return maxi(0,flock.size()-fed_count) if fed_day==get_parent().get_node("DayNightCycle").day else flock.size()
func production_status() -> String:return "Pigeon Loft · %s/8 pigeons · %s"%[flock.size(),"Fed today" if needed()==0 and not flock.is_empty() else "Buy pigeons from Store" if flock.is_empty() else "Daily feed + water"]
func build_workshop_visual() -> void:
 set_meta("preserve_model_proportions",true)
 var wood:=Color("a97848")
 for x in [-1.65,1.65]:
  for z in [-0.8,0.8]:FarmVisuals.box(self,Vector3(x,0.85,z),Vector3(0.18,1.7,0.18),Color("65442d"))
 FarmVisuals.box(self,Vector3(0,1.72,0),Vector3(3.8,0.18,2.2),Color("765032"))
 FarmVisuals.box(self,Vector3(0,2.85,0),Vector3(3.6,2.15,1.8),wood)
 for row in range(2):
  for col in range(4):
   var x: float=-1.35+col*0.9
   var y: float=2.25+row*0.86
   FarmVisuals.box(self,Vector3(x,y,0.914),Vector3(0.55,0.58,0.035),Color("202820"))
   FarmVisuals.box(self,Vector3(x,y-0.34,1.1),Vector3(0.78,0.10,0.66),Color("c69a63"))
   FarmVisuals.box(self,Vector3(x-0.32,y,0.94),Vector3(0.07,0.7,0.06),Color("d2ad78"))
   FarmVisuals.box(self,Vector3(x+0.32,y,0.94),Vector3(0.07,0.7,0.06),Color("d2ad78"))
 for side in [-1,1]:
  var roof:=FarmVisuals.box(self,Vector3(side*0.95,4.08,0),Vector3(2.25,0.15,2.5),Color("496c64"))
  roof.rotation.z=-side*0.35
 FarmVisuals.box(self,Vector3(0,4.46,0),Vector3(0.16,0.12,2.5),Color("c4a478"))
 FarmVisuals.box(self,Vector3(0,0.15,2.6),Vector3(1.6,0.3,0.65),Color("8b623d"))
 for i in range(7):FarmVisuals.box(self,Vector3(-0.6+i*0.2,0.32,2.6),Vector3(0.1,0.05,0.12),Color("dec27e"))
 var parts:=get_children()
 var model:=Node3D.new()
 model.set_meta("preserve_model_proportions",true)
 add_child(model)
 for part: Node in parts:
  if part is MeshInstance3D:part.reparent(model,false)
func _process(_delta: float) -> void:
 render_flock()
 var save: Node=get_parent().get_node("SaveManager")
 if not save.authoritative or save.loading or not is_operational() or flock.is_empty():return
 var amount:=needed()
 if amount>0 and feed_stock>=amount and drinking_water>=amount:
  var previous:=fed_day
  var previous_count:=fed_count
  fed_count=(fed_count if fed_day==get_parent().get_node("DayNightCycle").day else 0)+amount
  feed_stock-=amount;drinking_water-=amount
  fed_day=get_parent().get_node("DayNightCycle").day
  if not save.save_game():feed_stock+=amount;drinking_water+=amount;fed_day=previous;fed_count=previous_count
  else:livestock_suppliers.clear();preload("res://Scripts/Multiplayer/valley_livestock.gd").publish_soon(self)
func render_flock() -> void:
 super.render_flock()
 if not is_inside_tree():return
 var time: float=get_parent().get_node("WorldAtmosphere").elapsed
 var day: float=get_parent().get_node("DayNightCycle").day_fraction
 for bird: Dictionary in flock:
  var id:=str(bird.id)
  if not flock_sprites.has(id):continue
  if not str(bird.get("library_model","")).is_empty():
   var value: Node3D=flock_sprites[id]
   var place:=posmod(int(bird.id)-1,8)
   var shelf:=to_global(Vector3(-1.35+(place%4)*0.9,2.25+(place/4)*0.86-0.34,1.25))
   if fmod(time+place*7,100)<25 and day<0.4:
    value.global_position=shelf
    value.pose(time,0,0.3 if fmod(time,8)<2 else 0)
   continue
  var sprite: AnimatedSprite3D=flock_sprites[id]
  var slot:=posmod(int(bird.id)-1,8)
  var perch:=to_global(Vector3(-1.35+(slot%4)*0.9,2.25+(slot/4)*0.86-0.06,1.25))
  perch.y+=get_parent().get_node("FarmWork").height()-global_position.y
  var t:=fmod(time+slot*7,100)
  if day>0.4:
   if day>0.455:sprite.global_position=(home_point(int(bird.id))+Vector3.UP*0.35).lerp(perch,smoothstep(0.455,0.46,day))
   sprite.play("walk_south")
  elif t<25 or t>80 or day<0.08:
   sprite.global_position=perch+global_basis*Vector3(sin(time*0.8+slot)*0.12,0,0)
   sprite.speed_scale=0.45
   sprite.play("walk_east" if cos(time*0.8+slot)>0.3 else "walk_west" if cos(time*0.8+slot)< -0.3 else "idle_south")
  elif t<30 or t>75:
   # Short step/hop between landing shelf and the clear ground at its home.
   var blend:=smoothstep(25,30,t) if t<30 else 1-smoothstep(75,80,t)
   sprite.global_position=perch.lerp(home_point(int(bird.id))+Vector3.UP*0.35,blend)
   sprite.play("walk_south")
  else:
   var route:=bird_route(int(bird.id),floori(time/100.0))
   var progress: float=(1-absf((t-30)/45.0*2-1))*(route.size()-1)
   var index:=mini(route.size()-1,maxi(0,floori(progress)))
   sprite.global_position=route[index].lerp(route[mini(index+1,route.size()-1)],fmod(maxf(0,progress),1))+Vector3.UP*0.35
   if fmod(t,8)<2:sprite.play("eat_south")
