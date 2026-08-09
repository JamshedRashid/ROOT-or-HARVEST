extends Building

@export var roam_radius: float = 16.0
@export var move_speed: float = 2.0
@export var wait_time_min: float = 1.0
@export var wait_time_max: float = 3.0

@onready var sprite: AnimatedSprite3D = $CowSprite

var start_position: Vector3
var target_position: Vector3
var is_moving := false


func _ready() -> void:
	call_deferred("start_roaming")


func start_roaming() -> void:
	start_position = global_position
	choose_new_target()


func _process(delta: float) -> void:
	if not is_moving:
		return

	var direction := target_position - global_position
	direction.y = 0.0

	if direction.length() < 0.15:
		global_position = target_position
		is_moving = false
		sprite.play("idle")
		wait_before_moving()
		return

	global_position += direction.normalized() * move_speed * delta
	update_animation(direction)


func choose_new_target() -> void:
	var offset := Vector3(
		randf_range(-roam_radius, roam_radius),
		0.0,
		randf_range(-roam_radius, roam_radius)
	)

	target_position = start_position + offset
	is_moving = true


func wait_before_moving() -> void:
	await get_tree().create_timer(
		randf_range(wait_time_min, wait_time_max)
	).timeout
	choose_new_target()


func update_animation(direction: Vector3) -> void:
	if abs(direction.x) > abs(direction.z):
		sprite.play("walk_side")
		sprite.flip_h = direction.x < 0.0
	elif direction.z > 0.0:
		sprite.play("walk_down")
		sprite.flip_h = false
	else:
		sprite.play("walk_up")
		sprite.flip_h = false
