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

	var dim := ColorRect.new()
	dim.color = Color(0.0, 0.0, 0.0, 0.45)
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(dim)

	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(center)

	var panel := PanelContainer.new()
	center.add_child(panel)

	var vbox := VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 12)
	panel.add_child(vbox)

	_title = Style.make_label("", 24)
	_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	vbox.add_child(_title)

	for i in 3:
		var btn := Button.new()
		btn.custom_minimum_size = Vector2(440.0, 70.0)
		btn.focus_mode = Control.FOCUS_NONE
		btn.add_theme_font_size_override("font_size", 18)
		btn.pressed.connect(_on_choice_pressed.bind(i))
		vbox.add_child(btn)
		_buttons.append(btn)


func show_choices(new_level: int) -> void:
	_title.text = "POZIOM %d! Wybierz ulepszenie:" % new_level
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
