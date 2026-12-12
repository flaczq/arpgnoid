class_name ArenaBackground
extends Node2D
## Tlo areny: nocna ulica w stylu Persona 5. Statyczne warstwy (gradient, sylwety
## miasta, ulica w perspektywie, smugi swiatla, halftone, winieta, ramka) rysuje ten
## wezel raz; animacje (spadajace piora, migotanie okien) robi dziecko `_FX`.
## Kontrast tla jest celowo niski - pilka, wrogowie i paletka maja byc najjasniejsi.

const W := Arena.WIDTH
const H := Arena.HEIGHT
const HORIZON_Y := 590.0
const STREET_BOTTOM := H - 46.0
const VANISH := Vector2(W * 0.5, HORIZON_Y - 36.0)

var _wave: int = 1
var _fx: _FX
var _far: Array[Rect2] = []
var _near: Array[Rect2] = []
var _lit: Array[Dictionary] = []      # stale, slabo swiecace okna
var _flicker: Array[Dictionary] = []  # migoczace okna (rysuje je _FX)


func _ready() -> void:
	z_index = -100
	_build_city()
	_fx = _FX.new()
	_fx.bg = self
	add_child(_fx)


func set_wave(n: int) -> void:
	_wave = n
	queue_redraw()


# --- Generowanie miasta (deterministyczne: zawsze wyglada tak samo) ---

func _build_city() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 7731
	var x := -20.0
	while x < W + 20.0:
		var bw := rng.randf_range(46.0, 96.0)
		var bh := rng.randf_range(120.0, 270.0)
		_far.append(Rect2(x, HORIZON_Y - bh, bw, bh + 4.0))
		_add_windows(rng, _far[-1], 0.20, 15.0, 19.0)
		x += bw + rng.randf_range(-6.0, 10.0)
	x = -30.0
	while x < W + 30.0:
		var bw := rng.randf_range(70.0, 140.0)
		var bh := rng.randf_range(60.0, 130.0)
		_near.append(Rect2(x, HORIZON_Y + 6.0 - bh, bw, bh))
		x += bw + rng.randf_range(0.0, 18.0)


func _add_windows(rng: RandomNumberGenerator, rect: Rect2, chance: float, step_x: float, step_y: float) -> void:
	var wy := rect.position.y + 14.0
	while wy < rect.end.y - 12.0:
		var wx := rect.position.x + 8.0
		while wx < rect.end.x - 12.0:
			if rng.randf() < chance:
				var pick := rng.randf()
				var col := Style.GOLD if pick < 0.55 else (Style.ACCENT if pick < 0.85 else Style.IVORY)
				var entry := {"rect": Rect2(wx, wy, 7.0, 9.0), "color": col, "phase": rng.randf() * TAU, "speed": rng.randf_range(0.8, 2.4)}
				if rng.randf() < 0.12:
					_flicker.append(entry)
				else:
					_lit.append(entry)
			wx += step_x
		wy += step_y


# --- Rysowanie statyczne ---

func _draw() -> void:
	_draw_sky()
	_draw_city()
	_draw_street()
	_draw_light_beams()
	_draw_patterns()
	_draw_vignette()
	_draw_frame()


func _draw_sky() -> void:
	var top := Color("#07050c")
	var haze := Color("#1d0b16")
	var floor_col := Color("#0d0911")
	draw_polygon(
		PackedVector2Array([Vector2(0.0, 0.0), Vector2(W, 0.0), Vector2(W, HORIZON_Y), Vector2(0.0, HORIZON_Y)]),
		PackedColorArray([top, top, haze, haze]))
	draw_polygon(
		PackedVector2Array([Vector2(0.0, HORIZON_Y), Vector2(W, HORIZON_Y), Vector2(W, H), Vector2(0.0, H)]),
		PackedColorArray([floor_col, floor_col, Color("#05030a"), Color("#05030a")]))

	# Czerwona poswiata zza miasta i wielka, blada gwiazda Persony.
	for i in 7:
		draw_circle(Vector2(W * 0.5, HORIZON_Y - 60.0), 500.0 * (1.0 - float(i) * 0.13), Color(Style.ACCENT, 0.016), true, -1.0, true)
	Style.draw_star(self, Vector2(W * 0.5, 300.0), 340.0, 142.0, 4, Color(Style.ACCENT, 0.03), Color(1, 1, 1, 0.0), 0.0, 0.0)
	Style.draw_rays(self, Vector2(W * 0.5, HORIZON_Y - 60.0), 900.0, Color(Style.ACCENT, 0.018), 14, 0.1)


func _draw_city() -> void:
	var far_col := Color("#150d1f")
	var near_col := Color("#0a0710")
	for r in _far:
		draw_rect(r, far_col)
		draw_rect(Rect2(r.position, Vector2(r.size.x, 2.0)), Color(Style.ACCENT, 0.22))
	for entry in _lit:
		draw_rect(entry["rect"], Color(entry["color"], 0.13))
	for r in _near:
		draw_rect(r, near_col)
		draw_rect(Rect2(r.position, Vector2(r.size.x, 2.0)), Color(Style.EDGE, 0.10))


func _draw_street() -> void:
	var asphalt := PackedVector2Array([
		Vector2(0.0, HORIZON_Y + 6.0), Vector2(W, HORIZON_Y + 6.0),
		Vector2(W, STREET_BOTTOM), Vector2(0.0, STREET_BOTTOM)])
	draw_polygon(asphalt, PackedColorArray([Color("#120c18"), Color("#120c18"), Color("#1c1122"), Color("#1c1122")]))

	# Linie perspektywy (krawezniki w czerwonym neonie, pasy w bieli).
	var spread := [-1000.0, -520.0, -200.0, 0.0, 200.0, 520.0, 1000.0]
	for i in spread.size():
		var sx: float = W * 0.5 + float(spread[i]) * 1.1
		var edge := absf(float(spread[i])) >= 1000.0 or absf(float(spread[i])) == 520.0
		var col := Color(Style.ACCENT, 0.16) if edge else Color(Style.EDGE, 0.05)
		draw_line(Vector2(W * 0.5 + (sx - W * 0.5) * 0.04, HORIZON_Y + 6.0), Vector2(sx, STREET_BOTTOM), col, 3.0 if edge else 2.0, true)

	# Przerywany srodkowy pas.
	for i in 6:
		var t0 := pow(float(i) / 6.0, 1.8)
		var t1 := pow((float(i) + 0.55) / 6.0, 1.8)
		var y0: float = lerpf(HORIZON_Y + 6.0, STREET_BOTTOM, t0)
		var y1: float = lerpf(HORIZON_Y + 6.0, STREET_BOTTOM, t1)
		var hw0: float = lerpf(1.0, 16.0, t0)
		var hw1: float = lerpf(1.0, 16.0, t1)
		draw_colored_polygon(PackedVector2Array([
			Vector2(W * 0.5 - hw0, y0), Vector2(W * 0.5 + hw0, y0),
			Vector2(W * 0.5 + hw1, y1), Vector2(W * 0.5 - hw1, y1)]), Color(Style.EDGE, 0.12))


func _draw_light_beams() -> void:
	var beams := [
		[Vector2(310.0, 0.0), Vector2(400.0, 0.0), Vector2(170.0, H), Vector2(60.0, H)],
		[Vector2(640.0, 0.0), Vector2(700.0, 0.0), Vector2(560.0, H), Vector2(480.0, H)],
		[Vector2(880.0, 0.0), Vector2(910.0, 0.0), Vector2(820.0, H), Vector2(770.0, H)],
	]
	for b in beams:
		draw_colored_polygon(PackedVector2Array(b), Color(Style.ACCENT, 0.022))


func _draw_patterns() -> void:
	Style.draw_halftone(self, Rect2(W - 340.0, 0.0, 340.0, 230.0), Color(Style.EDGE, 0.055), 16.0, 2.0)
	Style.draw_halftone(self, Rect2(0.0, H - 300.0, 360.0, 254.0), Color(Style.ACCENT, 0.10), 16.0, 2.0)

	# Wielki, ledwo widoczny numer fali.
	var font := ThemeDB.fallback_font
	var fs := 260
	var big := "%02d" % _wave
	var tw := font.get_string_size(big, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
	draw_set_transform(Vector2(W - 90.0, 360.0), -0.12, Vector2.ONE)
	draw_string(font, Vector2(-tw * 0.5, 0.0), big, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, Color(Style.EDGE, 0.045))
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


func _draw_vignette() -> void:
	var dark := Color(0.0, 0.0, 0.0, 0.62)
	var clear := Color(0.0, 0.0, 0.0, 0.0)
	var e := 190.0
	draw_polygon(PackedVector2Array([Vector2(0.0, 0.0), Vector2(e, 0.0), Vector2(e, H), Vector2(0.0, H)]), PackedColorArray([dark, clear, clear, dark]))
	draw_polygon(PackedVector2Array([Vector2(W - e, 0.0), Vector2(W, 0.0), Vector2(W, H), Vector2(W - e, H)]), PackedColorArray([clear, dark, dark, clear]))
	draw_polygon(PackedVector2Array([Vector2(0.0, 0.0), Vector2(W, 0.0), Vector2(W, 150.0), Vector2(0.0, 150.0)]), PackedColorArray([dark, dark, clear, clear]))


func _draw_frame() -> void:
	# Czerwony pas przy lewej krawedzi z jasna zyla.
	var left_band := PackedVector2Array([Vector2(0.0, 0.0), Vector2(46.0, 0.0), Vector2(16.0, H), Vector2(0.0, H)])
	draw_colored_polygon(left_band, Style.ACCENT_DARK)
	var left_inner := PackedVector2Array([Vector2(0.0, 0.0), Vector2(30.0, 0.0), Vector2(8.0, H), Vector2(0.0, H)])
	draw_colored_polygon(left_inner, Style.ACCENT)
	Style.draw_outline(self, left_band, Style.INK, 5.0)
	draw_line(Vector2(52.0, 0.0), Vector2(22.0, H), Color(Style.EDGE, 0.45), 2.0, true)

	# Czarne skosne zakladki u gory.
	for i in 5:
		var x := 130.0 + i * 152.0
		var tri := PackedVector2Array([Vector2(x, 0.0), Vector2(x + 58.0, 0.0), Vector2(x + 20.0, 30.0), Vector2(x - 38.0, 30.0)])
		draw_colored_polygon(tri, Style.INK)
		draw_line(Vector2(x - 38.0, 30.0), Vector2(x + 20.0, 30.0), Color(Style.ACCENT, 0.9), 2.0)

	# Dolny pas zagrozenia.
	draw_rect(Rect2(0.0, H - 46.0, W, 46.0), Style.INK)
	draw_line(Vector2(0.0, H - 46.0), Vector2(W, H - 46.0), Color(Style.EDGE, 0.35), 2.0)
	for i in 9:
		var sx := -40.0 + i * 120.0
		draw_colored_polygon(PackedVector2Array([
			Vector2(sx, H - 44.0), Vector2(sx + 28.0, H - 44.0),
			Vector2(sx + 62.0, H), Vector2(sx + 34.0, H)]), Style.ACCENT)

	# Ramka areny.
	draw_rect(Rect2(0.0, 0.0, W, H), Style.INK, false, 6.0)
	draw_rect(Rect2(8.0, 8.0, W - 16.0, H - 16.0), Color(Style.ACCENT, 0.55), false, 2.0)
	draw_rect(Rect2(13.0, 13.0, W - 26.0, H - 26.0), Color(Style.EDGE, 0.16), false, 1.0)


# --- Warstwa animowana ---

class _FX extends Node2D:
	var bg: ArenaBackground
	var _t: float = 0.0
	var _feathers: Array[Dictionary] = []

	func _ready() -> void:
		var rng := RandomNumberGenerator.new()
		rng.seed = 424242
		for i in 14:
			_feathers.append({
				"x": rng.randf_range(60.0, W - 20.0),
				"y": rng.randf_range(-40.0, H),
				"speed": rng.randf_range(16.0, 42.0),
				"sway": rng.randf_range(10.0, 34.0),
				"phase": rng.randf() * TAU,
				"size": rng.randf_range(7.0, 15.0),
				"spin": rng.randf_range(0.4, 1.4),
			})

	func _process(delta: float) -> void:
		_t += delta
		for f in _feathers:
			f["y"] += float(f["speed"]) * delta
			if float(f["y"]) > H - 40.0:
				f["y"] = -20.0
		queue_redraw()

	func _draw() -> void:
		# Migoczace okna.
		for entry in bg._flicker:
			var k := 0.5 + 0.5 * sin(_t * float(entry["speed"]) + float(entry["phase"]))
			draw_rect(entry["rect"], Color(entry["color"], 0.06 + 0.24 * k))

		# Czerwone piora (motyw Phantom Thieves).
		for f in _feathers:
			var pos := Vector2(float(f["x"]) + sin(_t * 0.7 + float(f["phase"])) * float(f["sway"]), float(f["y"]))
			var s: float = f["size"]
			var rot: float = sin(_t * float(f["spin"]) + float(f["phase"])) * 0.9
			var pts := PackedVector2Array([
				Vector2(0.0, -s), Vector2(s * 0.38, -s * 0.25), Vector2(s * 0.30, s * 0.55),
				Vector2(0.0, s), Vector2(-s * 0.30, s * 0.55), Vector2(-s * 0.38, -s * 0.25)])
			var moved := PackedVector2Array()
			for p in pts:
				moved.append(pos + p.rotated(rot))
			draw_colored_polygon(moved, Color(Style.ACCENT, 0.55))
			draw_line(pos + Vector2(0.0, -s).rotated(rot), pos + Vector2(0.0, s).rotated(rot), Color(Style.INK, 0.7), 1.5, true)
