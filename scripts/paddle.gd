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

	# Cien pod paletka.
	var shadow := PackedVector2Array()
	for i in 18:
		var a := TAU * float(i) / 18.0
		shadow.append(Vector2(cos(a) * hw * 0.98, h2 + 11.0 + sin(a) * 6.0))
	draw_colored_polygon(shadow, Color(0.0, 0.0, 0.0, 0.18))

	# Buty wystaja spod korpusu.
	var boots: ItemData = _equipped.get(ItemData.Slot.BOOTS)
	if boots:
		for side in [-1.0, 1.0]:
			var bx: float = side * (hw * 0.62)
			Style.draw_cut_box(self, Rect2(bx - 15.0, h2 - 2.0, 30.0, 14.0), boots.get_rarity_color(), 5.0, 3.0)
			draw_line(Vector2(bx - 10.0, h2 + 9.0), Vector2(bx + 10.0, h2 + 9.0), Style.INK, 2.0)

	# Bron sterczaca nad paletka.
	var weapon: ItemData = _equipped.get(ItemData.Slot.WEAPON)
	if weapon:
		Style.draw_slot_icon(self, ItemData.Slot.WEAPON, Vector2(hw - 20.0, -h2 - 12.0), 0.44, weapon.get_rarity_color())

	# Korpus: skosny pas - ciemny rdzen, czerwona faza u gory, zolty swiecacy pasek (bloom).
	var body := PackedVector2Array([
		Vector2(-hw + 12.0, -h2), Vector2(hw, -h2),
		Vector2(hw - 12.0, h2), Vector2(-hw, h2),
	])
	Style.draw_poly_shadow(self, body, Color("#2a1f34"), 4.0, Vector2(3.0, 5.0))
	var upper := PackedVector2Array([
		Vector2(-hw + 14.0, -h2 + 2.0), Vector2(hw - 2.0, -h2 + 2.0),
		Vector2(hw - 5.0, -1.0), Vector2(-hw + 5.0, -1.0),
	])
	draw_colored_polygon(upper, Style.ACCENT)
	draw_line(Vector2(-hw + 16.0, -h2 + 3.5), Vector2(hw - 4.0, -h2 + 3.5), Color(1.0, 1.0, 1.0, 0.75), 2.0, true)
	draw_line(Vector2(-hw + 8.0, 2.5), Vector2(hw - 8.0, 2.5), Color(2.0, 1.6, 0.5), 3.0, true)
	draw_line(Vector2(-hw + 10.0, h2 - 3.0), Vector2(hw - 10.0, h2 - 3.0), Color(Style.ACCENT_DARK, 0.9), 2.0, true)

	# Zolte "ostrza" na koncach.
	for side in [-1.0, 1.0]:
		var ex: float = side * (hw - 10.0)
		var blade := PackedVector2Array([
			Vector2(ex + side * 6.0, -h2 + 1.0), Vector2(ex - side * 6.0, -h2 + 1.0),
			Vector2(ex - side * 14.0, h2 - 1.0), Vector2(ex - side * 3.0, h2 - 1.0),
		])
		draw_colored_polygon(blade, Color(1.7, 1.35, 0.35))
		Style.draw_outline(self, blade, Style.INK, 2.0)

	# Zbroja wewnatrz korpusu.
	var armor: ItemData = _equipped.get(ItemData.Slot.ARMOR)
	if armor:
		Style.draw_slot_icon(self, ItemData.Slot.ARMOR, Vector2(0.0, 1.0), 0.30, armor.get_rarity_color())

	# Gwiazda dedykacji.
	Style.draw_star(self, Vector2(0.0, 0.0), 8.5, 3.8, 4, Color(1.8, 1.4, 0.4), Style.INK, 2.5)

	# Helmet na gorze.
	var helmet: ItemData = _equipped.get(ItemData.Slot.HELMET)
	if helmet:
		Style.draw_slot_icon(self, ItemData.Slot.HELMET, Vector2(-hw * 0.42, -h2 - 4.0), 0.34, helmet.get_rarity_color())
