class_name Style
extends RefCounted
## Wspolny styl graficzny "rysowane anime": gruby czarny kontur + jednolite wypelnienie.
## Cala grafika gry jest rysowana kodem (_draw), bez zewnetrznych plikow graficznych.

const INK := Color(0, 0, 0)
const BG_ARENA := Color("#bfe6ff")
const BG_ARENA_STRIPE := Color("#d3efff")
const PANEL := Color("#fff2d9")
const PANEL_DARK := Color("#ffe0ac")
const BTN := Color("#ffd3de")
const BTN_HOVER := Color("#fff08a")
const BTN_PRESS := Color("#ffb0c4")
const HP_COLOR := Color("#ff6b81")
const XP_COLOR := Color("#7ed957")
const BOSS_COLOR := Color("#c44dff")
const PADDLE_COLOR := Color("#ff8fb1")
const BALL_COLOR := Color("#fff27a")
const IVORY := Color("#fff3c4")
const GOLD := Color("#ffcf4d")
const WOOD := Color("#c98b5a")

static var _theme: Theme


# --- Style pudelek (UI i rysowanie) ---

static func box(fill: Color, border: int = 3, radius: int = 8, margin: float = 6.0) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = fill
	sb.border_color = INK
	sb.set_border_width_all(border)
	sb.set_corner_radius_all(radius)
	sb.set_content_margin_all(margin)
	sb.anti_aliasing = true
	return sb


# --- Rysowanie ksztaltow (wolac tylko z _draw) ---

static func draw_box(ci: CanvasItem, rect: Rect2, fill: Color, border: int = 3, radius: int = 8) -> void:
	ci.draw_style_box(box(fill, border, radius, 0.0), rect)


static func draw_disc(ci: CanvasItem, center: Vector2, radius: float, fill: Color, width: float = 3.0, ink: Color = INK) -> void:
	ci.draw_circle(center, radius, ink, true, -1.0, true)
	ci.draw_circle(center, maxf(radius - width, 0.5), fill, true, -1.0, true)


static func draw_poly(ci: CanvasItem, pts: PackedVector2Array, fill: Color, width: float = 3.0, ink: Color = INK) -> void:
	ci.draw_colored_polygon(pts, fill)
	var outline := pts.duplicate()
	outline.append(pts[0])
	ci.draw_polyline(outline, ink, width, true)


# Ikona slotu ekwipunku (hel, zbroja, bron, buty) w kolorze `fill` z czarnym konturem.
static func draw_slot_icon(ci: CanvasItem, slot: int, center: Vector2, icon_scale: float, fill: Color, ink: Color = INK) -> void:
	ci.draw_set_transform(center, 0.0, Vector2(icon_scale, icon_scale))
	var w := 3.0 / icon_scale
	var strong := ink.a > 0.9
	var accent := GOLD if strong else fill
	var wood := WOOD if strong else fill
	match slot:
		ItemData.Slot.HELMET:
			draw_poly(ci, PackedVector2Array([Vector2(-5, -14), Vector2(0, -31), Vector2(5, -14)]), accent, w, ink)
			var dome := PackedVector2Array()
			for i in range(11):
				var a := PI + PI * float(i) / 10.0
				dome.append(Vector2(cos(a) * 22.0, sin(a) * 22.0 + 6.0))
			draw_poly(ci, dome, fill, w, ink)
			draw_poly(ci, PackedVector2Array([Vector2(-28, 6), Vector2(28, 6), Vector2(28, 15), Vector2(-28, 15)]), fill, w, ink)
		ItemData.Slot.ARMOR:
			draw_poly(ci, PackedVector2Array([
				Vector2(-26, -14), Vector2(-12, -24), Vector2(-5, -18), Vector2(5, -18),
				Vector2(12, -24), Vector2(26, -14), Vector2(20, 4), Vector2(16, 24),
				Vector2(0, 28), Vector2(-16, 24), Vector2(-20, 4),
			]), fill, w, ink)
			ci.draw_line(Vector2(0, -16), Vector2(0, 25), ink, w, true)
		ItemData.Slot.WEAPON:
			ci.draw_set_transform(center, PI * 0.25, Vector2(icon_scale, icon_scale))
			draw_poly(ci, PackedVector2Array([Vector2(0, -31), Vector2(6, -23), Vector2(6, 6), Vector2(-6, 6), Vector2(-6, -23)]), fill, w, ink)
			draw_poly(ci, PackedVector2Array([Vector2(-15, 6), Vector2(15, 6), Vector2(15, 12), Vector2(-15, 12)]), accent, w, ink)
			draw_poly(ci, PackedVector2Array([Vector2(-3.5, 12), Vector2(3.5, 12), Vector2(3.5, 25), Vector2(-3.5, 25)]), wood, w, ink)
		ItemData.Slot.BOOTS:
			draw_poly(ci, PackedVector2Array([
				Vector2(-14, -22), Vector2(8, -22), Vector2(8, 2),
				Vector2(26, 10), Vector2(26, 24), Vector2(-14, 24),
			]), fill, w, ink)
			draw_poly(ci, PackedVector2Array([Vector2(-17, -28), Vector2(11, -28), Vector2(11, -20), Vector2(-17, -20)]), accent, w, ink)
	ci.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


# --- Elementy UI ---

static func make_label(text: String, font_size: int = 16) -> Label:
	var label := Label.new()
	label.text = text
	label.add_theme_font_size_override("font_size", font_size)
	return label


static func make_bar(fill: Color, height: float = 24.0) -> ProgressBar:
	var bar := ProgressBar.new()
	bar.custom_minimum_size = Vector2(0.0, height)
	bar.show_percentage = false
	bar.add_theme_stylebox_override("background", box(PANEL_DARK, 3, 9, 0.0))
	bar.add_theme_stylebox_override("fill", box(fill, 3, 9, 0.0))
	return bar


static func make_theme() -> Theme:
	if _theme:
		return _theme
	var t := Theme.new()
	t.default_font_size = 16
	t.set_color("font_color", "Label", INK)
	t.set_stylebox("normal", "Button", box(BTN, 3, 10, 8.0))
	t.set_stylebox("hover", "Button", box(BTN_HOVER, 3, 10, 8.0))
	t.set_stylebox("pressed", "Button", box(BTN_PRESS, 3, 10, 8.0))
	t.set_stylebox("disabled", "Button", box(Color("#e5e0da"), 3, 10, 8.0))
	t.set_stylebox("focus", "Button", StyleBoxEmpty.new())
	for color_name in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color", "font_hover_pressed_color"]:
		t.set_color(color_name, "Button", INK)
	t.set_color("font_disabled_color", "Button", Color(0.42, 0.4, 0.38))
	t.set_stylebox("panel", "PanelContainer", box(PANEL, 4, 14, 12.0))
	t.set_stylebox("panel", "Panel", box(PANEL, 4, 14, 12.0))
	t.set_stylebox("panel", "TooltipPanel", box(PANEL, 3, 8, 8.0))
	t.set_color("font_color", "TooltipLabel", INK)
	t.set_font_size("font_size", "TooltipLabel", 14)
	t.set_color("default_color", "RichTextLabel", INK)
	t.set_font_size("normal_font_size", "RichTextLabel", 14)
	_theme = t
	return t
