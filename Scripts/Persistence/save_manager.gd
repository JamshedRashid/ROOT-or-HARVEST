extends Node

const SAVE_PATH: String = "user://savegame.json"
const SAVE_VERSION: int = 8
@export var save_path: String = SAVE_PATH
const ValleyLibrary = preload("res://Scripts/Multiplayer/Client/valley_library.gd")
var authoritative: bool = true
var load_failed := false
var world_kind: String = "your_town"
var room_id: String = ""
var room_metadata: Dictionary = {}
var opening_guide: Dictionary = {}
var unplaced_entries: Array[Dictionary] = []
var checkpoint_remaining: float = 15.0
var loading: bool = false
@onready var inventory: Node = $"../Inventory"
@onready var grid_manager: GridManager = $"../GridManager"
@onready var building_placement: Node3D = $"../BuildingPlacement"
@onready var work: FarmWork = $"../FarmWork"

func configure_world(kind: String, id: String = "") -> bool:
	if kind == "your_town":
		world_kind = kind
		room_id = ""
		save_path = SAVE_PATH
		return true
	if kind != "friends_valley" or id.length() < 3 or id.length() > 40: return false
	var allowed := "abcdefghijklmnopqrstuvwxyz0123456789_-"
	for character: String in id:
		if not allowed.contains(character): return false
	if DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("user://friends_valley/rooms")) != OK: return false
	world_kind = kind
	room_id = id
	save_path = "user://friends_valley/rooms/" + id + ".json"
	preload("res://Scripts/Multiplayer/valley_testing_economy.gd").catalog(get_parent())
	return true

func _ready() -> void:
	initialize.call_deferred()

func initialize() -> void:
	if not authoritative: return
	if FileAccess.file_exists(save_path) or (world_kind == "friends_valley" and ValleyLibrary.exists(room_id)):
		if world_kind == "friends_valley": load_failed = not load_game()
		else: load_game()
	else:
		if world_kind == "your_town":
			SoloStarterVillage.populate(self)
			building_placement.update_all_crop_speeds()
			save_game()
			return
		create_building(building_placement.catalog.building_for("farmer_home"), (Vector2i(14, 15) if world_kind == "friends_valley" else Vector2i(6, 9)), {})
		create_building(building_placement.catalog.building_for("drinking_well"), (Vector2i(20, 15) if world_kind == "friends_valley" else Vector2i(10, 7)), {})
		ensure_bootstrap()
		add_starter_roads()
		building_placement.update_all_crop_speeds()
		save_game()

func _process(delta: float) -> void:
	if not authoritative: return
	checkpoint_remaining -= delta
	if checkpoint_remaining <= 0.0:
		checkpoint_remaining = 15.0
		save_game()

func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_CLOSE_REQUEST or (MobileRuntime.enabled() and what == NOTIFICATION_APPLICATION_PAUSED):
		save_game()

func capture_state() -> Dictionary:
	# Pending purchases and their deducted money are a single unsaved transaction.
	if loading or not building_placement.session_buildings.is_empty():
		return {}
	var entries: Array[Dictionary] = []
	var checked: Dictionary = {}
	for building: Building in grid_manager.occupied_positions.values():
		if not is_instance_valid(building) or building.is_queued_for_deletion() or not building.placement_confirmed:
			continue
		var id := building.get_instance_id()
		if checked.has(id):
			continue
		checked[id] = true
		var entry := {"building_type": building.get_building_type(), "grid_x": building.grid_position.x, "grid_y": building.grid_position.y, "position_y": building.global_position.y, "orientation": building.orientation}
		if building.get_building_type() == "tidal_mill":
			entry["energy_elapsed"] = building.elapsed
			entry["stored_energy"] = building.stored_energy
		if building is Crop or building is WoodTree:
			entry["growth_progress"] = building.growth_progress
		if building is WoodTree:
			entry["visual_size"] = building.visual_size
		if building is FishingPond:
			entry["fish_progress"] = building.fish_progress
		if building is CowBarn: entry["barn"] = building.barn_state()
		if building is YardCoop: entry["flock"] = building.flock_state()
		if building is MilkCow:
			entry["feed_exempt"] = building.feed_exempt
			entry["feed_reserved"] = building.feed_reserved
			entry["milk_progress"] = building.milk_progress
			entry["milk_ready"] = building.milk_ready
		entry["legacy_road_exempt"] = building.legacy_road_exempt
		entry["drinking_water"] = building.drinking_water
		entry["feed_stock"] = building.feed_stock
		entry["livestock_suppliers"] = building.livestock_suppliers.duplicate(true)
		entry["livestock_source_key"] = building.livestock_source_key
		if not building.construction.is_empty(): entry["construction"] = building.construction.duplicate(true)
		if building is ProductionBuilding:
			entry["production"] = building.production_save()
		if building is FarmerHome:
			entry["worker"] = building.worker_save()
		entries.append(entry)
	# Retain any records that could not fit after legacy yard expansion.
	entries.append_array(unplaced_entries)
	var data := {"version": SAVE_VERSION, "money": inventory.money, "resources": inventory.resources.duplicate(true), "buildings": entries, "boat": get_parent().get_node("TradeBoat").save_state()}
	data["solo"] = {"mode": world_kind, "player": get_parent().get_node("TownPlayer").save_state(), "services": get_parent().get_node("SoloServices").save_state()}
	data["opening_guide"] = opening_guide.duplicate(true)
	data["world_kind"] = world_kind
	data["room_id"] = room_id
	if world_kind == "friends_valley":
		data["room"] = room_metadata.duplicate(true)
		if ValleyLibrary.test_context(): data["room"]["automated_test"] = true
	data["day_cycle"] = get_parent().get_node("DayNightCycle").save_state()
	data["atmosphere"] = get_parent().get_node("WorldAtmosphere").save_state()
	data["road_rules_version"] = 1
	data["map"] = {"columns": grid_manager.grid_dimensions.x, "rows": grid_manager.grid_dimensions.y, "cell_size": grid_manager.cell_size}
	return data

func save_game() -> bool:
	if not authoritative or load_failed: return false
	if world_kind == "friends_valley": room_metadata["saved_at"] = Time.get_unix_time_from_system()
	var data := capture_state()
	if data.is_empty(): return false
	var file := FileAccess.open(save_path + ".tmp", FileAccess.WRITE)
	if file == null:
		push_error("Could not write farm save.")
		return false
	file.store_string(JSON.stringify(data, "\t"))
	file.flush()
	var error := file.get_error()
	file.close()
	if error != OK:
		push_error("Farm save write failed.")
		return false
	if world_kind == "friends_valley" and FileAccess.file_exists(save_path):
		# Rotate only validated generations. A corrupt primary never replaces a backup.
		var primary: Variant = ValleyLibrary.parse_file(save_path)
		if primary is Dictionary and primary.get("room_id", "") == room_id and primary.get("buildings") is Array:
			if FileAccess.file_exists(save_path + ".bak") and DirAccess.copy_absolute(ProjectSettings.globalize_path(save_path + ".bak"), ProjectSettings.globalize_path(save_path + ".bak2")) != OK: return false
			if DirAccess.copy_absolute(ProjectSettings.globalize_path(save_path), ProjectSettings.globalize_path(save_path + ".bak")) != OK: return false
	var renamed := DirAccess.rename_absolute(ProjectSettings.globalize_path(save_path + ".tmp"), ProjectSettings.globalize_path(save_path))
	if renamed != OK:
		push_error("Could not finish farm save.")
	return renamed == OK

func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo:
		if event.keycode == KEY_F9:
			save_game()
		elif event.keycode == KEY_F10:
			load_game()

func load_game() -> bool:
	if not authoritative: return false
	if world_kind == "friends_valley":
		var recovered := ValleyLibrary.read_save(save_path, room_id)
		return false if recovered.is_empty() else load_data(recovered)
	if not FileAccess.file_exists(save_path):
		return false
	var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(save_path))
	if not parsed is Dictionary or not parsed.get("buildings", []) is Array:
		push_error("Invalid farm save. Current farm was kept.")
		return false
	return load_data(parsed)

func load_data(data: Dictionary) -> bool:
	if not data.get("buildings", []) is Array: return false
	if str(data.get("world_kind", "your_town")) != world_kind or (world_kind == "friends_valley" and str(data.get("room_id", "")) != room_id):
		push_error("World save identity mismatch. Current village was kept.")
		return false
	if int(data.get("version", 1)) < 6 and not FileAccess.file_exists(save_path + ".production-backup"):
		DirAccess.copy_absolute(ProjectSettings.globalize_path(save_path), ProjectSettings.globalize_path(save_path + ".production-backup"))
	var replacing_animals:=false
	for entry: Dictionary in data.get("buildings",[]):
		if preload("res://Scripts/Persistence/livestock_barn_migration.gd").TYPES.has(str(entry.get("building_type",""))):replacing_animals=true
	if replacing_animals and FileAccess.file_exists(save_path) and not FileAccess.file_exists(save_path+".animal-barns-backup"):
		if DirAccess.copy_absolute(ProjectSettings.globalize_path(save_path),ProjectSettings.globalize_path(save_path+".animal-barns-backup"))!=OK:return false
	var road_legacy := int(data.get("road_rules_version", 0)) < 1
	if road_legacy and not FileAccess.file_exists(save_path + ".road-rules-backup"):
		DirAccess.copy_absolute(ProjectSettings.globalize_path(save_path), ProjectSettings.globalize_path(save_path + ".road-rules-backup"))
	var legacy := int(data.get("version", 1)) < 3
	if legacy and not FileAccess.file_exists(save_path + ".legacy-backup"):
		DirAccess.copy_absolute(ProjectSettings.globalize_path(save_path), ProjectSettings.globalize_path(save_path + ".legacy-backup"))
	var saved_room: Variant = data.get("room", {})
	if world_kind == "friends_valley" and saved_room is Dictionary: room_metadata = saved_room.duplicate(true)
	var guide: Variant = data.get("opening_guide", {})
	opening_guide = guide.duplicate(true) if guide is Dictionary and world_kind == "your_town" else {}
	loading = true
	building_placement.clear_selection()
	building_placement.cancel_placement_session(false)
	for building: Node in get_parent().get_children():
		if building is Building:
			get_parent().remove_child(building)
			building.queue_free()
	for worker: Node in get_tree().get_nodes_in_group("farmers"):
		if worker.get_parent() != get_parent(): continue
		worker.release_job()
		worker.get_parent().remove_child(worker)
		worker.queue_free()
	work.claims.clear()
	unplaced_entries.clear()
	grid_manager.occupied_positions.clear()
	building_placement.crops.clear()
	load_inventory(data)
	get_parent().get_node("DayNightCycle").restore(data.get("day_cycle", {}))
	get_parent().get_node("WorldAtmosphere").restore(data.get("atmosphere", {}))
	get_parent().get_node("TradeBoat").restore(data.get("boat", {}))
	# Preserve old non-cow buildings first, then find room for each upgraded yard.
	var entries: Array = data.get("buildings", [])
	for pass_index: int in range(2):
		for raw: Variant in entries:
			if not raw is Dictionary:
				continue
			var entry: Dictionary = raw
			var type := str(entry.get("building_type", ""))
			if (preload("res://Scripts/Persistence/livestock_barn_migration.gd").TYPES.has(type)) != (pass_index == 1):
				continue
			if int(data.get("version", 1)) < 6 and type in ["cow", "cow_shed"]:
				entry = entry.duplicate(true)
				entry["feed_exempt"] = true
			var replacement: String=preload("res://Scripts/Persistence/livestock_barn_migration.gd").TYPES.get(type,type)
			var building_data := get_building_data(replacement)
			if building_data == null:
				unplaced_entries.append(entry.duplicate(true))
				push_warning("Unknown saved building: " + type)
				continue
			if road_legacy and building_data.road_required:
				entry = entry.duplicate(true)
				entry["legacy_road_exempt"] = true
			var cell := Vector2i(int(entry.get("grid_x", 0)), int(entry.get("grid_y", 0)))
			if type == "farmer_home" and not grid_manager.can_place_footprint(cell, building_data.footprint):
				cell = find_space(cell, building_data.footprint)
			if replacement!=type:
				var previous_cell:=cell
				cell=find_space(cell,building_data.footprint)
				if cell.x<0:
					unplaced_entries.append(entry.duplicate(true))
					continue
				entry=preload("res://Scripts/Persistence/livestock_barn_migration.gd").convert(self,entry)
				var owners: Dictionary=room_metadata.get("owners",{})
				var previous_key:="%s,%s"%[previous_cell.x,previous_cell.y]
				if owners.has(previous_key):
					var identity: String=str(owners[previous_key])
					owners.erase(previous_key)
					owners["%s,%s"%[cell.x,cell.y]]=identity
			if type == "cow":
				cell = find_space(cell, building_data.footprint)
				entry = entry.duplicate(true)
				entry.erase("position_y")
			if create_building(building_data, cell, entry) == null:
				unplaced_entries.append(entry.duplicate(true))
	if legacy:
		var has_home := false
		for building: Building in grid_manager.occupied_positions.values():
			has_home = has_home or building is FarmerHome
		if not has_home:
			# Grandfather the existing global farmer into one free home.
			var home_data := get_building_data("farmer_home")
			if create_building(home_data, find_space(Vector2i(6, 9), home_data.footprint), {}) == null:
				unplaced_entries.append({"building_type": "farmer_home", "grid_x": 6, "grid_y": 9})
	if legacy:
		ensure_bootstrap()
	if road_legacy:
		for building: Building in grid_manager.occupied_positions.values():
			if building.building_data.road_required:
				building.legacy_road_exempt = not grid_manager.has_adjacent_road(building.grid_position, building.building_data.footprint, true)
	building_placement.update_all_crop_speeds()
	var solo: Variant = data.get("solo", {})
	var player_data: Variant = solo.get("player", {}) if solo is Dictionary else {}
	get_parent().get_node("TownPlayer").restore(player_data if player_data is Dictionary else {})
	var service_data: Variant = solo.get("services", {}) if solo is Dictionary else {}
	get_parent().get_node("SoloServices").restore(service_data if service_data is Dictionary else {})
	loading = false
	get_parent().get_node("UI").sync_placement()
	return true

func load_inventory(data: Dictionary, notify_unchanged: bool = true) -> void:
	var old_money: int = inventory.money
	var old_resources: Dictionary = inventory.resources.duplicate()
	inventory.money = maxi(0, int(data.get("money", inventory.starting_money)))
	var resources: Variant = data.get("resources", {})
	inventory.resources = resources.duplicate(true) if resources is Dictionary else {}
	if not inventory.resources.has("wood"):
		inventory.resources["wood"] = 30
	for item: ItemData in building_placement.catalog.produce:
		inventory.resources[item.item_id] = maxi(0, int(inventory.resources.get(item.item_id, 0)))
	if notify_unchanged or old_money != inventory.money: inventory.money_changed.emit(inventory.money)
	for id: Variant in inventory.resources:
		if notify_unchanged or int(old_resources.get(id, 0)) != int(inventory.resources[id]): inventory.resource_changed.emit(str(id), int(inventory.resources[id]))
	if not notify_unchanged:
		for id: Variant in old_resources:
			if not inventory.resources.has(id) and int(old_resources[id]) != 0: inventory.resource_changed.emit(str(id), 0)

func find_space(preferred: Vector2i, footprint: Vector2i) -> Vector2i:
	var candidates: Array[Vector2i] = []
	for x: int in range(grid_manager.grid_dimensions.x):
		for y: int in range(grid_manager.grid_dimensions.y):
			var cell := Vector2i(x, y)
			if grid_manager.can_place_footprint(cell, footprint) and work.walkable(cell + Vector2i(0, 1)):
				candidates.append(cell)
	candidates.sort_custom(func(a: Vector2i, b: Vector2i) -> bool: return (a - preferred).length_squared() < (b - preferred).length_squared())
	return candidates[0] if not candidates.is_empty() else Vector2i(-1, -1)

func create_building(data: BuildingData, cell: Vector2i, entry: Dictionary) -> Building:
	var orientation := posmod(int(entry.get("orientation", 0)), 4)
	var footprint := Vector2i(data.footprint.y, data.footprint.x) if orientation % 2 else data.footprint
	if not grid_manager.can_place_footprint(cell, footprint):
		push_warning("No room to restore " + data.display_name + " at " + str(cell))
		return null
	var building := data.building_scene.instantiate() as Building
	if building is CowBarn:
		building.building_data=data
		building.restore_barn(entry.get("barn",{}))
	if building is YardCoop: building.restore_flock(entry.get("flock",{}))
	if data.building_type == "tidal_mill":
		building.stored_energy = clampi(int(entry.get("stored_energy", 0)), 0, 1000)
		building.elapsed = clampf(float(entry.get("energy_elapsed", 0)), 0, 9.99)
	building.setup(cell, data)
	building.apply_orientation(orientation)
	data = building.building_data
	building.set_meta("building_data", data)
	building.legacy_road_exempt = bool(entry.get("legacy_road_exempt", false))
	building.construction = entry.get("construction", {}).duplicate(true)
	var bucket_limit := 8 if building is YardCoop else 6 if building is CowBarn else 2 if preload("res://Scripts/Multiplayer/valley_livestock.gd").animal(building) else 1
	if not building is YardCoop and data.environment_profile != null and is_finite(data.environment_profile.required_water): bucket_limit = maxi(1,ceili(data.environment_profile.required_water))
	building.drinking_water = clampi(int(entry.get("drinking_water", 0)), 0, bucket_limit)
	building.feed_stock = clampi(int(entry.get("feed_stock", 0)), 0, 8 if building is YardCoop else 6 if building is CowBarn else 2 if preload("res://Scripts/Multiplayer/valley_livestock.gd").animal(building) else 1)
	building.livestock_suppliers = entry.get("livestock_suppliers", {}).duplicate(true)
	var source_key: String = str(entry.get("livestock_source_key",""))
	if not source_key.is_empty(): building.livestock_source_key = source_key
	elif entry.has("building_type") and (data.drinking_water_source or data.building_type == "feed_mill"):
		# Older saves used cell-based grant keys. Preserve those during migration.
		building.livestock_source_key = "%s:%s,%s" % ["water" if data.drinking_water_source else "feed",cell.x,cell.y]
	get_parent().add_child(building)
	var base := grid_manager.grid_to_world(cell)
	building.global_position = Vector3(base.x + (data.footprint.x - 1) * grid_manager.cell_size / 2.0, float(entry.get("position_y", work.height() + data.preview_size.y / 2.0)), base.z + (data.footprint.y - 1) * grid_manager.cell_size / 2.0)
	grid_manager.add_building_footprint(cell, data.footprint, building)
	building.set_construction(building.construction)
	if building is FishingPond:
		building.fish_progress = clampf(float(entry.get("fish_progress", 0)), 0, FishingPond.FISH_INTERVAL)
	if building is ProductionBuilding:
		building.restore_production(entry.get("production", {}))
	if building is Crop:
		building.growth_progress = clampf(float(entry.get("growth_progress", 0.0)), 0.0, 1.0)
		building.is_finished = building.growth_progress >= 1.0
		building.update_visual()
		building_placement.crops[cell] = building
	if building is WoodTree:
		building.visual_size = clampf(float(entry.get("visual_size", 1.0)), 0.65, 1.2)
		building.growth_progress = clampf(float(entry.get("growth_progress", 1.0)), 0.0, 1.0)
		building.update_visual()
	if building is MilkCow:
		building.feed_exempt = bool(entry.get("feed_exempt", false))
		building.feed_reserved = bool(entry.get("feed_reserved", false))
		building.milk_progress = clampf(float(entry.get("milk_progress", 0.0)), 0.0, building.milk_interval)
		building.milk_ready = bool(entry.get("milk_ready", building.milk_progress >= building.milk_interval))
	if building is FarmerHome and entry.get("worker", {}) is Dictionary:
		building.restored_worker = entry.get("worker", {}).duplicate(true)
	preload("res://Scripts/World/world_visuals.gd").resize(building)
	return building

func get_building_data(type: String) -> BuildingData:
	return building_placement.catalog.building_for(type)

func ensure_bootstrap() -> void:
	# Free starter homes and natural groves make the money + wood economy playable.
	for type: String in ["woodcutter_home", "dairy_home"]:
		var present := false
		for building: Building in grid_manager.occupied_positions.values():
			present = present or building.get_building_type() == type
		if not present:
			var data := get_building_data(type)
			var preferred := (Vector2i(10, 15) if type == "woodcutter_home" else Vector2i(20, 15)) if world_kind == "friends_valley" else (Vector2i(4, 9) if type == "woodcutter_home" else Vector2i(10, 9))
			if create_building(data, find_space(preferred, data.footprint), {}) == null:
				unplaced_entries.append({"building_type": type, "grid_x": preferred.x, "grid_y": preferred.y})
	if world_kind == "friends_valley":
		for entry: Array in [["large_building", Vector2i(17, 12)], ["dairy_store", Vector2i(21, 12)]]:
			var present := false
			for building: Building in grid_manager.occupied_positions.values(): present = present or building.get_building_type() == entry[0]
			if not present:
				var data := get_building_data(entry[0])
				create_building(data, find_space(entry[1], data.footprint), {})
	var has_tree := false
	for building: Building in grid_manager.occupied_positions.values():
		has_tree = has_tree or building is WoodTree
	if not has_tree:
		for entry: Array in [["bamboo", Vector2i(3, 6)], ["mango_tree", Vector2i(3, 7)], ["rain_tree", Vector2i(4, 6)]]:
			var data := get_building_data(entry[0])
			create_building(data, find_space(entry[1], data.footprint), {})

func add_starter_roads() -> void:
	for building: Building in grid_manager.occupied_positions.values().duplicate():
		if not building.building_data.road_required or grid_manager.has_adjacent_road(building.grid_position, building.building_data.footprint):
			continue
		var door := building.grid_position + Vector2i(0, 1)
		if grid_manager.can_place_footprint(door):
			create_building(get_building_data("mud-road"), door, {})
