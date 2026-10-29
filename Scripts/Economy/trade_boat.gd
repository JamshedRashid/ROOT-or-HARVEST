extends Node3D
class_name TradeBoat
signal changed
const CAPACITY := 10
const LOAD_TIME := 2.0
# Before map expansion: 45 world units in 12 seconds, with linear motion.
const TRAVEL_SPEED := 45.0 / 12.0
const DOCK_Z := 14.0
const LEGACY_ROUTE_DISTANCE := 1814.0
const TRAVEL_TIME := 14.5
const TRAVEL_DISTANCE := TRAVEL_TIME * TRAVEL_SPEED
const MOTION_VERSION := 4
var leg_distance: float = TRAVEL_DISTANCE
var river_passage: Node3D
const MARKET_TIME := 5.0
var state: String = "IDLE"
var elapsed: float = 0.0
var item_id: String = ""
var quantity: int = 0
var revenue: int = 0
var valley_task := ""
var personal_cargo_limit := 0
var personal_owner := ""
var personal_role := ""
var trade_mode: String = "sell"
var purchase_cost: int = 0
var dock_extension: Node3D
var visual_dock_level: int = 0
var dock_level: int = 1
var hull_condition: int = 100
var market_round: int = 0
var exports: Dictionary = {}
var phase: float = 0.0
var vessel: Node3D
var boatman: VoxelFarmer
var pole: Node3D
var cargo_visual: Node3D
var dock_label: Label3D
var cargo_label: Label3D
var home_position: Vector3
var destination: Vector3
var river_center: Vector3
var ocean_fade_materials: Array[Dictionary] = []
var wake: Node3D

func _ready() -> void:
	build_river()
	build_boat()
	update_visual(0)

func build_river() -> void:
	var ground: MeshInstance3D = get_parent().get_node("Ground")
	var edge: float = ground.global_position.x + ground.mesh.size.x / 2.0
	var water_y: float = ground.global_position.y + ground.mesh.size.y / 2.0 - 0.10
	river_center = Vector3(edge + 6, water_y, ground.global_position.z)
	var river_length: float = 8192.0
	FarmVisuals.box(self, river_center, Vector3(10, 0.14, river_length), Color("497e91"))
	FarmVisuals.box(self, Vector3(edge + 0.8, water_y + 0.03, river_center.z), Vector3(1.6, 0.2, river_length), Color("a99862"))
	FarmVisuals.box(self, Vector3(edge + 11.5, water_y + 0.02, river_center.z), Vector3(1.0, 0.18, river_length), Color("718457"))
	var ripples := MultiMesh.new()
	ripples.transform_format = MultiMesh.TRANSFORM_3D
	var ripple_mesh := BoxMesh.new()
	ripple_mesh.size = Vector3(2.2, 0.015, 0.09)
	var ripple_material := StandardMaterial3D.new()
	ripple_material.albedo_color = Color("72a3ab")
	ripple_mesh.material = ripple_material
	ripples.mesh = ripple_mesh
	ripples.instance_count = floori(river_length / 12)
	for i in range(ripples.instance_count):
		ripples.set_instance_transform(i, Transform3D(Basis.IDENTITY, river_center + Vector3(2 if i % 2 else -2, 0.09, -river_length / 2 + i * 12)))
	var ripple_instances := MultiMeshInstance3D.new()
	ripple_instances.multimesh = ripples
	add_child(ripple_instances)
	home_position = river_center + Vector3(0, 0.17, DOCK_Z)
	# The boat turns only beneath opaque river cover, even in a wide town view.
	destination = route_position(TRAVEL_DISTANCE)
	build_river_passage()
	for z in range(8):
		FarmVisuals.box(self, Vector3(edge + 2.6, water_y + 0.42, home_position.z - 1.2 + z * 0.34), Vector3(4.4, 0.14, 0.29), Color("a37a4a"))
	for x: float in [edge + 1.2, edge + 4.5]:
		for z: float in [home_position.z - 1, home_position.z + 1]:
			FarmVisuals.box(self, Vector3(x, water_y + 0.3, z), Vector3(0.16, 1.1, 0.16), Color("765639"))
	dock_label = Label3D.new()
	dock_label.position = Vector3(edge + 2, water_y + 3.4, home_position.z)
	dock_label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	dock_label.pixel_size = 0.009
	dock_label.font_size = 36
	add_child(dock_label)

func build_river_passage() -> void:
	river_passage = Node3D.new()
	river_passage.name = "RiverPassage"
	add_child(river_passage)
	# A covered timber-and-thatch passage keeps the turn physically occluded.
	# Both water entrances stay open; sides and roof hide the complete boat
	# at its midpoint from the fixed isometric pitch at every orbit angle.
	for side: float in [-1.0, 1.0]:
		FarmVisuals.box(river_passage, destination + Vector3(side * 5.8, 3.1, 0), Vector3(0.5, 6.8, 32), Color("786443"))
		for z: float in [-15.5, -8, 0, 8, 15.5]:
			FarmVisuals.box(river_passage, destination + Vector3(side * 6.05, 3.1, z), Vector3(0.3, 7.0, 0.3), Color("564930"))
	FarmVisuals.box(river_passage, destination + Vector3(0, 6.6, 0), Vector3(12.8, 0.6, 33), Color("9b9661"))
	FarmVisuals.box(river_passage, destination + Vector3(0, 7.02, 0), Vector3(9.6, 0.3, 33.4), Color("aaa16b"))
	FarmVisuals.box(river_passage, destination + Vector3(0, 7.28, 0), Vector3(5.8, 0.25, 33.5), Color("b4aa76"))
	for z: float in [-15.5, 15.5]:
		FarmVisuals.box(river_passage, destination + Vector3(0, 5.9, z), Vector3(12.0, 0.25, 0.3), Color("69543b"))

func build_boat() -> void:
	vessel = Node3D.new()
	add_child(vessel)
	# Raised tapered bow/stern and a curved, narrow country-boat hull.
	var sections := [Vector3(-3.6, 0.14, 1.4), Vector3(-2.7, 0.75, 0.85), Vector3(-1.4, 1.05, 0.72), Vector3(1.4, 1.05, 0.72), Vector3(2.7, 0.75, 0.85), Vector3(3.6, 0.14, 1.4)]
	var surface := SurfaceTool.new()
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in range(sections.size() - 1):
		var a: Vector3 = sections[i]
		var b: Vector3 = sections[i + 1]
		for side: int in [-1, 1]:
			var vertices := [Vector3(side * a.y, a.z, a.x), Vector3(side * a.y * 0.55, 0.07 + abs(a.x) * 0.06, a.x), Vector3(side * b.y * 0.55, 0.07 + abs(b.x) * 0.06, b.x), Vector3(side * b.y, b.z, b.x)]
			for j in [0, 1, 2, 0, 2, 3]:
				surface.add_vertex(vertices[j])
	surface.generate_normals()
	var hull := MeshInstance3D.new()
	hull.mesh = surface.commit()
	var wood := StandardMaterial3D.new()
	wood.albedo_color = Color("725035")
	wood.cull_mode = BaseMaterial3D.CULL_DISABLED
	hull.material_override = wood
	vessel.add_child(hull)
	for i in range(15):
		var z := -2.6 + i * 0.37
		var width := 1.95 - maxf(0, absf(z) - 1.4) * 0.6
		FarmVisuals.box(vessel, Vector3(0, 0.43, z), Vector3(width, 0.13, 0.32), Color("a77748") if i % 2 else Color("b68b57"))
	for i in range(sections.size() - 1):
		var a: Vector3 = sections[i]
		var b: Vector3 = sections[i + 1]
		for side: int in [-1, 1]:
			var start := Vector3(side * a.y, a.z, a.x)
			var end := Vector3(side * b.y, b.z, b.x)
			var rim := FarmVisuals.box(vessel, (start + end) / 2, Vector3(0.10, 0.10, start.distance_to(end)), Color("bb915a"))
			rim.look_at(end)
	boatman = VoxelFarmer.new()
	boatman.role = "trader"
	vessel.add_child(boatman)
	boatman.position = Vector3(-0.2, 0.49, 1.8)
	boatman.rotation.y = PI
	pole = Node3D.new()
	vessel.add_child(pole)
	pole.position = Vector3(0.78, 1.6, 1.9)
	FarmVisuals.box(pole, Vector3.ZERO, Vector3(0.085, 5.7, 0.085), Color("a5a75d"))
	for y: float in [-2.4, -1.6, -0.8, 0, 0.8, 1.6, 2.4]:
		FarmVisuals.box(pole, Vector3(0, y, 0), Vector3(0.11, 0.055, 0.11), Color("6d793d"))
	cargo_visual = Node3D.new()
	vessel.add_child(cargo_visual)
	for i in range(4):
		FarmVisuals.box(cargo_visual, Vector3(-0.4 + (i % 2) * 0.8, 0.78, -0.3 - (i / 2) * 0.8), Vector3(0.65, 0.62, 0.65), Color("c7ad73"))
	cargo_label = Label3D.new()
	cargo_label.position = Vector3(0, 2.2, -0.8)
	cargo_label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	cargo_label.pixel_size = 0.007
	cargo_label.font_size = 34
	vessel.add_child(cargo_label)
	wake = Node3D.new()
	vessel.add_child(wake)
	for x: float in [-0.9, 0.9]:
		FarmVisuals.box(wake, Vector3(x, 0.02, 2.9), Vector3(0.07, 0.02, 1.6), Color("bfdae0"))

func capacity() -> int:
	return CAPACITY

func duration() -> float:
	var equipment_level := maxi(0, (personal_cargo_limit - 10) / 5) if personal_cargo_limit > 0 else 0
	var speed_factor := (1.0 + equipment_level * 0.2) * (0.8 if hull_condition < 40 else 1.0)
	return LOAD_TIME / dock_level if state == "LOADING" else leg_distance / (TRAVEL_SPEED * speed_factor) if state in ["OUTBOUND", "RETURNING"] else MARKET_TIME if state == "SELLING" else 0.0

func route_position(distance: float) -> Vector3:
	return home_position + Vector3(0, 0, -distance)

func status_text() -> String:
	if state == "IDLE":
		return "Boat ready · %s goods · Hull %s%%" % [capacity(), hull_condition]
	var item: ItemData = get_parent().get_node("BuildingPlacement").catalog.item_for(item_id)
	var name := item.display_name if item != null else item_id
	var caption := "Collecting order" if state == "SELLING" and trade_mode == "buy" else "Order returning" if state == "RETURNING" and trade_mode == "buy" else "Trader away" if state == "SELLING" else state.capitalize()
	return "%s · %s × %s · %ss" % [caption, name, quantity, ceili(maxf(0, duration() - elapsed))]

func demand_item() -> String:
	var goods := ["bread", "rice", "butter", "fish_rice", "achar", "smoked_fish"]
	return goods[market_round % goods.size()]

func quoted_price(item: ItemData, offer: String = "wholesale") -> int:
	if offer == "demand": return maxi(1, roundi(item.sell_price * (1.5 if item.item_id == demand_item() else 0.8)))
	return item.sell_price

func dispatch(item: ItemData, amount: int, offer: String = "wholesale", task: String = "") -> bool:
	var ui := get_parent().get_node("UI")
	if state != "IDLE" or get_parent().get_node("SoloServices").busy():
		ui.notify("Boat is busy · Wait until it returns to the dock")
		return false
	if not get_parent().get_node("BuildingPlacement").session_buildings.is_empty():
		ui.notify("Confirm or cancel your building placement before dispatching")
		return false
	var inventory := get_parent().get_node("Inventory")
	if item == null or amount <= 0 or amount > capacity() or inventory.get_resource_amount(item.item_id) < amount:
		ui.notify("Choose 1–%s available goods for this trip" % capacity())
		return false
	personal_owner = ""
	personal_role = ""
	trade_mode = "sell"
	purchase_cost = 0
	item_id = item.item_id
	quantity = amount
	revenue = amount * quoted_price(item, offer)
	valley_task = task
	state = "LOADING"
	elapsed = 0
	inventory.remove_resource(item_id, amount)
	# Cargo reservation and reduced inventory are one durable transaction.
	if not get_parent().get_node("SaveManager").save_game():
		inventory.add_resource(item_id, quantity)
		state = "IDLE"
		valley_task = ""
		quantity = 0
		revenue = 0
		item_id = ""
		ui.notify("Trip could not be saved · Goods returned to inventory")
		return false
	changed.emit()
	update_visual(0)
	return true

func order(item: ItemData, amount: int, task: String = "") -> bool:
	var ui := get_parent().get_node("UI")
	if state != "IDLE" or get_parent().get_node("SoloServices").busy():
		ui.notify("Boat is busy · Wait until it returns to the dock")
		return false
	if not get_parent().get_node("BuildingPlacement").session_buildings.is_empty():
		ui.notify("Confirm or cancel placement before ordering supplies")
		return false
	var inventory := get_parent().get_node("Inventory")
	if item == null or item.buy_price <= 0 or amount <= 0 or amount > capacity():
		ui.notify("Choose 1–%s imported supplies for this trip" % capacity())
		return false
	var total := amount * item.buy_price
	if not inventory.can_store({item.item_id: amount}, self):
		ui.notify("Storage needs space for these imports · Sell or process goods first")
		return false
	if not inventory.has_enough_money(total):
		ui.notify("Not enough money for this order")
		return false
	personal_owner = ""
	personal_role = ""
	trade_mode = "buy"
	purchase_cost = total
	item_id = item.item_id
	quantity = amount
	revenue = 0
	valley_task = task
	state = "LOADING"
	elapsed = 0
	inventory.spend_money(total)
	# Payment and the undelivered order must reach disk together.
	if not get_parent().get_node("SaveManager").save_game():
		inventory.add_money(total)
		state = "IDLE"
		valley_task = ""
		quantity = 0
		purchase_cost = 0
		trade_mode = "sell"
		item_id = ""
		ui.notify("Order could not be saved · Money returned")
		return false
	changed.emit()
	update_visual(0)
	return true

func _process(delta: float) -> void:
	phase += delta
	if state != "IDLE":
		elapsed += delta
		if elapsed >= duration():
			var economy := get_parent().get_node_or_null("ValleyEconomy")
			var old_economy: Dictionary = economy.data().duplicate(true) if economy != null else {}
			# A disconnected seller keeps their saved account; never redirect personal proceeds.
			if state == "SELLING" and not personal_owner.is_empty() and (economy == null or not economy.data().accounts.has(personal_owner)):
				elapsed = duration()
				return
			var previous := save_state().duplicate(true)
			var payout := 0
			var delivered := 0
			var delivered_id := item_id
			var inventory := get_parent().get_node("Inventory")
			elapsed = 0
			if state == "LOADING":
				leg_distance = TRAVEL_DISTANCE
				state = "OUTBOUND"
			elif state == "OUTBOUND":
				state = "SELLING"
			elif state == "SELLING":
				payout = revenue if trade_mode == "sell" else 0
				if trade_mode == "sell":
					exports[item_id] = int(exports.get(item_id, 0)) + quantity
					market_round += 1
				revenue = 0
				leg_distance = TRAVEL_DISTANCE
				state = "RETURNING"
				if payout > 0:
					if personal_owner.is_empty(): inventory.add_money(payout)
					else:
						var wallet: Dictionary = economy.data().accounts[personal_owner]
						wallet.money = int(wallet.money) + payout
						if not wallet.has("missions"): wallet["missions"] = {}
						var key := "sold:" + personal_role
						wallet.missions[key] = int(wallet.missions.get(key, 0)) + quantity
			elif state == "RETURNING":
				if trade_mode == "buy" and not inventory.can_store({item_id: quantity}, self):
					elapsed = duration()
					get_parent().get_node("UI").notify("Storage full · Imported goods stay safe on the boat")
					return
				if (personal_cargo_limit > 10 if personal_cargo_limit > 0 else dock_level > 1): hull_condition = maxi(0, hull_condition - 10)
				delivered = quantity if trade_mode == "buy" else 0
				state = "IDLE"
				personal_owner = ""
				personal_role = ""
				item_id = ""
				quantity = 0
				purchase_cost = 0
				trade_mode = "sell"
				if delivered > 0: inventory.add_resource(delivered_id, delivered)
				if economy != null and not valley_task.is_empty():
					var owner: String = economy.data().tasks.get(valley_task, {}).get("identity", "")
					if economy.data().accounts.has(owner): economy.data().accounts[owner]["boat_hull"] = hull_condition
					economy.complete(valley_task)
				valley_task = ""
			if not get_parent().get_node("SaveManager").save_game():
				if payout > 0 and personal_owner.is_empty(): inventory.spend_money(payout)
				if delivered > 0: inventory.remove_resource(delivered_id, delivered)
				if economy != null: economy.save.room_metadata.economy = old_economy
				restore(previous)
				get_parent().get_node("UI").notify("Trip progress could not be saved · Kept for retry")
			changed.emit()
	update_visual(delta)

func save_state() -> Dictionary:
	return {"state": state, "elapsed": elapsed, "item_id": item_id, "quantity": quantity, "revenue": revenue, "motion_version": MOTION_VERSION, "leg_distance": leg_distance, "trade_mode": trade_mode, "purchase_cost": purchase_cost, "dock_level": dock_level, "hull_condition": hull_condition, "market_round": market_round, "exports": exports.duplicate(true), "valley_task": valley_task, "personal_cargo_limit": personal_cargo_limit, "personal_owner": personal_owner, "personal_role": personal_role}

func restore(data: Dictionary) -> void:
	valley_task = str(data.get("valley_task", ""))
	personal_owner = str(data.get("personal_owner", ""))
	personal_role = str(data.get("personal_role", ""))
	personal_cargo_limit = int(data.get("personal_cargo_limit", 0))
	market_round = maxi(0, int(data.get("market_round", 0)))
	var raw_exports: Variant = data.get("exports", {})
	exports = raw_exports.duplicate(true) if raw_exports is Dictionary else {}
	dock_level = clampi(int(data.get("dock_level", 1)), 1, 3)
	hull_condition = clampi(int(data.get("hull_condition", 100)), 0, 100)
	trade_mode = "buy" if str(data.get("trade_mode", "sell")) == "buy" else "sell"
	purchase_cost = maxi(0, int(data.get("purchase_cost", 0)))
	state = str(data.get("state", "IDLE"))
	if state not in ["IDLE", "LOADING", "OUTBOUND", "SELLING", "RETURNING"]:
		state = "IDLE"
	leg_distance = TRAVEL_DISTANCE
	elapsed = clampf(float(data.get("elapsed", 0)), 0, duration())
	var old_version := int(data.get("motion_version", 1))
	if state in ["OUTBOUND", "RETURNING"] and old_version < MOTION_VERSION:
		var old_elapsed := maxf(0, float(data.get("elapsed", 0)))
		var distance: float
		if old_version == 1:
			var fraction := clampf(old_elapsed / 12.0, 0, 1)
			distance = LEGACY_ROUTE_DISTANCE * (pow(fraction, 3.0) if state == "OUTBOUND" else pow(1.0 - fraction, 3.0))
		else:
			var old_leg: float = float(data.get("leg_distance", LEGACY_ROUTE_DISTANCE)) if old_version == 3 else LEGACY_ROUTE_DISTANCE
			distance = clampf(old_elapsed * TRAVEL_SPEED, 0, old_leg)
			if state == "RETURNING":
				distance = old_leg - distance
		# Retain short-route progress and transaction state; cap older long legs.
		elapsed = minf(distance, leg_distance) / TRAVEL_SPEED if state == "OUTBOUND" else (leg_distance - minf(distance, leg_distance)) / TRAVEL_SPEED
	item_id = str(data.get("item_id", ""))
	quantity = maxi(0, int(data.get("quantity", 0)))
	revenue = maxi(0, int(data.get("revenue", 0))) if state in ["LOADING", "OUTBOUND", "SELLING"] else 0
	if trade_mode == "buy": revenue = 0
	if state == "IDLE":
		personal_owner = ""
		personal_role = ""
		trade_mode = "sell"
		purchase_cost = 0
		item_id = ""
		quantity = 0
	update_visual(0)
	changed.emit()

func update_visual(delta: float) -> void:
	if not is_instance_valid(vessel):
		return
	update_dock_visual()
	var distance := elapsed * TRAVEL_SPEED if state == "OUTBOUND" else maxf(0, leg_distance - elapsed * TRAVEL_SPEED) if state == "RETURNING" else TRAVEL_DISTANCE if state == "SELLING" else 0.0
	vessel.position = route_position(distance)
	# Cosmetic ocean leg uses the existing authoritative journey timer.
	var ocean_progress := smoothstep(0.0, 1.0, distance / maxf(1.0, leg_distance))
	vessel.position.x += ocean_progress * 110.0
	vessel.scale = Vector3.ONE * lerpf(1.0, 0.35, ocean_progress)
	vessel.visible = state != "SELLING"
	vessel.position.y += sin(phase * 1.4) * 0.035
	vessel.rotation.z = sin(phase * 1.1) * 0.025
	vessel.rotation.y = PI if state == "OUTBOUND" else 0.0
	var moving := state in ["OUTBOUND", "RETURNING"]
	boatman.pose("POLING", delta, 0, {})
	boatman.sickle.hide()
	boatman.stool.hide()
	var stroke := sin(phase * 2.6)
	boatman.left_arm.rotation.x = -0.8 + stroke * 0.35 if moving else -0.5
	boatman.right_arm.rotation.x = -0.9 + stroke * 0.5 if moving else -0.5
	boatman.rig.rotation.z = stroke * 0.06 if moving else 0
	pole.rotation.x = stroke * 0.48 if moving else -0.1
	pole.position.y = 1.6 + maxf(0, stroke) * 0.45 if moving else 1.6
	cargo_visual.visible = state in ["RETURNING", "SELLING"] if trade_mode == "buy" else state in ["LOADING", "OUTBOUND", "SELLING"]
	cargo_label.visible = cargo_visual.visible
	cargo_label.text = "%s × %s" % [item_id.replace("_", " "), quantity]
	wake.visible = moving
	dock_label.text = status_text()
	apply_ocean_fade()

func hit_test(screen_position: Vector2, camera: Camera3D) -> bool:
	var origin := camera.project_ray_origin(screen_position)
	var direction := camera.project_ray_normal(screen_position)
	var nearest := INF
	# Separate plank boxes preserve the gaps; the full dock rectangle is not a target.
	for z in range(8):
		var plank := AABB(Vector3(home_position.x-5.6,home_position.y+0.18,home_position.z-1.345+z*0.34),Vector3(4.4,0.14,0.29))
		var plank_hit: Variant = plank.intersects_ray(origin,direction)
		if plank_hit is Vector3: nearest = minf(nearest,origin.distance_to(plank_hit))
	for node: Node in vessel.find_children("*", "MeshInstance3D", true, false):
		if vessel.position.distance_to(home_position)>18.0: break
		var mesh := node as MeshInstance3D
		if not mesh.is_visible_in_tree(): continue
		var inverse := mesh.global_transform.affine_inverse()
		var hit: Variant = mesh.get_aabb().intersects_ray(inverse * origin, inverse.basis * direction)
		if hit is Vector3:
			var faces := mesh.mesh.get_faces()
			for triangle in range(0,faces.size(),3):
				var exact: Variant = Geometry3D.ray_intersects_triangle(inverse*origin,inverse.basis*direction,faces[triangle],faces[triangle+1],faces[triangle+2])
				if exact is Vector3: nearest = minf(nearest,origin.distance_to(mesh.global_transform*exact))
	if is_inf(nearest):
		return false
	# The covered boat cannot be selected through the passage roof or walls.
	for node: Node in river_passage.get_children():
		var mesh := node as MeshInstance3D
		var inverse := mesh.global_transform.affine_inverse()
		var hit: Variant = mesh.get_aabb().intersects_ray(inverse * origin, inverse.basis * direction)
		if hit is Vector3 and origin.distance_to(mesh.global_transform * hit) < nearest:
			return false
	return true


func update_dock_visual() -> void:
	if visual_dock_level == dock_level: return
	visual_dock_level = dock_level
	vessel.scale = Vector3(1.0 + (dock_level - 1) * 0.12, 1.0, 1.0 + (dock_level - 1) * 0.08)
	if is_instance_valid(dock_extension): dock_extension.queue_free()
	dock_extension = Node3D.new()
	add_child(dock_extension)
	if dock_level <= 1: return
	var base := home_position + Vector3(-3.6, 0.1, 3.8)
	for i: int in range(12):
		FarmVisuals.box(dock_extension, base + Vector3(0, 0.15, i * 0.3 - 1.65), Vector3(4.8, 0.15, 0.27), Color("a78351"))
	for x: float in [-2, 2]:
		for z: float in [-1.6, 1.6]:
			FarmVisuals.box(dock_extension, base + Vector3(x, 1.4, z), Vector3(0.13, 3.2, 0.13), Color("7a6844"))
	for side: float in [-1, 1]:
		var canopy := FarmVisuals.box(dock_extension, base + Vector3(0, 3.1, side), Vector3(5.2, 0.15, 2.5), Color("748a69"))
		canopy.rotation.x = side * 0.32
	for i: int in range(dock_level + 1):
		FarmVisuals.box(dock_extension, base + Vector3(-1.1 + (i % 2) * 0.8, 0.65 + (i / 2) * 0.55, 0), Vector3(0.7, 0.7, 0.7), Color("c1a571"))


func apply_ocean_fade() -> void:
	if DisplayServer.get_name() == "headless": return
	if ocean_fade_materials.is_empty():
		for model: Node in vessel.find_children("*", "MeshInstance3D", true, false):
			if model.mesh == null or model.mesh.get_surface_count() == 0: continue
			var original: Material = model.get_active_material(0)
			if not original is StandardMaterial3D: continue
			var material: StandardMaterial3D = original.duplicate()
			material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_DEPTH_PRE_PASS
			model.material_override = material
			ocean_fade_materials.append({"material": material, "color": material.albedo_color})
	var progress: float = clampf(absf(vessel.position.x - home_position.x) / 110.0, 0, 1)
	var opacity: float = 1.0 - smoothstep(0.6, 1.0, progress)
	for entry: Dictionary in ocean_fade_materials:
		var color: Color = entry.color
		color.a *= opacity
		entry.material.albedo_color = color
