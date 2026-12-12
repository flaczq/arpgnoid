extends CharacterBody2D

signal fell_out
signal bounced
signal paddle_hit

@export var base_speed: float = 440.0
@export var radius: float = 9.0

var speed_multiplier: float = 1.0
var damage: int = 1
var crit_chance: float = 0.05
var splash_radius: float = 0.0   # w pikselach
var crit_chain: bool = false

var _t: float = 0.0
var _trail: Array[Vector2] = []


func _ready() -> void:
	motion_mode = CharacterBody2D.MOTION_MODE_FLOATING
	var shape := CircleShape2D.new()
	shape.radius = radius
	$CollisionShape2D.shape = shape
	reset_above_paddle(Vector2(Arena.WIDTH * 0.5, Arena.PADDLE_Y - 40.0))


func reset_above_paddle(pos: Vector2) -> void:
	global_position = Vector2(clampf(pos.x, 40.0, Arena.WIDTH - 40.0), pos.y)
	_trail.clear()
	var dir_x := randf_range(-0.6, 0.6)
	velocity = Vector2(dir_x, -1.0).normalized() * _current_speed()


func _physics_process(delta: float) -> void:
	_t += delta
	_trail.push_front(global_position)
	if _trail.size() > 7:
		_trail.pop_back()
	queue_redraw()

	var collision := move_and_collide(velocity * delta)
	if collision:
		var collider := collision.get_collider() as Node2D
		if collider and collider.has_method("hit"):
			var is_crit := randf() < crit_chance
			var final_dmg := damage * (2 if is_crit else 1)
			var origin: Vector2 = collider.global_position
			collider.hit(final_dmg)
			_apply_splash(collider, origin, final_dmg, is_crit)

		if collider and collider.is_in_group("paddle") and collider.has_method("get_half_width"):
			var half_w: float = collider.get_half_width()
			var offset := clampf((global_position.x - collider.global_position.x) / half_w, -1.0, 1.0)
			velocity = Vector2(offset * 1.25, -1.0).normalized() * _current_speed()
			paddle_hit.emit()
		else:
			velocity = velocity.bounce(collision.get_normal()).normalized() * _current_speed()
			_prevent_horizontal_lock()
		bounced.emit()

	if global_position.y > Arena.OUT_Y:
		fell_out.emit()


func _apply_splash(primary: Node, origin: Vector2, final_dmg: int, is_crit: bool) -> void:
	var rad := splash_radius
	var splash_dmg := 1
	if crit_chain and is_crit:
		rad = maxf(rad, 2.6 * Arena.UNIT)
		splash_dmg = maxi(1, int(final_dmg / 2.0))
	if rad <= 0.0:
		return
	for node in get_tree().get_nodes_in_group("breakables"):
		if node == primary or not is_instance_valid(node) or node.is_queued_for_deletion():
			continue
		if node.global_position.distance_to(origin) <= rad:
			node.hit(splash_dmg)


func _prevent_horizontal_lock() -> void:
	var min_y := _current_speed() * 0.25
	if absf(velocity.y) < min_y:
		var sign_y := -1.0 if velocity.y <= 0.0 else 1.0
		velocity.y = sign_y * min_y
		velocity = velocity.normalized() * _current_speed()


func set_speed_multiplier(mult: float) -> void:
	speed_multiplier = mult
	velocity = velocity.normalized() * _current_speed()


func _current_speed() -> float:
	return base_speed * speed_multiplier


func _draw() -> void:
	# Ognista smuga: od zlotego przy pilce do czerwonego na koncu.
	var count := _trail.size()
	for i in count:
		var p: Vector2 = _trail[i] - global_position
		var k := 1.0 - float(i) / float(maxi(count, 1))
		var col := Style.ACCENT.lerp(Style.GOLD, k)
		draw_circle(p, radius * (0.25 + 0.75 * k), Color(col, 0.50 * k), true, -1.0, true)

	# Poswiata, czarny kontur i rozzarzony rdzen (wartosci >1 = bloom).
	for i in 4:
		draw_circle(Vector2.ZERO, radius * (3.0 - float(i) * 0.55), Color(Style.GOLD, 0.05 + 0.04 * float(i)), true, -1.0, true)
	draw_circle(Vector2.ZERO, radius + 3.0, Style.INK, true, -1.0, true)
	draw_circle(Vector2.ZERO, radius + 1.0, Color(2.2, 1.8, 0.9), true, -1.0, true)
	Style.draw_ring(self, Vector2.ZERO, radius + 5.5, Color(Style.ACCENT, 0.75), 2.0)

	# Obracajaca sie gwiazda i blysk.
	Style.draw_star(self, Vector2.ZERO, radius * 0.95, radius * 0.36, 4, Color(1.0, 0.45, 0.15), Style.INK, 1.6, _t * 3.4)
	Style.draw_sparkle(self, Vector2(radius * 0.95, -radius * 0.85), radius * 0.55, Color(2.0, 2.0, 2.0), _t * 2.0)
