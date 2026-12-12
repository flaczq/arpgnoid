extends Control
## Stały panel po prawej: HUD (fala, punkty, HP, XP) + ekwipunek + plecak.
## Zawsze widoczny, działa także podczas pauzy. Klik w przedmiot z plecaka = załóż,
## klik w założony przedmiot = zdejmij. Gra się nie zatrzymuje.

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
	for side in ["left", "right", "top", "bottom"]:
		margin.add_theme_constant_override("margin_" + side, 14)
	add_child(margin)

	var vbox := VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 8)
	margin.add_child(vbox)

	# HUD
	var top_row := HBoxContainer.new()
	_wave_label = Style.make_label("FALA 1", 20)
	_wave_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_score_label = Style.make_label("Punkty: 0", 18)
	top_row.add_child(_wave_label)
	top_row.add_child(_score_label)
	vbox.add_child(top_row)

	_hp_bar = Style.make_bar(Style.HP_COLOR, 26.0)
	_hp_text = _bar_label(_hp_bar)
	vbox.add_child(_hp_bar)

	_xp_bar = Style.make_bar(Style.XP_COLOR, 22.0)
	_xp_text = _bar_label(_xp_bar)
	vbox.add_child(_xp_bar)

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

	var hint := Style.make_label("LPM: zaloz / zdejmij   |   A/D: ruch   |   R: restart   |   ESC: menu", 12)
	hint.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	hint.modulate = Color(0.0, 0.0, 0.0, 0.6)
	vbox.add_child(hint)


func _add_section(parent: Control, title: String) -> Label:
	var label := Style.make_label(title, 16)
	parent.add_child(label)
	var line := ColorRect.new()
	line.color = Style.INK
	line.custom_minimum_size = Vector2(0.0, 3.0)
	parent.add_child(line)
	return label


func _bar_label(bar: ProgressBar) -> Label:
	var label := Style.make_label("", 14)
	label.set_anchors_preset(Control.PRESET_FULL_RECT)
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	bar.add_child(label)
	return label


func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), Style.PANEL)
	draw_line(Vector2.ZERO, Vector2(0.0, size.y), Style.INK, 8.0)


# --- Aktualizacja HUD ---

func set_wave(n: int) -> void:
	_wave_label.text = "FALA %d" % n


func set_score(value: int) -> void:
	_score_label.text = "Punkty: %d" % value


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
	lines.append("MOC: %d  |  Punkty kuzni: %d" % [s.get_total_power(), s.forge_points])
	lines.append("Obrona: %d  |  DMG: %d  |  Crit: %d%%" % [
		s.get_total_defense(), s.get_total_damage(), int(s.get_crit_chance() * 100.0)])
	lines.append("Szer.: %d%%  |  Pilka: %d%%  |  XP/kl.: %d" % [
		int(s.get_paddle_width_mult() * 100.0), int(s.get_ball_speed_mult() * 100.0), s.get_brick_xp()])
	lines.append("Rozbryzg: %.1f  |  Leczenie: %d%%" % [
		s.get_splash_radius(), int(round(s.get_lifesteal_chance() * 100.0))])
	for set_id in ItemData.SET_NAMES:
		var count: int = s.get_set_count(set_id)
		if count == 0:
			continue
		var color: String = ItemData.SET_COLORS[set_id].to_html(false)
		lines.append("[outline_size=4][outline_color=#000000][color=#%s]Zestaw %s (%d/4)[/color][/outline_color][/outline_size]" % [
			color, ItemData.SET_NAMES[set_id], count])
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
