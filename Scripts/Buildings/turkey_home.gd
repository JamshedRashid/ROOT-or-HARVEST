extends YardCoop
func producing_count() -> int:return count_kind("turkey")
func active_recipe() -> Dictionary:
 return {"id":"yard_turkey","inputs":{"animal_feed":needed(),"well_water":needed()},"outputs":{"turkey_meat":producing_count()},"duration":3240.0,"alternatives":{}}
func production_status() -> String:return "%s/8 turkeys · %s" % [flock.size(),"Ready" if not pending_outputs.is_empty() else "Producing" if not batch.is_empty() else "Buy turkeys; deliver feed and water"]
func build_workshop_visual() -> void:
 super.build_workshop_visual()
 for x in [-4.0,4.0]:
  for y in [0.5,1.0]:FarmVisuals.box(self,Vector3(x,y,3),Vector3(0.1,0.1,8),Color("ae845c"))
 for y in [0.5,1.0]:FarmVisuals.box(self,Vector3(0,y,7),Vector3(8,0.1,0.1),Color("ae845c"))
func bird_route(id: int, _epoch: int) -> Array[Vector3]:
 var result: Array[Vector3]=[]
 var x: float=-2.7+posmod(id-1,4)*1.8
 var z: float=2.0+((id-1)/4)*2.2
 for offset in [0.0,0.6,1.1,0.6,0.0]:result.append(to_global(Vector3(x,0,z+offset)))
 return result
