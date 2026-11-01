extends RefCounted
const PRICES := {"well":500,"windmill":1000,"coop":750}
static func purchase(world: Node, kind: String, variant: int, person: Dictionary = {}) -> String:
 if not PRICES.has(kind) or variant not in ([0,1,2] if kind=="well" else [0,1]): return "Unknown building style."
 var options: Dictionary = world.get_node("SoloServices").worker_levels
 var wallet: Dictionary = ValleyPersonalRules.account(world,str(person.identity)) if not person.is_empty() else {}
 var bank: Node = world.get_node("Inventory")
 var balance: int = int(wallet.money) if not wallet.is_empty() else int(bank.money)
 var owned_key := kind+("_harvest_owned" if variant==2 else "_rustic_owned")
 var cost: int = (750 if variant==2 else int(PRICES[kind])) if variant>0 and int(options.get(owned_key,0))==0 else 0
 if balance<cost: return "Not enough coins for this style."
 var old := options.duplicate(true)
 if not wallet.is_empty(): wallet.money=balance-cost
 else: bank.money=balance-cost
 if variant>0: options[owned_key]=1
 options[kind+"_style"]=variant
 if not world.get_node("SaveManager").save_game():
  options.clear();options.merge(old)
  if not wallet.is_empty():wallet.money=balance
  else:bank.money=balance
  return "Could not save style; coins returned."
 return "Village "+kind+" style updated. Owned styles can be switched free."
