extends RefCounted
class_name ProximitySystem
## Local emitter index, deterministic footprint distance and one timer calculation.
var ctx: VillagePlacement
var entries: Dictionary = {}
var index: Dictionary = {}
var owners: Dictionary = {}
var dirty: Dictionary = {}
var initialized := false
var applying := false
var cache: Dictionary = {}
var cache_footprints: Dictionary = {}
var legacy_receivers: Dictionary = {}
var cache_by_cell: Dictionary = {}
var legacy_cache: Dictionary = {}
var sun_signature := ""
var combinations := {"water":"sum","drinking_water":"sum","shade":"max","wind":"max","pollution":"sum"}
var evaluations := 0

func _init(context: VillagePlacement) -> void: ctx=context
func grid() -> GridManager: return ctx.grid_manager
func cells(building: Building) -> Array[Vector2i]:
 return grid().get_footprint_cells(building.get_meta("grid_origin",building.grid_position),building.building_data.footprint)
func ensure() -> void:
 if initialized: return
 initialized=true
 grid().occupancy_changed.connect(changed)
 var seen: Dictionary = {}
 for building: Building in grid().occupied_positions.values():
  if not seen.has(building):
   seen[building]=true
   register(building)
func shutdown() -> void:
 for id in entries.keys(): unregister(id)
 if initialized and is_instance_valid(grid()) and grid().occupancy_changed.is_connected(changed): grid().occupancy_changed.disconnect(changed)
 initialized=false
func unregister(id: int) -> void:
 if not entries.has(id): return
 var entry: Dictionary=entries[id]
 for resource: Resource in entry.resources:
  if resource.changed.is_connected(entry.callback): resource.changed.disconnect(entry.callback)
 for cell: Vector2i in entry.coverage:
  if index.has(cell):
   index[cell].erase(id)
   if index[cell].is_empty(): index.erase(cell)
  dirty[cell]=true
 for cell: Vector2i in entry.cells:
  if owners.get(cell)==id: owners.erase(cell)
 entries.erase(id)
func register(building: Building) -> void:
 var id := building.get_instance_id()
 unregister(id)
 if building.is_queued_for_deletion() or building.building_data==null: return
 var footprint := cells(building)
 var effects := building.building_data.environmental_rings()
 var radius := building.building_data.shade_multipliers().size()*2
 for values: Array in effects.values(): radius=maxi(radius,mini(32,values.size()))
 var coverage: Dictionary = {}
 for at: Vector2i in footprint:
  owners[at]=id
  dirty[at]=true
  for x in range(-radius,radius+1):
   for y in range(-radius,radius+1):
    if absi(x)+absi(y)>radius: continue
    var cell := at+Vector2i(x,y)
    coverage[cell]=true
    if not index.has(cell): index[cell]={}
    index[cell][id]=true
    dirty[cell]=true
 var callback := source_changed.bind(id)
 var resources: Array[Resource] = [building.building_data]
 for resource: Resource in [building.building_data.proximity_profile,building.building_data.environment_profile]:
  if resource!=null: resources.append(resource)
 for resource: Resource in resources:
  if not resource.changed.is_connected(callback): resource.changed.connect(callback)
 entries[id]={"building":weakref(building),"cells":footprint,"coverage":coverage.keys(),"effects":effects,"resources":resources,"callback":callback,"operational":building.is_operational()}
func source_changed(id: int) -> void:
 if not entries.has(id): return
 var building := entries[id].building.get_ref() as Building
 if is_instance_valid(building): register(building)
 apply_dirty()
func changed(changed_cells: Array) -> void:
 var ids: Dictionary = {}
 for cell: Vector2i in changed_cells:
  if owners.has(cell): ids[owners[cell]]=true
  var building := grid().get_building(cell) as Building
  if is_instance_valid(building): ids[building.get_instance_id()]=building
 for id: int in ids:
  var building: Building
  if ids[id] is Building: building=ids[id]
  elif entries.has(id): building=entries[id].building.get_ref() as Building
  if is_instance_valid(building) and grid().get_building(cells(building)[0])==building: register(building)
  else: unregister(id)
 apply_dirty()
func apply_dirty() -> void:
 if applying: return
 var save := ctx.get_parent().get_node_or_null("SaveManager")
 if save!=null and save.loading: return
 applying=true
 var invalid: Dictionary = {}
 for cell: Vector2i in dirty:
  for key: String in cache_by_cell.get(cell,{}): invalid[key]=true
 for key: String in invalid: invalidate_key(key)
 var targets: Dictionary = {}
 for cell: Vector2i in dirty:
  var target := grid().get_building(cell) as Building
  if is_instance_valid(target): targets[target.get_instance_id()]=target
 dirty.clear()
 for target: Building in targets.values(): apply(target)
 applying=false
func refresh_all() -> void:
 ensure()
 if check_sun(): refresh_sun()
 # Public compatibility hook; occupancy/property signals have already localized updates.
 for id: int in entries.keys():
  var old := entries[id].building.get_ref() as Building
  if not is_instance_valid(old) or old.is_queued_for_deletion() or grid().get_building(entries[id].cells[0])!=old: unregister(id)
 var seen: Dictionary = {}
 for cell: Vector2i in grid().occupied_positions:
  var building := grid().get_building(cell) as Building
  var id := building.get_instance_id()
  if seen.has(id): continue
  seen[id]=true
  if not entries.has(id) or entries[id].operational!=building.is_operational() or entries[id].resources[0]!=building.building_data: register(building)
 apply_dirty()
func distance_between(a: Array[Vector2i],b: Array[Vector2i]) -> int:
 var result := 999
 for first: Vector2i in a:
  for second: Vector2i in b: result=mini(result,absi(first.x-second.x)+absi(first.y-second.y))
 return result
func sample(cell: Vector2i,target: Building=null) -> Dictionary:
 ensure()
 var footprint: Array[Vector2i] = []
 if target==null: footprint.append(cell)
 else: footprint=cells(target)
 check_sun()
 var key := str(cell)+":"+str(target.get_instance_id() if target!=null else 0)
 if cache.has(key): return cache[key].duplicate(true)
 var candidates: Dictionary = {}
 for at: Vector2i in footprint:
  for id: int in index.get(at,{}): candidates[id]=true
 var result := {"water":0.0,"drinking_water":0.0,"shade":0.0,"wind":0.0,"pollution":0.0,"legacy_water":1.0,"legacy_shade":1.0,"legacy_candidate":false}
 var clock := ctx.get_parent().get_node_or_null("DayNightCycle") as DayNightCycle
 for id: int in candidates:
  if not entries.has(id): continue
  var entry: Dictionary=entries[id]
  var source := entry.building.get_ref() as Building
  if not is_instance_valid(source) or source==target or not source.is_operational(): continue
  var distance := distance_between(footprint,entry.cells)
  if distance<1: continue
  for effect: String in entry.effects:
   var rings: Array=entry.effects[effect]
   if distance>rings.size(): continue
   var value := maxf(0,float(rings[distance-1]))
   if not is_finite(value): continue
   result[effect]=maxf(float(result.get(effect,0)),value) if combinations.get(effect,"sum")=="max" else float(result.get(effect,0))+value
  var data: BuildingData=source.building_data
  if data.influence_type==BuildingData.InfluenceType.WATER and distance<=data.influence_multipliers.size(): result.legacy_water=maxf(result.legacy_water,data.influence_multipliers[distance-1])
  var shade: Array[float] = []
  for strength: float in entry.effects.get("shade",[]): shade.append(1.0-clampf(strength,0,1))
  if not shade.is_empty(): result.legacy_candidate=true
  var multiplier := clock.shade_multiplier(cell,source,shade) if clock!=null and clock.enabled else shade[distance-1] if distance<=shade.size() else 1.0
  result.legacy_shade=minf(result.legacy_shade,multiplier)
 cache[key]=result.duplicate(true)
 cache_footprints[key]=footprint
 for at: Vector2i in footprint:
  if not cache_by_cell.has(at): cache_by_cell[at]={}
  cache_by_cell[at][key]=true
 if result.legacy_candidate: legacy_cache[key]=true
 return result
func profile_for(data: BuildingData) -> EnvironmentProfile:
 return data.environment_profile if data.environment_profile!=null else EnvironmentProfile.new()
func evaluate(cell: Vector2i,data: BuildingData,base_time: float,target: Building=null,delivered_water: float=0) -> Dictionary:
 evaluations+=1
 var result := sample(cell,target)
 var profile := profile_for(data)
 var required := maxf(1.0 if data.needs_drinking_water else 0.0,profile.required_water if is_finite(profile.required_water) else 0.0)
 var passive := float(result.get("drinking_water" if data.needs_drinking_water else profile.water_effect,0))
 var remaining := maxf(0,required-passive-maxf(0,delivered_water))
 var efficiency := 1.0
 var water_rate: float = result.legacy_water if profile.legacy_water_boost else 1.0
 var shade_rate: float = result.legacy_shade if profile.legacy_shade else maxf(0,1.0-clampf(result.shade,0,1)*maxf(0,profile.shade_sensitivity))
 efficiency*=water_rate*shade_rate
 efficiency*=maxf(0,1.0-clampf(result.wind,0,1)*maxf(0,profile.wind_sensitivity))
 efficiency*=maxf(0,1.0-clampf(result.pollution,0,1)*maxf(0,profile.pollution_sensitivity))
 for effect: String in profile.extra_sensitivities:
  if effect in ["water","drinking_water","shade","wind","pollution"]: continue
  efficiency*=maxf(0,1.0-float(result.get(effect,0))*float(profile.extra_sensitivities[effect]))
 var paused := remaining>0 and profile.shortage_behavior=="pause"
 if remaining>0 and profile.shortage_behavior=="efficiency": efficiency*=clampf(profile.shortage_efficiency,0.001,1.0)
 var minimum := clampf(profile.minimum_efficiency if is_finite(profile.minimum_efficiency) else 0.001,0.001,100)
 var maximum := maxf(minimum,minf(100,profile.maximum_efficiency if is_finite(profile.maximum_efficiency) else 1.0))
 efficiency=clampf(efficiency if is_finite(efficiency) else minimum,minimum,maximum)
 result.merge({"water_rate":water_rate,"shade_penalty":1.0-shade_rate,"required_water":required,"remaining_water":remaining,"efficiency":efficiency,"paused":paused,"final_time":maxf(0.1,base_time if is_finite(base_time) else 0.1)/efficiency,"legacy":profile.legacy_water_boost or profile.legacy_shade})
 return result
func apply(target: Building) -> void:
 var data := target.building_data
 var base: float = data.growth_time if data is CropData else target.regrowth_time if target is WoodTree else float(target.active_recipe().duration) if target is ProductionBuilding else data.production_seconds
 target.environment_state=evaluate(target.grid_position,data,base,target,target.drinking_water)
 target.environment_efficiency=target.environment_state.efficiency
 target.environment_paused=target.environment_state.paused
 if target is Crop and profile_for(data).legacy_shade and target.environment_state.legacy_candidate: legacy_receivers[target.get_instance_id()]=weakref(target)
 else: legacy_receivers.erase(target.get_instance_id())
 if target is Crop and not is_equal_approx(target.growth_speed,target.environment_efficiency): target.set_growth_speed(target.environment_efficiency)
func invalidate_key(key: String) -> void:
 for cell: Vector2i in cache_footprints.get(key,[]):
  if cache_by_cell.has(cell):
   cache_by_cell[cell].erase(key)
   if cache_by_cell[cell].is_empty(): cache_by_cell.erase(cell)
 cache.erase(key)
 cache_footprints.erase(key)
 legacy_cache.erase(key)
func check_sun() -> bool:
 var clock := ctx.get_parent().get_node_or_null("DayNightCycle") as DayNightCycle
 var signature := str(clock.enabled)+":"+str(floori(clock.day_fraction*maxf(30.0,clock.cycle_seconds)*2)) if clock!=null else "none"
 if signature==sun_signature: return false
 sun_signature=signature
 for key: String in legacy_cache.keys(): invalidate_key(key)
 return true
func refresh_sun() -> void:
 ensure()
 check_sun()
 for id: int in legacy_receivers.keys():
  var target := legacy_receivers[id].get_ref() as Building
  if is_instance_valid(target) and not target.is_queued_for_deletion(): apply(target)
  else: legacy_receivers.erase(id)
