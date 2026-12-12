extends Control
## Ekran Kuzni po wyczyszczeniu fali. Gracz zaklada ekwipunek i ulepsza przedmioty
## dodajac losowe prefiksy/sufiksy lub usuwajac istniejace (w stylu Path of Exile).
## Kosztuje punkty kuzni, ktore rosna z kazda fala. Zakrywa arene, panel zostaje.

signal closed

const SLOT_ORDER := [ItemData.Slot.HELMET, ItemData.Slot.ARMOR, ItemData.Slot.WEAPON, ItemData.Slot.BOOTS]
const SLOT_TILE := Vector2(80.0, 80.0)
const BAG_TILE := Vector2(68.0, 68.0)

var _stats: Node
var _selected: ItemData = null
var _hint_token: int = 0

var _title: Label
var _points_label: Label
var _slot_tiles: Dictionary = {}
var _stats_text: RichTextLabel
var _item_title: Label
var _item_text: RichTextLabel
var _affix_box: VBoxContainer
var _affix_hint: Label
var _bag_title: Label
var _bag_grid: GridContainer
var _action_btn: Button
var _prefix_btn: Button
var _suffix_btn: Button
var _sort_btn: Button
var _continue_btn: Button


func _ready() -> void:
	visible = false
	process_mode = Node.PROCESS_MODE_ALWAYS
	theme = Style.make_theme()
	position = Vector2.ZERO
	size = Vector2(Arena.WIDTH, Arena.HEIGHT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	_build()


func open(stats: Node, wave: int) -> void:
	_stats = stats
	_selected = null
	if not _stats.stats_changed.is_connected(_on_stats_changed):
		_stats.stats_changed.connect(_on_stats_changed)
	_title.text = "KUZNIA  -  FALA %d" % wave
	_continue_btn.text = "DALEJ  -  FALA %d" % (wave + 1)
	visible = true
	_refresh()


func _unhandled_input(event: InputEvent) -> void:
	if not visible:
		return
	if event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_ESCAPE:
		_on_continue()
		get_viewport().set_input_as_handled()


# --- Budowa interfejsu (pozycje stale, arena 896x768) ---

func _build() -> void:
	_title = Style.make_label("KUZNIA", 28)
	_title.position = Vector2(32.0, 9.0)
	_title.add_theme_color_override("font_color", Style.IVORY)
	add_child(_title)

	_points_label = Style.make_outlined_label("Punkty: 0", 18, Style.GOLD, 4, Style.INK)
	_points_label.position = Vector2(540.0, 18.0)
	_points_label.size = Vector2(328.0, 26.0)
	_points_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	add_child(_points_label)

	_add_label("POSTAC", Vector2(28.0, 60.0), 18)
	for i in SLOT_ORDER.size():
		var slot: int = SLOT_ORDER[i]
		var tile := ItemTile.new()
		tile.setup(slot, SLOT_TILE)
		tile.position = Vector2(28.0 + i * 92.0, 86.0)
		tile.size = SLOT_TILE
		tile.clicked.connect(_on_slot_clicked.bind(slot))
		add_child(tile)
		_slot_tiles[slot] = tile

	_stats_text = RichTextLabel.new()
	_stats_text.bbcode_enabled = true
	_stats_text.scroll_active = false
	_stats_text.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_stats_text.position = Vector2(28.0, 176.0)
	_stats_text.size = Vector2(408.0, 112.0)
	add_child(_stats_text)

	_add_label("PRZEDMIOT", Vector2(28.0, 296.0), 18)
	_item_title = Style.make_label("Kliknij przedmiot, aby go wybrac", 18)
	_item_title.position = Vector2(28.0, 324.0)
	_item_title.size = Vector2(408.0, 26.0)
	add_child(_item_title)

	_item_text = RichTextLabel.new()
	_item_text.bbcode_enabled = true
	_item_text.scroll_active = false
	_item_text.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_item_text.position = Vector2(28.0, 352.0)
	_item_text.size = Vector2(408.0, 70.0)
	add_child(_item_text)

	_affix_hint = _add_label("AFFIKSY (x = usun)", Vector2(28.0, 430.0), 14)
	_affix_box = VBoxContainer.new()
	_affix_box.position = Vector2(28.0, 454.0)
	_affix_box.size = Vector2(408.0, 292.0)
	_affix_box.add_theme_constant_override("separation", 4)
	add_child(_affix_box)

	# --- Prawa kolumna: plecak i akcje ---
	_bag_title = _add_label("PLECAK (0)", Vector2(456.0, 60.0), 18)
	_sort_btn = _make_button("SORTUJ", Vector2(760.0, 56.0), Vector2(112.0, 30.0), 14)
	_sort_btn.pressed.connect(_on_sort)

	var scroll := ScrollContainer.new()
	scroll.position = Vector2(456.0, 92.0)
	scroll.size = Vector2(416.0, 396.0)
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	add_child(scroll)

	_bag_grid = GridContainer.new()
	_bag_grid.columns = 5
	_bag_grid.add_theme_constant_override("h_separation", 8)
	_bag_grid.add_theme_constant_override("v_separation", 8)
	scroll.add_child(_bag_grid)

	_action_btn = _make_button("ZALOZ / ZDEJMIJ", Vector2(456.0, 500.0), Vector2(416.0, 42.0), 16)
	_action_btn.pressed.connect(_on_action)

	_prefix_btn = _make_button("+ PREFIKS (1 pkt)", Vector2(456.0, 552.0), Vector2(202.0, 42.0), 15)
	_prefix_btn.pressed.connect(_on_add_prefix)

	_suffix_btn = _make_button("+ SUFIKS (1 pkt)", Vector2(670.0, 552.0), Vector2(202.0, 42.0), 15)
	_suffix_btn.pressed.connect(_on_add_suffix)

	_continue_btn = _make_button("DALEJ", Vector2(456.0, 628.0), Vector2(416.0, 58.0), 20)
	_continue_btn.add_theme_stylebox_override("normal", Style.button_box(Style.GOLD))
	_continue_btn.add_theme_stylebox_override("hover", Style.button_box(Style.BTN_HOVER))
	_continue_btn.add_theme_stylebox_override("pressed", Style.button_box(Style.ACCENT))
	_continue_btn.pressed.connect(_on_continue)

	var hint := Style.make_label("Punkt kuzni = losowy affiks. Usuniecie jest darmowe, ale affiks przepada.\nKlik na przedmiocie wybiera go do kuzni i zakladania.", 12)
	hint.position = Vector2(456.0, 698.0)
	hint.size = Vector2(416.0, 50.0)
	hint.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	hint.modulate = Style.TEXT_DIM
	add_child(hint)


func _add_label(text: String, pos: Vector2, font_size: int) -> Label:
	var label := Style.make_label(text, font_size)
	label.position = pos
	add_child(label)
	return label


func _make_button(text: String, pos: Vector2, btn_size: Vector2, font_size: int) -> Button:
	var btn := Button.new()
	btn.text = text
	btn.position = pos
	btn.size = btn_size
	btn.focus_mode = Control.FOCUS_NONE
	btn.add_theme_font_size_override("font_size", font_size)
	add_child(btn)
	return btn


func _draw() -> void:
	var w := Arena.WIDTH
	var h := Arena.HEIGHT
	draw_rect(Rect2(Vector2.ZERO, size), Color(0.02, 0.03, 0.06, 0.58))
	Style.draw_rays(self, Vector2(w * 0.5, h * 0.5), 640.0, Color(Style.ACCENT, 0.09), 20, 0.18)

	# Glowne okno.
	Style.draw_card(self, Rect2(10.0, 4.0, w - 20.0, h - 8.0), Style.PANEL, Style.INK, 16.0, 5.0, Vector2(8.0, 10.0))
	# Czerwona wstega tytulu.
	Style.draw_cut_box(self, Rect2(18.0, 6.0, 300.0, 44.0), Style.ACCENT, 12.0, 0.0)
	# Karty kolumn.
	Style.draw_card(self, Rect2(22.0, 58.0, 410.0, 692.0), Style.PAPER, Style.INK, 10.0, 3.0, Vector2(4.0, 5.0))
	Style.draw_card(self, Rect2(444.0, 58.0, 430.0, 692.0), Style.PAPER, Style.INK, 10.0, 3.0, Vector2(4.0, 5.0))

	# Halftone na kartach.
	Style.draw_halftone(self, Rect2(26.0, 62.0, 150.0, 86.0), Color(Style.EDGE, 0.05), 14.0, 1.9)
	Style.draw_halftone(self, Rect2(448.0, 62.0, 150.0, 86.0), Color(Style.EDGE, 0.05), 14.0, 1.9)

	# Czerwone podkreslenia sekcji.
	draw_rect(Rect2(28.0, 84.0, 74.0, 3.0), Style.ACCENT)
	draw_rect(Rect2(28.0, 320.0, 96.0, 3.0), Style.ACCENT)
	draw_rect(Rect2(28.0, 450.0, 130.0, 3.0), Style.ACCENT)
	draw_rect(Rect2(456.0, 84.0, 74.0, 3.0), Style.ACCENT)

	# Gwiazdy dekoracyjne.
	Style.draw_star(self, Vector2(230.0, 566.0), 120.0, 52.0, 4, Color(Style.ACCENT, 0.06), Color(1, 1, 1, 0.0), 0.0, 0.0)
	Style.draw_star(self, Vector2(26.0, h - 26.0), 12.0, 5.0, 4, Style.ACCENT, Style.INK, 2.0)


# --- Odswiezanie ---

func _on_stats_changed() -> void:
	if visible:
		_refresh.call_deferred()


func _refresh() -> void:
	if not _stats:
		return
	_points_label.text = "Punkty: %d    MOC: %d" % [_stats.forge_points, _stats.get_total_power()]

	for slot in _slot_tiles:
		(_slot_tiles[slot] as ItemTile).set_item(_stats.equipped.get(slot))

	_stats_text.text = _build_stats_text()

	for child in _bag_grid.get_children():
		_bag_grid.remove_child(child)
		child.queue_free()
	for i in _stats.backpack.size():
		var item: ItemData = _stats.backpack[i]
		var tile := ItemTile.new()
		tile.setup(item.slot, BAG_TILE, item)
		tile.clicked.connect(_on_bag_clicked.bind(item))
		_bag_grid.add_child(tile)
	_bag_title.text = "PLECAK (%d)" % _stats.backpack.size()

	_refresh_selection()


func _refresh_selection() -> void:
	for child in _affix_box.get_children():
		_affix_box.remove_child(child)
		child.queue_free()

	var state := _selection_state()
	if state == "none":
		_item_title.text = "Kliknij przedmiot, aby go wybrac"
		_item_title.add_theme_color_override("font_color", Style.TEXT_DIM)
		_item_text.text = "Z plecaka lub zalozonego ekwipunku."
		_action_btn.disabled = true
		_action_btn.text = "ZALOZ / ZDEJMIJ"
		_prefix_btn.disabled = true
		_suffix_btn.disabled = true
		_restore_hint()
		return

	var item := _selected
	_item_title.text = item.item_name
	_item_title.add_theme_color_override("font_color", item.get_rarity_color())
	_item_text.text = _build_item_text(item)

	_action_btn.disabled = false
	_action_btn.text = "ZDEJMIJ" if state == "equipped" else "ZALOZ"

	_prefix_btn.disabled = not item.can_add_prefix() or _stats.forge_points < 1
	_suffix_btn.disabled = not item.can_add_suffix() or _stats.forge_points < 1

	var entries := item.get_affix_entries()
	if entries.is_empty():
		var empty := Style.make_label("(brak affiksow)", 14)
		empty.modulate = Style.TEXT_DIM
		_affix_box.add_child(empty)
	for entry in entries:
		_affix_box.add_child(_make_affix_row(entry))
	_restore_hint()


func _make_affix_row(entry: Dictionary) -> HBoxContainer:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 8)

	var prefix := "[P] " if String(entry["kind"]) == "prefix" else "[S] "
	var label := Style.make_label(prefix + String(entry["text"]), 14)
	label.add_theme_color_override("font_color", entry["color"])
	label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(label)

	var remove := Button.new()
	remove.text = "x"
	remove.custom_minimum_size = Vector2(28.0, 24.0)
	remove.focus_mode = Control.FOCUS_NONE
	remove.add_theme_font_size_override("font_size", 12)
	remove.add_theme_constant_override("outline_size", 2)
	var kind: String = String(entry["kind"])
	var index: int = int(entry["index"])
	remove.pressed.connect(_on_remove_affix.bind(kind, index))
	row.add_child(remove)
	return row


func _build_stats_text() -> String:
	var s := _stats
	return "Obrona %d   |   DMG %d   |   Kryt %d%%\nSzerokosc %d%%   |   Predkosc pilki %d%%\nXP/wrog %d   |   Leczenie %d%%   |   Rozbryzg %.1f\nPunkty kuzni: %d   |   Poziom %d" % [
		s.get_total_defense(),
		s.get_total_damage(),
		int(s.get_crit_chance() * 100.0),
		int(s.get_paddle_width_mult() * 100.0),
		int(s.get_ball_speed_mult() * 100.0),
		s.get_brick_xp(),
		int(round(s.get_lifesteal_chance() * 100.0)),
		s.get_splash_radius(),
		s.forge_points,
		s.level,
	]


func _build_item_text(item: ItemData) -> String:
	return "%s   |   %s   |   Zestaw %s\nMOC %d   |   Prefiksy %d/%d   |   Sufiksy %d/%d" % [
		item.get_rarity_name(),
		item.get_slot_label(),
		item.get_set_label(),
		item.get_power(),
		item.prefixes.size(),
		item.max_prefixes(),
		item.suffixes.size(),
		item.max_suffixes(),
	]


func _selection_state() -> String:
	if _selected == null:
		return "none"
	if _stats.equipped.get(_selected.slot) == _selected:
		return "equipped"
	if _stats.backpack.has(_selected):
		return "backpack"
	return "none"


func _restore_hint() -> void:
	_affix_hint.text = "AFFIKSY (x = usun)"
	_affix_hint.remove_theme_color_override("font_color")


func _flash_hint(text: String) -> void:
	_hint_token += 1
	var token := _hint_token
	_affix_hint.text = text
	_affix_hint.add_theme_color_override("font_color", Style.ACCENT_TEXT)
	await get_tree().create_timer(1.6).timeout
	if token == _hint_token:
		_restore_hint()


# --- Akcje ---

func _on_slot_clicked(slot: int) -> void:
	var item: ItemData = _stats.equipped.get(slot)
	if item == null:
		_selected = null
	else:
		_selected = item
	_refresh_selection()


func _on_bag_clicked(item: ItemData) -> void:
	_selected = item
	_refresh_selection()


func _on_action() -> void:
	match _selection_state():
		"backpack":
			_stats.equip_item(_selected)
		"equipped":
			_stats.unequip_slot(_selected.slot)
	_refresh()


func _on_add_prefix() -> void:
	_try_add_affix("prefix")


func _on_add_suffix() -> void:
	_try_add_affix("suffix")


func _try_add_affix(kind: String) -> void:
	if _selection_state() == "none":
		_flash_hint("Najpierw wybierz przedmiot.")
		return
	var can_add := _selected.can_add_prefix() if kind == "prefix" else _selected.can_add_suffix()
	if not can_add:
		_flash_hint("Brak wolnego miejsca na %s." % ("prefiks" if kind == "prefix" else "sufiks"))
		return
	if not _stats.spend_forge_points(1):
		_flash_hint("Brak punktow kuzni.")
		return
	if not _selected.add_random_affix(kind):
		_stats.add_forge_points(1)
		_flash_hint("Nie udalo sie dodac affiksu.")
		return
	_notify_if_equipped()
	_refresh()


func _on_remove_affix(kind: String, index: int) -> void:
	if _selection_state() == "none":
		return
	if _selected.remove_affix(kind, index):
		_notify_if_equipped()
		_refresh()


# Zmiana affiksu na zalozonym przedmiocie musi przeliczyc statystyki gry
# (ball.damage, szerokosc paletki, kryt) i odswiezyc panel.
func _notify_if_equipped() -> void:
	if _selection_state() == "equipped":
		_stats.stats_changed.emit()


func _on_sort() -> void:
	_stats.sort_backpack()
	_refresh()


func _on_continue() -> void:
	visible = false
	closed.emit()
