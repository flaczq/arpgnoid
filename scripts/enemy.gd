extends StaticBody3D

signal destroyed
signal hp_changed(current_hp: int, max_hp: int)

enum EnemyType { GOBLIN, ORC, SHAMAN, BOSS }

@export var hp: int = 1
@export var max_hp: int = 1
@export var enemy_type: EnemyType = EnemyType.GOBLIN

var _base_color: Color = Color(0.3, 0.8, 0.4)
var _dead: bool = false


func _ready() -> void:
	add_to_group("breakables")


func setup(type: EnemyType) -> void:
	enemy_type = type
	$LeftHorn.visible = false
	$RightHorn.visible = false
	$StaffMesh.visible = false
	match type:
		EnemyType.GOBLIN:
			hp = 1
			_base_color = Color(0.28, 0.78, 0.35)
		EnemyType.ORC:
			hp = 2
			_base_color = Color(0.9, 0.45, 0.18)
			scale = Vector3(1.15, 1.15, 1.15)
			$LeftHorn.visible = true
			$RightHorn.visible = true
		EnemyType.SHAMAN:
			hp = 2
			_base_color = Color(0.55, 0.25, 0.85)
			$StaffMesh.visible = true
		EnemyType.BOSS:
			hp = 15
			_base_color = Color(0.85, 0.15, 0.35)
			scale = Vector3(2.8, 2.0, 2.2)
			$LeftHorn.visible = true
			$RightHorn.visible = true
			$StaffMesh.visible = true
	max_hp = hp
	_apply_color(_base_color)


func get_base_color() -> Color:
	return _base_color


func _apply_color(color: Color) -> void:
	var mat := StandardMaterial3D.new()
	mat.albedo_color = color
	mat.roughness = 0.4
	$BodyMesh.material_override = mat
	$HeadMesh.material_override = mat
	$LeftHorn.material_override = mat
	$RightHorn.material_override = mat
	$StaffMesh.material_override = mat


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
		var mat := $BodyMesh.material_override as StandardMaterial3D
		if mat:
			mat.emission_enabled = true
			mat.emission = Color.WHITE
			mat.emission_energy_multiplier = 0.9
			get_tree().create_timer(0.08).timeout.connect(func():
				if is_instance_valid(self) and mat:
					mat.emission_enabled = false
			)
