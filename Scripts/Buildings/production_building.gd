extends Building
class_name ProductionBuilding

var selected_recipe: String = ""
var manual_user := ""
var manual_orders: Array = []
var enabled: bool = false
var supply_logistics := true
var supplies: Dictionary = {}
var pending_outputs: Dictionary = {}
var collecting_recipe: Dictionary = {}
var supply_runner: ProductionSupplyRunner
var restored_runner: Dictionary = {}
var batch: Dictionary = {}
var rotor: Node3D
var production_label: Label3D
var label_refresh_remaining := 0.0
var chimney_smoke: CPUParticles3D

func _ready() -> void:
	if get_building_type() == "bakery" and DisplayServer.get_name() != "headless":
		chimney_smoke = preload("res://Scripts/VFX/village_vfx.gd").smoke(self,Vector3(1.6,4.5,-0.8),0.8)
	if building_data.visual_scene != null:
		add_child(building_data.visual_scene.instantiate())
	elif get_building_type() == "mill":
		FarmVisuals.box(self, Vector3(-1.2, 2.5, -0.7), Vector3(2.5, 5.0, 2.5), Color("cbb88f"))
		FarmVisuals.box(self, Vector3(-1.2, 5.1, -0.7), Vector3(3.1, 0.35, 3.1), Color("7d7758"))
		FarmVisuals.box(self, Vector3(-1.2, 0.9, 0.59), Vector3(0.8, 1.8, 0.08), Color("514534"))
		rotor = Node3D.new()
		rotor.position = Vector3(-1.2, 3.6, 0.8)
		add_child(rotor)
		for angle in [0.0, PI / 2]:
			var blade := FarmVisuals.box(rotor, Vector3.ZERO, Vector3(5.4, 0.32, 0.18), Color("927246"))
			blade.rotation.z = angle
			for side: float in [-1, 1]:
				var sail := FarmVisuals.box(rotor, Vector3(side * 1.8, 0.25, 0).rotated(Vector3.BACK, angle), Vector3(1.4, 0.8, 0.08), Color("eee5c9"))
				sail.rotation.z = angle
		FarmVisuals.hut(self, Vector3(1.5, 0, -0.4), 2.2, Color("b99768"), Color("698176"))
		for x: float in [0.6, 1.6, 2.6]:
			FarmVisuals.box(self, Vector3(x, 0.5, 2.2), Vector3(0.7, 1.0, 0.65), Color("e2d7b8"))
	elif get_building_type() != "bakery":
		build_workshop_visual()
	else:
		FarmVisuals.hut(self, Vector3(0, 0, -0.6), 5.2, Color("e1c497"), Color("a75e43"))
		FarmVisuals.box(self, Vector3(-1.5, 0.9, 1.7), Vector3(1.8, 1.8, 1.2), Color("986344"))
		FarmVisuals.box(self, Vector3(-1.5, 0.75, 2.33), Vector3(1.2, 0.85, 0.08), Color("493b30"))
		FarmVisuals.box(self, Vector3(-1.5, 0.58, 2.39), Vector3(0.85, 0.2, 0.08), Color("df9c49"))
		FarmVisuals.box(self, Vector3(1.6, 3.25, -0.8), Vector3(0.7, 2.3, 0.7), Color("996f57"))
		FarmVisuals.box(self, Vector3(1.4, 0.7, 2.0), Vector3(2.0, 0.16, 1.0), Color("7b6141"))
		for x: float in [0.7, 1.4, 2.1]:
			FarmVisuals.box(self, Vector3(x, 0.93, 2.0), Vector3(0.45, 0.28, 0.6), Color("c99655"))
	production_label = Label3D.new()
	production_label.visible = false
	production_label.position = Vector3(0, 6.3 if get_building_type() == "mill" else 4.8, 0)
	production_label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	production_label.pixel_size = 0.009
	production_label.font_size = 32
	add_child(production_label)
	if building_data.needs_drinking_water or preload("res://Scripts/Multiplayer/valley_livestock.gd").enabled(self): add_child(LivestockWaterMarker.new())

func context() -> String:
	if not placement_confirmed: return "Confirm to start"
	if not construction.is_empty(): return "Under construction"
	if not road_access_active(): return "Needs road"
	if get_parent().get_node("SaveManager").loading: return "Loading farm"
	if not get_parent().get_node("BuildingPlacement").session_buildings.is_empty(): return "Confirm or cancel placement to continue"
	if not building_data.required_service.is_empty() or not building_data.required_worker_role.is_empty():
		var supplied_service := false
		for service: Node in get_parent().get_children():
			if not service is Building or service.is_queued_for_deletion() or not service.is_operational() or not service.road_access_active(): continue
			if (not building_data.required_service.is_empty() and service.get_building_type()==building_data.required_service) or (not building_data.required_worker_role.is_empty() and service is FarmerHome and service.building_data.worker_role==building_data.required_worker_role): supplied_service=true; break
		if not supplied_service: return "Needs "+(building_data.required_service.replace("_"," ") if not building_data.required_service.is_empty() else building_data.required_worker_role+" worker home")
	if not enabled: return "Paused"
	if not LivestockWater.supplied(self): return LivestockWater.status(self)
	return ""

func active_recipe() -> Dictionary:
	if preload("res://Scripts/Multiplayer/valley_livestock.gd").enabled(self): return preload("res://Scripts/Multiplayer/valley_livestock.gd").fixed_recipe(self)
	for recipe: RecipeData in building_data.recipes:
		if recipe.recipe_id == selected_recipe:
			return {"id": recipe.recipe_id, "inputs": recipe.inputs, "outputs": recipe.outputs, "duration": recipe.duration, "alternatives": recipe.input_alternatives}
	if not building_data.recipes.is_empty():
		var recipe: RecipeData = building_data.recipes[0]
		return {"id": recipe.recipe_id, "inputs": recipe.inputs, "outputs": recipe.outputs, "duration": recipe.duration, "alternatives": recipe.input_alternatives}
	return {"id": "default", "inputs": building_data.recipe_inputs, "outputs": {building_data.recipe_output: building_data.recipe_quantity}, "duration": building_data.production_seconds}

func choose_recipe(id: String) -> bool:
	var valid := id == "default" and building_data.recipes.is_empty()
	for recipe: RecipeData in building_data.recipes:
		valid = valid or recipe.recipe_id == id
	if not valid: return false
	var previous := selected_recipe
	selected_recipe = id
	if not get_parent().get_node("SaveManager").save_game():
		selected_recipe = previous
		return false
	return true

func item_name(id: String) -> String:
	var catalog: GameCatalog = get_parent().get_node("BuildingPlacement").catalog
	var item := catalog.item_for(id)
	return item.display_name if item != null else id.replace("_", " ")

func goods_text(goods: Dictionary) -> String:
	var parts: Array[String] = []
	for id: Variant in goods:
		parts.append("%s %s" % [goods[id], item_name(str(id))])
	return " + ".join(parts)

func manual_mode() -> bool:
	if preload("res://Scripts/Multiplayer/valley_livestock.gd").enabled(self): return false
	var save: Node = get_parent().get_node("SaveManager")
	return save.world_kind == "friends_valley" and bool(save.room_metadata.get("personal_mode", false))

func ensure_runner() -> void:
	if manual_mode(): return
	if not supply_logistics or is_instance_valid(supply_runner): return
	var work: FarmWork = get_parent().get_node("FarmWork")
	var cells := work.access_cells(self)
	if cells.is_empty(): return
	supply_runner = ProductionSupplyRunner.new()
	supply_runner.factory = self
	get_parent().add_child(supply_runner)
	supply_runner.global_position = work.world(cells[0])
	if not restored_runner.is_empty(): supply_runner.restore(restored_runner)
	restored_runner.clear()
	supply_runner.hide()

func _exit_tree() -> void:
	if is_instance_valid(supply_runner): supply_runner.queue_free()

func supply_recipe() -> Dictionary:
	if collecting_recipe.is_empty(): collecting_recipe = active_recipe().duplicate(true)
	var inventory: Node = get_parent().get_node("Inventory")
	for slot: String in collecting_recipe.get("alternatives", {}):
		var options: Array = collecting_recipe.alternatives[slot]
		var held := false
		var chosen: String = slot
		for option: String in options:
			if int(supplies.get(option, 0)) > 0 or (is_instance_valid(supply_runner) and int(supply_runner.cargo.get(option, 0)) > 0):
				held = true
				chosen = option
				break
		if not held:
			for option: String in options:
				if inventory.get_resource_amount(option) > 0:
					chosen = option
					break
		var quantity := 1
		for option: String in options:
			quantity = maxi(quantity, int(collecting_recipe.inputs.get(option, 0)))
			collecting_recipe.inputs.erase(option)
		collecting_recipe.inputs[chosen] = quantity
	return collecting_recipe

func start_recipe(id: String) -> bool:
	var old_selected := selected_recipe
	var old_enabled := enabled
	var old_collecting := collecting_recipe.duplicate(true)
	var old_runner := supply_runner.save_state() if is_instance_valid(supply_runner) else {}
	var valid := id == "default" and building_data.recipes.is_empty()
	for recipe: RecipeData in building_data.recipes: valid = valid or recipe.recipe_id == id
	if not valid: return false
	selected_recipe = id
	var held := false
	for count: Variant in supplies.values(): held = held or int(count) > 0
	if batch.is_empty() and not held and (not is_instance_valid(supply_runner) or (supply_runner.cargo.is_empty() and not supply_runner.output_delivery)):
		collecting_recipe.clear()
		if is_instance_valid(supply_runner) and supply_runner.state not in ["RESTING", "RETURNING"]: supply_runner.return_to_factory()
	enabled = true
	if not get_parent().get_node("SaveManager").save_game():
		selected_recipe = old_selected
		enabled = old_enabled
		collecting_recipe = old_collecting
		if is_instance_valid(supply_runner) and not old_runner.is_empty(): supply_runner.restore(old_runner)
		return false
	return true

func inventory_inputs(recipe: Dictionary) -> Dictionary:
	var inputs: Dictionary = recipe.inputs.duplicate(true)
	if get_building_type() == "chicken_coop": inputs.erase("animal_feed")
	return inputs

func production_status() -> String:
	if not pending_outputs.is_empty(): return "Awaiting Storehouse delivery Â· " + goods_text(pending_outputs)
	if is_instance_valid(supply_runner) and supply_runner.output_delivery: return "Delivering " + goods_text(supply_runner.cargo) + " to Storehouse"
	var blocked := context()
	if not blocked.is_empty(): return blocked
	if not batch.is_empty(): return "Producing %s Â· %ss remaining" % [goods_text(batch.outputs), ceili(maxf(0, float(batch.duration) - float(batch.elapsed))/maxf(0.001,environment_efficiency))]
	var inventory: Node = get_parent().get_node("Inventory")
	var recipe := supply_recipe() if supply_logistics else active_recipe()
	if not inventory.can_store(recipe.outputs, self, {} if supply_logistics else recipe.inputs): return "Storage full Â· Sell goods to make space"
	if get_building_type() == "chicken_coop" and feed_stock < int(recipe.inputs.get("animal_feed", 0)): return "Waiting for dairy keeper to deliver feed"
	for id: Variant in inventory_inputs(recipe):
		if (int(supplies.get(id, 0)) if supply_logistics else inventory.get_resource_amount(str(id))) < int(recipe.inputs[id]):
			return "Waiting for " + item_name(str(id))
	return "Ready to start"

func recipe_text() -> String:
	var recipe := active_recipe() if batch.is_empty() else batch
	var text := "%s â†’ %s Â· %ss" % [goods_text(recipe.inputs), goods_text(recipe.outputs), recipe.duration]
	if not batch.is_empty() and str(batch.get("id", "")) != str(active_recipe().id):
		text += "\nNext: " + goods_text(active_recipe().outputs)
	return text

func _process(delta: float) -> void:
	if is_instance_valid(chimney_smoke): chimney_smoke.emitting = is_operational()
	if preload("res://Scripts/Multiplayer/valley_livestock.gd").enabled(self):
		preload("res://Scripts/Multiplayer/valley_livestock.gd").tick(self,delta)
		return
	if manual_mode():
		preload("res://Scripts/Multiplayer/valley_manual_production.gd").tick(self, delta)
		return
	if is_instance_valid(rotor):
		rotor.rotation.z += delta * (0.8 if not batch.is_empty() and context().is_empty() else 0.15)
	label_refresh_remaining -= delta
	if production_label.visible and label_refresh_remaining <= 0.0:
		label_refresh_remaining = 0.2
		production_label.text = production_status()
	if supply_logistics and not restored_runner.is_empty(): ensure_runner()
	var output_ticked := false
	if supply_logistics and (not pending_outputs.is_empty() or (is_instance_valid(supply_runner) and supply_runner.state != "RESTING")) and is_operational() and road_access_active() and not get_parent().get_node("SaveManager").loading and get_parent().get_node("BuildingPlacement").session_buildings.is_empty():
		ensure_runner()
		if is_instance_valid(supply_runner): supply_runner.tick(delta); output_ticked = true
	if not context().is_empty(): return
	var inventory: Node = get_parent().get_node("Inventory")
	var save: Node = get_parent().get_node("SaveManager")
	if supply_logistics:
		ensure_runner()
		if is_instance_valid(supply_runner) and not output_ticked: supply_runner.tick(delta)
	if environment_paused: return
	if batch.is_empty():
		if not pending_outputs.is_empty() or (is_instance_valid(supply_runner) and supply_runner.output_delivery): return
		var recipe := supply_recipe() if supply_logistics else active_recipe()
		var inputs := inventory_inputs(recipe)
		var meal := int(recipe.inputs.get("animal_feed", 0)) if get_building_type() == "chicken_coop" else 0
		if (recipe.inputs.is_empty() and not building_data.renewable_output) or feed_stock < meal or not (has_supplies(inputs) if supply_logistics else inventory.has_resources(inputs)) or not inventory.can_store(recipe.outputs, self, {} if supply_logistics else inputs): return
		batch = recipe.duplicate(true)
		batch["elapsed"] = 0.0
		# Preserve the original save keys for old saves and integrations.
		batch["output"] = str(batch.outputs.keys()[0])
		batch["quantity"] = int(batch.outputs[batch.output])
		if supply_logistics:
			for id: String in inputs: supplies[id] = int(supplies.get(id, 0)) - int(inputs[id])
		else: inventory.spend_resources(inputs)
		feed_stock -= meal
		if not save.save_game():
			feed_stock += meal
			if supply_logistics:
				for id: String in inputs: supplies[id] = int(supplies.get(id, 0)) + int(inputs[id])
			else: inventory.refund_resources(inputs)
			batch.clear()
			get_parent().get_node("UI").notify("Production could not be saved Â· Ingredients returned")
		return
	batch.elapsed = minf(float(batch.duration), float(batch.elapsed) + environmental_delta(delta))
	if float(batch.elapsed) >= float(batch.duration):
		if not inventory.can_store(batch.outputs, self): return
		var completed := batch.duplicate(true)
		var old_collecting := collecting_recipe.duplicate(true)
		var previous_water := drinking_water
		LivestockWater.consume(self)
		batch.clear()
		collecting_recipe.clear()
		if supply_logistics: pending_outputs = completed.outputs.duplicate(true)
		else:
			for id: Variant in completed.outputs: inventory.add_resource(str(id), int(completed.outputs[id]))
		if not save.save_game():
			if supply_logistics: pending_outputs.clear()
			else:
				for id: Variant in completed.outputs: inventory.remove_resource(str(id), int(completed.outputs[id]))
			batch = completed
			collecting_recipe = old_collecting
			drinking_water = previous_water
			get_parent().get_node("UI").notify("Production could not be saved Â· Batch kept for retry")

func build_workshop_visual() -> void:
	var type := get_building_type()
	var colors := {"fermentation_workshop": Color("987e65"), "rice_mill": Color("a6ae77"), "jute_workshop": Color("9a945c"), "oil_mill": Color("c1aa52"), "gur_workshop": Color("956044"), "feed_mill": Color("7f9962"), "tomato_workshop": Color("a75342"), "pickle_workshop": Color("709255"), "dairy_workshop": Color("8ea5a0"), "chicken_coop": Color("a68050")}
	var house: Node3D=self
	if type=="chicken_coop":
		var appearance:=Node3D.new()
		appearance.name="CoopAppearance"
		add_child(appearance)
		house=Node3D.new()
		house.name="Model"
		appearance.add_child(house)
	FarmVisuals.hut(house, Vector3(0, 0, -0.7), 4.7, Color("dac39a"), colors.get(type, Color("849065")))
	if type=="chicken_coop":preload("res://Scripts/Buildings/building_style_visual.gd").new().configure(house.get_parent(),"coop")
	if type != "chicken_coop" or not preload("res://Scripts/Multiplayer/valley_livestock.gd").enabled(self): FarmVisuals.box(self, Vector3(0, 0.6, 1.8), Vector3(4.3, 0.18, 1.2), Color("82623f"))
	if type == "chicken_coop" and preload("res://Scripts/Multiplayer/valley_livestock.gd").enabled(self):
		for side: float in [-1,1]:
			for z: float in [1.6,3.1]: FarmVisuals.box(self,Vector3(side*2.35,0.4,z),Vector3(0.08,0.8,0.08),Color("b4945e"))
			for y: float in [0.3,0.6]: FarmVisuals.box(self,Vector3(side*2.35,y,2.35),Vector3(0.06,0.06,1.5),Color("b4945e"))
		for y: float in [0.3,0.6]: FarmVisuals.box(self,Vector3(0,y,3.1),Vector3(4.7,0.06,0.06),Color("b4945e"))
		for x: float in [-1.4, 0, 1.4]:
			var bird := preload("res://Scripts/Visuals/friends_pen_animal.gd").new()
			bird.species = "chicken"
			bird.set_meta("yard_x",x)
			add_child(bird)
			bird.position = Vector3(x,0,2.4)
	elif type == "chicken_coop":
		for x: float in [-1.4, 0, 1.4]:
			FarmVisuals.box(self, Vector3(x, 0.95, 1.7), Vector3(0.65, 0.55, 0.8), Color("eee3bd"))
			FarmVisuals.box(self, Vector3(x, 1.3, 2.0), Vector3(0.35, 0.45, 0.35), Color("f0e9cf"))
			FarmVisuals.box(self, Vector3(x, 1.57, 2.0), Vector3(0.12, 0.18, 0.2), Color("b84332"))
			FarmVisuals.box(self, Vector3(x, 1.3, 2.25), Vector3(0.2, 0.1, 0.2), Color("d69a42"))
	else:
		for x: float in ([] if type == "fish_kitchen" else [-1.4, 0, 1.4]):
			var color: Color = colors.get(type, Color("849065"))
			FarmVisuals.box(self, Vector3(x, 1.1, 1.8), Vector3(0.75, 0.85, 0.75), color)
			FarmVisuals.box(self, Vector3(x, 1.55, 1.8), Vector3(0.85, 0.12, 0.85), Color("e9d7aa"))
		if type == "fish_kitchen":
			FarmVisuals.box(self, Vector3(-1.5, 0.55, 0.2), Vector3(1.2, 1.1, 1.3), Color("a56447"))
			FarmVisuals.box(self, Vector3(-1.5, 1.14, 0.2), Vector3(1.4, 0.15, 1.4), Color("504a3a"))
			FarmVisuals.box(self, Vector3(-1.5, 0.3, 0.88), Vector3(0.7, 0.35, 0.05), Color("d19448"))
			# Raised smokehouse with timber racks and a clay cooking hearth.
			for x: float in [-1.2, 1.2]:
				FarmVisuals.box(self, Vector3(x, 1.6, 1.8), Vector3(0.12, 2.6, 0.12), Color("69523c"))
			for y: float in [0.8, 1.4, 2.0]:
				FarmVisuals.box(self, Vector3(0, y, 1.8), Vector3(2.6, 0.08, 0.6), Color("a18550"))
				for x: float in [-0.8, 0, 0.8]:
					FarmVisuals.box(self, Vector3(x, y + 0.1, 1.8), Vector3(0.4, 0.1, 0.18), Color("898b69"))
		elif type == "fermentation_workshop":
			for x: float in [-1.5, 0, 1.5]:
				FarmVisuals.box(self, Vector3(x, 1.3, 0.6), Vector3(1.0, 1.6, 1.0), Color("a5895c"))
				for y: float in [0.7, 1.4, 2.0]:
					FarmVisuals.box(self, Vector3(x, y, 0.6), Vector3(1.08, 0.08, 1.08), Color("686252"))
		elif type == "jute_workshop":
			for x: float in [-1.4, 0, 1.4]:
				FarmVisuals.box(self, Vector3(x, 1.6, 1.8), Vector3(0.65, 0.3, 0.3), Color("bb9a5e"))
			FarmVisuals.box(self, Vector3(-2, 1.6, 0), Vector3(0.15, 2.2, 1.3), Color("785a3b"))
			for y: float in [0.8, 1.2, 1.6, 2.0]:
				FarmVisuals.box(self, Vector3(-1.9, y, 0), Vector3(0.14, 0.05, 1.2), Color("c4b071"))
		elif type == "gur_workshop":
			FarmVisuals.box(self, Vector3(-1.5, 0.5, 0.5), Vector3(1.4, 1, 1.4), Color("956b48"))
			FarmVisuals.box(self, Vector3(-1.5, 1.08, 0.5), Vector3(1.6, 0.18, 1.6), Color("524c3c"))
			FarmVisuals.box(self, Vector3(-1.5, 0.25, 1.23), Vector3(0.7, 0.25, 0.08), Color("cf8c42"))
		elif type == "dairy_workshop":
			FarmVisuals.box(self, Vector3(-1.5, 1.35, 0.4), Vector3(0.85, 1.1, 0.85), Color("cbb996"))
			FarmVisuals.box(self, Vector3(-1.5, 2.1, 0.4), Vector3(0.1, 0.8, 0.1), Color("816744"))
			FarmVisuals.box(self, Vector3(0.6, 1.75, 1.8), Vector3(0.8, 0.28, 0.5), Color("e5ce7a"))
		elif type in ["tomato_workshop", "pickle_workshop"]:
			for x: float in [-1.4, 0, 1.4]:
				FarmVisuals.box(self, Vector3(x, 1.85, 1.8), Vector3(0.5, 0.5, 0.5), Color("d37d54") if type == "tomato_workshop" else Color("91aa6b"))
				FarmVisuals.box(self, Vector3(x, 2.12, 1.8), Vector3(0.55, 0.08, 0.55), Color("c5b38b"))
		if type in ["rice_mill", "oil_mill", "feed_mill"]:
			rotor = Node3D.new()
			add_child(rotor)
			rotor.position = Vector3(1.5, 2, 0.8)
			for angle: float in [0, PI / 2]:
				var blade := FarmVisuals.box(rotor, Vector3.ZERO, Vector3(1.5, 0.18, 0.15), Color("69583d"))
				blade.rotation.z = angle

func set_enabled(value: bool) -> bool:
	var previous := enabled
	enabled = value
	if not get_parent().get_node("SaveManager").save_game():
		enabled = previous
		get_parent().get_node("UI").notify("Confirm or cancel placement before changing production")
		return false
	return true

func has_supplies(inputs: Dictionary) -> bool:
	for id: String in inputs:
		if int(supplies.get(id, 0)) < int(inputs[id]): return false
	return true

func refund_stored_inputs(goods: Dictionary) -> void:
	# Water carried from the Well is discarded on cancellation, never deposited in a Silo.
	var stored := goods.duplicate(true)
	stored.erase("well_water")
	stored.erase("nectar")
	get_parent().get_node("Inventory").refund_resources(stored)

func cancel_batch() -> void:
	var inventory: Node = get_parent().get_node("Inventory")
	inventory.refund_resources(pending_outputs)
	pending_outputs.clear()
	refund_stored_inputs(supplies)
	supplies.clear()
	collecting_recipe.clear()
	if is_instance_valid(supply_runner):
		refund_stored_inputs(supply_runner.cargo)
		supply_runner.cargo.clear()
		supply_runner.state = "RESTING"
	if not batch.is_empty():
		refund_stored_inputs(batch.inputs)
		batch.clear()

func production_save() -> Dictionary:
	return {"manual_orders": manual_orders.duplicate(true), "manual_user": manual_user, "enabled": enabled, "selected_recipe": selected_recipe, "batch": batch.duplicate(true), "supplies": supplies.duplicate(true), "pending_outputs": pending_outputs.duplicate(true), "collecting_recipe": collecting_recipe.duplicate(true), "runner": supply_runner.save_state() if is_instance_valid(supply_runner) else restored_runner.duplicate(true)}

func restore_production(data: Dictionary) -> void:
	manual_user = str(data.get("manual_user", ""))
	manual_orders = data.get("manual_orders", []).duplicate(true)
	enabled = bool(data.get("enabled", false))
	supplies = data.get("supplies", {}).duplicate(true)
	pending_outputs = data.get("pending_outputs", {}).duplicate(true)
	collecting_recipe = data.get("collecting_recipe", {}).duplicate(true)
	if collecting_recipe.has("duration") and not self is YardCoop:
		collecting_recipe.duration = clampf(float(collecting_recipe.duration), 60.0, 120.0)
	for order: Dictionary in manual_orders:
		if order.get("recipe", {}) is Dictionary and order.get("recipe", {}).has("duration"):
			order.recipe.duration = clampf(float(order.recipe.duration), 60.0, 120.0)
	restored_runner = data.get("runner", {}).duplicate(true)
	if is_instance_valid(supply_runner): supply_runner.restore(restored_runner); restored_runner.clear()
	selected_recipe = str(data.get("selected_recipe", ""))
	if get_building_type() == "gur_workshop":
		if selected_recipe == "sugar": selected_recipe = "gur"
		if str(collecting_recipe.get("id", "")) == "sugar":
			get_parent().get_node("Inventory").refund_resources(supplies)
			supplies.clear()
			collecting_recipe.clear()
	var raw: Variant = data.get("batch", {})
	batch = raw.duplicate(true) if raw is Dictionary else {}
	if not batch.is_empty():
		if not batch.get("inputs", {}) is Dictionary or not batch.has("output") or not batch.has("quantity") or not batch.has("duration"):
			batch.clear()
		else:
			batch.duration = maxf(0.1, float(batch.duration)) if self is YardCoop or batch.get("livestock_cycle", false) else clampf(float(batch.duration), 60.0, 120.0)
			batch.elapsed = clampf(float(batch.get("elapsed", 0)), 0, float(batch.duration))
			batch.quantity = maxi(1, int(batch.quantity))
			if not batch.get("outputs", {}) is Dictionary or batch.get("outputs", {}).is_empty():
				batch["outputs"] = {str(batch.output): int(batch.quantity)}

	if get_building_type() == "gur_workshop" and not batch.is_empty() and batch.outputs.has("sugar"):
		get_parent().get_node("Inventory").refund_resources(batch.inputs)
		batch.clear()

func collect_worker_output() -> Dictionary:
	if (building_data.harvest_worker_role.is_empty() and not ValleyPersonalRules.enabled(get_parent())) or not is_operational(): return {}
	var goods := pending_outputs.duplicate(true)
	pending_outputs.clear()
	if not goods.is_empty(): livestock_suppliers.clear()
	return goods
