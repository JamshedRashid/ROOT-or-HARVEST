extends Node3D

const Terrain = preload("res://Scripts/World/world_terrain.gd")
const Visuals = preload("res://Scripts/World/world_visuals.gd")
var terrain: Node3D
var elapsed = 0.0
var weather = "sunny"
var weather_until = 420.0
var weather_round = 0
var seed_value = 182026
var event = {"kind":"none","start":-100.0,"seed":0}
var next_star = 120.0
var lightning_at = -100.0
var next_lightning = 80.0
var rain = 0.0
var cloud = 0.2
var refresh = 0.0
var sky_material: ShaderMaterial
var water_material: ShaderMaterial
var stars: Array[MeshInstance3D]=[]
var birds: Array[Node3D]=[]
var robins: Node3D
var puddles: Array[MeshInstance3D]=[]
var rain_particles: CPUParticles3D
var wet_materials: Array[StandardMaterial3D]=[]
var audio: Node3D
var quality = 1
var light_refresh = 0.0
var rainbow: MeshInstance3D
var lightning: Node3D
var library_fauna: Node3D
var wildlife: Node3D
var crow: Node3D
var fireflies: Node3D
var dolphins: Node3D
var moonlight: DirectionalLight3D
var was_wet = false
var rainbow_until = -1.0

func _ready() -> void:
	terrain=Terrain.new()
	terrain.name="ExplorationTerrain"
	terrain.configure_bounds(get_parent())
	# Terrain expects the same world parent as the existing ground and dock.
	get_parent().add_child.call_deferred(terrain)
	initialize.call_deferred()

func initialize() -> void:
	if sky_material != null: return
	terrain.configure()
	quality=clampi(int(GameSettings.read("display","world_quality",1)),0,2)
	# A replica is temporarily hidden by profession selection, not a headless room.
	if DisplayServer.get_name()=="headless" or (authoritative() and not get_parent().visible): return
	var old: Node3D=get_parent().get_node("VillageLandscape")
	old.hide()
	get_parent().get_node("TradeBoat").river_passage.hide()
	var holder: WorldEnvironment=get_parent().get_node("VillageLight")
	var sky=Sky.new()
	# Clock/cloud uniforms change every frame; use the dynamic radiance filter.
	sky.process_mode = Sky.PROCESS_MODE_REALTIME
	sky_material=ShaderMaterial.new()
	sky_material.shader=load("res://Assets/Shaders/valley_sky.gdshader")
	preload("res://Scripts/World/sky_cloud_library.gd").configure(sky_material,weather_round,quality)
	sky.sky_material=sky_material
	holder.environment.sky=sky
	holder.environment.background_mode=Environment.BG_SKY
	get_parent().get_node("CameraPivot/MainCamera").environment=holder.environment
	holder.environment.fog_enabled=true
	holder.environment.fog_density=atmospheric_density(0.0012)
	holder.environment.fog_sky_affect=0.08
	holder.environment.fog_light_color=Color("a5b6c1")
	var ocean=MeshInstance3D.new()
	ocean.name="Ocean"
	var plane=PlaneMesh.new()
	plane.size=Vector2(1400,1800)
	plane.subdivide_width=80
	plane.subdivide_depth=80
	ocean.mesh=plane
	ocean.position=Vector3(terrain.ocean_x+690,terrain.base_y-0.12,terrain.center.z)
	water_material=ShaderMaterial.new()
	water_material.shader=load("res://Assets/Shaders/valley_water.gdshader")
	water_material.set_shader_parameter("shore_x",terrain.ocean_x)
	ocean.material_override=water_material
	add_child(ocean)
	# Animate the existing river surface as well, preserving dock/trade coordinates.
	var river: Node=get_parent().get_node("TradeBoat")
	for node: Node in river.get_children():
		if node is MeshInstance3D and node.mesh is BoxMesh and node.mesh.size.z>1000:
			if node.mesh.size.x>5: node.material_override=water_material
			elif node.mesh.size.x<1.1: node.hide()
	var fall: MeshInstance3D=terrain.get_node_or_null("Waterfall")
	if fall!=null: fall.material_override=water_material
	for index in range(5):
		var puddle=MeshInstance3D.new()
		var mesh=CylinderMesh.new()
		mesh.top_radius=0.7+index*0.1
		mesh.bottom_radius=mesh.top_radius
		mesh.height=0.025
		mesh.radial_segments=12
		puddle.mesh=mesh
		var mat: ShaderMaterial=water_material.duplicate()
		mat.set_shader_parameter("wave_scale",0.02)
		mat.set_shader_parameter("shore_x",-10000.0)
		puddle.material_override=mat
		var x: float=terrain.center.x-14+index*7
		var z: float=terrain.village.end.y+9+index%2*3
		puddle.position=Vector3(x,terrain.height_at(x,z)+0.025,z)
		puddle.scale.z=0.6
		add_child(puddle)
		puddles.append(puddle)
	make_rain()
	make_birds()
	dolphins=preload("res://Scripts/World/ocean_dolphins.gd").new()
	dolphins.name="OceanDolphins"
	add_child(dolphins)
	dolphins.configure()
	wildlife=preload("res://Scripts/World/forest_wildlife.gd").new()
	wildlife.name="ForestWildlife"
	add_child(wildlife)
	wildlife.configure()
	library_fauna=preload("res://Scripts/World/library_fauna.gd").new()
	add_child(library_fauna)
	library_fauna.configure()
	fireflies=preload("res://Scripts/World/forest_fireflies.gd").new()
	fireflies.name="ForestFireflies"
	add_child(fireflies)
	fireflies.configure()
	crow=preload("res://Scripts/World/crow_visits.gd").new()
	crow.name="CrowVisits"
	add_child(crow)
	crow.configure()
	make_rainbow()
	make_lightning()
	moonlight=DirectionalLight3D.new()
	moonlight.light_color=Color("8eabd6")
	moonlight.light_energy=0.025
	add_child(moonlight)
	for index in range(12):
		var trail=MeshInstance3D.new()
		var mesh=BoxMesh.new()
		mesh.size=Vector3(0.1,0.1,8)
		trail.mesh=mesh
		var mat=StandardMaterial3D.new()
		mat.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
		mat.albedo_color=Color("d5edff")
		mat.emission_enabled=true
		mat.emission=Color("aad7ff")
		trail.material_override=mat
		trail.hide()
		add_child(trail)
		stars.append(trail)
	audio=load("res://Scripts/World/world_audio.gd").new()
	add_child(audio)
	audio.initialize(self)

func authoritative() -> bool:
	return get_parent().get_node("SaveManager").authoritative

func save_state() -> Dictionary:
	return {"version":1,"elapsed":elapsed,"weather":weather,"until":weather_until,"round":weather_round,"seed":seed_value,"event":event.duplicate(true),"next_star":next_star,"lightning":lightning_at,"next_lightning":next_lightning,"rain":rain,"cloud":cloud}

func restore(data: Dictionary) -> void:
	if data.is_empty(): return
	elapsed=maxf(0,float(data.get("elapsed",0)))
	weather=str(data.get("weather","sunny"))
	if not weather in ["sunny","cloudy","rainy","thunderstorm"]: weather="sunny"
	rain=clampf(float(data.get("rain",0)),0,1)
	cloud=clampf(float(data.get("cloud",0.2)),0,1)
	weather_until=float(data.get("until",elapsed+420))
	weather_round=int(data.get("round",0))
	seed_value=int(data.get("seed",182026))
	event=data.get("event",{"kind":"none","start":-100.0,"seed":0}).duplicate(true)
	next_star=float(data.get("next_star",elapsed+120))
	lightning_at=float(data.get("lightning",-100))
	next_lightning=float(data.get("next_lightning",elapsed+80))

func tick_authority() -> void:
	var rng=RandomNumberGenerator.new()
	rng.seed=seed_value+weather_round*3719
	if elapsed>=weather_until:
		weather_round+=1
		var roll=rng.randf()
		# About one wet interval per 5-10 hour-long game days; storms rarer.
		weather="thunderstorm" if roll<0.003 else "rainy" if roll<0.022 else "cloudy" if roll<0.28 else "sunny"
		weather_until=elapsed+rng.randf_range(360,780)
	var cycle: DayNightCycle=get_parent().get_node("DayNightCycle")
	if elapsed>=next_star:
		rng.seed=seed_value+int(next_star)*13
		next_star=elapsed+rng.randf_range(80,210)
		if cycle.sunlight()<0.02 and rain<0.1:
			var roll=rng.randf()
			event={"kind":"shower" if roll<0.015 else "bright" if roll<0.13 else "small","start":elapsed+2.5,"seed":rng.randi_range(1,1000000)}
	if weather=="thunderstorm" and elapsed>=next_lightning:
		rng.seed=seed_value+int(next_lightning)
		lightning_at=elapsed+2.5
		next_lightning=elapsed+rng.randf_range(35,100)

func _process(delta: float) -> void:
	if not is_instance_valid(terrain) or terrain.village.size==Vector2.ZERO: return
	if get_parent().get_node("SaveManager").loading: return
	elapsed+=delta
	if authoritative(): tick_authority()
	# Client time is prediction from the most recent host snapshot, corrected every snapshot.
	else:
		var cycle: DayNightCycle=get_parent().get_node("DayNightCycle")
		cycle.day_fraction=fposmod(cycle.day_fraction+delta/cycle.cycle_seconds,1.0)
		cycle.apply_lighting()
	rain=move_toward(rain,1.0 if weather=="thunderstorm" else 0.5 if weather=="rainy" else 0.0,delta/25.0)
	cloud=move_toward(cloud,0.95 if weather=="thunderstorm" else 0.8 if weather=="rainy" else 0.65 if weather=="cloudy" else 0.2,delta/35)
	refresh-=delta
	if refresh<=0:
		refresh=0.5
		refresh_buildings()
	var boat: TradeBoat=get_parent().get_node("TradeBoat")
	if not authoritative():
		if boat.state!="IDLE": boat.elapsed=minf(boat.elapsed+delta,boat.duration())
		boat.phase+=delta
		boat.update_visual(delta)
	if sky_material==null: return
	visuals(delta)

func refresh_buildings() -> void:
	var grid: GridManager=get_parent().get_node("GridManager")
	var seen: Dictionary={}
	for value: Variant in grid.occupied_positions.values():
		if not is_instance_valid(value) or value.is_queued_for_deletion() or seen.has(value.get_instance_id()): continue
		seen[value.get_instance_id()]=true
		var building: Building=value
		Visuals.resize(building)
		if building is StorageBuilding: Visuals.storage(building)
		if building is WoodTree and is_instance_valid(building.canopy):
			building.canopy.position.y=get_parent().get_node("FarmWork").height()-building.global_position.y
			building.canopy.rotation.z=sin(elapsed*0.7+building.grid_position.x)*0.008*(1+rain*3)

func make_rain() -> void:
	rain_particles=CPUParticles3D.new()
	rain_particles.amount=450
	rain_particles.lifetime=1.4
	rain_particles.emission_shape=CPUParticles3D.EMISSION_SHAPE_BOX
	rain_particles.emission_box_extents=Vector3(16,0.5,16)
	rain_particles.direction=Vector3(0,-1,0)
	rain_particles.spread=4
	rain_particles.initial_velocity_min=16
	rain_particles.initial_velocity_max=20
	var drop=BoxMesh.new()
	drop.size=Vector3(0.012,0.32,0.012)
	var mat=StandardMaterial3D.new()
	mat.albedo_color=Color("97b4ca")
	drop.material=mat
	rain_particles.mesh=drop
	rain_particles.emitting=false
	add_child(rain_particles)

func make_lightning() -> void:
	lightning=Node3D.new()
	lightning.position=Vector3(terrain.ocean_x+110,45,terrain.center.z-80)
	add_child(lightning)
	for index in range(5):
		var bolt=FarmVisuals.box(lightning,Vector3(3*(index%2),index*7,0),Vector3(0.25,8,0.25),Color("dceeff"))
		bolt.rotation.z=0.38 if index%2 else -0.38
		var mat: StandardMaterial3D=bolt.mesh.material
		mat.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
		mat.emission_enabled=true
		mat.emission=Color("bfd8ff")
	lightning.hide()

func make_rainbow() -> void:
	var st=SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var colors=[Color("cf685d"),Color("dfad61"),Color("d5cf80"),Color("79b995"),Color("769ec1"),Color("9b8bbc")]
	for band in range(6):
		for index in range(40):
			var a=float(index)/40*PI
			var b=float(index+1)/40*PI
			for pair: Vector2 in [Vector2(a,40+band*0.65),Vector2(b,40+band*0.65),Vector2(a,40+(band+1)*0.65),Vector2(a,40+(band+1)*0.65),Vector2(b,40+band*0.65),Vector2(b,40+(band+1)*0.65)]:
				st.set_color(Color(colors[band],0.28))
				st.add_vertex(Vector3(cos(pair.x)*pair.y,sin(pair.x)*pair.y,0))
	st.generate_normals()
	rainbow=MeshInstance3D.new()
	rainbow.mesh=st.commit()
	var mat=StandardMaterial3D.new()
	mat.vertex_color_use_as_albedo=true
	mat.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.cull_mode=BaseMaterial3D.CULL_DISABLED
	rainbow.material_override=mat
	rainbow.position=Vector3(terrain.ocean_x+120,terrain.base_y+10,terrain.center.z-70)
	rainbow.rotation.y=PI/2
	add_child(rainbow)
	rainbow.hide()

func make_birds() -> void:
	robins=preload("res://Scripts/World/robin_visits.gd").new()
	robins.name="RobinVisits"
	add_child(robins)
	robins.configure(self)

func bird_perch(index: int,epoch: int) -> Vector3:
	if is_instance_valid(robins): return robins.destination(self,index,epoch).at
	return terrain.center+Vector3(0,8,0)

func visuals(delta: float) -> void:
	if is_instance_valid(crow):crow.tick(self)
	if is_instance_valid(fireflies):fireflies.tick(self,delta)
	if is_instance_valid(dolphins): dolphins.tick(self)
	if is_instance_valid(wildlife): wildlife.tick(self)
	var cycle: DayNightCycle=get_parent().get_node("DayNightCycle")
	cycle.shadows_allowed=quality>0
	if MobileRuntime.enabled():
		var shadow_distance := 80.0 if quality < 2 else 125.0
		if cycle.sun.directional_shadow_max_distance != shadow_distance:
			cycle.sun.directional_shadow_max_distance = shadow_distance
			moonlight.directional_shadow_max_distance = shadow_distance
	var moon_direction: Vector3=-cycle.sun_direction()
	moonlight.light_energy=0.025*smoothstep(0.0,0.3,moon_direction.y)
	moonlight.shadow_enabled=quality>0 and moon_direction.y>0.1
	if moon_direction.y>0.01: moonlight.look_at_from_position(moon_direction*100,Vector3.ZERO,Vector3.UP)
	var daylight=smoothstep(-0.05,0.3,sin(cycle.day_fraction*TAU))
	var flash=maxf(0,1.0-(elapsed-lightning_at)*8) if elapsed>=lightning_at else 0.0
	lightning.visible=flash>0.1
	for leaves: ShaderMaterial in terrain.foliage:
		leaves.set_shader_parameter("clock",elapsed)
		leaves.set_shader_parameter("wind",0.3+rain*1.7)
	preload("res://Scripts/World/sky_cloud_library.gd").configure(sky_material,weather_round,quality)
	sky_material.set_shader_parameter("daytime",cycle.day_fraction)
	sky_material.set_shader_parameter("clock",elapsed)
	sky_material.set_shader_parameter("cloud_cover",cloud)
	sky_material.set_shader_parameter("storm",rain)
	var meteor_age: float=elapsed-float(event.start)
	var meteor_flash: float=maxf(0,1.0-meteor_age)*0.035 if str(event.kind) in ["bright","shower"] and meteor_age>=0 else 0.0
	sky_material.set_shader_parameter("flash",flash+meteor_flash)
	for puddle: MeshInstance3D in puddles:
		puddle.visible=rain>0.08 and quality>0
		puddle.material_override.set_shader_parameter("clock",elapsed)
		puddle.material_override.set_shader_parameter("rain",rain)
		puddle.material_override.set_shader_parameter("daylight",daylight)
		puddle.material_override.set_shader_parameter("daytime",cycle.day_fraction)
	water_material.set_shader_parameter("clock",elapsed)
	water_material.set_shader_parameter("rain",rain)
	water_material.set_shader_parameter("daylight",daylight)
	water_material.set_shader_parameter("daytime",cycle.day_fraction)
	cycle.sun.light_energy=lerpf(0.035, 1.0, smoothstep(0.0,0.3,cycle.sunlight()))*(1.0-rain*0.45)
	var camera: Camera3D=get_parent().get_node("CameraPivot/MainCamera")
	if rain>0.2: was_wet=true
	if was_wet and rain<0.03 and daylight>0.4:
		was_wet=false
		if weather_round%3==0: rainbow_until=elapsed+90
	rainbow.visible=elapsed<rainbow_until and quality>0
	var env: Environment=get_parent().get_node("VillageLight").environment
	env.fog_density=atmospheric_density(0.0012+rain*0.002+maxf(0,1-absf(cycle.day_fraction-0.04)*15)*0.002)
	light_refresh-=delta
	if light_refresh<=0:
		light_refresh=1.0
		for window: Node in get_tree().get_nodes_in_group("night_windows"):
			if not get_parent().is_ancestor_of(window): continue
			var mat: StandardMaterial3D=window.mesh.material
			mat.emission_enabled=daylight<0.3
			mat.emission=Color("dca65a")*(1.0-daylight)*0.55
		get_parent().get_node("SunLight").shadow_enabled=quality>0 and cycle.sunlight()>0.04
		# Wet road materials remain local to their existing meshes.
		for building: Variant in get_parent().get_node("GridManager").occupied_positions.values():
			if not is_instance_valid(building) or not building.building_data.is_road: continue
			for mesh: Node in building.find_children("*","MeshInstance3D",true,false):
				var mat: Material=mesh.material_override if mesh.material_override!=null else mesh.mesh.surface_get_material(0)
				if mat is StandardMaterial3D: mat.roughness=lerpf(0.95,0.3,rain)
	rain_particles.global_position=camera.global_position+Vector3(0,12,0)
	rain_particles.emitting=rain>0.03
	var drops: int = 160 if quality==0 else 450 if quality==1 else 700
	if MobileRuntime.enabled(): drops = mini(drops, 450)
	if rain_particles.amount!=drops: rain_particles.amount=drops
	var ground: MeshInstance3D=get_parent().get_node("Ground")
	var material: Material=ground.get_surface_override_material(0)
	if material is StandardMaterial3D:
		if not ground.has_meta("wet_unique"):
			material=material.duplicate()
			ground.set_surface_override_material(0,material)
			ground.set_meta("wet_unique",true)
		material.roughness=lerpf(0.95,0.32,rain)
		material.albedo_color=Color("5c7a45").lerp(Color("435735"),rain*0.5)
	for index in range(stars.size()):
		var trail: MeshInstance3D=stars[index]
		var age=elapsed-float(event.start)-index*0.7
		var count=12 if str(event.kind)=="shower" else 1
		trail.visible=index<count and age>=0 and age<1.4 and daylight<0.2
		if trail.visible:
			var base=float(int(event.seed)%100)/100*TAU+index*0.2
			trail.global_position=camera.global_position+Vector3(cos(base)*100+age*36,80-age*17,sin(base)*100)
			trail.rotation=Vector3(0.5,base,-0.4)
			trail.scale=Vector3.ONE*(2.0 if str(event.kind)=="bright" else 1.0)
	if is_instance_valid(robins): robins.tick(self)
	if is_instance_valid(library_fauna):library_fauna.tick(self)

# Dynamic stool IDs are tied to grid cells, never instance order or network IDs.
func seat_stool(index: int) -> Building:
	if index<1000: return null
	var grid: GridManager=get_parent().get_node("GridManager")
	var key:=index-1000
	var item:=grid.get_building(Vector2i(key%grid.grid_dimensions.x,key/grid.grid_dimensions.x))
	return item if item!=null and item.get_building_type()=="farm_stool" and item.construction.is_empty() and not item.is_queued_for_deletion() else null

func valid_seat(index: int) -> bool:
	return (index>=0 and index<terrain.seats.size()) or seat_stool(index)!=null

func seat_position(index: int) -> Vector3:
	if index<1000:return terrain.seats[index]
	var item:=seat_stool(index)
	var bounds: AABB=FarmWork.prop_bounds(item)
	return item.to_global(Vector3(bounds.get_center().x,bounds.end.y-0.95,bounds.get_center().z))

func seat_yaw(index: int) -> float:
	return terrain.seat_yaws[index] if index<1000 else seat_stool(index).global_rotation.y

func nearest_seat(position: Vector3) -> int:
	var nearest: int=-1
	var distance: float=3.0
	for index in range(terrain.seats.size()):
		var candidate: float=Vector2(terrain.seats[index].x-position.x,terrain.seats[index].z-position.z).length()
		if candidate<distance:
			distance=candidate
			nearest=index
	var grid: GridManager=get_parent().get_node("GridManager")
	for item: Node in get_parent().get_children():
		if not item is Building or item.get_building_type()!="farm_stool" or not item.construction.is_empty() or item.is_queued_for_deletion():continue
		var candidate: float=Vector2(item.global_position.x-position.x,item.global_position.z-position.z).length()
		if candidate<minf(distance,2.0):
			distance=candidate
			nearest=1000+item.grid_position.x+item.grid_position.y*grid.grid_dimensions.x
	return nearest

func _exit_tree() -> void:
	# Release the generated sky while its viewport/rendering context still exists.
	var holder := get_parent().get_node_or_null("VillageLight") as WorldEnvironment
	if holder == null or holder.environment == null or sky_material == null: return
	var sky: Sky = holder.environment.sky
	if sky != null and sky.sky_material == sky_material:
		var camera := get_parent().get_node_or_null("CameraPivot/MainCamera") as Camera3D
		if camera != null and camera.environment == holder.environment: camera.environment = null
		holder.environment.sky = null
	sky_material = null

func atmospheric_density(base: float) -> float:
	# Orthographic management views put the eye hundreds of metres from the map.
	# Match near-village optical depth instead of fogging that empty camera offset.
	var camera: Camera3D = get_parent().get_node("CameraPivot/MainCamera")
	if camera.projection != Camera3D.PROJECTION_ORTHOGONAL: return base
	var focus: Vector3 = get_parent().get_node("CameraPivot").global_position
	return base * minf(1.0, 35.0 / maxf(35.0, camera.global_position.distance_to(focus)))
