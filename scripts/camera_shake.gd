extends Camera2D
## Trzesienie kamery (trauma-based). Wywolywane z main.gd przez add_shake().

var _trauma: float = 0.0


func add_shake(amount: float) -> void:
	_trauma = minf(1.0, _trauma + amount)


func _process(delta: float) -> void:
	if _trauma > 0.0:
		_trauma = maxf(0.0, _trauma - delta * 1.8)
		var p := _trauma * _trauma
		offset = Vector2(randf_range(-1.0, 1.0), randf_range(-1.0, 1.0)) * 18.0 * p
	else:
		offset = Vector2.ZERO
