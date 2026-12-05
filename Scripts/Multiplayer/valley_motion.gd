extends RefCounted

const RADIUS := 0.34
const GRAVITY := 24.0
const JUMP_SPEED := 8.0
# Length of Farm_PlantSeed in Universal Animation Library 2.
const PLANT_SECONDS := 83.0 / 30.0

static func clear_at(work: FarmWork, point: Vector3) -> bool:
	if not work.player_walkable(point, RADIUS): return false
	for offset: Vector2 in [Vector2.ZERO, Vector2(RADIUS, RADIUS), Vector2(-RADIUS, RADIUS), Vector2(RADIUS, -RADIUS), Vector2(-RADIUS, -RADIUS)]:
		var candidate := point + Vector3(offset.x, 0, offset.y)
		var cell := work.grid.world_to_grid(candidate)
		if not work.grid.is_inside_grid(cell) and not work.get_parent().get_node("WorldAtmosphere").terrain.walkable_point(candidate): return false
	return true

static func overlaps_placement(grid: GridManager,cell: Vector2i,footprint: Vector2i,point: Vector3) -> bool:
	var first := grid.grid_to_world(cell)
	var low := Vector2(first.x,first.z)-Vector2.ONE*grid.cell_size*0.5
	var area := Rect2(low,Vector2(footprint)*grid.cell_size).grow(RADIUS+0.02)
	return area.has_point(Vector2(point.x,point.z))

static func recover_point(world: Node3D,point: Vector3) -> Vector3:
	var work: FarmWork = world.get_node("FarmWork")
	if clear_at(work,point): return point
	# Small props and benches can overlap a restored position; recover locally first.
	for radius: float in [0.25,0.5,0.75,1.0,1.5,2.0]:
		for sector in range(16):
			var angle:=sector*TAU/16
			var nearby:=point+Vector3(cos(angle),0,sin(angle))*radius
			if clear_at(work,nearby):return nearby
	var grid: GridManager = work.grid
	var best := point
	var distance := INF
	var inset := grid.cell_size*0.5-RADIUS-0.02
	# Only used for an existing overlap, never for ordinary collision against a wall.
	for x in range(grid.grid_dimensions.x):
		for z in range(grid.grid_dimensions.y):
			var cell := Vector2i(x,z)
			if not work.walkable(cell): continue
			var center := grid.grid_to_world(cell)
			var candidate := Vector3(clampf(point.x,center.x-inset,center.x+inset),work.height(),clampf(point.z,center.z-inset,center.z+inset))
			var next := Vector2(candidate.x-point.x,candidate.z-point.z).length_squared()
			if next >= distance or not clear_at(work,candidate): continue
			best = candidate
			distance = next
	return best

static func floor_height(world: Node3D, point: Vector3) -> float:
	var terrain: Node3D = world.get_node("WorldAtmosphere").terrain
	var grid: GridManager = world.get_node("GridManager")
	if is_instance_valid(terrain) and not grid.is_inside_grid(grid.world_to_grid(point)): return terrain.height_at(point.x, point.z)
	var ground: Node = world.get_node("GroundBody")
	var query := PhysicsRayQueryParameters3D.create(point + Vector3.UP * 4, point - Vector3.UP * 8)
	var hit := world.get_world_3d().direct_space_state.intersect_ray(query)
	if not hit.is_empty() and hit.collider == ground and hit.normal.y > 0.6: return float(hit.position.y)
	return world.get_node("FarmWork").height()

static func work_locked(person: Dictionary) -> bool:
	return person.has("work_yaw") and float(person.get("action_remaining", 0.0)) > 0.0

static func start_work(person: Dictionary, clip: String, target: Vector3, duration: float) -> void:
	if work_locked(person): return
	var position: Array = person.position
	var direction := Vector2(target.x - float(position[0]), target.z - float(position[1]))
	person["work_yaw"] = atan2(-direction.x, -direction.y) if not direction.is_zero_approx() else float(person.get("yaw", 0.0))
	person["yaw"] = person.work_yaw
	person["velocity"] = [0.0, 0.0]
	person["jump_window"] = 0.0
	person.erase("seat")
	person["action_serial"] = int(person.get("action_serial", 0)) + 1
	person["action_clip"] = clip
	person["action_remaining"] = duration

static func start_action(person: Dictionary, clip: String, duration: float = 1.5) -> void:
	if work_locked(person): return
	person["action_serial"] = int(person.get("action_serial", 0)) + 1
	person["action_clip"] = clip
	person["action_remaining"] = duration

static func step(world: Node3D, person: Dictionary, delta: float, base_speed: float) -> void:
	person["swing"] = maxf(0, float(person.get("swing", 0)) - delta)
	var working := work_locked(person)
	person["action_remaining"] = maxf(0.0, float(person.get("action_remaining", 0.0)) - delta)
	if working: person["yaw"] = person.work_yaw
	if person.action_remaining <= 0.0: person.erase("work_yaw")
	var work: FarmWork = world.get_node("FarmWork")
	var seating: Node3D=world.get_node("WorldAtmosphere")
	if int(person.get("seat",-1))>=0 and not seating.valid_seat(int(person.seat)):person.erase("seat")
	if int(person.get("seat", -1))>=0:
		var anchor: Vector3=seating.seat_position(int(person.seat))
		person.position=[anchor.x,anchor.z]
		person["y"]=anchor.y
		if int(person.seat)<1000:person["yaw"]=seating.seat_yaw(int(person.seat))
		person["seat_gesture"]=maxf(0.0,float(person.get("seat_gesture",0.0))-delta)
		person["velocity"]=[0.0,0.0]
		person["grounded"]=true
		person["processed_input"]=int(person.get("input_sequence",0))
		return
	var point := Vector3(float(person.position[0]), float(person.get("y", work.height())), float(person.position[1]))
	var recovered := recover_point(world,point)
	if not recovered.is_equal_approx(point):
		point = recovered
		person["velocity"] = [0.0,0.0]
		person["vertical"] = 0.0
		person["air"] = 0.0
	var direction := Vector2(float(person.direction[0]), float(person.direction[1])).limit_length()
	if working: direction = Vector2.ZERO
	var sneak := bool(person.get("sneak", false)) and not working
	var sprint := bool(person.get("sprint", false)) and not sneak and direction.length() > 0.1
	var velocity_data: Array = person.get("velocity", [0.0, 0.0])
	var velocity := Vector2(float(velocity_data[0]), float(velocity_data[1]))
	var stamina := float(person.get("stamina", 20.0))
	var exhausted := bool(person.get("exhausted", false))
	var jogging := bool(person.get("jogging", false))
	if direction.length_squared() <= 0.01: jogging = false
	if sprint and not exhausted:
		stamina = maxf(0.0, stamina - delta)
		if stamina <= 0.0:
			exhausted = true
			jogging = true
	elif not jogging:
		stamina = minf(20.0, stamina + 4.0 * delta)
		if stamina >= 20.0: exhausted = false
	person["stamina"] = stamina
	person["exhausted"] = exhausted
	person["jogging"] = jogging
	if working: velocity = Vector2.ZERO
	var desired := direction * base_speed * (0.3 if sneak else 1.45 * 0.75 if jogging else 1.45 if sprint and not exhausted else 1.0)
	velocity = velocity.move_toward(desired, 55.0 * delta)
	var displacement := velocity * delta
	var starting_floor := floor_height(world, point)
	var steps := maxi(1, ceili(displacement.length() / 0.15))
	for iteration in range(steps):
		for axis in range(2):
			var candidate := point
			if axis == 0: candidate.x += displacement.x / steps
			else: candidate.z += displacement.y / steps
			var next_height := floor_height(world, candidate)
			var floor_y := floor_height(world, point)
			var supported := not sneak or float(person.get("air", 0)) > 0.05 or floor_y - next_height <= 0.55
			if clear_at(work, candidate) and supported and next_height - floor_y < 0.6: point = candidate
			else:
				if axis == 0: velocity.x = 0
				else: velocity.y = 0
	var floor := floor_height(world, point)
	var vertical := float(person.get("vertical", 0))
	var grounded := point.y <= floor + 0.03 and vertical <= 0
	# Follow the slope under a grounded walker instead of falling between steps.
	if bool(person.get("grounded", true)) and vertical <= 0.0 and absf(point.y - starting_floor) <= 0.03 and starting_floor - floor <= 0.55:
		point.y = floor
		grounded = true
	var jump := bool(person.get("jump", false))
	var jump_window := maxf(0.0, float(person.get("jump_window", 0.0)) - delta)
	if jump and not working and not bool(person.get("jump_held", false)):
		if jump_window > 0.0:
			person["roll_id"] = int(person.get("roll_id", 0)) + 1
			jump_window = 0.0
		elif grounded:
			vertical = JUMP_SPEED
			grounded = false
			jump_window = 0.32
	person["jump_window"] = jump_window
	person["jump_held"] = jump
	vertical -= GRAVITY * delta
	point.y += vertical * delta
	if point.y <= floor:
		point.y = floor
		vertical = 0
		grounded = true
	person.position = [point.x, point.z]
	person["y"] = point.y
	person["air"] = maxf(0, point.y - floor)
	person["grounded"] = grounded
	person["vertical"] = vertical
	person["velocity"] = [velocity.x, velocity.y]
	person["running"] = sprint and not exhausted
	person["processed_input"] = int(person.get("input_sequence", 0))

static func snapshot(person: Dictionary) -> Dictionary:
	var result := {}
	for key: String in ["y", "air", "vertical", "velocity", "grounded", "sneak", "running", "yaw", "swing", "processed_input", "jump_held", "seat", "look_pitch", "look_yaw", "seat_gesture", "stamina", "exhausted", "jogging", "jump_window", "roll_id", "action_serial", "action_clip", "action_remaining", "work_yaw"]:
		if person.has(key): result[key] = person[key]
	return result
