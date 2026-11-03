extends RefCounted
## Replace automatic-animal shelters without creating free livestock or losing old cycles.
const TYPES={"cow":"cow_barn","cow_shed":"cow_barn","goat_shed":"goat_barn","sheep_pen":"sheep_barn","turkey_ranch":"turkey_home"}
static func credit(save: Node, goods: Dictionary, identity: String="") -> void:
 var accounts: Dictionary=save.room_metadata.get("economy",{}).get("accounts",{})
 var target: Dictionary=accounts[identity].inventory if accounts.has(identity) else save.inventory.resources
 for id: String in goods:target[id]=int(target.get(id,0))+maxi(0,int(goods[id]))
static func add_goods(to: Dictionary, goods: Dictionary) -> void:
 for id: String in goods:to[id]=int(to.get(id,0))+maxi(0,int(goods[id]))
static func convert(save: Node, old: Dictionary) -> Dictionary:
 var result:=old.duplicate(true)
 var kind:=str(old.building_type)
 result.building_type=TYPES[kind]
 result["legacy_road_exempt"]=true
 result.erase("position_y")
 if kind=="turkey_ranch":
  result["flock"]={"birds":[]}
  return result
 var ready: Dictionary={}
 var cycles: Array=[]
 if kind in ["cow","cow_shed","goat_shed"]:
  if bool(old.get("milk_ready",false)):ready["milk"]=1
  elif bool(old.get("feed_reserved",false)):
   cycles.append({"outputs":{"milk":1},"elapsed":float(old.get("milk_progress",0)),"duration":50.0 if kind=="goat_shed" else 45.0})
 else:
  var production: Dictionary=old.get("production",{})
  add_goods(ready,production.get("pending_outputs",{}))
  var batch: Dictionary=production.get("batch",{})
  if not batch.is_empty():
   cycles.append({"outputs":batch.get("outputs",{str(batch.get("output","wool")):int(batch.get("quantity",1))}),"elapsed":float(batch.get("elapsed",0)),"duration":maxf(0.1,float(batch.get("duration",2160)))})
  credit(save,production.get("supplies",{}))
  credit(save,production.get("runner",{}).get("cargo",{}))
  for order: Dictionary in production.get("manual_orders",[]):
   if str(order.get("state",""))=="done":add_goods(ready,order.get("outputs",{}))
   elif str(order.get("state",""))!="cooking":credit(save,order.get("supplies",{}),str(order.get("identity","")))
 result["barn"]={"level":1,"cows":0,"cycle_cows":0,"designs":[],"retired_products":ready,"retired_cycles":cycles}
 result["milk_ready"]=false
 result["milk_progress"]=0.0
 result["feed_reserved"]=false
 result["feed_exempt"]=false
 result.erase("production")
 return result
