extends Area2D

signal picked_up(item: ItemData)

@export var fall_speed: float = 216.0

var item_data: ItemData
var _t: float = 0.0


func _ready() -> void:
	body_entered.connect(_on_body_entered)
	var shape := CircleShape2D.new()
	shape.radius = 20.0
	$CollisionShape2D.shape = shape


func _physics_process(delta: float) -> void:
	position.y += fall_speed * delta
	_t += delta
	queue_redraw()
	if position.y > Arena.HEIGHT + 30.0:
		queue_free()


func _on_body_entered(body: Node) -> void:
	if body.is_in_group("paddle"):
		picked_up.emit(item_data)
		queue_free()


func _draw() -> void:
	# Lekkie "bujanie" tylko wizualne, kolizja zostaje stala
	var bob := Vector2(0.0, sin(_t * 6.0) * 3.0)
	Style.draw_disc(self, bob, 21.0, Style.PANEL, 3.0)
	if item_data:
		Style.draw_slot_icon(self, item_data.slot, bob, 0.5, item_data.get_rarity_color())
