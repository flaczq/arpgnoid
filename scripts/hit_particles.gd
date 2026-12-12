extends Node2D
## Wybuch kolek z czarnym konturem po zniszczeniu wroga.

const COUNT := 10
const LIFETIME := 0.5

var _color: Color = Color.WHITE
var _pos: Array[Vector2] = []
var _vel: Array[Vector2] = []
var _age: float = 0.0


func setup(color: Color) -> void:
	_color = color
	for i in COUNT:
		var a := randf() * TAU
		_pos.append(Vector2.ZERO)
		_vel.append(Vector2(cos(a), sin(a)) * randf_range(90.0, 240.0))


func _process(delta: float) -> void:
	_age += delta
	if _age >= LIFETIME:
		queue_free()
		return
	for i in _pos.size():
		_vel[i] += Vector2(0.0, 520.0 * delta)
		_pos[i] += _vel[i] * delta
	queue_redraw()


func _draw() -> void:
	var k := 1.0 - _age / LIFETIME
	for i in _pos.size():
		Style.draw_disc(self, _pos[i], 3.0 + 6.0 * k, _color, 2.0)
