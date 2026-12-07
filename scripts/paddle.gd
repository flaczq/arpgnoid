extends CharacterBody3D

@export var half_arena_width: float = 8.0
@export var base_half_width: float = 1.5

var _plane := Plane(Vector3.UP, 0.0)
var _width_mult: float = 1.0


func _physics_process(_delta: float) -> void:
	var camera := get_viewport().get_camera_3d()
	if not camera:
		return

	var mouse_pos := get_viewport().get_mouse_position()
	var ray_origin := camera.project_ray_origin(mouse_pos)
	var ray_dir := camera.project_ray_normal(mouse_pos)
	var hit: Variant = _plane.intersects_ray(ray_origin, ray_dir)
	if hit != null:
		var limit := half_arena_width - (base_half_width * _width_mult)
		global_position.x = clampf(hit.x, -limit, limit)


func set_width_multiplier(mult: float) -> void:
	_width_mult = mult
	scale.x = mult


func get_half_width() -> float:
	return base_half_width * _width_mult
