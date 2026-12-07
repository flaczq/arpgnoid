extends Area3D

signal hit_player(damage: int)

@export var fall_speed: float = 6.5
@export var damage: int = 4

var move_dir: Vector3 = Vector3(0.0, 0.0, 1.0)


func _ready() -> void:
	body_entered.connect(_on_body_entered)


func _physics_process(delta: float) -> void:
	position += move_dir.normalized() * fall_speed * delta
	if position.z > 11.0 or absf(position.x) > 9.0:
		queue_free()


func _on_body_entered(body: Node3D) -> void:
	if body.name == "Paddle":
		hit_player.emit(damage)
		queue_free()
