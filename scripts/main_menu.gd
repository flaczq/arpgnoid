extends Control
## Proste menu startowe: start gry, tryb okna / pelny ekran, glosnosc, wyjscie.
## Ustawienia trzyma autoload GameSettings (user://settings.cfg).

var _fullscreen_btn: Button
var _volume_label: Label
var _volume_slider: HSlider


func _ready() -> void:
	theme = Style.make_theme()
	set_anchors_preset(Control.PRESET_FULL_RECT)
	_build()


func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), Style.BG_ARENA)
	var x := 0.0
	var odd := false
	while x < size.x:
		if odd:
			draw_rect(Rect2(x, 0.0, 128.0, size.y), Style.BG_ARENA_STRIPE)
		odd = not odd
		x += 128.0
	draw_rect(Rect2(0.0, size.y - 96.0, size.x, 96.0), Style.PANEL_DARK)
	draw_line(Vector2(0.0, size.y - 96.0), Vector2(size.x, size.y - 96.0), Style.INK, 5.0)


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo:
		if event.keycode == KEY_ENTER or event.keycode == KEY_KP_ENTER or event.keycode == KEY_SPACE:
			_start_game()
			get_viewport().set_input_as_handled()


func _build() -> void:
	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(center)

	var vbox := VBoxContainer.new()
	vbox.custom_minimum_size = Vector2(460.0, 0.0)
	vbox.add_theme_constant_override("separation", 14)
	center.add_child(vbox)

	var title := Style.make_label("ARPGNOID", 76)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_color_override("font_color", Style.PADDLE_COLOR)
	title.add_theme_color_override("font_outline_color", Style.INK)
	title.add_theme_constant_override("outline_size", 16)
	vbox.add_child(title)

	var subtitle := Style.make_label("ARKANOID + RPG", 20)
	subtitle.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	subtitle.modulate = Color(0.0, 0.0, 0.0, 0.7)
	vbox.add_child(subtitle)

	var spacer := Control.new()
	spacer.custom_minimum_size = Vector2(0.0, 18.0)
	vbox.add_child(spacer)

	_start_button(vbox, "START GRY", _start_game, 24)

	_fullscreen_btn = _start_button(vbox, "", _toggle_fullscreen, 18)
	_update_fullscreen_label()

	var volume_row := HBoxContainer.new()
	volume_row.add_theme_constant_override("separation", 12)
	var volume_caption := Style.make_label("Glosnosc", 18)
	volume_caption.custom_minimum_size = Vector2(120.0, 0.0)
	volume_row.add_child(volume_caption)

	_volume_slider = HSlider.new()
	_volume_slider.min_value = 0.0
	_volume_slider.max_value = 1.0
	_volume_slider.step = 0.05
	_volume_slider.value = GameSettings.master_volume
	_volume_slider.custom_minimum_size = Vector2(260.0, 32.0)
	_volume_slider.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_volume_slider.value_changed.connect(_on_volume_changed)
	volume_row.add_child(_volume_slider)

	_volume_label = Style.make_label("", 18)
	_volume_label.custom_minimum_size = Vector2(60.0, 0.0)
	_volume_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	volume_row.add_child(_volume_label)
	_update_volume_label()
	vbox.add_child(volume_row)

	_start_button(vbox, "WYJSCIE", _quit_game, 18)

	var hint := Style.make_label("Enter: start   |   F11: pelny ekran   |   ustawienia zapisuja sie automatycznie", 12)
	hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	hint.modulate = Color(0.0, 0.0, 0.0, 0.6)
	vbox.add_child(hint)


func _start_button(parent: Control, text: String, callback: Callable, font_size: int) -> Button:
	var btn := Button.new()
	btn.text = text
	btn.custom_minimum_size = Vector2(460.0, 56.0)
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
