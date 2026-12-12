extends Control
## Menu startowe w stylu Persona: duzy tytul z konturem, skosny czerwony pas,
## papierowa karta wyboru. Start gry, tryb okna / pelny ekran, glosnosc, wyjscie.
## Ustawienia trzyma autoload GameSettings (user://settings.cfg).

var _fullscreen_btn: Button
var _volume_label: Label
var _volume_slider: HSlider


func _ready() -> void:
	theme = Style.make_theme()
	set_anchors_preset(Control.PRESET_FULL_RECT)
	_build()


func _draw() -> void:
	var w := size.x
	var h := size.y
	draw_rect(Rect2(Vector2.ZERO, size), Style.PAPER)

	# Halftone w naroznikach.
	Style.draw_halftone(self, Rect2(0.0, 0.0, w * 0.55, 270.0), Color(0.12, 0.09, 0.14, 0.10), 18.0, 2.4)
	Style.draw_halftone(self, Rect2(0.0, h - 230.0, w * 0.35, 230.0), Color(0.12, 0.09, 0.14, 0.10), 18.0, 2.4)

	# Wielki czerwony pas przez kompozycje.
	var band := PackedVector2Array([
		Vector2(w * 0.49, 0.0), Vector2(w * 0.70, 0.0),
		Vector2(w * 0.38, h), Vector2(w * 0.17, h),
	])
	draw_colored_polygon(band, Style.ACCENT)
	Style.draw_outline(self, band, Style.INK, 8.0)
	draw_line(Vector2(w * 0.465, 0.0), Vector2(w * 0.145, h), Color(1.0, 1.0, 1.0, 0.32), 4.0)

	# Czarne smugi po lewej.
	for i in 4:
		var y := 120.0 + i * 118.0
		draw_line(Vector2(0.0, y), Vector2(170.0, y - 46.0), Style.INK, 5.0)

	# Tytul: czerwony cien + ivory z grubym konturem.
	Style.draw_text(self, Vector2(104.0, 276.0), "ARPGNOID", 104, Style.ACCENT)
	Style.draw_text(self, Vector2(88.0, 258.0), "ARPGNOID", 104, Style.IVORY, 18, Style.INK)

	# Podtytul w czarnej wstazce.
	var sub_rect := Rect2(88.0, 296.0, 452.0, 50.0)
	Style.draw_card(self, sub_rect, Style.INK, Style.INK, 10.0, 3.0, Vector2(5.0, 6.0))
	Style.draw_text_center(self, sub_rect.position + Vector2(sub_rect.size.x * 0.5, 25.0), "ARKANOID + RPG", 20, Style.IVORY, 5, Style.ACCENT_DARK)

	# Gwiazdy i iskry.
	Style.draw_star(self, Vector2(650.0, 116.0), 46.0, 18.0, 4, Style.GOLD, Style.INK, 4.0)
	Style.draw_star(self, Vector2(150.0, 618.0), 27.0, 11.0, 4, Style.ACCENT, Style.INK, 3.0)
	Style.draw_sparkle(self, Vector2(604.0, 560.0), 16.0, Style.ACCENT)
	Style.draw_sparkle(self, Vector2(540.0, 92.0), 11.0, Style.GOLD)

	# Karta menu.
	var card := Rect2(744.0, 150.0, 472.0, 466.0)
	Style.draw_card(self, card, Style.PANEL, Style.INK, 12.0, 4.0, Vector2(8.0, 10.0))
	Style.draw_text(self, Vector2(788.0, 198.0), "MENU", 24, Style.ACCENT)
	draw_line(Vector2(788.0, 206.0), Vector2(1172.0, 206.0), Style.INK, 3.0)
	Style.draw_star(self, Vector2(1162.0, 186.0), 13.0, 5.0, 4, Style.GOLD, Style.INK, 2.0)

	# Dolna czarna listwa.
	draw_rect(Rect2(0.0, h - 74.0, w, 74.0), Style.INK)
	for i in 8:
		var sx := -40.0 + i * 170.0
		draw_colored_polygon(PackedVector2Array([
			Vector2(sx, h - 74.0), Vector2(sx + 26.0, h - 74.0),
			Vector2(sx + 74.0, h), Vector2(sx + 48.0, h),
		]), Style.ACCENT)
	Style.draw_text(self, Vector2(88.0, h - 46.0), "ENTER: start   |   F11: pelny ekran   |   ustawienia zapisuja sie automatycznie", 13, Style.IVORY)


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo:
		if event.keycode == KEY_ENTER or event.keycode == KEY_KP_ENTER or event.keycode == KEY_SPACE:
			_start_game()
			get_viewport().set_input_as_handled()


func _build() -> void:
	var vbox := VBoxContainer.new()
	vbox.position = Vector2(786.0, 224.0)
	vbox.custom_minimum_size = Vector2(390.0, 0.0)
	vbox.add_theme_constant_override("separation", 14)
	add_child(vbox)

	_start_button(vbox, "START GRY", _start_game, 26, 62)

	_fullscreen_btn = _start_button(vbox, "", _toggle_fullscreen, 17, 50)
	_update_fullscreen_label()

	var volume_row := HBoxContainer.new()
	volume_row.add_theme_constant_override("separation", 10)
	var volume_caption := Style.make_label("Glosnosc", 16)
	volume_caption.custom_minimum_size = Vector2(96.0, 0.0)
	volume_row.add_child(volume_caption)

	_volume_slider = HSlider.new()
	_volume_slider.min_value = 0.0
	_volume_slider.max_value = 1.0
	_volume_slider.step = 0.05
	_volume_slider.value = GameSettings.master_volume
	_volume_slider.custom_minimum_size = Vector2(210.0, 34.0)
	_volume_slider.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_volume_slider.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_volume_slider.value_changed.connect(_on_volume_changed)
	volume_row.add_child(_volume_slider)

	_volume_label = Style.make_label("", 16)
	_volume_label.custom_minimum_size = Vector2(48.0, 0.0)
	_volume_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	volume_row.add_child(_volume_label)
	_update_volume_label()
	vbox.add_child(volume_row)

	_start_button(vbox, "WYJSCIE", _quit_game, 17, 50)

	var hint := Style.make_label("Enter: start   |   F11: pelny ekran", 11)
	hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	hint.modulate = Color(0.0, 0.0, 0.0, 0.55)
	vbox.add_child(hint)


func _start_button(parent: Control, text: String, callback: Callable, font_size: int, btn_height: float) -> Button:
	var btn := Button.new()
	btn.text = text
	btn.custom_minimum_size = Vector2(390.0, btn_height)
	btn.focus_mode = Control.FOCUS_NONE
	btn.add_theme_font_size_override("font_size", font_size)
	btn.pressed.connect(callback)
	parent.add_child(btn)
	return btn


func _start_game() -> void:
	get_tree().paused = false
	get_tree().change_scene_to_file("res://scenes/main.tscn")


func _toggle_fullscreen() -> void:
	GameSettings.toggle_fullscreen()
	_update_fullscreen_label()


func _update_fullscreen_label() -> void:
	_fullscreen_btn.text = "PELNY EKRAN: %s" % ("WLACZONY" if GameSettings.fullscreen else "WYLACZONY")


func _on_volume_changed(value: float) -> void:
	GameSettings.set_master_volume(value)
	_update_volume_label()


func _update_volume_label() -> void:
	_volume_label.text = "%d%%" % int(round(GameSettings.master_volume * 100.0))


func _quit_game() -> void:
	get_tree().quit()
