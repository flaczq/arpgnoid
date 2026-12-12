class_name Banner
extends Control
## Wstega ogloszen w stylu Persona: skosny pas z halftone, gwiazdami i animowanym
## wejsciem. Uzywana do komunikatow o fali, zdobyczy i ekranu konca gry.

var _title: String = ""
var _sub: String = ""
var _color: Color = Style.ACCENT
var _persistent: bool = false
var _dim: bool = false
var _pulse: float = 0.0
var _tween: Tween


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	process_mode = Node.PROCESS_MODE_ALWAYS
	set_process(false)
	visible = false


func popup(text: String, color: Color = Style.ACCENT, hold: float = 1.6) -> void:
	_apply_text(text, color)
	_persistent = false
	_dim = false
	_play(hold)


func show_persistent(title: String, subtitle: String = "", color: Color = Style.ACCENT) -> void:
	_title = title
	_sub = subtitle
	_color = color
	_persistent = true
	_dim = true
	_play(0.0)


func hide_banner() -> void:
	if _tween and _tween.is_valid():
		_tween.kill()
	visible = false
	_persistent = false
	set_process(false)


func _apply_text(text: String, color: Color) -> void:
	var parts := text.split("\n")
	_title = parts[0]
	_sub = ""
	if parts.size() > 1:
		_sub = "\n".join(parts.slice(1))
	_color = color


func _play(hold: float) -> void:
	visible = true
	modulate = Color(1.0, 1.0, 1.0, 1.0)
	pivot_offset = size * 0.5
	scale = Vector2(0.72, 0.72)
	if _tween and _tween.is_valid():
		_tween.kill()
	_tween = create_tween()
	_tween.set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
	_tween.tween_property(self, "scale", Vector2.ONE, 0.26).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	if not _persistent:
		_tween.tween_interval(hold)
		_tween.tween_property(self, "modulate:a", 0.0, 0.42)
		_tween.tween_callback(hide_banner)
	set_process(_persistent)
	queue_redraw()


func _process(delta: float) -> void:
	_pulse += delta
	modulate.a = 0.86 + 0.14 * sin(_pulse * 3.2)


func _draw() -> void:
	if _dim:
		draw_rect(Rect2(Vector2.ZERO, size), Color(0.05, 0.04, 0.07, 0.58))

	var has_sub := _sub != ""
	var band_h := 104.0 + (58.0 if has_sub else 0.0)
	var center_y := size.y * (0.5 if _dim else 0.52)
	var band := Rect2(0.0, center_y - band_h * 0.5, size.x, band_h)

	# Cien i pas.
	var pts := _band_points(band, 34.0)
	var shadow := PackedVector2Array()
	for p in pts:
		shadow.append(p + Vector2(10.0, 12.0))
	draw_colored_polygon(shadow, Style.SHADOW)
	draw_colored_polygon(pts, _color)
	Style.draw_outline(self, pts, Style.INK, 6.0)

	# Wzory wewnatrz pasa.
	var inner := Rect2(band.position + Vector2(0.0, 8.0), Vector2(band.size.x, band.size.y - 16.0))
	Style.draw_halftone(self, inner, Color(1.0, 1.0, 1.0, 0.13), 15.0, 2.1)
	var stripe_y := band.end.y - 8.0
	draw_line(Vector2(0.0, stripe_y), Vector2(size.x, stripe_y), Color(0.0, 0.0, 0.0, 0.22), 4.0)

	# Ozdobne skosy po bokach.
	for i in 3:
		var bx := 26.0 + i * 20.0
		draw_line(Vector2(bx, band.end.y - 12.0), Vector2(bx + 46.0, band.position.y + 12.0), Color(0.0, 0.0, 0.0, 0.22), 9.0)
		var rx := size.x - 26.0 - i * 20.0
		draw_line(Vector2(rx, band.end.y - 12.0), Vector2(rx - 46.0, band.position.y + 12.0), Color(0.0, 0.0, 0.0, 0.22), 9.0)

	# Gwiazdy na koncach pasa.
	var star_r := 17.0
	Style.draw_star(self, Vector2(52.0, center_y), star_r, star_r * 0.42, 4, Style.GOLD, Style.INK, 3.0, _pulse * 0.4)
	Style.draw_star(self, Vector2(size.x - 52.0, center_y), star_r, star_r * 0.42, 4, Style.GOLD, Style.INK, 3.0, -_pulse * 0.4)

	# Tytul i podtytul.
	var title_size := 46
	if _title.length() > 18:
		title_size = 34
	if _title.length() > 28:
		title_size = 27
	var ty := band.position.y + (band_h * 0.40 if has_sub else band_h * 0.5)
	Style.draw_text_center(self, Vector2(size.x * 0.5, ty), _title, title_size, Style.IVORY, 10, Style.INK)
	if has_sub:
		var lines := _sub.split("\n")
		var sy := band.position.y + band_h * 0.64
		for line in lines:
			Style.draw_text_center(self, Vector2(size.x * 0.5, sy), line, 19, Style.IVORY, 6, Style.INK)
			sy += 26.0


func _band_points(rect: Rect2, cut: float) -> PackedVector2Array:
	return PackedVector2Array([
		Vector2(rect.position.x + cut, rect.position.y),
		Vector2(rect.end.x, rect.position.y),
		Vector2(rect.end.x - cut, rect.end.y),
		Vector2(rect.position.x, rect.end.y),
	])
