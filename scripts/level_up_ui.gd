extends Control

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

@onready var buttons: Array[Button] = [
	$Panel/VBox/Choices/Choice1,
	$Panel/VBox/Choices/Choice2,
	$Panel/VBox/Choices/Choice3,
]


func _ready() -> void:
	visible = false
	process_mode = Node.PROCESS_MODE_ALWAYS
	for i in buttons.size():
		buttons[i].pressed.connect(_on_choice_pressed.bind(i))


func show_choices(new_level: int) -> void:
	$Panel/VBox/TitleLabel.text = "POZIOM %d! Wybierz ulepszenie:" % new_level
	var pool := UPGRADES.duplicate()
	pool.shuffle()
	_current_choices.clear()
	for i in buttons.size():
		var item: Dictionary = pool[i]
		_current_choices.append(item)
		buttons[i].text = "%s\n(%s)" % [item["title"], item["desc"]]
	visible = true


func _on_choice_pressed(index: int) -> void:
	visible = false
	upgrade_selected.emit(_current_choices[index]["id"])
