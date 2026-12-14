extends Control
## Staly panel po prawej: HUD (fala, punkty, HP, XP) + ekwipunek + plecak.
## Zawsze widoczny, działa także podczas pauzy. Klik w przedmiot z plecaka = załóż,
## klik w założony przedmiot = zdejmij. Gra się nie zatrzymuje.
## Styl: papierowa karta z czarnym naglowkiem, czerwone akcenty Persona.

const SLOT_ORDER := [ItemData.Slot.HELMET, ItemData.Slot.ARMOR, ItemData.Slot.WEAPON, ItemData.Slot.BOOTS]

var _stats: Node
var _refresh_queued: bool = false

var _wave_label: Label
var _score_label: Label
var _hp_bar: ProgressBar
var _hp_text: Label
var _xp_bar: ProgressBar
var _xp_text: Label
var _slot_tiles: Dictionary = {}
var _stats_text: RichTextLabel
var _backpack_title: Label
var _grid: GridContainer


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	theme = Style.make_theme()
	position = Vector2(Arena.WIDTH, 0.0)
	size = Vector2(Arena.PANEL_WIDTH, Arena.HEIGHT)
	_build()


func setup(stats: Node) -> void:
	_stats = stats
	refresh()


# --- Budowa interfejsu ---

func _build() -> void:
	var margin := MarginContainer.new()
	margin.set_anchors_preset(Control.PRESET_FULL_RECT)
	margin.add_theme_constant_override("margin_left", 14)
	margin.add_theme_constant_override("margin_right", 14)
	margin.add_theme_constant_override("margin_top", 14)
	margin.add_theme_constant_override("margin_bottom", 28)
	add_child(margin)

	var vbox := VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 9)
	margin.add_child(vbox)

	# Naglowek: czarna karta z fala i punktami.
	var hud := PanelContainer.new()
	hud.add_theme_stylebox_override("panel", _dark_card())
	vbox.add_child(hud)

	var hud_box := VBoxContainer.new()
	hud_box.add_theme_constant_override("separation", 6)
	hud.add_child(hud_box)

	var top_row := HBoxContainer.new()
	top_row.add_theme_constant_override("separation", 8)
	_wave_label = Style.make_outlined_label("FALA 1", 27, Style.IVORY, 4, Style.ACCENT_DARK)
	_wave_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_score_label = Style.make_outlined_label("PUNKTY 0", 20, Style.GOLD, 3, Style.INK)
	top_row.add_child(_wave_label)
	top_row.add_child(_score_label)
	hud_box.add_child(top_row)

	_hp_bar = Style.make_bar(Style.HP_COLOR, 28.0)
	_hp_text = _bar_label(_hp_bar)
	hud_box.add_child(_hp_bar)

	_xp_bar = Style.make_bar(Style.XP_COLOR, 24.0)
	_xp_text = _bar_label(_xp_bar)
	hud_box.add_child(_xp_bar)

	# Ekwipunek
	_add_section(vbox, "EKWIPUNEK")
	var equip_row := HBoxContainer.new()
	equip_row.alignment = BoxContainer.ALIGNMENT_CENTER
	equip_row.add_theme_constant_override("separation", 10)
	for slot in SLOT_ORDER:
		var tile := ItemTile.new()
		tile.setup(slot, Vector2(80.0, 80.0))
		tile.clicked.connect(_on_slot_clicked.bind(slot))
		equip_row.add_child(tile)
		_slot_tiles[slot] = tile
	vbox.add_child(equip_row)

	_stats_text = RichTextLabel.new()
	_stats_text.bbcode_enabled = true
	_stats_text.fit_content = true
	_stats_text.scroll_active = false
	_stats_text.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_stats_text.add_theme_font_size_override("normal_font_size", 18)
	_stats_text.add_theme_font_size_override("bold_font_size", 22)
	vbox.add_child(_stats_text)

	# Plecak
	_backpack_title = _add_section(vbox, "PLECAK (0)")
	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_grid = GridContainer.new()
	_grid.columns = 5
	_grid.add_theme_constant_override("h_separation", 6)
	_grid.add_theme_constant_override("v_separation", 6)
	scroll.add_child(_grid)
	vbox.add_child(scroll)

	var hint := Style.make_label("LPM: zaloz / zdejmij   |   A/D: ruch\nR: restart   |   ESC: menu", 15)
	hint.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	hint.modulate = Style.TEXT_DIM
	vbox.add_child(hint)


func _dark_card() -> StyleBoxFlat:
	var sb := Style.box(Style.INK, 3, 8, 10.0)
	sb.border_color = Style.EDGE
	sb.skew = Vector2(0.05, 0.0)
	sb.shadow_color = Style.SHADOW
	sb.shadow_size = 4
	sb.shadow_offset = Vector2(4, 5)
	return sb


func _add_section(parent: Control, title: String) -> Label:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 8)
	var tick := ColorRect.new()
	tick.color = Style.ACCENT
	tick.custom_minimum_size = Vector2(6.0, 24.0)
	row.add_child(tick)
	var label := Style.make_label(title, 20)
	row.add_child(label)
	parent.add_child(row)
	var line := ColorRect.new()
	line.color = Color(Style.EDGE, 0.55)
	line.custom_minimum_size = Vector2(0.0, 2.0)
	parent.add_child(line)
	return label


func _bar_label(bar: ProgressBar) -> Label:
	var label := Style.make_label("", 18)
	label.set_anchors_preset(Control.PRESET_FULL_RECT)
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	label.add_theme_color_override("font_color", Style.IVORY)
	label.add_theme_color_override("font_outline_color", Style.INK)
	label.add_theme_constant_override("outline_size", 4)
	bar.add_child(label)
	return label


func _draw() -> void:
	var grad_top := Color("#1d1626")
	var grad_bottom := Color("#120d19")
	draw_polygon(
		PackedVector2Array([Vector2.ZERO, Vector2(size.x, 0.0), size, Vector2(0.0, size.y)]),
		PackedColorArray([grad_top, grad_top, grad_bottom, grad_bottom]))
	# Halftone w prawym gornym rogu i czerwone smugi w tle.
	Style.draw_halftone(self, Rect2(size.x - 160.0, 0.0, 160.0, 140.0), Color(Style.EDGE, 0.06), 15.0, 2.0)
	Style.draw_halftone(self, Rect2(20.0, size.y - 220.0, 200.0, 190.0), Color(Style.ACCENT, 0.10), 15.0, 2.0)
	draw_colored_polygon(PackedVector2Array([
		Vector2(size.x - 120.0, 0.0), Vector2(size.x - 60.0, 0.0), Vector2(size.x - 220.0, size.y), Vector2(size.x - 280.0, size.y),
	]), Color(Style.ACCENT, 0.05))
	# Lewa krawedz: gruba czarna linia + czerwony akcent + jasna zyla.
	draw_rect(Rect2(0.0, 0.0, 8.0, size.y), Style.INK)
	draw_rect(Rect2(9.0, 0.0, 3.0, size.y), Style.ACCENT)
	draw_rect(Rect2(13.0, 0.0, 1.0, size.y), Color(Style.EDGE, 0.35))
	# Dolna czarna listwa ze skosami.
	draw_rect(Rect2(0.0, size.y - 18.0, size.x, 18.0), Style.INK)
	for i in 5:
		var sx := -20.0 + i * 90.0
		draw_colored_polygon(PackedVector2Array([
			Vector2(sx, size.y - 18.0), Vector2(sx + 22.0, size.y - 18.0),
			Vector2(sx + 46.0, size.y), Vector2(sx + 24.0, size.y),
		]), Style.ACCENT)


# --- Aktualizacja HUD ---

func set_wave(n: int) -> void:
	_wave_label.text = "FALA %d" % n


func set_score(value: int) -> void:
	_score_label.text = "PUNKTY %d" % value


func set_hp(current: int, maximum: int, defense: int) -> void:
	_hp_bar.max_value = maximum
	_hp_bar.value = current
	_hp_text.text = "HP %d/%d   |   Obrona %d" % [current, maximum, defense]


func set_xp(current: int, to_next: int, level: int) -> void:
	_xp_bar.max_value = to_next
	_xp_bar.value = current
	_xp_text.text = "Poz. %d   (%d/%d XP)" % [level, current, to_next]


# --- Ekwipunek ---

# Odświeżenie jest odroczone i łączone, żeby nie kasować kafelka w trakcie jego własnego kliknięcia.
func refresh() -> void:
	if _refresh_queued:
		return
	_refresh_queued = true
	_do_refresh.call_deferred()


func _do_refresh() -> void:
	_refresh_queued = false
	if not _stats:
		return

	for slot in _slot_tiles:
		(_slot_tiles[slot] as ItemTile).set_item(_stats.equipped.get(slot))

	_stats_text.text = _build_stats_text()

	for child in _grid.get_children():
		_grid.remove_child(child)
		child.queue_free()
	for i in _stats.backpack.size():
		var item: ItemData = _stats.backpack[i]
		var tile := ItemTile.new()
		tile.setup(item.slot, Vector2(62.0, 62.0), item)
		tile.clicked.connect(_on_backpack_clicked.bind(i))
		_grid.add_child(tile)
	_backpack_title.text = "PLECAK (%d)" % _stats.backpack.size()


func _build_stats_text() -> String:
	var s := _stats
	var lines: Array[String] = []
	lines.append("[b]MOC %d[/b]   |   [color=#ff5468]Punkty kuzni: %d[/color]" % [s.get_total_power(), s.forge_points])
	lines.append("Obrona %d  |  DMG %d  |  Kryt %d%%" % [
		s.get_total_defense(), s.get_total_damage(), int(s.get_crit_chance() * 100.0)])
	lines.append("Szer. %d%%  |  Pilka %d%%  |  XP/wrog %d" % [
		int(s.get_paddle_width_mult() * 100.0), int(s.get_ball_speed_mult() * 100.0), s.get_brick_xp()])
	lines.append("Rozbryzg %.1f  |  Leczenie %d%%" % [
		s.get_splash_radius(), int(round(s.get_lifesteal_chance() * 100.0))])
	for set_id in ItemData.SET_NAMES:
		var count: int = s.get_set_count(set_id)
		if count == 0:
			continue
		var pips := ""
		for i in 4:
			pips += "#" if i < count else "-"
		var color: String = ItemData.SET_COLORS[set_id].to_html(false)
		lines.append("[color=#%s]%s [%s] (%d/4)[/color]" % [
			color, ItemData.SET_NAMES[set_id], pips, count])
		var bonuses: Dictionary = ItemData.SET_BONUS_TEXT[set_id]
		for pieces in bonuses:
			if count >= pieces:
				lines.append("  - %s" % bonuses[pieces])
	return "\n".join(lines)


func _on_slot_clicked(slot: int) -> void:
	if _stats:
		_stats.unequip_slot(slot)


func _on_backpack_clicked(index: int) -> void:
	if _stats:
		_stats.equip_from_backpack(index)
