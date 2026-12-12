extends StaticBody2D
## Wrog = "klocek" arkanoida w stylu Persona: skosny, fazowany klocek w kolorze typu
## z czarnym godlem (oko / maska / gwiazda), pekniecia przy uszkodzeniu i bialy blysk
## po trafieniu. Wszystko rysowane kodem.

signal destroyed
signal hp_changed(current_hp: int, max_hp: int)

enum EnemyType { GOBLIN, ORC, SHAMAN, BOSS }

# Szkic pekniec w jednostkach 0..1 (x, y wzgledem polowy rozmiaru klocka).
const CRACKS := [
	[Vector2(0.55, -1.0), Vector2(0.42, -0.45), Vector2(0.62, -0.05), Vector2(0.46, 0.5), Vector2(0.58, 1.0)],
	[Vector2(-0.50, -1.0), Vector2(-0.34, -0.35), Vector2(-0.58, 0.20), Vector2(-0.40, 1.0)],
	[Vector2(0.05, 1.0), Vector2(0.16, 0.45), Vector2(-0.04, 0.05)],
]

@export var hp: int = 1
@export var max_hp: int = 1
@export var enemy_type: EnemyType = EnemyType.GOBLIN

var body_size: Vector2 = Vector2(88.0, 40.0)
var _base_color: Color = Color("#ece6d8")
var _dead: bool = false
var _flash: float = 0.0


func _ready() -> void:
	add_to_group("breakables")
	set_process(false)


func setup(type: EnemyType, bonus_hp: int = 0) -> void:
	enemy_type = type
	match type:
		EnemyType.GOBLIN:
			hp = 1
			_base_color = Color("#ece6d8")
			body_size = Vector2(88.0, 40.0)
		EnemyType.ORC:
			hp = 2
			_base_color = Color("#e3253e")
			body_size = Vector2(100.0, 46.0)
		EnemyType.SHAMAN:
			hp = 2
			_base_color = Color("#f7c62f")
			body_size = Vector2(88.0, 40.0)
		EnemyType.BOSS:
			hp = 15
			_base_color = Color("#8e4dff")
			body_size = Vector2(260.0, 112.0)
	hp += bonus_hp
	max_hp = hp
	var shape := RectangleShape2D.new()
	shape.size = body_size
	$CollisionShape2D.shape = shape
	queue_redraw()


func get_base_color() -> Color:
	return _base_color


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
		_flash = 0.10
		set_process(true)
		queue_redraw()


func _process(delta: float) -> void:
	_flash -= delta
	if _flash <= 0.0:
		_flash = 0.0
		set_process(false)
	queue_redraw()


func _draw() -> void:
	var half := body_size * 0.5
	var is_boss := enemy_type == EnemyType.BOSS
	var col := _base_color
	var flash := _flash > 0.0
	var cut := 14.0 if is_boss else 8.0
	var rect := Rect2(-half, body_size)

	if is_boss:
		_draw_boss_aura(half, col)

	# Elementy za korpusem: rogi orka/bossa, laska szamana, korona bossa.
	_draw_back_details(half, col, is_boss)

	# Cien rzucony na tlo.
	Style.draw_cut_box(self, Rect2(rect.position + Vector2(5.0, 7.0), rect.size), Color(0.0, 0.0, 0.0, 0.55), cut, 0.0)

	# Korpus klocka: ciemna baza, jasniejsza gorna polowa (faza), cienka krawedz swiatla.
	var base_fill := col.darkened(0.30)
	Style.draw_cut_box(self, rect, base_fill, cut, 0.0)
	var upper := Rect2(rect.position + Vector2(3.0, 3.0), Vector2(rect.size.x - 6.0, rect.size.y * 0.5 - 2.0))
	draw_colored_polygon(_upper_bevel(upper, cut), col.lightened(0.10))
	var lower := Rect2(rect.position + Vector2(3.0, rect.size.y * 0.5), Vector2(rect.size.x - 6.0, rect.size.y * 0.5 - 3.0))
	draw_colored_polygon(_lower_bevel(lower, cut), col)
	draw_line(Vector2(-half.x + cut + 2.0, -half.y + 4.5), Vector2(half.x - cut - 2.0, -half.y + 4.5), Color(1.0, 1.0, 1.0, 0.65), 2.0, true)
	draw_line(Vector2(-half.x + cut + 2.0, half.y - 4.5), Vector2(half.x - cut - 2.0, half.y - 4.5), Color(0.0, 0.0, 0.0, 0.35), 2.0, true)
	var outline := Style.cut_rect_points(rect, cut)
	Style.draw_outline(self, outline, Style.INK, 4.0 if is_boss else 3.5)

	# Godlo.
	var ink := Style.INK
	var c := Vector2(0.0, 0.0)
	match enemy_type:
		EnemyType.GOBLIN:
			_draw_eye(c, half.x * 0.46, half.y * 0.58, ink, col)
		EnemyType.ORC:
			_draw_mask(c, half.x * 0.34, half.y * 0.60, ink, col)
		EnemyType.SHAMAN:
			Style.draw_star(self, c, half.y * 0.78, half.y * 0.30, 4, ink, ink, 1.0)
			draw_circle(c, half.y * 0.17, col, true, -1.0, true)
		EnemyType.BOSS:
			_draw_mask(c, half.x * 0.26, half.y * 0.70, ink, col)
			for side in [-1.0, 1.0]:
				_draw_eye(Vector2(side * half.x * 0.64, 0.0), half.x * 0.17, half.y * 0.34, ink, col)

	# Pekniecia proporcjonalne do utraconego HP.
	if hp < max_hp:
		_draw_cracks(half, 1.0 - float(hp) / float(max_hp))

	# Bialy blysk po trafieniu.
	if flash:
		Style.draw_cut_box(self, rect, Color(1.0, 1.0, 1.0, 0.75), cut, 0.0)

	# Pasek HP zwyklych wrogow.
	if max_hp > 1 and hp < max_hp and not is_boss:
		var bw := maxf(40.0, half.x * 1.25)
		var by := -half.y - 13.0
		draw_rect(Rect2(-bw * 0.5 - 2.0, by - 2.0, bw + 4.0, 11.0), Style.INK)
		var frac := float(maxi(hp, 0)) / float(max_hp)
		draw_rect(Rect2(-bw * 0.5, by, bw * frac, 7.0), col)
		draw_rect(Rect2(-bw * 0.5, by, bw * frac, 2.0), Color(1.0, 1.0, 1.0, 0.5))


# --- Czesci skladowe ---

func _upper_bevel(r: Rect2, cut: float) -> PackedVector2Array:
	var c := minf(cut - 2.0, r.size.y)
	return PackedVector2Array([
		Vector2(r.position.x + c, r.position.y), Vector2(r.end.x - c, r.position.y),
		Vector2(r.end.x, r.position.y + c), Vector2(r.end.x, r.end.y),
		Vector2(r.position.x, r.end.y), Vector2(r.position.x, r.position.y + c),
	])


func _lower_bevel(r: Rect2, cut: float) -> PackedVector2Array:
	var c := minf(cut - 2.0, r.size.y)
	return PackedVector2Array([
		Vector2(r.position.x, r.position.y), Vector2(r.end.x, r.position.y),
		Vector2(r.end.x, r.end.y - c), Vector2(r.end.x - c, r.end.y),
		Vector2(r.position.x + c, r.end.y), Vector2(r.position.x, r.end.y - c),
	])


func _draw_boss_aura(half: Vector2, col: Color) -> void:
	for i in 6:
		draw_circle(Vector2.ZERO, half.y * (2.6 - float(i) * 0.33), Color(col, 0.035), true, -1.0, true)
	Style.draw_rays(self, Vector2.ZERO, half.y * 2.4, Color(col, 0.07), 16, Time.get_ticks_msec() * 0.0002)


func _draw_back_details(half: Vector2, col: Color, is_boss: bool) -> void:
	if enemy_type == EnemyType.ORC or is_boss:
		var hs := 1.0 if not is_boss else 1.9
		for side in [-1.0, 1.0]:
			var horn := PackedVector2Array([
				Vector2(side * half.x * 0.30, -half.y + 4.0),
				Vector2(side * half.x * 0.62, -half.y - 20.0 * hs),
				Vector2(side * half.x * 0.80, -half.y + 4.0),
			])
			Style.draw_poly(self, horn, Style.IVORY, 3.0)
	if enemy_type == EnemyType.SHAMAN:
		var sx := half.x - 6.0
		var top := -half.y - 16.0
		draw_line(Vector2(sx, half.y * 0.7), Vector2(sx, top), Style.INK, 8.0, true)
		draw_line(Vector2(sx, half.y * 0.7), Vector2(sx, top), Style.WOOD, 3.0, true)
		Style.draw_star(self, Vector2(sx, top), 9.0, 4.0, 4, Style.CYAN, Style.INK, 2.5)
	if is_boss:
		for i in 5:
			var sx := -half.x * 0.5 + float(i) * (half.x / 4.0)
			var spike_h := 34.0 if i % 2 == 0 else 24.0
			var spike := PackedVector2Array([
				Vector2(sx - 9.0, -half.y + 3.0), Vector2(sx, -half.y - spike_h), Vector2(sx + 9.0, -half.y + 3.0),
			])
			Style.draw_poly(self, spike, Style.GOLD, 3.0)


func _draw_eye(c: Vector2, w: float, h: float, ink: Color, col: Color) -> void:
	var pts := PackedVector2Array()
	for i in range(0, 17):
		var t := float(i) / 16.0
		var x := lerpf(-w, w, t)
		var y := -h * (1.0 - pow(absf(x) / w, 2.0))
		pts.append(c + Vector2(x, y))
	for i in range(16, -1, -1):
		var t := float(i) / 16.0
		var x := lerpf(-w, w, t)
		var y := h * (1.0 - pow(absf(x) / w, 2.0))
		pts.append(c + Vector2(x, y))
	draw_colored_polygon(pts, ink)
	draw_circle(c, h * 0.62, col.lightened(0.15), true, -1.0, true)
	draw_circle(c, h * 0.30, ink, true, -1.0, true)
	draw_circle(c + Vector2(-h * 0.14, -h * 0.16), h * 0.10, Color.WHITE, true, -1.0, true)


func _draw_mask(c: Vector2, w: float, h: float, ink: Color, col: Color) -> void:
	var pts := _mask_points(c, w, h)
	draw_colored_polygon(pts, ink)
	# Szczeliny oczu w kolorze klocka.
	for side in [-1.0, 1.0]:
		var ex: float = c.x + float(side) * w * 0.42
		var ey: float = c.y - h * 0.18
		var sd: float = float(side)
		draw_colored_polygon(PackedVector2Array([
			Vector2(ex - sd * w * 0.30, ey - h * 0.10),
			Vector2(ex + sd * w * 0.26, ey + h * 0.04),
			Vector2(ex + sd * w * 0.12, ey + h * 0.26),
			Vector2(ex - sd * w * 0.26, ey + h * 0.14),
		]), col.lightened(0.25))
	draw_line(c + Vector2(0.0, h * 0.30), c + Vector2(0.0, h * 0.62), col.lightened(0.25), 2.0, true)


func _draw_cracks(half: Vector2, amount: float) -> void:
	var lines := 1 if amount < 0.34 else (2 if amount < 0.67 else 3)
	for i in lines:
		var src: Array = CRACKS[i]
		var pts := PackedVector2Array()
		for p in src:
			pts.append(Vector2((p as Vector2).x * half.x, (p as Vector2).y * half.y))
		draw_polyline(pts, Style.INK, 3.0, true)
		draw_polyline(pts, Color(1.0, 1.0, 1.0, 0.55), 1.2, true)


func _mask_points(c: Vector2, w: float, h: float) -> PackedVector2Array:
	return PackedVector2Array([
		c + Vector2(-w * 0.55, -h * 0.85),
		c + Vector2(w * 0.55, -h * 0.85),
		c + Vector2(w, -h * 0.15),
		c + Vector2(w * 0.60, h * 0.80),
		c + Vector2(0.0, h),
		c + Vector2(-w * 0.60, h * 0.80),
		c + Vector2(-w, -h * 0.15),
	])
