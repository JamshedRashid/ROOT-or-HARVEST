extends RefCounted
const PRICE := 500
static func state(world: Node, person: Dictionary = {}) -> Dictionary:
 if not person.is_empty():return ValleyPersonalRules.account(world,str(person.identity)).get("upgrades",{})
 return world.get_node("SoloServices").worker_levels
static func purchase(world: Node, variant: int, person: Dictionary = {}) -> String:
 if variant not in [0,1]:return "Unknown axe."
 var personal := not person.is_empty()
 var wallet: Dictionary=ValleyPersonalRules.account(world,str(person.identity)) if personal else {}
 if personal and str(wallet.get("role",""))!="woodcutter":return "Choose the Woodcutter profession to use this axe."
 if personal and not wallet.has("upgrades"):wallet["upgrades"]={}
 var options: Dictionary=wallet.upgrades if personal else world.get_node("SoloServices").worker_levels
 var old: Dictionary=options.duplicate(true)
 var inventory: Node=world.get_node("Inventory")
 var balance: int=int(wallet.money) if personal else int(inventory.money)
 var cost:=PRICE if variant==1 and int(options.get("camping_axe",0))==0 else 0
 if balance<cost:return "Camping Axe costs $500."
 if int(options.get("axe_variant",0))==variant and cost==0:return "This axe is already equipped."
 if personal:wallet.money=balance-cost
 else:inventory.money=balance-cost
 if variant==1:options["camping_axe"]=1
 options["axe_variant"]=variant
 if not world.get_node("SaveManager").save_game():
  options.clear();options.merge(old)
  if personal:wallet.money=balance
  else:inventory.money=balance
  return "Could not save axe choice. Your coins were returned."
 return "Camping Axe equipped" if variant==1 else "Original axe equipped"
