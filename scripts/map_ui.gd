extends Control

signal node_selected(stage_type: String)

var current_tier: int = 0

@onready var tier_buttons: Array[Array] = [
	[$Panel/Margin/VBox/Tiers/Tier1/BtnFight1],
	[$Panel/Margin/VBox/Tiers/Tier2/BtnFight2, $Panel/Margin/VBox/Tiers/Tier2/BtnShrine],
	[$Panel/Margin/VBox/Tiers/Tier3/BtnFight3, $Panel/Margin/VBox/Tiers/Tier3/BtnMerchant],
	[$Panel/Margin/VBox/Tiers/Tier4/BtnFight4, $Panel/Margin/VBox/Tiers/Tier4/BtnCampfire],
	[$Panel/Margin/VBox/Tiers/Tier5/BtnBoss],
]
@onready var info_label: Label = $Panel/Margin/VBox/InfoLabel


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	$Panel/Margin/VBox/Tiers/Tier1/BtnFight1.pressed.connect(_select.bind("fight_1"))
	$Panel/Margin/VBox/Tiers/Tier2/BtnFight2.pressed.connect(_select.bind("fight_2"))
	$Panel/Margin/VBox/Tiers/Tier2/BtnShrine.pressed.connect(_select.bind("shrine"))
	$Panel/Margin/VBox/Tiers/Tier3/BtnFight3.pressed.connect(_select.bind("fight_3"))
	$Panel/Margin/VBox/Tiers/Tier3/BtnMerchant.pressed.connect(_select.bind("merchant"))
	$Panel/Margin/VBox/Tiers/Tier4/BtnFight4.pressed.connect(_select.bind("fight_4"))
	$Panel/Margin/VBox/Tiers/Tier4/BtnCampfire.pressed.connect(_select.bind("campfire"))
	$Panel/Margin/VBox/Tiers/Tier5/BtnBoss.pressed.connect(_select.bind("boss"))
	open_map(0)


func _unhandled_input(event: InputEvent) -> void:
	if visible and current_tier >= 5 and event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_R:
		get_tree().paused = false
		get_tree().reload_current_scene()


func open_map(tier: int, custom_info: String = "") -> void:
	current_tier = tier
	visible = true
	for t in tier_buttons.size():
		for btn in tier_buttons[t]:
			btn.disabled = (t != tier)

	if custom_info != "":
		info_label.text = custom_info
		return

	match tier:
		0:
			info_label.text = "Etap 1/5: Rozpocznij wyprawe"
		1:
			info_label.text = "Etap 2/5: Wybierz sciezke (Walka lub Kapliczka)"
		2:
			info_label.text = "Etap 3/5: Oboz Orkow lub Kupiec"
		3:
			info_label.text = "Etap 4/5: Twierdza Szamanow lub Ognisko"
		4:
			info_label.text = "Etap 5/5: Finalowe starcie z Bossem!"
		_:
			info_label.text = "ZWYCIESTWO! Pokonales Bossa! (Nacisnij R - nowa wyprawa)"


func _select(stage_type: String) -> void:
	visible = false
	node_selected.emit(stage_type)
