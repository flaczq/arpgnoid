extends Area2D

signal hit_player(damage: int)

@export var fall_speed: float = 312.0
@export var damage: int = 4

var move_dir: Vector2 = Vector2.DOWN


func _ready() -> void:
	body_entered.connect(_on_body_entered)
	var shape := CircleShape2D.new()
	shape.radius = 9.0
	$CollisionShape2D.shape = shape


func _physics_process(delta: float) -> void:
	position += move_dir.normalized() * fall_speed * delta
	if position.y > Arena.HEIGHT + 30.0 or position.x < -30.0 or position.x > Arena.WIDTH + 30.0:
		queue_free()


func _on_body_entered(body: Node) -> void:
	if body.is_in_group("paddle"):
		hit_player.emit(damage)
		queue_free()


func _draw() -> void:
	Style.draw_poly(self, PackedVector2Array([
		Vector2(0.0, -14.0), Vector2(10.0, 0.0), Vector2(0.0, 14.0), Vector2(-10.0, 0.0),
	]), Color("#ff5d73"), 3.0)
