extends RefCounted
static func action(world: Node, coop: YardCoop, operation: String, person: Dictionary={}) -> String:
 var save: Node=world.get_node("SaveManager")
 if not save.authoritative or not is_instance_valid(coop) or not coop.is_operational():return "Approach an operational chicken coop."
 if operation not in ["hen","rooster","rocky","pigeon","model_rooster","model_pigeon","turkey","feed","water","collect"]:return "Unknown flock action."
 var wallet:=ValleyPersonalRules.account(world,str(person.identity)) if not person.is_empty() else {}
 if not wallet.is_empty():
  if not ValleyPersonalRules.near(world,person,coop.grid_position,coop.building_data.footprint):return "Walk closer to this coop."
  if operation in ["hen","rooster","rocky","pigeon","model_rooster","model_pigeon","turkey","collect"] and str(wallet.role)!="dairy":return "Choose Dairy Farmer to buy birds or collect eggs."
 var bank: Node=world.get_node("Inventory")
 var inventory: Dictionary=wallet.inventory if not wallet.is_empty() else bank.resources
 var balance: int=wallet.money if not wallet.is_empty() else bank.money
 var old_flock:=coop.flock_state()
 var old_goods:=inventory.duplicate(true)
 var old_outputs:=coop.pending_outputs.duplicate(true)
 var old_feed:=coop.feed_stock
 var old_water:=coop.drinking_water
 var old_sources:=coop.livestock_suppliers.duplicate(true)
 var cost:=0
 if operation in ["hen","rooster","rocky","pigeon","model_rooster","model_pigeon","turkey"]:
  if (coop is PigeonLoft)!=(operation in ["pigeon","model_pigeon"]) or (coop.get_building_type()=="turkey_home")!=(operation=="turkey"):return "Choose the matching bird home."
  if not coop.batch.is_empty() or not coop.pending_outputs.is_empty():return "Collect this egg cycle before changing the flock."
  if coop.flock.size()>=YardCoop.LIMIT:return "Coop is full (8 birds)."
  cost=150 if operation in ["rooster","model_rooster","turkey"] else 100
  if balance<cost:return "Not enough coins."
  coop.add_bird("hen" if operation=="rocky" else "rooster" if operation=="model_rooster" else "pigeon" if operation=="model_pigeon" else operation)
  if operation in ["model_rooster","model_pigeon","turkey"]:coop.flock[-1]["library_model"]={"model_rooster":"Chicken","model_pigeon":"GroundedPigeon","turkey":"Turkey"}[operation]
  if operation=="rocky":coop.flock[-1]["style"]="rocky"
 elif operation in ["feed","water"]:
  var water:=operation=="water"
  var id: String="well_water" if water else "animal_feed"
  var missing:=0 if not coop.batch.is_empty() or not coop.pending_outputs.is_empty() else maxi(0,coop.needed()-(coop.drinking_water if water else coop.feed_stock))
  if missing==0:return "No more inputs needed for this cycle."
  if int(inventory.get(id,0))<=0:return "Collect "+id.replace("_"," ")+" first."
  inventory[id]=int(inventory[id])-1
  if water:coop.drinking_water+=1
  else:coop.feed_stock+=1
 else:
  if coop.pending_outputs.is_empty():return "Eggs are not ready."
  if wallet.is_empty() and not bank.can_store(coop.pending_outputs):return "Storage is full."
  for id: String in coop.pending_outputs:inventory[id]=int(inventory.get(id,0))+int(coop.pending_outputs[id])
  coop.pending_outputs.clear()
  coop.livestock_suppliers.clear()
 if not wallet.is_empty():wallet.money=balance-cost
 else:bank.money=balance-cost
 if not save.save_game():
  coop.restore_flock(old_flock);coop.pending_outputs=old_outputs;coop.feed_stock=old_feed;coop.drinking_water=old_water;coop.livestock_suppliers=old_sources
  inventory.clear();inventory.merge(old_goods)
  if not wallet.is_empty():wallet.money=balance
  else:bank.money=balance
  return "Could not save; birds, coins and resources restored."
 if wallet.is_empty():
  bank.money_changed.emit(bank.money)
  for id: String in inventory:bank.resource_changed.emit(id,int(inventory[id]))
 preload("res://Scripts/Multiplayer/valley_livestock.gd").publish_soon(coop)
 return "Coop updated · "+coop.production_status()
