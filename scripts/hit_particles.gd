extends Node2D
## Wybuch iskier i gwiazdek po zniszczeniu wroga. Styl: grube kontury, zlote akcenty.

const COUNT := 12
const LIFETIME := 0.5

var _color: Color = Color.WHITE
var _pos: Array[Vector2] = []
var _vel: Array[Vector2] = []
var _rot: Array[float] = []
var _age: float = 0.0


func setup(color: Color) -> void:
	_color = color
	for i in COUNT:
		var a := randf() * TAU
		_pos.append(Vector2.ZERO)
		_vel.append(Vector2(cos(a), sin(a)) * randf_range(90.0, 260.0))
		_rot.append(randf() * TAU)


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
	# Rozbryzg atramentu.
	for i in _pos.size():
		if i % 2 == 0:
			draw_circle(_pos[i], (2.0 + 4.5 * k) * 1.4, Color(0.08, 0.06, 0.1, 0.18 * k), true, -1.0, true)
	# Gwiazdki i iskry.
	for i in _pos.size():
		var size := (3.0 + 8.0 * k) * (1.0 if i % 2 == 0 else 0.7)
		var col := _color if i % 3 != 0 else Style.GOLD
		Style.draw_star(self, _pos[i], size, size * 0.34, 4, col, Style.INK, 1.5, _rot[i] + _age * 4.0)
