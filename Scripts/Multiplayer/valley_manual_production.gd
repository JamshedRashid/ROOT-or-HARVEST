extends RefCounted

static func blocked(building: ProductionBuilding) -> String:
 if not building.is_operational(): return "Finish construction first."
 if not building.road_access_active(): return "Connect the workshop to a road."
 var world: Node = building.get_parent()
 if world.get_node("SaveManager").loading: return "Loading village."
 if not world.get_node("BuildingPlacement").session_buildings.is_empty(): return "Confirm or cancel placement first."
 return ""

static func target(world: Node,person: Dictionary,cell: Vector2i) -> ProductionBuilding:
 var building: Building = world.get_node("GridManager").get_building(cell)
 if not building is ProductionBuilding or not building.manual_mode() or not building.is_operational(): return null
 if not ValleyPersonalRules.near(world,person,cell,building.building_data.footprint): return null
 return building

static func draft(building: ProductionBuilding,identity: String) -> Dictionary:
 for order: Dictionary in building.manual_orders:
  if str(order.identity) == identity and order.state == "waiting": return order
 return {}

static func effective(order: Dictionary) -> Dictionary:
 var recipe: Dictionary = order.recipe.duplicate(true)
 for slot: String in recipe.get("alternatives",{}):
  var options: Array = recipe.alternatives[slot]
  var chosen := slot
  var quantity := int(recipe.inputs.get(slot,1))
  for option: String in options:
   if int(order.supplies.get(option,0)) > 0: chosen = option; break
  for option: String in options: recipe.inputs.erase(option)
  recipe.inputs[chosen] = quantity
 return recipe

static func needed(order: Dictionary,item: String) -> int:
 var recipe: Dictionary = order.recipe
 for slot: String in recipe.get("alternatives",{}):
  var options: Array = recipe.alternatives[slot]
  if item not in options: continue
  for option: String in options:
   if option != item and int(order.supplies.get(option,0)) > 0: return 0
  return maxi(0,int(recipe.inputs.get(slot,1))-int(order.supplies.get(item,0)))
 return maxi(0,int(recipe.inputs.get(item,0))-int(order.supplies.get(item,0)))

static func ready(order: Dictionary) -> bool:
 var recipe := effective(order)
 for id: String in recipe.inputs:
  if int(order.supplies.get(id,0)) < int(recipe.inputs[id]): return false
 return true

static func select(world: Node,person: Dictionary,cell: Vector2i,id: String) -> String:
 var candidate: Building = world.get_node("GridManager").get_building(cell)
 if preload("res://Scripts/Multiplayer/valley_livestock.gd").enabled(candidate): return "Animals produce automatically after feed and water delivery."
 var building := target(world,person,cell)
 if building == null: return "Approach an operational workshop."
 var recipe: Dictionary = {}
 for option: RecipeData in building.building_data.recipes:
  if option.recipe_id == id: recipe = {"id":id,"name":option.display_name,"inputs":option.inputs.duplicate(true),"outputs":option.outputs.duplicate(true),"duration":option.duration,"alternatives":option.input_alternatives.duplicate(true)}
 if id == "default" and building.building_data.recipes.is_empty(): recipe = building.active_recipe().duplicate(true)
 if recipe.is_empty(): return "Recipe unavailable."
 var water := LivestockWater.remaining_requirement(building)
 if water > 0: recipe.inputs["well_water"] = int(recipe.inputs.get("well_water",0)) + water
 if building.manual_orders.size() >= 32: return "Workshop queue is full. Collect or cancel an order first."
 var current := draft(building,str(person.identity))
 if not current.is_empty() and not current.supplies.is_empty(): return "Finish supplying or cancel your existing order first."
 var inventory: Node = world.get_node("Inventory")
 var energy := int(recipe.inputs.get("energy", 0))
 energy = mini(energy, inventory.get_resource_amount("energy"))
 var save: Node = world.get_node("SaveManager")
 var previous: Dictionary = save.capture_state()
 var supplies := {}
 if energy > 0:
  inventory.remove_resource("energy", energy)
  supplies["energy"] = energy
 if not current.is_empty(): building.manual_orders.erase(current)
 building.manual_orders.append({"identity":str(person.identity),"name":str(person.get("name","Player")),"recipe":recipe,"supplies":supplies,"shared_energy":energy,"state":"ready" if ready({"recipe":recipe,"supplies":supplies}) else "waiting","outputs":{}})
 building.enabled = true
 if not ValleyPersonalRules.commit(world,previous): return "Order could not be saved."
 return "Order added. Supply its ingredients; cooking starts when the workshop is free."

static func transfer(world: Node,person: Dictionary,cell: Vector2i,operation: String,item: String,amount: int) -> String:
 var building := target(world,person,cell)
 if building == null: return "Approach an operational workshop."
 var save: Node = world.get_node("SaveManager")
 var previous: Dictionary = save.capture_state()
 var wallet := ValleyPersonalRules.account(world,str(person.identity))
 var order := draft(building,str(person.identity))
 if operation == "supply":
  if order.is_empty(): return "Select a recipe first."
  var missing := needed(order,item)
  if amount <= 0 or amount > missing or int(wallet.inventory.get(item,0)) < amount: return "Supply only the missing recipe quantity from your backpack."
  wallet.inventory[item] = int(wallet.inventory[item]) - amount
  order.supplies[item] = int(order.supplies.get(item,0)) + amount
  if ready(order):
   order.state = "ready"
   building.manual_orders.erase(order)
   building.manual_orders.append(order)
 elif operation == "return":
  if order.is_empty():
   for candidate: Dictionary in building.manual_orders:
    if str(candidate.identity) == str(person.identity) and candidate.state == "ready": order = candidate; break
  if order.is_empty():
   if building.supplies.is_empty() or (not building.manual_user.is_empty() and building.manual_user != str(person.identity)): return "No unstarted order to cancel."
   for id: String in building.supplies: wallet.inventory[id] = int(wallet.inventory.get(id,0)) + int(building.supplies[id])
   building.supplies.clear()
  else:
   for id: String in order.supplies:
    var shared := int(order.get("shared_energy", order.supplies[id])) if id == "energy" else 0
    if shared > 0: world.get_node("Inventory").add_resource(id, shared)
    wallet.inventory[id] = int(wallet.inventory.get(id,0)) + int(order.supplies[id]) - shared
   building.manual_orders.erase(order)
 elif operation == "collect":
  var collected := false
  for index in range(building.manual_orders.size()-1,-1,-1):
   var done: Dictionary = building.manual_orders[index]
   if str(done.identity) != str(person.identity) or done.state != "done": continue
   for id: String in done.outputs: wallet.inventory[id] = int(wallet.inventory.get(id,0)) + int(done.outputs[id])
   building.manual_orders.remove_at(index)
   collected = true
  # Legacy completed goods remain available without deleting older progress.
  if not building.pending_outputs.is_empty() and (building.manual_user.is_empty() or building.manual_user == str(person.identity)):
   for id: String in building.pending_outputs: wallet.inventory[id] = int(wallet.inventory.get(id,0)) + int(building.pending_outputs[id])
   building.pending_outputs.clear()
   collected = true
  if not collected: return "No finished products for you yet."
 else: return "Unknown workshop action."
 if not ValleyPersonalRules.commit(world,previous): return "Could not save; items restored."
 if operation == "collect" and preload("res://Scripts/Multiplayer/valley_livestock.gd").enabled(building):
  preload("res://Scripts/Multiplayer/valley_motion.gd").start_action(person, "Farm_Harvest")
 return "Ingredients delivered. Your ready order will cook after the current batch." if operation == "supply" else "Order cancelled; ingredients returned." if operation == "return" else "Your products were added to your backpack."

static func tick(building: ProductionBuilding,delta: float) -> void:
 var world: Node = building.get_parent()
 var save: Node = world.get_node("SaveManager")
 if not save.authoritative or save.loading: return
 # Move legacy automatic-runner cargo into the shop without losing goods.
 var legacy: Dictionary = building.supply_runner.save_state() if is_instance_valid(building.supply_runner) else building.restored_runner
 if not legacy.is_empty():
  var previous: Dictionary = save.capture_state()
  var store: Dictionary = building.pending_outputs if bool(legacy.get("output_delivery",false)) else building.supplies
  for id: String in legacy.get("cargo",{}): store[id] = int(store.get(id,0)) + int(legacy.cargo[id])
  if is_instance_valid(building.supply_runner):
   building.supply_runner.cargo.clear()
   building.supply_runner.queue_free()
   building.supply_runner = null
  building.restored_runner.clear()
  if not ValleyPersonalRules.commit(world,previous): return
 # Older saved batches finish into their existing output buffer.
 var cooking: Dictionary = {}
 for order: Dictionary in building.manual_orders:
  if order.state == "cooking": cooking = order; break
 if not building.batch.is_empty():
  if not blocked(building).is_empty() or building.environment_paused: return
  building.batch.elapsed = minf(float(building.batch.duration),float(building.batch.elapsed)+building.environmental_delta(delta))
  if float(building.batch.elapsed) < float(building.batch.duration): return
  var previous: Dictionary = save.capture_state()
  if cooking.is_empty(): building.pending_outputs = building.batch.outputs.duplicate(true)
  else: cooking.outputs = building.batch.outputs.duplicate(true); cooking.state = "done"
  building.batch.clear()
  ValleyPersonalRules.commit(world,previous)
  return
 if not blocked(building).is_empty() or building.environment_paused: return
 # Recover an order whose inputs were committed but whose timer was lost.
 # Give it priority over new orders so completion credits the correct player.
 for order: Dictionary in building.manual_orders:
  if not cooking.is_empty() and order != cooking: continue
  if order.state not in ["ready", "cooking"]: continue
  var previous: Dictionary = save.capture_state()
  if order.state == "cooking" and not order.get("outputs", {}).is_empty():
   order.state = "done"
   ValleyPersonalRules.commit(world,previous)
   return
  building.batch = effective(order)
  building.batch["elapsed"] = 0.0
  building.batch["output"] = str(building.batch.outputs.keys()[0])
  building.batch["quantity"] = int(building.batch.outputs[building.batch.output])
  order.supplies.clear()
  order.state = "cooking"
  building.manual_user = str(order.identity)
  ValleyPersonalRules.commit(world,previous)
  return
