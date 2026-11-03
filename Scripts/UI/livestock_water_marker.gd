extends Sprite3D
class_name LivestockWaterMarker
const Animals = preload("res://Scripts/Multiplayer/valley_livestock.gd")
var feed_icon: Sprite3D
var water_icon: Sprite3D
var feed_count: Label3D
var water_count: Label3D
var progress: Label3D
var product: Sprite3D

func icon(path: String, x: float) -> Sprite3D:
	var node := Sprite3D.new()
	node.texture = load(path)
	node.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	node.pixel_size = 0.008
	node.position.x = x
	add_child(node)
	return node

func caption(x: float) -> Label3D:
	var node := Label3D.new()
	node.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	node.pixel_size = 0.006
	node.font_size = 48
	node.outline_size = 8
	node.position = Vector3(x,0,0.02)
	add_child(node)
	return node

func animal_indicator(animal: Building) -> void:
	var camera := get_viewport().get_camera_3d()
	if camera != null: global_basis = camera.global_basis
	if feed_icon == null:
		texture = null
		feed_icon = icon("res://Assets/Icons/animal_feed.svg",-0.8)
		water_icon = icon("res://Assets/Icons/water_drop.svg",0.3)
		feed_count = caption(-0.4)
		water_count = caption(0.7)
		progress = caption(0.0)
		product = icon("res://Assets/Icons/animal_feed.svg",0.0)
		product.position.y = 0.5
	var retired_ready: bool=animal is CowBarn and not animal.retired_products.is_empty()
	var busy := Animals.busy(animal) or retired_ready
	feed_icon.visible = not busy
	water_icon.visible = not busy
	feed_count.visible = not busy
	water_count.visible = not busy
	feed_count.text = str(Animals.missing(animal,false))
	water_count.text = str(Animals.missing(animal,true))
	progress.visible = busy
	var ready: bool = (animal.milk_ready or retired_ready) if animal is MilkCow else not animal.pending_outputs.is_empty()
	product.visible = ready
	if ready:
		progress.text = "READY"
		var id: String = str(animal.retired_products.keys()[0]) if retired_ready else animal.milk_item_id if animal is MilkCow else str(animal.pending_outputs.keys()[0])
		var item: ItemData = animal.get_parent().get_node("BuildingPlacement").catalog.item_for(id)
		if item != null:
			product.texture = item.icon
			product.pixel_size = 0.55/maxf(1,item.icon.get_width())
	elif busy:
		var elapsed: float = animal.milk_progress if animal is MilkCow else float(animal.batch.get("elapsed",0))
		var duration: float = animal.milk_interval if animal is MilkCow else float(animal.batch.get("duration",1))
		progress.text = "%s%% · %ss" % [int(elapsed/maxf(0.1,duration)*100),ceili(maxf(0.0,duration-elapsed))]

func _ready() -> void:
	texture = preload("res://Assets/Icons/water_drop.svg")
	billboard = BaseMaterial3D.BILLBOARD_ENABLED
	pixel_size = 0.025
	position.y = 4.2
	no_depth_test = true

func _process(_delta: float) -> void:
	var ancestor: Node = get_parent()
	while ancestor != null and not ancestor is Building: ancestor = ancestor.get_parent()
	var animal := ancestor as Building
	if Animals.enabled(animal) or animal is CowBarn or animal is YardCoop:
		visible = animal.is_operational()
		if visible: animal_indicator(animal)
	else: visible = LivestockWater.needs_delivery(animal)
