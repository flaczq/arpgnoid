extends Camera3D

var _trauma: float = 0.0
var _base_pos: Vector3


func _ready() -> void:
	_base_pos = position


func add_shake(amount: float) -> void:
	_trauma = minf(1.0, _trauma + amount)


func _process(delta: float) -> void:
	if _trauma > 0.0:
		_trauma = maxf(0.0, _trauma - delta * 2.5)
		var strength := _trauma * _trauma * 0.35
		position = _base_pos + Vector3(randf_range(-strength, strength), randf_range(-strength, strength), 0.0)
	else:
		position = _base_pos
