extends Area3D

signal picked_up(item: ItemData)

@export var fall_speed: float = 4.5

var item_data: ItemData


func _ready() -> void:
	body_entered.connect(_on_body_entered)
	if item_data:
		var mat := StandardMaterial3D.new()
		mat.albedo_color = item_data.get_rarity_color()
		mat.emission_enabled = true
		mat.emission = item_data.get_rarity_color()
		mat.emission_energy_multiplier = 0.6
		$MeshInstance3D.material_override = mat


func _physics_process(delta: float) -> void:
	position.z += fall_speed * delta
	$MeshInstance3D.rotate_y(2.5 * delta)
	if position.z > 11.0:
		queue_free()


func _on_body_entered(body: Node3D) -> void:
	if body.name == "Paddle":
		picked_up.emit(item_data)
		queue_free()
