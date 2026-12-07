extends StaticBody3D

signal destroyed

@export var hp: int = 1


func set_color(color: Color) -> void:
	var mat := StandardMaterial3D.new()
	mat.albedo_color = color
	mat.roughness = 0.35
	$MeshInstance3D.material_override = mat


func hit(_damage: int = 1) -> void:
	hp -= 1
	if hp <= 0:
		destroyed.emit()
		queue_free()
	else:
		# Krótki błysk przy trafieniu wielohitowego klocka/bossa
		var mat := $MeshInstance3D.material_override as StandardMaterial3D
		if mat:
			mat.emission_enabled = true
			mat.emission = Color.WHITE
			mat.emission_energy_multiplier = 0.8
			get_tree().create_timer(0.08).timeout.connect(func():
				if is_instance_valid(self) and mat:
					mat.emission_enabled = false
			)
