extends CharacterBody3D

signal fell_out
signal bounced
signal paddle_hit

@export var base_speed: float = 10.0
@export var out_z: float = 10.5

var speed_multiplier: float = 1.0
var damage: int = 1
var crit_chance: float = 0.05
var splash_radius: float = 0.0
var crit_chain: bool = false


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
			var is_crit := randf() < crit_chance
			var final_dmg := damage * (2 if is_crit else 1)
			var origin: Vector3 = collider.global_position
			collider.hit(final_dmg)
			_apply_splash(collider, origin, final_dmg, is_crit)

		if collider.name == "Paddle" and collider.has_method("get_half_width"):
			var half_w: float = collider.get_half_width()
			var offset := clampf((global_position.x - collider.global_position.x) / half_w, -1.0, 1.0)
			velocity = Vector3(offset * 1.25, 0.0, -1.0).normalized() * _current_speed()
			paddle_hit.emit()
		else:
			velocity = velocity.bounce(collision.get_normal()).normalized() * _current_speed()
			velocity.y = 0.0
			_prevent_horizontal_lock()
		bounced.emit()

	if global_position.z > out_z:
		fell_out.emit()


func _apply_splash(primary: Node, origin: Vector3, final_dmg: int, is_crit: bool) -> void:
	var radius := splash_radius
	var splash_dmg := 1
	if crit_chain and is_crit:
		radius = maxf(radius, 2.6)
		splash_dmg = maxi(1, int(final_dmg / 2.0))
	if radius <= 0.0:
		return
	for node in get_tree().get_nodes_in_group("breakables"):
		if node == primary or not is_instance_valid(node) or node.is_queued_for_deletion():
			continue
		var dx: float = node.global_position.x - origin.x
		var dz: float = node.global_position.z - origin.z
		if Vector2(dx, dz).length() <= radius:
			node.hit(splash_dmg)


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
