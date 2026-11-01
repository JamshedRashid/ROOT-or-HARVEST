extends RefCounted
const PRICE := 250
static func state(world: Node, person: Dictionary = {}) -> Dictionary:
 if not person.is_empty():return ValleyPersonalRules.account(world,str(person.identity)).get("upgrades",{})
 return world.get_node("SoloServices").worker_levels
static func purchase(world: Node, variant: int, person: Dictionary = {}) -> String:
 if variant not in [0,1]:return "Unknown watering tool."
 var personal := not person.is_empty()
 var wallet: Dictionary=ValleyPersonalRules.account(world,str(person.identity)) if personal else {}
 if personal and str(wallet.get("role",""))!="farmer":return "Choose the Farmer profession to use this watering tool."
 if personal and not wallet.has("upgrades"):wallet["upgrades"]={}
 var options: Dictionary=wallet.upgrades if personal else world.get_node("SoloServices").worker_levels
 var old: Dictionary=options.duplicate(true)
 var inventory: Node=world.get_node("Inventory")
 var balance: int=int(wallet.money) if personal else int(inventory.money)
 var cost:=PRICE if variant==1 and int(options.get("farm_watering_can",0))==0 else 0
 if balance<cost:return "Farm Watering Can costs $250."
 if int(options.get("watering_variant",0))==variant and cost==0:return "This watering tool is already equipped."
 if personal:wallet.money=balance-cost
 else:inventory.money=balance-cost
 if variant==1:options["farm_watering_can"]=1
 options["watering_variant"]=variant
 if not world.get_node("SaveManager").save_game():
  options.clear();options.merge(old)
  if personal:wallet.money=balance
  else:inventory.money=balance
  return "Could not save watering tool choice. Your coins were returned."
 return "Farm Watering Can equipped" if variant==1 else "Original watering tool equipped"
