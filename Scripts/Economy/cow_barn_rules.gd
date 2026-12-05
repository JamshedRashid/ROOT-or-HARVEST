extends RefCounted
const COW_PRICE := 250
static func action(world: Node, barn: CowBarn, operation: String, person: Dictionary={}) -> String:
 if not world.get_node("SaveManager").authoritative:return "Barn actions require the village host."
 if not is_instance_valid(barn) or not barn.is_operational():return "Choose a completed animal barn."
 var purchasing:=operation=="buy" or operation.begins_with("buy_")
 if not purchasing and not barn.road_access_active():return "Connect a road beside this barn before managing production."
 var breed:=operation.trim_prefix("buy_") if operation.begins_with("buy_") else str(barn.breeds()[0])
 if purchasing and breed not in barn.breeds():return "Choose the matching animal barn."
 if not purchasing and operation not in ["upgrade","feed","water","collect"]:return "Unknown barn action."
 var wallet: Dictionary=ValleyPersonalRules.account(world,str(person.identity)) if not person.is_empty() else {}
 if not purchasing and not person.is_empty() and not ValleyPersonalRules.near(world,person,barn.grid_position,barn.building_data.footprint):return "Walk closer to the cow barn."
 if not wallet.is_empty() and (purchasing or operation in ["upgrade","collect"]) and str(wallet.role)!="dairy":return "Choose Dairy Farmer to manage cows or collect milk."
 var bank: Node=world.get_node("Inventory")
 var inventory: Dictionary=wallet.inventory if not wallet.is_empty() else bank.resources
 var balance: int=int(wallet.money) if not wallet.is_empty() else int(bank.money)
 var old_state:=barn.barn_state()
 var old_stock: Vector2i=Vector2i(barn.feed_stock,barn.drinking_water)
 var old_inventory:=inventory.duplicate(true)
 var old_ready: bool=barn.milk_ready
 var old_reserved: bool=barn.feed_reserved
 var old_progress: float=barn.milk_progress
 var old_ledger:=barn.livestock_suppliers.duplicate(true)
 var cost:=0
 if purchasing or operation=="upgrade":
  if barn.feed_reserved or barn.milk_ready:return "Collect the current milk batch before changing the herd or barn."
  if purchasing:
   if barn.cow_count>=barn.capacity():return "Barn is full; upgrade for more capacity."
   cost=COW_PRICE
  else:
   if barn.barn_level>=3:return "Barn is already level 3."
   cost=500*barn.barn_level
  if balance<cost:return "Not enough coins."
  if purchasing:
   barn.cow_count+=1
   barn.cow_designs.append(breed)
  else:barn.barn_level+=1
 elif operation in ["feed","water"]:
  var water: bool=operation=="water"
  var missing: int=0 if barn.feed_reserved or barn.milk_ready else maxi(0,int(barn.cow_count>0)-(barn.drinking_water if water else barn.feed_stock))
  var id: String="well_water" if water else "animal_feed"
  if missing==0:return "This cycle needs no more "+id+"."
  if int(inventory.get(id,0))<1:return "Collect "+id.replace("_"," ")+" first."
  inventory[id]=int(inventory[id])-1
  if water:barn.drinking_water+=1
  else:barn.feed_stock+=1
 else:
  if not barn.milk_ready and barn.retired_products.is_empty():return "Products are not ready."
  var goods:=barn.harvest_products()
  if wallet.is_empty() and not bank.can_store(goods):return "Dairy storage is full; make room before collecting milk."
  if not barn.try_collect_milk():return "Milk was already collected."
  for output: String in goods:inventory[output]=int(inventory.get(output,0))+int(goods[output])
 if not wallet.is_empty():wallet.money=balance-cost
 else:bank.money=balance-cost
 if not world.get_node("SaveManager").save_game():
  barn.restore_barn(old_state)
  barn.feed_stock=old_stock.x;barn.drinking_water=old_stock.y
  barn.milk_ready=old_ready;barn.feed_reserved=old_reserved;barn.milk_progress=old_progress;barn.livestock_suppliers=old_ledger
  inventory.clear();inventory.merge(old_inventory)
  if not wallet.is_empty():wallet.money=balance
  else:bank.money=balance
  return "Could not save; coins and resources restored."
 barn.refresh_barn()
 if wallet.is_empty():
  if cost>0:bank.money_changed.emit(bank.money)
  for id: String in inventory:
   if int(inventory[id])!=int(old_inventory.get(id,0)):bank.resource_changed.emit(id,int(inventory[id]))
 preload("res://Scripts/Multiplayer/valley_livestock.gd").publish_soon(barn)
 return "%s barn updated · %s/%s animals · Level %s" % [barn.family().capitalize(),barn.cow_count,barn.capacity(),barn.barn_level]
