extends CharacterBody3D

signal fell_out
signal bounced

@export var base_speed: float = 10.0
@export var out_z: float = 10.5

var speed_multiplier: float = 1.0
var damage: int = 1


func _ready() -> void:
	reset_above_paddle(Vector3(0.0, 0.0, 5.5))


func reset_above_paddle(pos: Vector3) -> void:
	global_position = Vector3(clampf(pos.x, -6.5, 6.5), 0.0, pos.z)
	var dir_x := randf_range(-0.6, 0.6)
	velocity = Vector3(dir_x, 0.0, -1.0).normalized() * _current_speed()


func _physics_process(delta: float) -> void:
	var collision := move_and_collide(velocity * delta)
	if collision:
		var collider := collision.get_collider()
		if collider.has_method("hit"):
			collider.hit(damage)

		if collider.name == "Paddle" and collider.has_method("get_half_width"):
			var half_w: float = collider.get_half_width()
			var offset := clampf((global_position.x - collider.global_position.x) / half_w, -1.0, 1.0)
			velocity = Vector3(offset * 1.25, 0.0, -1.0).normalized() * _current_speed()
		else:
			velocity = velocity.bounce(collision.get_normal()).normalized() * _current_speed()
			velocity.y = 0.0
			_prevent_horizontal_lock()
		bounced.emit()

	if global_position.z > out_z:
		fell_out.emit()


func _prevent_horizontal_lock() -> void:
	var min_z := _current_speed() * 0.25
	if absf(velocity.z) < min_z:
		var sign_z := -1.0 if velocity.z <= 0.0 else 1.0
		velocity.z = sign_z * min_z
		velocity = velocity.normalized() * _current_speed()


func set_speed_multiplier(mult: float) -> void:
	speed_multiplier = mult
	velocity = velocity.normalized() * _current_speed()


func _current_speed() -> float:
	return base_speed * speed_multiplier
