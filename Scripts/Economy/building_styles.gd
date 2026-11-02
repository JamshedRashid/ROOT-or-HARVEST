extends RefCounted
const PRICES := {"well":500,"windmill":1000,"coop":750,"pump":1000}
static func migrate(options: Dictionary) -> void:
 if int(options.get("windmill_quaternius_owned",0))>0:options["pump_quaternius_owned"]=1
 if int(options.get("windmill_style",0))==2:
  if not options.has("pump_style"):options["pump_style"]=1
  options["windmill_style"]=0
static func role_for(kind: String) -> String:
 return "dairy" if kind=="coop" else "builder"
static func variants_for(kind: String) -> Array:
 return [0,1,2,3] if kind=="well" else [0,1,2] if kind=="coop" else [0,1] if kind in ["windmill","pump"] else []
static func quaternius(kind: String, variant: int) -> bool:
 return (kind=="well" and variant==3) or (kind=="coop" and variant==2) or (kind=="pump" and variant==1)
static func owned_key(kind: String, variant: int) -> String:
 return kind+("_quaternius_owned" if quaternius(kind,variant) else "_harvest_owned" if variant==2 else "_rustic_owned")
static func price(kind: String, variant: int) -> int:
 if variant==0:return 0
 return 750 if kind=="well" and variant==2 else int(PRICES.get(kind,0))
static func label(kind: String, variant: int) -> String:
 if variant==0:return "Original "+kind.capitalize()
 if quaternius(kind,variant):return {"well":"Country Well","coop":"Red Farm Coop","pump":"Tower Water Pump"}[kind]
 return ("Harvest " if variant==2 else "Farmhouse " if kind=="coop" else "Rustic ")+kind.capitalize()
static func purchase(world: Node, kind: String, variant: int, person: Dictionary = {}) -> String:
 if not PRICES.has(kind) or variant not in variants_for(kind): return "Unknown building style."
 var options: Dictionary = world.get_node("SoloServices").worker_levels
 migrate(options)
 var wallet: Dictionary = ValleyPersonalRules.account(world,str(person.identity)) if not person.is_empty() else {}
 if not wallet.is_empty() and str(wallet.get("role",""))!=role_for(kind):return "This style requires the "+role_for(kind)+" profession."
 var bank: Node = world.get_node("Inventory")
 var balance: int = int(wallet.money) if not wallet.is_empty() else int(bank.money)
 var key := owned_key(kind,variant)
 var cost: int = price(kind,variant) if variant>0 and int(options.get(key,0))==0 else 0
 if balance<cost: return "Not enough coins for this style."
 var old := options.duplicate(true)
 if not wallet.is_empty(): wallet.money=balance-cost
 else: bank.money=balance-cost
 if variant>0: options[key]=1
 options[kind+"_style"]=variant
 if not world.get_node("SaveManager").save_game():
  options.clear();options.merge(old)
  if not wallet.is_empty():wallet.money=balance
  else:bank.money=balance
  return "Could not save style; coins returned."
 return "Village "+kind+" style updated. Owned styles can be switched free."
