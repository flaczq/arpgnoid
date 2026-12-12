extends Control
## Okno wyboru ulepszenia po awansie. Zakrywa tylko arenę (panel ekwipunku zostaje widoczny).

signal upgrade_selected(upgrade_id: String)

const UPGRADES := [
	{"id": "paddle_wide", "title": "Szeroka Paletka", "desc": "+20% szerokosci paletki"},
	{"id": "ball_fast", "title": "Szybka Pilka", "desc": "+15% predkosci pilki"},
	{"id": "xp_boost", "title": "Madrosc", "desc": "+10 XP za kazdego wroga"},
	{"id": "score_boost", "title": "Chciwosc", "desc": "+10 pkt za kazdego wroga"},
	{"id": "max_hp_boost", "title": "Witalnosc", "desc": "+3 Max HP i +3 leczenia"},
	{"id": "damage_boost", "title": "Mocny Cios", "desc": "+1 Obrazen pilki"},
]

var _current_choices: Array[Dictionary] = []
var _buttons: Array[Button] = []
var _title: Label


func _ready() -> void:
	visible = false
	process_mode = Node.PROCESS_MODE_ALWAYS
	theme = Style.make_theme()
	position = Vector2.ZERO
	size = Vector2(Arena.WIDTH, Arena.HEIGHT)

	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(center)

	var panel := PanelContainer.new()
	center.add_child(panel)

	var vbox := VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 10)
	panel.add_child(vbox)

	_title = Style.make_label("", 28)
	_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_title.add_theme_color_override("font_color", Style.ACCENT_TEXT)
	vbox.add_child(_title)

	var sub := Style.make_label("WYBIERZ JEDNO ULEPSZENIE", 12)
	sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	sub.modulate = Style.TEXT_DIM
	vbox.add_child(sub)

	for i in 3:
		var btn := Button.new()
		btn.custom_minimum_size = Vector2(520.0, 82.0)
		btn.focus_mode = Control.FOCUS_NONE
		btn.add_theme_font_size_override("font_size", 18)
		btn.pressed.connect(_on_choice_pressed.bind(i))
		vbox.add_child(btn)
		_buttons.append(btn)


func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), Color(0.05, 0.04, 0.07, 0.55))
	Style.draw_rays(self, Vector2(size.x * 0.5, size.y * 0.5), 560.0, Color(Style.ACCENT, 0.13), 18, 0.22)
	Style.draw_halftone(self, Rect2(0.0, 0.0, size.x, 150.0), Color(0.0, 0.0, 0.0, 0.14), 16.0, 2.2)
	Style.draw_halftone(self, Rect2(0.0, size.y - 150.0, size.x, 150.0), Color(0.0, 0.0, 0.0, 0.14), 16.0, 2.2)
	Style.draw_star(self, Vector2(78.0, 344.0), 32.0, 12.0, 4, Style.GOLD, Style.INK, 4.0)
	Style.draw_star(self, Vector2(size.x - 96.0, size.y - 120.0), 34.0, 13.0, 4, Style.GOLD, Style.INK, 4.0)


func show_choices(new_level: int) -> void:
	_title.text = "POZIOM %d!" % new_level
	var pool := UPGRADES.duplicate()
	pool.shuffle()
	_current_choices.clear()
	for i in _buttons.size():
		var item: Dictionary = pool[i]
		_current_choices.append(item)
		_buttons[i].text = "%s\n(%s)" % [item["title"], item["desc"]]
	visible = true


func _on_choice_pressed(index: int) -> void:
	visible = false
	upgrade_selected.emit(_current_choices[index]["id"])
