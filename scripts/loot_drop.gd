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
	var bob := Vector2(0.0, sin(_t * 5.0) * 3.0)
	var col := item_data.get_rarity_color() if item_data else Style.GOLD

	# Slup swiatla nad przedmiotem (trzy warstwy).
	for layer in 3:
		var half_bottom := 14.0 + float(layer) * 9.0
		var half_top := 28.0 + float(layer) * 14.0
		var apex := -62.0 - float(layer) * 12.0
		draw_colored_polygon(PackedVector2Array([
			bob + Vector2(-half_bottom, -14.0), bob + Vector2(half_bottom, -14.0),
			bob + Vector2(half_top, apex), bob + Vector2(-half_top, apex),
		]), Color(Style.GOLD, 0.10 - 0.02 * float(layer)))

	# Gwiazda za karta i poswiata.
	Style.draw_star(self, bob, 30.0, 12.0, 4, Color(col, 0.40), Style.INK, 2.0, _t * 1.4)
	Style.draw_glow(self, bob, 40.0, col, 3)

	# Karta przedmiotu z ramka rzadkosci.
	var card := Rect2(bob - Vector2(22.0, 22.0), Vector2(44.0, 44.0))
	Style.draw_card(self, card, Style.IVORY, col, 8.0, 4.0, Vector2(4.0, 5.0))
	draw_colored_polygon(PackedVector2Array([
		bob + Vector2(4.0, 20.0), bob + Vector2(20.0, 20.0), bob + Vector2(20.0, 4.0),
	]), col)
	if item_data:
		Style.draw_slot_icon(self, item_data.slot, bob, 0.56, col)
		Style.draw_sparkle(self, bob + Vector2(18.0, -18.0), 6.0, Style.IVORY, _t * 2.0)
