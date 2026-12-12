extends CharacterBody2D
## Paletka gracza: ruch A/D (opcjonalnie W/S - patrz allow_vertical).
## Zalozony ekwipunek jest widoczny na paletce (rysowany kodem, kolor = rzadkosc).

@export var speed: float = 640.0
@export var base_half_width: float = 72.0
@export var height: float = 18.0
## Wlacz, aby paletka mogla tez jezdzic W/S w waskiej strefie na dole (na razie wylaczone).
@export var allow_vertical: bool = false
@export var vertical_range: float = 90.0

var _width_mult: float = 1.0
var _equipped: Dictionary = {}
var _home_y: float = Arena.PADDLE_Y


func _ready() -> void:
	add_to_group("paddle")
	motion_mode = CharacterBody2D.MOTION_MODE_FLOATING
	position = Vector2(Arena.WIDTH * 0.5, _home_y)
	_rebuild_shape()


func _physics_process(delta: float) -> void:
	var dir := Vector2.ZERO
	if Input.is_physical_key_pressed(KEY_A):
		dir.x -= 1.0
	if Input.is_physical_key_pressed(KEY_D):
		dir.x += 1.0
	if allow_vertical:
		if Input.is_physical_key_pressed(KEY_W):
			dir.y -= 1.0
		if Input.is_physical_key_pressed(KEY_S):
			dir.y += 1.0
	if dir == Vector2.ZERO:
		return
	var half := get_half_width()
	position.x = clampf(position.x + dir.x * speed * delta, half, Arena.WIDTH - half)
	if allow_vertical:
		position.y = clampf(position.y + dir.y * speed * delta, _home_y - vertical_range, _home_y)


func set_width_multiplier(mult: float) -> void:
	_width_mult = mult
	_rebuild_shape()
	queue_redraw()


func get_half_width() -> float:
	return base_half_width * _width_mult


func update_equipment_visuals(equipped: Dictionary) -> void:
	_equipped = equipped.duplicate()
	queue_redraw()


func _rebuild_shape() -> void:
	var shape := RectangleShape2D.new()
	shape.size = Vector2(get_half_width() * 2.0, height)
	$CollisionShape2D.shape = shape


func _draw() -> void:
	var hw := get_half_width()
	var h2 := height * 0.5

	var boots: ItemData = _equipped.get(ItemData.Slot.BOOTS)
	if boots:
		var bc := boots.get_rarity_color()
		Style.draw_box(self, Rect2(-hw * 0.65 - 14.0, h2 - 3.0, 28.0, 13.0), bc, 3, 5)
		Style.draw_box(self, Rect2(hw * 0.65 - 14.0, h2 - 3.0, 28.0, 13.0), bc, 3, 5)

	var weapon: ItemData = _equipped.get(ItemData.Slot.WEAPON)
	if weapon:
		var wc := weapon.get_rarity_color()
		Style.draw_box(self, Rect2(hw - 24.0, -h2 - 34.0, 14.0, 38.0), wc, 3, 4)
		Style.draw_box(self, Rect2(hw - 32.0, -h2 - 6.0, 30.0, 8.0), Style.GOLD, 3, 3)

	var helmet: ItemData = _equipped.get(ItemData.Slot.HELMET)
	if helmet:
		Style.draw_box(self, Rect2(-20.0, -h2 - 15.0, 40.0, 20.0), helmet.get_rarity_color(), 3, 9)

	Style.draw_box(self, Rect2(-hw, -h2, hw * 2.0, height), Style.PADDLE_COLOR, 4, 9)

	var armor: ItemData = _equipped.get(ItemData.Slot.ARMOR)
	if armor:
		Style.draw_box(self, Rect2(-hw * 0.5, -h2 + 3.0, hw, height - 6.0), armor.get_rarity_color(), 3, 4)
