extends Area2D

signal hit_player(damage: int)

@export var fall_speed: float = 312.0
@export var damage: int = 4

var move_dir: Vector2 = Vector2.DOWN
var _t: float = 0.0


func _ready() -> void:
	body_entered.connect(_on_body_entered)
	var shape := CircleShape2D.new()
	shape.radius = 9.0
	$CollisionShape2D.shape = shape


func _physics_process(delta: float) -> void:
	_t += delta
	position += move_dir.normalized() * fall_speed * delta
	queue_redraw()
	if position.y > Arena.HEIGHT + 30.0 or position.x < -30.0 or position.x > Arena.WIDTH + 30.0:
		queue_free()


func _on_body_entered(body: Node) -> void:
	if body.is_in_group("paddle"):
		hit_player.emit(damage)
		queue_free()


func _draw() -> void:
	Style.draw_glow(self, Vector2.ZERO, 24.0, Color("#ff5d73"), 3)
	Style.draw_star(self, Vector2.ZERO, 15.0, 4.5, 4, Color("#ff5d73"), Style.INK, 2.0, _t * 7.0)
	Style.draw_star(self, Vector2.ZERO, 8.0, 2.5, 4, Style.GOLD, Style.INK, 1.5, -_t * 9.0)
