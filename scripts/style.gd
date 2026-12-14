class_name Style
extends RefCounted
## Wspolny jezyk graficzny: rysowane anime + UI w stylu Persona.
## Gruby czarny kontur, skosne panele, halftone, gwiazdy i mocne akcenty.
## Cala grafika jest rysowana kodem, bez zewnetrznych tekstur.

## Paleta: ciemna "nocna ulica" (czern, czerwien, biel, zolc) w stylu Persona 5.
const INK := Color("#050308")          # kontury, najciemniejsza czern
const INK_SOFT := Color("#2b2233")
const PAPER := Color("#110d18")        # tlo areny / ekranow
const PAPER_DARK := Color("#0a0710")
const PANEL := Color("#1b1523")        # karty i okna
const PANEL_DARK := Color("#2a2133")   # wglebienia, tla pasków i pustych slotow
const EDGE := Color("#f5efe4")         # jasna krawedz kart (bialy "papier" Persony)

const ACCENT := Color("#f0213a")
const ACCENT_DARK := Color("#8f101f")
const BTN := Color("#d91f36")
const BTN_HOVER := Color("#ffd23f")
const BTN_PRESS := Color("#ff3d55")
const HP_COLOR := Color("#f0213a")
const XP_COLOR := Color("#ffd23f")
const BOSS_COLOR := Color("#b57cff")
const PADDLE_COLOR := Color("#f0213a")
const BALL_COLOR := Color("#ffd23f")
const GOLD := Color("#ffd23f")
const CYAN := Color("#35c4e0")
const LIME := Color("#8fd14f")
const VIOLET := Color("#b57cff")
const IVORY := Color("#f7f1e6")
const WOOD := Color("#b9774a")
const SHADOW := Color(0.0, 0.0, 0.0, 0.55)
const TEXT_DIM := Color(0.97, 0.94, 0.90, 0.55)
const ACCENT_TEXT := Color("#ff5468")  # czerwien czytelna na ciemnym tle

# Zgodnosc ze starymi nazwami uzywanymi w scenach/rysowaniu.
const BG_ARENA := PAPER
const BG_ARENA_STRIPE := Color("#1a1423")

const FONT_PATH := "res://assets/fonts/Bangers-Regular.ttf"

static var _theme: Theme
static var _font: Font


## Czcionka calej gry (komiksowa Bangers). Gdyby plik nie zaladowal sie, wraca do czcionki domyslnej.
static func font() -> Font:
	if _font == null:
		_font = load(FONT_PATH) as Font
		if _font == null:
			_font = ThemeDB.fallback_font
	return _font


# --- Podstawowe pudelka (Theme) ---

static func box(fill: Color, border: int = 3, radius: int = 8, margin: float = 6.0) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = fill
	sb.border_color = INK
	sb.set_border_width_all(border)
	sb.set_corner_radius_all(radius)
	sb.set_content_margin_all(margin)
	sb.anti_aliasing = true
	return sb


static func card_box(fill: Color, border_color: Color = INK, border: int = 3, radius: int = 7) -> StyleBoxFlat:
	var sb := box(fill, border, radius, 8.0)
	sb.border_color = border_color
	sb.skew = Vector2(0.16, 0.0)
	sb.shadow_color = SHADOW
	sb.shadow_size = 3
	sb.shadow_offset = Vector2(4, 4)
	return sb


# --- Rysowanie ksztaltow (wolac tylko z _draw) ---

static func cut_rect_points(rect: Rect2, cut: float) -> PackedVector2Array:
	var c := minf(cut, minf(rect.size.x, rect.size.y) * 0.4)
	return PackedVector2Array([
		Vector2(rect.position.x + c, rect.position.y),
		Vector2(rect.end.x - c, rect.position.y),
		Vector2(rect.end.x, rect.position.y + c),
		Vector2(rect.end.x, rect.end.y - c),
		Vector2(rect.end.x - c, rect.end.y),
		Vector2(rect.position.x + c, rect.end.y),
		Vector2(rect.position.x, rect.end.y - c),
		Vector2(rect.position.x, rect.position.y + c),
	])


static func draw_box(ci: CanvasItem, rect: Rect2, fill: Color, border: int = 3, radius: int = 8) -> void:
	ci.draw_style_box(box(fill, border, radius, 0.0), rect)


static func draw_cut_box(ci: CanvasItem, rect: Rect2, fill: Color, cut: float = 12.0, border: float = 3.0, ink: Color = INK) -> void:
	if fill.a <= 0.001:
		return
	var pts := cut_rect_points(rect, cut)
	ci.draw_colored_polygon(pts, fill)
	if border > 0.0:
		draw_outline(ci, pts, ink, border)


static func draw_card(ci: CanvasItem, rect: Rect2, fill: Color, border_color: Color = INK, cut: float = 10.0, border: float = 3.0, shadow: Vector2 = Vector2(4, 5)) -> void:
	if shadow != Vector2.ZERO:
		var shadow_rect := Rect2(rect.position + shadow, rect.size)
		ci.draw_colored_polygon(cut_rect_points(shadow_rect, cut), SHADOW)
	draw_cut_box(ci, rect, fill, cut, border, border_color)
	# Jasna "zyleta" tuz pod czarnym konturem - na ciemnym tle daje czytelna krawedz.
	if fill.a > 0.5 and fill.get_luminance() < 0.5 and border > 0.0:
		draw_outline(ci, cut_rect_points(rect.grow(-border - 1.5), maxf(cut - 3.0, 2.0)), Color(EDGE, 0.55), 1.5)


static func draw_outline(ci: CanvasItem, pts: PackedVector2Array, color: Color, width: float = 3.0) -> void:
	if pts.size() < 2:
		return
	var outline := pts.duplicate()
	outline.append(pts[0])
	ci.draw_polyline(outline, color, width, true)


static func draw_disc(ci: CanvasItem, center: Vector2, radius: float, fill: Color, width: float = 3.0, ink: Color = INK) -> void:
	ci.draw_circle(center, radius, ink, true, -1.0, true)
	ci.draw_circle(center, maxf(radius - width, 0.5), fill, true, -1.0, true)


static func draw_ring(ci: CanvasItem, center: Vector2, radius: float, color: Color, width: float = 3.0) -> void:
	ci.draw_arc(center, radius, 0.0, TAU, 48, color, width, true)


static func draw_poly(ci: CanvasItem, pts: PackedVector2Array, fill: Color, width: float = 3.0, ink: Color = INK) -> void:
	ci.draw_colored_polygon(pts, fill)
	draw_outline(ci, pts, ink, width)


static func draw_poly_shadow(ci: CanvasItem, pts: PackedVector2Array, fill: Color, width: float = 3.0, shadow: Vector2 = Vector2(4, 5)) -> void:
	var moved := PackedVector2Array()
	for p in pts:
		moved.append(p + shadow)
	ci.draw_colored_polygon(moved, SHADOW)
	draw_poly(ci, pts, fill, width)


static func draw_glow(ci: CanvasItem, center: Vector2, radius: float, color: Color, layers: int = 3) -> void:
	for i in layers:
		var k := 1.0 - float(i) / float(layers + 1)
		var a := 0.06 + 0.05 * float(i)
		ci.draw_circle(center, radius * (0.45 + 0.55 * k), Color(color, a), true, -1.0, true)


# --- Wzory tla ---

static func draw_halftone(ci: CanvasItem, rect: Rect2, color: Color, spacing: float = 14.0, dot_radius: float = 2.2) -> void:
	if spacing <= 2.0:
		return
	var row := 0
	var y := rect.position.y
	while y <= rect.end.y:
		var offset := 0.0 if row % 2 == 0 else spacing * 0.5
		var x := rect.position.x + offset
		while x <= rect.end.x:
			ci.draw_circle(Vector2(x, y), dot_radius, color, true, -1.0, false)
			x += spacing
		y += spacing
		row += 1


static func draw_speed_lines(ci: CanvasItem, rect: Rect2, color: Color, count: int = 12, length: float = 90.0) -> void:
	for i in count:
		var t := (float(i) + 0.5) / float(count)
		var y := rect.position.y + t * rect.size.y
		var l := length * (0.45 + 0.55 * fmod(float(i) * 0.37, 1.0))
		ci.draw_line(Vector2(rect.end.x - l, y), Vector2(rect.end.x, y - 22.0), color, 2.0 + float(i % 3))
		ci.draw_line(Vector2(rect.position.x + l * 0.35, y), Vector2(rect.position.x, y + 16.0), color, 1.5 + float(i % 2))


static func draw_stripes(ci: CanvasItem, rect: Rect2, color: Color, spacing: float = 26.0, width: float = 9.0) -> void:
	var x := rect.position.x - rect.size.y
	while x < rect.end.x:
		var top := Vector2(x, rect.position.y)
		var bottom := Vector2(x + rect.size.y, rect.end.y)
		ci.draw_line(top, bottom, color, width)
		x += spacing


static func draw_rays(ci: CanvasItem, center: Vector2, radius: float, color: Color, count: int = 12, rotation: float = 0.0) -> void:
	for i in count:
		var a0 := rotation + TAU * float(i) / float(count)
		var a1 := a0 + TAU / float(count) * 0.34
		var pts := PackedVector2Array([
			center,
			center + Vector2(cos(a0), sin(a0)) * radius,
			center + Vector2(cos(a1), sin(a1)) * radius,
		])
		ci.draw_colored_polygon(pts, color)


static func draw_star(ci: CanvasItem, center: Vector2, outer: float, inner: float, points: int, fill: Color, ink: Color = INK, width: float = 3.0, rotation: float = 0.0) -> void:
	var pts := PackedVector2Array()
	for i in points * 2:
		var r := outer if i % 2 == 0 else inner
		var a := rotation + TAU * float(i) / float(points * 2) - PI * 0.5
		pts.append(center + Vector2(cos(a), sin(a)) * r)
	draw_poly(ci, pts, fill, width, ink)


static func draw_sparkle(ci: CanvasItem, center: Vector2, size: float, color: Color, rotation: float = 0.0) -> void:
	var pts := PackedVector2Array()
	var k := size * 0.18
	var coords := [
		Vector2(0.0, -size), Vector2(k, -k), Vector2(size, 0.0), Vector2(k, k),
		Vector2(0.0, size), Vector2(-k, k), Vector2(-size, 0.0), Vector2(-k, -k),
	]
	for c in coords:
		pts.append(center + (c as Vector2).rotated(rotation))
	ci.draw_colored_polygon(pts, color)


static func draw_ribbon(ci: CanvasItem, rect: Rect2, fill: Color, ink: Color = INK, notch: float = 12.0) -> void:
	var pts := PackedVector2Array([
		rect.position,
		Vector2(rect.end.x, rect.position.y),
		Vector2(rect.end.x - notch, rect.position.y + rect.size.y * 0.5),
		Vector2(rect.end.x, rect.end.y),
		rect.end,
		Vector2(rect.position.x, rect.end.y),
	])
	draw_poly(ci, pts, fill, 3.0, ink)


# --- Tekst rysowany kodem ---

static func draw_text(ci: CanvasItem, pos: Vector2, text: String, size: int, color: Color, outline: int = 0, outline_color: Color = INK, align_right: bool = false) -> void:
	var font := Style.font()
	var p := pos
	if align_right:
		var w := font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x
		p.x -= w
	if outline > 0:
		ci.draw_string_outline(font, p, text, HORIZONTAL_ALIGNMENT_LEFT, -1, size, outline, outline_color)
	ci.draw_string(font, p, text, HORIZONTAL_ALIGNMENT_LEFT, -1, size, color)


static func draw_text_center(ci: CanvasItem, center: Vector2, text: String, size: int, color: Color, outline: int = 0, outline_color: Color = INK) -> void:
	var font := Style.font()
	var w := font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x
	var p := Vector2(center.x - w * 0.5, center.y + size * 0.36)
	if outline > 0:
		ci.draw_string_outline(font, p, text, HORIZONTAL_ALIGNMENT_LEFT, -1, size, outline, outline_color)
	ci.draw_string(font, p, text, HORIZONTAL_ALIGNMENT_LEFT, -1, size, color)


# --- Ikony ekwipunku ---

# Ikona slotu ekwipunku (hel, zbroja, bron, buty) w kolorze `fill` z czarnym konturem.
static func draw_slot_icon(ci: CanvasItem, slot: int, center: Vector2, icon_scale: float, fill: Color, ink: Color = INK) -> void:
	ci.draw_set_transform(center, 0.0, Vector2(icon_scale, icon_scale))
	var w := 3.0 / icon_scale
	var strong := ink.a > 0.9
	var accent := GOLD if strong else fill
	var wood := WOOD if strong else fill
	var shade := fill.darkened(0.22) if strong else fill
	match slot:
		ItemData.Slot.HELMET:
			draw_poly(ci, PackedVector2Array([Vector2(-5, -14), Vector2(0, -33), Vector2(5, -14)]), accent, w, ink)
			var dome := PackedVector2Array()
			for i in range(13):
				var a := PI + PI * float(i) / 12.0
				dome.append(Vector2(cos(a) * 23.0, sin(a) * 22.0 + 6.0))
			draw_poly(ci, dome, fill, w, ink)
			# Cien i nosal
			ci.draw_line(Vector2(-18.0, 7.0), Vector2(18.0, 7.0), ink, w * 1.2, true)
			draw_poly(ci, PackedVector2Array([Vector2(-28, 6), Vector2(28, 6), Vector2(28, 15), Vector2(-28, 15)]), shade, w, ink)
			ci.draw_line(Vector2(-10.0, -12.0), Vector2(-16.0, 4.0), Color(1, 1, 1, 0.6) if strong else Color(1, 1, 1, 0.3), w, true)
		ItemData.Slot.ARMOR:
			draw_poly(ci, PackedVector2Array([
				Vector2(-26, -14), Vector2(-12, -25), Vector2(-5, -18), Vector2(5, -18),
				Vector2(12, -25), Vector2(26, -14), Vector2(20, 4), Vector2(16, 24),
				Vector2(0, 28), Vector2(-16, 24), Vector2(-20, 4),
			]), fill, w, ink)
			ci.draw_line(Vector2(0, -16), Vector2(0, 25), ink, w, true)
			draw_poly(ci, PackedVector2Array([Vector2(-19, -11), Vector2(-7, -17), Vector2(-13, 2)]), shade, w * 0.7, ink)
			draw_disc(ci, Vector2(-13, 12), 3.0, accent, w * 0.8, ink)
			draw_disc(ci, Vector2(13, 12), 3.0, accent, w * 0.8, ink)
		ItemData.Slot.WEAPON:
			ci.draw_set_transform(center, PI * 0.25, Vector2(icon_scale, icon_scale))
			draw_poly(ci, PackedVector2Array([Vector2(0, -32), Vector2(6, -24), Vector2(6, 6), Vector2(-6, 6), Vector2(-6, -24)]), fill, w, ink)
			ci.draw_line(Vector2(0.0, -26.0), Vector2(0.0, 2.0), Color(1, 1, 1, 0.55) if strong else Color(1, 1, 1, 0.3), w * 0.8, true)
			draw_poly(ci, PackedVector2Array([Vector2(-16, 6), Vector2(16, 6), Vector2(16, 12), Vector2(-16, 12)]), accent, w, ink)
			draw_poly(ci, PackedVector2Array([Vector2(-3.5, 12), Vector2(3.5, 12), Vector2(3.5, 26), Vector2(-3.5, 26)]), wood, w, ink)
			draw_disc(ci, Vector2(0, 27), 4.0, accent, w * 0.8, ink)
		ItemData.Slot.BOOTS:
			draw_poly(ci, PackedVector2Array([
				Vector2(-14, -22), Vector2(8, -22), Vector2(8, 2),
				Vector2(26, 10), Vector2(26, 24), Vector2(-14, 24),
			]), fill, w, ink)
			draw_poly(ci, PackedVector2Array([Vector2(-17, -28), Vector2(11, -28), Vector2(11, -20), Vector2(-17, -20)]), accent, w, ink)
			ci.draw_line(Vector2(-8.0, -4.0), Vector2(8.0, -4.0), ink, w, true)
			ci.draw_line(Vector2(-14.0, 20.0), Vector2(24.0, 20.0), ink, w, true)
	ci.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


# --- Elementy UI ---

static func make_label(text: String, font_size: int = 16) -> Label:
	var label := Label.new()
	label.text = text
	label.add_theme_font_size_override("font_size", font_size)
	return label


static func make_outlined_label(text: String, font_size: int = 16, color: Color = INK, outline: int = 0, outline_color: Color = Color.WHITE) -> Label:
	var label := make_label(text, font_size)
	label.add_theme_color_override("font_color", color)
	if outline > 0:
		label.add_theme_color_override("font_outline_color", outline_color)
		label.add_theme_constant_override("outline_size", outline)
	return label


static func make_bar(fill: Color, height: float = 24.0) -> ProgressBar:
	var bar := ProgressBar.new()
	bar.custom_minimum_size = Vector2(0.0, height)
	bar.show_percentage = false
	bar.add_theme_stylebox_override("background", _bar_box(PANEL_DARK))
	bar.add_theme_stylebox_override("fill", _bar_box(fill))
	return bar


static func _bar_box(fill: Color) -> StyleBoxFlat:
	var sb := box(fill, 2, 6, 0.0)
	sb.skew = Vector2(0.22, 0.0)
	sb.shadow_color = Color(0, 0, 0, 0.22)
	sb.shadow_size = 2
	sb.shadow_offset = Vector2(2, 2)
	return sb


static func make_theme() -> Theme:
	if _theme:
		return _theme
	var t := Theme.new()
	t.default_font = font()
	t.default_font_size = 20
	t.set_color("font_color", "Label", IVORY)

	t.set_stylebox("normal", "Button", _button_box(BTN))
	t.set_stylebox("hover", "Button", _button_box(BTN_HOVER))
	t.set_stylebox("pressed", "Button", _button_box(BTN_PRESS))
	t.set_stylebox("disabled", "Button", _button_box(Color("#2e2636")))
	t.set_stylebox("focus", "Button", StyleBoxEmpty.new())
	for color_name in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color", "font_hover_pressed_color"]:
		t.set_color(color_name, "Button", IVORY)
	t.set_color("font_outline_color", "Button", INK)
	t.set_constant("outline_size", "Button", 5)
	t.set_color("font_disabled_color", "Button", Color(0.55, 0.51, 0.58))

	var panel := box(PANEL, 4, 12, 12.0)
	panel.border_color = EDGE
	panel.skew = Vector2(0.05, 0.0)
	panel.shadow_color = SHADOW
	panel.shadow_size = 5
	panel.shadow_offset = Vector2(6, 6)
	t.set_stylebox("panel", "PanelContainer", panel)
	t.set_stylebox("panel", "Panel", panel)

	var tooltip := box(PANEL, 3, 7, 8.0)
	tooltip.border_color = EDGE
	tooltip.skew = Vector2(0.12, 0.0)
	tooltip.shadow_color = SHADOW
	tooltip.shadow_size = 4
	tooltip.shadow_offset = Vector2(4, 4)
	t.set_stylebox("panel", "TooltipPanel", tooltip)
	t.set_color("font_color", "TooltipLabel", IVORY)
	t.set_font_size("font_size", "TooltipLabel", 18)

	t.set_color("default_color", "RichTextLabel", IVORY)
	t.set_font_size("normal_font_size", "RichTextLabel", 18)

	# Suwak glosnosci i paski przewijania w tym samym stylu.
	var slider := box(PANEL_DARK, 2, 5, 6.0)
	slider.skew = Vector2(0.25, 0.0)
	t.set_stylebox("slider", "HSlider", slider)
	t.set_stylebox("grabber_area", "HSlider", box(ACCENT, 0, 4, 0.0))
	t.set_stylebox("grabber_area_highlight", "HSlider", box(GOLD, 0, 4, 0.0))
	t.set_stylebox("scroll", "VScrollBar", box(PANEL_DARK, 2, 4, 2.0))
	t.set_stylebox("grabber", "VScrollBar", box(INK_SOFT, 2, 4, 2.0))
	t.set_stylebox("grabber_highlight", "VScrollBar", box(ACCENT, 2, 4, 2.0))
	t.set_stylebox("grabber_pressed", "VScrollBar", box(ACCENT_DARK, 2, 4, 2.0))

	_theme = t
	return t


static func _button_box(fill: Color) -> StyleBoxFlat:
	var sb := box(fill, 3, 7, 8.0)
	sb.border_color = EDGE
	sb.skew = Vector2(0.14, 0.0)
	sb.shadow_color = SHADOW
	sb.shadow_size = 3
	sb.shadow_offset = Vector2(4, 4)
	return sb


static func button_box(fill: Color) -> StyleBoxFlat:
	return _button_box(fill)
