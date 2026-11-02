extends Node3D

const FOREST_REACH := 237.5
var center = Vector3.ZERO
var base_y = 0.0
var village: Rect2
var ocean_x = 100.0
var dock_z = 0.0
var batches = {}
var seat_yaws: Array[float] = []
var seats: Array[Vector3] = []
var waterfall = Vector3.ZERO
var perches: Array[Vector3] = []
var mountains: RefCounted
var cave_bounds: Array[Rect2] = []
var foliage: Array[ShaderMaterial] = []

func configure_bounds(world: Node3D) -> void:
	# Save restoration can query bounds before deferred terrain attachment.
	var ground: MeshInstance3D = world.get_node("Ground")
	center = ground.global_position
	base_y = center.y + ground.mesh.size.y / 2.0
	village = Rect2(Vector2(center.x,center.z)-Vector2(ground.mesh.size.x,ground.mesh.size.z)/2,Vector2(ground.mesh.size.x,ground.mesh.size.z))
	ocean_x = village.end.x + 12.0
	dock_z = center.z + TradeBoat.DOCK_Z

func configure() -> void:
	configure_bounds(get_parent())
	mountains = preload("res://Scripts/World/winter_mountain_range.gd").new()
	mountains.configure(self)
	build_land()
	mountains.build(self)
	FarmVisuals.box(self,Vector3(village.end.x-2000,base_y-0.13,center.z),Vector3(4000,0.2,4000),Color("60784b"))
	build_details()

func height_at(x: float,z: float) -> float:
	var base := base_height_at(x,z)
	if mountains == null or z >= village.position.y: return base
	return mountains.height(x,z,minf(base,base_y+6.0))

func base_height_at(x: float,z: float) -> float:
	var p = Vector2(x,z)
	if x >= village.end.x and x <= village.end.x+TradeBoat.DOCK_LENGTH and absf(z-dock_z)<=TradeBoat.DOCK_HALF_WIDTH: return base_y+TradeBoat.DECK_HEIGHT
	if village.grow(5).has_point(p): return base_y
	var dx = maxf(village.position.x-x,0.0)
	var north = maxf(village.position.y-z,0.0)
	var south = maxf(z-village.end.y,0.0)
	var blend = smoothstep(0,22,maxf(dx,maxf(north,south)))
	var hills = (sin(x*0.032)*cos(z*0.026)+1.0)*2.5
	var mountain = maxf(0.0,north-12)*0.42*(0.65+0.35*sin(x*0.027))
	# An accessible winding northern path stays below a 1:4 grade.
	var path_x = center.x-22+sin(north*0.023)*18
	var path_blend = smoothstep(3,13,absf(x-path_x))
	var north_height = lerpf(north*0.13,mountain+hills,path_blend)
	return base_y+blend*(north_height if north>0 else hills)

func walkable_point(point: Vector3) -> bool:
	# Bench collision follows its wooden seat, leaving the surrounding ground open.
	for index in range(0,seats.size(),2):
		var middle: Vector3=(seats[index]+seats[index+1])*0.5
		var local: Vector3=Basis(Vector3.UP,-seat_yaws[index])*(point-middle)
		if absf(local.x)<1.1 and local.z> -0.35 and local.z<0.36:return false
	for wall: Rect2 in cave_bounds:
		if wall.has_point(Vector2(point.x, point.z)): return false
	if point.x >= village.end.x and point.x <= village.end.x+TradeBoat.DOCK_LENGTH and absf(point.z-dock_z)<TradeBoat.DOCK_HALF_WIDTH: return true
	if point.x < center.x-FOREST_REACH or point.x > ocean_x-1 or point.z < center.z-FOREST_REACH or point.z > center.z+FOREST_REACH: return false
	# Ocean and the existing river channel are not walkable; the dock remains accessible.
	if point.x > village.end.x+1.0:
		return false
	return true

func build_land() -> void:
	for cx in range(-8,3):
		for cz in range(-8,8):
			var origin = Vector2(center.x+cx*32,center.z+cz*32)
			if origin.x >= village.end.x: continue
			var st = SurfaceTool.new()
			st.begin(Mesh.PRIMITIVE_TRIANGLES)
			for ix in range(8):
				for iz in range(8):
					var x = origin.x+ix*4
					var z = origin.y+iz*4
					for offset: Vector2 in [Vector2.ZERO,Vector2(4,0),Vector2(0,4),Vector2(4,0),Vector2(4,4),Vector2(0,4)]:
						var px = minf(x+offset.x,village.end.x)
						var pz = z+offset.y
						st.add_vertex(Vector3(px,minf(base_height_at(px,pz),base_y+6.0)-0.015 if pz < village.position.y else height_at(px,pz)-0.015,pz))
			if get_parent().get_node("SaveManager").world_kind == "friends_valley":
				# Seal each terrain tile beneath its sampled surface, including its back.
				var bottom: float = base_y-40.0
				for side in range(4):
					for step in range(8):
						var a: Vector2
						var b: Vector2
						if side == 0: a=origin+Vector2(step*4,0); b=a+Vector2(4,0)
						elif side == 1: a=origin+Vector2(32,step*4); b=a+Vector2(0,4)
						elif side == 2: a=origin+Vector2(32-step*4,32); b=a-Vector2(4,0)
						else: a=origin+Vector2(0,32-step*4); b=a-Vector2(0,4)
						a.x=minf(a.x,village.end.x); b.x=minf(b.x,village.end.x)
						var top_a:=Vector3(a.x,minf(height_at(a.x,a.y),base_y+6.0)-0.015 if a.y < village.position.y else height_at(a.x,a.y)-0.015,a.y)
						var top_b:=Vector3(b.x,minf(height_at(b.x,b.y),base_y+6.0)-0.015 if b.y < village.position.y else height_at(b.x,b.y)-0.015,b.y)
						var low_a:=Vector3(a.x,bottom,a.y)
						var low_b:=Vector3(b.x,bottom,b.y)
						for vertex: Vector3 in [top_a,low_a,top_b,top_b,low_a,low_b]: st.add_vertex(vertex)
				var x_end: float = minf(origin.x+32,village.end.x)
				for vertex: Vector3 in [Vector3(origin.x,bottom,origin.y),Vector3(x_end,bottom,origin.y),Vector3(origin.x,bottom,origin.y+32),Vector3(x_end,bottom,origin.y),Vector3(x_end,bottom,origin.y+32),Vector3(origin.x,bottom,origin.y+32)]: st.add_vertex(vertex)
			st.generate_normals()
			var mesh = st.commit()
			var body = StaticBody3D.new()
			body.add_to_group("exploration_ground")
			var shape = CollisionShape3D.new()
			shape.shape = mesh.create_trimesh_shape()
			body.add_child(shape)
			add_child(body)
			if DisplayServer.get_name() != "headless":
				var visual = MeshInstance3D.new()
				if origin.y < village.position.y:
					var arrays: Array=mesh.surface_get_arrays(0)
					var points: PackedVector3Array=arrays[Mesh.ARRAY_VERTEX]
					for index in range(points.size()):
						if points[index].z < village.position.y and points[index].y > base_y+6.0: points[index].y=base_y+6.0
					arrays[Mesh.ARRAY_VERTEX]=points
					var foothill:=ArrayMesh.new()
					foothill.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays)
					visual.mesh=foothill
				else: visual.mesh=mesh
				var mat=StandardMaterial3D.new()
				mat.albedo_color=Color("68834d") if cz>=0 else Color("71816a")
				mat.roughness=0.95
				mat.cull_mode=BaseMaterial3D.CULL_DISABLED
				visual.material_override=mat
				visual.visibility_range_end=350
				visual.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
				add_child(visual)

func box(at: Vector3,size: Vector3,color: Color,solid: bool=false) -> Node3D:
	var mesh=FarmVisuals.box(self,at,size,color)
	if solid:
		var body=StaticBody3D.new()
		var collision=CollisionShape3D.new()
		var shape=BoxShape3D.new()
		shape.size=size
		collision.shape=shape
		body.position=at
		body.add_child(collision)
		add_child(body)
	return mesh

func build_details() -> void:
	var rng=RandomNumberGenerator.new()
	rng.seed=9182026
	for index in range(425):
		var x=rng.randf_range(center.x-225,village.end.x-8)
		var z=rng.randf_range(center.z-222.5,center.z+222.5)
		if village.grow(9).has_point(Vector2(x,z)): continue
		if x>village.position.x and z>village.position.y and rng.randf()>0.22: continue
		var north=maxf(village.position.y-z,0)
		if absf(x-(center.x-22+sin(north*0.023)*18))<5: continue
		var h=rng.randf_range(8,14)
		var at=Vector3(x,height_at(x,z),z)
		if mountains != null and at.y > base_y+mountains.target_peak*0.30: continue
		perches.append(at+Vector3(h*0.1,h*1.08,0))
		batch("Trunks",at+Vector3(0,h*0.35,0),Vector3(0.55,h*0.7,0.55),Color("75563a"))
		batch("Canopies",at+Vector3(0,h*0.72,0),Vector3(h*0.4,h*0.4,h*0.4),Color("3c6747"))
		batch("Tops",at+Vector3(0,h*0.95,0),Vector3(h*0.3,h*0.25,h*0.3),Color("587c49"))
	for key: String in batches:
		var mm=MultiMesh.new()
		mm.transform_format=MultiMesh.TRANSFORM_3D
		var mesh=BoxMesh.new()
		mesh.size=Vector3.ONE
		var mat=StandardMaterial3D.new()
		mat.albedo_color=batches[key].color
		mesh.material=mat
		if key!="Trunks":
			var leaves=ShaderMaterial.new()
			leaves.shader=load("res://Assets/Shaders/valley_foliage.gdshader")
			leaves.set_shader_parameter("leaf_color",batches[key].color)
			mesh.material=leaves
			foliage.append(leaves)
		mm.mesh=mesh
		mm.instance_count=batches[key].transforms.size()
		for i in range(mm.instance_count): mm.set_instance_transform(i,batches[key].transforms[i])
		var visual=MultiMeshInstance3D.new()
		visual.multimesh=mm
		visual.visibility_range_end=260
		add_child(visual)
	for index in range(34):
		var north: float=index*4.0+6
		var px: float=center.x-22+sin(north*0.023)*18
		var pz: float=village.position.y-north
		var patch: Node3D=box(Vector3(px,height_at(px,pz)+0.025,pz),Vector3(3.6,0.045,4.4),Color("a09572"))
		patch.rotation.y=-cos(north*0.023)*0.35
	for index in range(30):
		var px: float=village.position.x-5-index*4
		var pz: float=center.z+sin(index*0.13)*9
		box(Vector3(px,height_at(px,pz)+0.025,pz),Vector3(4.3,0.045,2.8),Color("918462"))
	# Cave with a walk-through floor, walls and roof, reached by the northern path.
	var cave_z=village.position.y-70
	var cave_x=center.x-22+sin(70*0.023)*18
	var cave_y=height_at(cave_x,cave_z)
	for side in [-1,1]:
		box(Vector3(cave_x+side*4,cave_y+2.4,cave_z),Vector3(2,5,16),Color("686f70"),true)
		cave_bounds.append(Rect2(Vector2(cave_x+side*4-1.35,cave_z-8.35),Vector2(2.7,16.7)))
	box(Vector3(cave_x,cave_y+5,cave_z),Vector3(10,1.5,16),Color("667171"),true)
	if get_parent().get_node("SaveManager").world_kind == "friends_valley":
		box(Vector3(cave_x,cave_y+2.4,cave_z-8),Vector3(10,5,1.0),Color("686f70"),true)
		cave_bounds.append(Rect2(Vector2(cave_x-5,cave_z-8.8),Vector2(10,1.6)))
	for side in [-1,1]:
		for segment in range(5):
			rock(Vector3(cave_x+side*4.5,cave_y+2,cave_z-7+segment*3.5),Vector3(2.4,4,3))
	for segment in range(5): rock(Vector3(cave_x,cave_y+5.5,cave_z-7+segment*3.5),Vector3(4.8,2.8,3))
	waterfall=Vector3(village.position.x-42,height_at(village.position.x-42,village.position.y-34)+6,village.position.y-34)
	var fall=box(waterfall,Vector3(3.5,12,0.35),Color("90bac4"))
	fall.name="Waterfall"
	for side in [-1,1]: rock(waterfall+Vector3(side*3,0,0),Vector3(2.5,7,3.5))
	box(waterfall+Vector3(0,6,-5),Vector3(3.4,0.15,10),Color("81acb5"))
	for segment in range(15):
		var px: float=waterfall.x+segment*2
		var pz: float=waterfall.z+segment*1.5
		var stream: Node3D=box(Vector3(px,height_at(px,pz)+0.04,pz),Vector3(3.1,0.05,3.5),Color("739dab"))
		stream.name="Stream"+str(segment)
	# Decorative surrounding farmland uses instancing, not a second crop/inventory system.
	var stalks=MultiMesh.new()
	stalks.transform_format=MultiMesh.TRANSFORM_3D
	var stalk=BoxMesh.new()
	stalk.size=Vector3(0.07,0.65,0.07)
	var straw=StandardMaterial3D.new()
	straw.albedo_color=Color("c3b76c")
	stalk.material=straw
	stalks.mesh=stalk
	stalks.instance_count=240
	for index in range(240):
		var patch=index/60
		var x: float=center.x-10+patch*10+(index%6)*0.8
		var z: float=village.end.y+30+float(index%60/6)*0.75
		stalks.set_instance_transform(index,Transform3D(Basis.IDENTITY,Vector3(x,height_at(x,z)+0.33,z)))
	var fields=MultiMeshInstance3D.new()
	fields.multimesh=stalks
	fields.visibility_range_end=200
	add_child(fields)
	for index in range(4):
		var x: float=center.x-8+index*10
		var z: float=village.end.y+33.5
		box(Vector3(x,height_at(x,z)-0.03,z),Vector3(6,0.08,9),Color("88734d"))
	box(Vector3(village.end.x+0.6,base_y+1.1,center.z-10),Vector3(0.14,2.2,0.14),Color("80633e"))
	seats=[Vector3(village.end.x+0.4,base_y,center.z+TradeBoat.DOCK_Z+5.0),Vector3(village.position.x-18,height_at(village.position.x-18,center.z),center.z),Vector3(cave_x,height_at(cave_x,cave_z-22),cave_z-22),Vector3(center.x+15,height_at(center.x+15,village.end.y+22),village.end.y+22)]
	for at: Vector3 in seats:
		var first: int=get_child_count()
		for side in [-1,1]: box(at+Vector3(side*0.75,0.4,0),Vector3(0.16,0.8,0.5),Color("70563e"))
		box(at+Vector3(0,0.8,0),Vector3(2.2,0.18,0.7),Color("b08a56"))
		box(at+Vector3(0,1.25,0.3),Vector3(2.2,0.7,0.12),Color("a38351"))
		if at==seats[0]:
			var turn=Basis(Vector3.UP,-PI/2)
			for child_index in range(first,get_child_count()):
				var child: Node3D=get_child(child_index)
				child.position=at+turn*(child.position-at)
				child.rotation.y-=PI/2

	var sitting_points: Array[Vector3]=[]
	for center_point: Vector3 in seats:
		for side in [-1,1]:
			sitting_points.append(center_point+(Vector3(0,0,side*0.55) if center_point==seats[0] else Vector3(side*0.55,0,0)))
			seat_yaws.append(-PI/2 if center_point==seats[0] else 0.0)
	seats=sitting_points

func batch(key: String,at: Vector3,size: Vector3,color: Color) -> void:
	if not batches.has(key): batches[key]={"color":color,"transforms":[]}
	batches[key].transforms.append(Transform3D(Basis.IDENTITY.scaled(size),at))



func rock(at: Vector3, size: Vector3) -> void:
	var mesh=MeshInstance3D.new()
	var sphere=SphereMesh.new()
	sphere.radial_segments=7
	sphere.rings=3
	sphere.radius=1
	sphere.height=2
	mesh.mesh=sphere
	var mat=StandardMaterial3D.new()
	mat.albedo_color=Color("747f79")
	mat.roughness=1
	mesh.material_override=mat
	mesh.position=at
	mesh.scale=size
	add_child(mesh)
