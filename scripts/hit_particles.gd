extends CPUParticles3D


func setup(color: Color) -> void:
	var mat := StandardMaterial3D.new()
	mat.albedo_color = color
	mat.emission_enabled = true
	mat.emission = color
	mat.emission_energy_multiplier = 1.2
	mesh.material = mat
	emitting = true
	finished.connect(queue_free)
