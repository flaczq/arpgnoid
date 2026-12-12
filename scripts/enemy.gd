extends StaticBody2D

signal destroyed
signal hp_changed(current_hp: int, max_hp: int)

enum EnemyType { GOBLIN, ORC, SHAMAN, BOSS }

@export var hp: int = 1
@export var max_hp: int = 1
@export var enemy_type: EnemyType = EnemyType.GOBLIN

var body_size: Vector2 = Vector2(88.0, 40.0)
var _base_color: Color = Color("#5fd47a")
var _dead: bool = false
var _flash: float = 0.0


func _ready() -> void:
	add_to_group("breakables")
	set_process(false)


func setup(type: EnemyType, bonus_hp: int = 0) -> void:
	enemy_type = type
	match type:
		EnemyType.GOBLIN:
			hp = 1
			_base_color = Color("#5fd47a")
			body_size = Vector2(88.0, 40.0)
		EnemyType.ORC:
			hp = 2
			_base_color = Color("#ff9a4d")
			body_size = Vector2(100.0, 46.0)
		EnemyType.SHAMAN:
			hp = 2
			_base_color = Color("#b07cff")
			body_size = Vector2(88.0, 40.0)
		EnemyType.BOSS:
			hp = 15
			_base_color = Color("#ff4d79")
			body_size = Vector2(260.0, 112.0)
	hp += bonus_hp
	max_hp = hp
	var shape := RectangleShape2D.new()
	shape.size = body_size
	$CollisionShape2D.shape = shape
	queue_redraw()


func get_base_color() -> Color:
	return _base_color


func hit(damage: int = 1) -> void:
	if _dead:
		return
	hp -= damage
	hp_changed.emit(maxi(0, hp), max_hp)
	if hp <= 0:
		_dead = true
		remove_from_group("breakables")
		destroyed.emit()
		queue_free()
	else:
		_flash = 0.08
		set_process(true)
		queue_redraw()


func _process(delta: float) -> void:
	_flash -= delta
	if _flash <= 0.0:
		_flash = 0.0
		set_process(false)
	queue_redraw()


func _draw() -> void:
	var half := body_size * 0.5
	var k := body_size.y / 40.0
	var fill := Color.WHITE if _flash > 0.0 else _base_color

	# Elementy za cialem: rogi i laska
	if enemy_type == EnemyType.ORC or enemy_type == EnemyType.BOSS:
		for side in [-1.0, 1.0]:
			Style.draw_poly(self, PackedVector2Array([
				Vector2(side * half.x * 0.28, -half.y + 3.0),
				Vector2(side * half.x * 0.62, -half.y - 15.0 * k),
				Vector2(side * half.x * 0.78, -half.y + 3.0),
			]), Style.IVORY, 3.0)
	if enemy_type == EnemyType.SHAMAN or enemy_type == EnemyType.BOSS:
		var sx := half.x + (10.0 if enemy_type == EnemyType.SHAMAN else 16.0)
		var top := -half.y - (8.0 if enemy_type == EnemyType.SHAMAN else 22.0)
		draw_line(Vector2(sx, half.y * 0.9), Vector2(sx, top), Style.INK, 8.0, true)
		draw_line(Vector2(sx, half.y * 0.9), Vector2(sx, top), Style.WOOD, 3.0, true)
		Style.draw_disc(self, Vector2(sx, top), 8.0 * minf(k, 1.8), Color("#7fe7ff"), 3.0)

	# Cialo
	Style.draw_box(self, Rect2(-half, body_size), fill, 4, int(14.0 * minf(k, 1.6)))

	# Oczy
	var er := 7.0 * minf(k, 1.6)
	var eye_y := -half.y * 0.12
	for side in [-1.0, 1.0]:
		var ec := Vector2(side * half.x * 0.27, eye_y)
		Style.draw_disc(self, ec, er, Color.WHITE, 2.5)
		Style.draw_disc(self, ec + Vector2(0.0, er * 0.2), er * 0.52, Style.INK, 0.5)
		if enemy_type == EnemyType.ORC or enemy_type == EnemyType.BOSS:
			draw_line(ec + Vector2(-side * (er + 3.0), -er - 5.0), ec + Vector2(side * (er + 2.0), -er + 1.0), Style.INK, 3.0, true)

	# Usta
	var mouth := Vector2(0.0, half.y * 0.45)
	match enemy_type:
		EnemyType.GOBLIN:
			draw_arc(mouth + Vector2(0.0, -6.0), 8.0, 0.3, PI - 0.3, 10, Style.INK, 3.0, true)
		EnemyType.SHAMAN:
			Style.draw_disc(self, mouth, 5.0, Style.INK, 1.0)
		EnemyType.ORC:
			draw_line(mouth + Vector2(-10.0, 0.0), mouth + Vector2(10.0, 0.0), Style.INK, 3.0, true)
			Style.draw_poly(self, PackedVector2Array([mouth + Vector2(-8.0, 0.0), mouth + Vector2(-4.0, 0.0), mouth + Vector2(-6.0, -8.0)]), Style.IVORY, 2.0)
			Style.draw_poly(self, PackedVector2Array([mouth + Vector2(4.0, 0.0), mouth + Vector2(8.0, 0.0), mouth + Vector2(6.0, -8.0)]), Style.IVORY, 2.0)
		EnemyType.BOSS:
			draw_line(mouth + Vector2(-48.0, 0.0), mouth + Vector2(48.0, 0.0), Style.INK, 5.0, true)
			for fx in [-30.0, 30.0]:
				Style.draw_poly(self, PackedVector2Array([mouth + Vector2(fx - 9.0, 0.0), mouth + Vector2(fx + 9.0, 0.0), mouth + Vector2(fx, -22.0)]), Style.IVORY, 3.0)

	# Pekniecia, gdy wrog jest uszkodzony
	if hp < max_hp:
		var cx := half.x * 0.62
		var cy := half.y * 0.9
		draw_polyline(PackedVector2Array([
			Vector2(cx, -half.y), Vector2(cx - 6.0, -half.y + cy * 0.5),
			Vector2(cx + 4.0, -half.y + cy * 0.9), Vector2(cx - 3.0, half.y),
		]), Style.INK, 2.5, true)
