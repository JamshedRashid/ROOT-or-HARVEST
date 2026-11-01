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
const MOTION_VERSION := 5
const DOCK_LENGTH := 30.0
const DOCK_HALF_WIDTH := 1.5
const DECK_HEIGHT := 0.4
var dock_deck: Node3D
var boat_model: Node3D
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
	home_position = Vector3(edge + DOCK_LENGTH - 2.0, water_y - 0.06, river_center.z + DOCK_Z - 3.1)
	# The boat turns only beneath opaque river cover, even in a wide town view.
	destination = route_position(TRAVEL_DISTANCE)
	build_river_passage()
	dock_deck = Node3D.new()
	dock_deck.name = "WoodenDock"
	add_child(dock_deck)
	# Continuous backing planks close gaps in the modular art and keep waves below feet.
	for board in range(100):
		FarmVisuals.box(dock_deck,Vector3(edge+0.15+board*0.3,water_y+DECK_HEIGHT,river_center.z+DOCK_Z),Vector3(0.3,0.18,3.0),Color("75604c"))
	var floor_body := StaticBody3D.new()
	floor_body.name = "DockFloor"
	var floor_shape := CollisionShape3D.new()
	var box_shape := BoxShape3D.new()
	box_shape.size = Vector3(DOCK_LENGTH,0.18,3.0)
	floor_shape.shape = box_shape
	floor_shape.position = Vector3(edge+DOCK_LENGTH/2.0,water_y+DECK_HEIGHT,river_center.z+DOCK_Z)
	floor_body.add_child(floor_shape)
	dock_deck.add_child(floor_body)
	for section in range(5):
		var deck: Node3D = load("res://Assets/LoafbrrAssets/WoodenDockSet/scenes/DockSet/Floor/floor_dock.tscn").instantiate()
		dock_deck.add_child(deck)
		deck.set_meta("trade_landing",section == 4)
		deck.rotation.y = PI / 2.0
		deck.scale = Vector3(1.5,1.0,1.5)
		deck.position = Vector3(edge + 3.0 + section*6.0, water_y + 0.05 + DECK_HEIGHT, river_center.z + DOCK_Z)
	# Join overlapping modular ends with a solid cross-board, avoiding visible gaps.
	for seam in range(1,5):
		FarmVisuals.box(dock_deck,Vector3(edge+seam*6.0,water_y+0.065+DECK_HEIGHT,river_center.z+DOCK_Z),Vector3(0.8,0.08,3.0),Color("806e59"))
	for x in range(0,6):
		for side in [-1,1]:
			var post: Node3D = load("res://Assets/LoafbrrAssets/WoodenDockSet/scenes/DockSet/props/post.tscn").instantiate()
			dock_deck.add_child(post)
			post.position = Vector3(edge+0.3+x*5.8,water_y-2.1+DECK_HEIGHT,river_center.z+DOCK_Z+side*1.4)
	dock_label = Label3D.new()
	dock_label.position = Vector3(edge + DOCK_LENGTH - 3, water_y + 3.4, river_center.z + DOCK_Z)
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
	return CAPACITY * boat_level()

func boat_level() -> int:
	return clampi(maxi(dock_level,1+maxi(0,(personal_cargo_limit-10)/5)),1,3)

func round_trip_seconds() -> float:
	return 60.0 - (boat_level()-1)*10.0

func duration() -> float:
	return LOAD_TIME if state == "LOADING" else (round_trip_seconds()-LOAD_TIME-MARKET_TIME)/2.0 if state in ["OUTBOUND","RETURNING"] else MARKET_TIME if state == "SELLING" else 0.0

func route_position(distance: float) -> Vector3:
	return home_position + Vector3(0, 0, -distance)

func status_text() -> String:
	if state == "IDLE":
		return "Boat level %s · %s goods · %ss trip · Hull %s%%" % [boat_level(),capacity(),int(round_trip_seconds()),hull_condition]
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
	if state in ["OUTBOUND", "RETURNING"] and old_version < 4:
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
	if old_version < 5 and state in ["LOADING","OUTBOUND","RETURNING"]:
		var old_duration := LOAD_TIME/dock_level if state == "LOADING" else TRAVEL_TIME / ((1.0+maxi(0,(personal_cargo_limit-10)/5)*0.2)*(0.8 if hull_condition<40 else 1.0))
		elapsed = clampf(elapsed/maxf(0.01,old_duration),0,1)*duration()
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
	var distance := leg_distance * clampf(elapsed/maxf(0.01,duration()),0,1) if state == "OUTBOUND" else leg_distance * (1.0-clampf(elapsed/maxf(0.01,duration()),0,1)) if state == "RETURNING" else TRAVEL_DISTANCE if state == "SELLING" else 0.0
	vessel.position = route_position(distance)
	# Cosmetic ocean leg uses the existing authoritative journey timer.
	var ocean_progress := smoothstep(0.0, 1.0, distance / maxf(1.0, leg_distance))
	vessel.position.x += ocean_progress * 110.0
	vessel.scale = Vector3.ONE * lerpf(1.0, 0.35, ocean_progress)
	vessel.visible = state != "SELLING"
	vessel.position.y += sin(phase * 1.4) * 0.035
	vessel.rotation.z = sin(phase * 1.1) * 0.025
	vessel.rotation.y = PI/2.0 + (PI if state == "OUTBOUND" else 0.0)
	var moving := state in ["OUTBOUND", "RETURNING"]
	var spray := vessel.get_node_or_null("BoatSpray") as CPUParticles3D
	if spray == null and DisplayServer.get_name() != "headless":
		spray = preload("res://Scripts/VFX/village_vfx.gd").emitter(vessel,"dirt_01",Color(0.7,0.85,0.88,0.2),6,0.7,0.22,0.35)
		spray.name = "BoatSpray"
		spray.position = Vector3(0,0.08,2.5)
	if spray != null: spray.emitting = moving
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
	# Only the end landing opens Trade Depot; the long walkway remains walkable.
	for node: Node in dock_deck.get_children():
		if node is MeshInstance3D and bool(node.get_meta("trade_landing",false)):
			nearest = minf(nearest, mesh_hit_distance(node,origin,direction))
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


func mesh_hit_distance(mesh: MeshInstance3D, origin: Vector3, direction: Vector3) -> float:
	var inverse := mesh.global_transform.affine_inverse()
	if not mesh.get_aabb().intersects_ray(inverse*origin,inverse.basis*direction) is Vector3: return INF
	var faces := mesh.mesh.get_faces()
	var nearest := INF
	for triangle in range(0,faces.size(),3):
		var hit: Variant = Geometry3D.ray_intersects_triangle(inverse*origin,inverse.basis*direction,faces[triangle],faces[triangle+1],faces[triangle+2])
		if hit is Vector3: nearest = minf(nearest,origin.distance_to(mesh.global_transform*hit))
	return nearest

func update_dock_visual() -> void:
	var level := boat_level()
	if visual_dock_level == level: return
	visual_dock_level = level
	if is_instance_valid(boat_model):
		vessel.remove_child(boat_model)
		boat_model.queue_free()
	boat_model = load("res://Assets/LoafbrrAssets/WoodenDockSet/scenes/DockSet/props/boat_a_%s.tscn" % level).instantiate()
	vessel.add_child(boat_model)
	for child in boat_model.get_children():
		if child is CollisionObject3D:
			boat_model.remove_child(child)
			child.queue_free()
	boat_model.scale = Vector3.ONE*(1.6+(level-1)*0.12)
	boat_model.position.z = -0.7
	ocean_fade_materials.clear()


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
