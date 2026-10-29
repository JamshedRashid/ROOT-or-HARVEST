extends Node
class_name ValleyEconomy
const ROLES := ["farmer", "woodcutter", "dairy", "fisherman", "builder", "trader"]
var personal_payments_enabled := false
const FEES := {"farmer": 10, "woodcutter": 10, "dairy": 10, "fisherman": 10, "builder": 60, "trader": 25}
var active: Dictionary = {}
@onready var save: Node = $"../SaveManager"
@onready var inventory: Node = $"../Inventory"

func enabled() -> bool:
 return save.world_kind == "friends_valley" and save.authoritative

func data() -> Dictionary:
 if not save.room_metadata.has("economy"):
  save.room_metadata["economy"] = {"accounts": {}, "tasks": {}, "ledger": [], "sequence": 0}
 preload("res://Scripts/Multiplayer/valley_testing_economy.gd").grant(save,save.room_metadata.economy.accounts)
 return save.room_metadata.economy

func register(identity: String, nickname: String) -> void:
 var state := data()
 if not state.accounts.has(identity):
  state.accounts[identity] = {"name": nickname, "money": maxi(0, int(save.room_metadata.get("starting_balances", {}).get("player", 70000))), "starting_balance_initialized": true, "inventory": {}, "role": "", "missions": {}}
 state.accounts[identity].name = nickname
 preload("res://Scripts/Multiplayer/valley_testing_economy.gd").grant(save,state.accounts)
 # Existing accounts retain their balance; grants never run on reconnect.
 state.accounts[identity]["starting_balance_initialized"] = true
 var role: String = state.accounts[identity].role
 if not ValleyPersonalRules.enabled(get_parent()) and not role.is_empty() and not holder(role).is_empty() and holder(role) != identity: state.accounts[identity].role = ""
 active[identity] = true

func disconnect_player(identity: String) -> void:
 active.erase(identity)

func holder(role: String) -> String:
 for identity: String in active:
  if str(data().accounts.get(identity, {}).get("role", "")) == role: return identity
 return ""

func busy(identity: String) -> bool:
 for task: Dictionary in data().tasks.values():
  if str(task.get("requester", task.identity)) == identity and str(task.status) == "working": return true
 return false

func choose_role(identity: String, role: String) -> String:
 if not enabled() or not active.has(identity) or role not in ROLES: return "Choose one of the six professions."
 if ValleyPersonalRules.enabled(get_parent()) and role not in ValleyPersonalRules.ROLES: return "Choose Farmer, Woodcutter, Builder or Dairy Farmer."
 if busy(identity): return "Finish your current task before switching profession."
 var owner := holder(role)
 if not ValleyPersonalRules.enabled(get_parent()) and not owner.is_empty() and owner != identity: return "That profession is occupied."
 var previous: Dictionary = data().duplicate(true)
 if ValleyPersonalRules.enabled(get_parent()) and str(data().accounts[identity].role).is_empty():
  var room: Dictionary = get_parent().get_parent().rooms[save.room_id]
  data().accounts[identity]["position"] = preload("res://Scripts/Multiplayer/valley_starter.gd").spawn(get_parent(), role, room.players.values())
 data().accounts[identity].role = role
 var equipment: String = data().accounts[identity].get("equipped", "")
 if equipment.is_empty() or not preload("res://Scripts/Multiplayer/valley_loadout.gd").valid_item(data().accounts[identity], equipment):
  var role_tools: Array = preload("res://Scripts/Multiplayer/valley_loadout.gd").tools(role)
  data().accounts[identity]["equipped"] = role_tools[0] if not role_tools.is_empty() else ""
 if not save.save_game():
  save.room_metadata.economy = previous
  return "Could not save the profession change."
 return "Profession selected: " + role.capitalize()

func reserve(identity: String, task_id: String, role: String, description: String) -> bool:
 if not enabled() or not active.has(identity) or role not in ROLES or busy(identity) or data().tasks.has(task_id): return false
 var owner := holder(role)
 if not owner.is_empty() and owner != identity: return false
 var recipient := identity
 if owner.is_empty():
  recipient = "npc:" + role
  if not data().accounts.has(recipient): data().accounts[recipient] = {"name": "Village " + role.capitalize(), "money": 0, "role": role, "missions": {}}
 var fee: int = FEES[role]
 if not inventory.has_enough_money(fee): return false
 inventory.spend_money(fee)
 data().tasks[task_id] = {"identity": recipient, "requester": identity, "role": role, "description": description, "fee": fee, "status": "working"}
 return true

func cancel(task_id: String) -> void:
 var task: Dictionary = data().tasks.get(task_id, {})
 if task.is_empty() or task.status != "working": return
 inventory.add_money(int(task.fee))
 data().tasks.erase(task_id)

func complete(task_id: String) -> bool:
 var state := data()
 var task: Dictionary = state.tasks.get(task_id, {})
 if task.is_empty() or task.status != "working": return false
 var person: Dictionary = state.accounts[task.identity]
 person.money = int(person.money) + int(task.fee)
 person.missions[task.role] = int(person.missions.get(task.role, 0)) + 1
 mystery().clues[task.role] = true
 task.status = "paid"
 state.sequence = int(state.sequence) + 1
 state.ledger.append({"number": state.sequence, "name": person.name, "task": task.description, "amount": task.fee})
 return true

func public_state(include_test_accounts: bool = false, viewer_identity: String = "") -> Dictionary:
 var accounts: Dictionary = {}
 for identity: String in data().accounts:
  if not active.has(identity) and not (include_test_accounts and identity.contains(":test:")): continue
  var person: Dictionary = data().accounts[identity]
  accounts[identity] = {"name": person.name, "money": person.money, "role": person.role, "busy": busy(identity), "missions": person.missions.duplicate(true), "upgrades": person.get("upgrades", {}).duplicate(true), "boat_hull": person.get("boat_hull", 100), "equipped": person.get("equipped", "")}
  if identity == viewer_identity:
   accounts[identity].merge({"loadout": person.get("loadout", []).duplicate(true), "inventory": person.get("inventory", {}).duplicate(true)})
 var storage: Dictionary = {}
 for kind: String in ["crops", "wood", "dairy"]:
  storage[kind] = {"used": inventory.storage_used(kind), "capacity": inventory.storage_capacity(kind), "reserved": inventory.storage_reserved(kind)}
 return {"storage": storage, "mission_goals": save.room_metadata.get("mission_goals", {}).duplicate(true), "personal_mode": ValleyPersonalRules.enabled(get_parent()), "owners": save.room_metadata.get("owners", {}).duplicate(true), "accounts": accounts, "fees": FEES.duplicate(), "ledger": data().ledger.slice(maxi(0, data().ledger.size() - 12)), "vault_money": inventory.money, "goods": inventory.resources.duplicate(true), "mystery": mystery().duplicate(true)}

const CLUES := {
 "farmer": "An old river mark lies beneath the paddy embankment.",
 "woodcutter": "The mango grove hides timber stamped with a ferry symbol.",
 "dairy": "The milk route passes a stone with three wave-shaped cuts.",
 "fisherman": "A net caught a brass ring from the lost ferry landing.",
 "builder": "The dock foundations match an abandoned landing upstream.",
 "trader": "An old boatman's chart points to the same bend in the river."
}

func mystery() -> Dictionary:
 if not data().has("mystery"): data()["mystery"] = {"clues": {}, "investigations": {}, "solved": false}
 return data().mystery

func investigate(identity: String, role: String) -> bool:
 if not active.has(identity) or role not in ROLES or not holder(role).is_empty() or mystery().clues.has(role) or mystery().investigations.has(role): return false
 var before: Dictionary = data().duplicate(true)
 mystery().investigations[role] = 15.0
 if not save.save_game():
  save.room_metadata.economy = before
  return false
 return true

func _process(delta: float) -> void:
 if not enabled(): return
 var quest := mystery()
 var before: Dictionary = data().duplicate(true)
 var changed := false
 for role: String in quest.investigations.keys():
  quest.investigations[role] = maxf(0, float(quest.investigations[role]) - delta)
  if float(quest.investigations[role]) <= 0:
   quest.clues[role] = true
   quest.investigations.erase(role)
   changed = true
 if quest.clues.size() == 6 and not bool(quest.solved):
  quest.solved = true
  changed = true
 if changed and not save.save_game(): save.room_metadata.economy = before

func pay(sender: String, recipient: String, amount: int, transaction: String) -> bool:
 var state := data()
 if not personal_payments_enabled or not active.has(sender) or sender == recipient or not state.accounts.has(recipient) or amount <= 0 or amount > int(state.accounts[sender].money): return false
 if not state.has("payments"): state["payments"] = {}
 if state.payments.has(transaction): return false
 var before: Dictionary = state.duplicate(true)
 state.accounts[sender].money = int(state.accounts[sender].money) - amount
 state.accounts[recipient].money = int(state.accounts[recipient].money) + amount
 state.payments[transaction] = true
 state.sequence = int(state.sequence) + 1
 state.ledger.append({"number": state.sequence, "name": state.accounts[sender].name, "task": "Personal payment to " + str(state.accounts[recipient].name), "amount": amount})
 if not save.save_game():
  save.room_metadata.economy = before
  return false
 return true

func upgrade_quote(identity: String, option: String) -> Dictionary:
 var person: Dictionary = data().accounts.get(identity, {})
 var role: String = person.get("role", "")
 if role not in ROLES or option not in (["boat", "boots", "repair"] if role == "trader" else ["tools", "boots"]): return {}
 var level: int = person.get("upgrades", {}).get(role + ":tools" if option == "tools" else option, 0)
 if (option != "boat" and level >= 1 and option != "repair") or (option == "boat" and level >= 2): return {}
 if option == "repair":
  if int(person.get("boat_hull", 100)) >= 100: return {}
  var wood: ItemData = $"../BuildingPlacement".catalog.item_for("wood")
  return {"money": 50 + 3 * wood.sell_price, "materials": {"wood": 3}, "vault_credit": 3 * wood.sell_price}
 return {"money": 200 * (level + 1), "materials": {}, "vault_credit": 0}

func purchase_upgrade(identity: String, option: String) -> bool:
 if not enabled() or not active.has(identity) or busy(identity): return false
 var person: Dictionary = data().accounts[identity]
 var quote := upgrade_quote(identity, option)
 if quote.is_empty() or int(person.money) < int(quote.money) or not inventory.has_resources(quote.materials): return false
 if person.role == "trader" and $"../TradeBoat".state != "IDLE": return false
 var before: Dictionary = data().duplicate(true)
 var old_money: int = inventory.money
 var old_resources: Dictionary = inventory.resources.duplicate(true)
 person.money = int(person.money) - int(quote.money)
 if not person.has("upgrades"): person["upgrades"] = {}
 if option == "repair": person["boat_hull"] = 100
 else:
  var key: String = str(person.role) + ":tools" if option == "tools" else option
  person.upgrades[key] = int(person.upgrades.get(key, 0)) + 1
 data().sequence = int(data().sequence) + 1
 data().ledger.append({"number": data().sequence, "name": person.name, "task": "Personal " + option + " purchase", "amount": -int(quote.money)})
 inventory.spend_resources(quote.materials)
 if int(quote.vault_credit) > 0: inventory.add_money(int(quote.vault_credit))
 if not save.save_game():
  save.room_metadata.economy = before
  inventory.money = old_money
  inventory.resources = old_resources
  return false
 return true

func action_duration(role: String, seconds: float) -> float:
 var identity := holder(role)
 if identity.is_empty(): return seconds
 return seconds * (0.75 if int(data().accounts[identity].get("upgrades", {}).get(role + ":tools", 0)) > 0 else 1.0)

func walking_speed(identity: String) -> float:
 return 8.75 if int(data().accounts.get(identity, {}).get("upgrades", {}).get("boots", 0)) > 0 else 7.0

func prepare_personal_boat(identity: String) -> void:
 var person: Dictionary = data().accounts.get(identity, {})
 var boat: TradeBoat = $"../TradeBoat"
 if boat.state != "IDLE": return
 boat.personal_cargo_limit = 10 + 5 * int(person.get("upgrades", {}).get("boat", 0)) if person.get("role", "") == "trader" else 10
 boat.hull_condition = int(person.get("boat_hull", 100))
 boat.update_visual(0)
