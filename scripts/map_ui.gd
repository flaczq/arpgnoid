extends Control

signal node_selected(stage_type: String)

var current_tier: int = 0

@onready var tier1_btn: Button = $Panel/Margin/VBox/Tiers/Tier1/BtnFight1
@onready var tier2_fight_btn: Button = $Panel/Margin/VBox/Tiers/Tier2/BtnFight2
@onready var tier2_shrine_btn: Button = $Panel/Margin/VBox/Tiers/Tier2/BtnShrine
@onready var tier3_boss_btn: Button = $Panel/Margin/VBox/Tiers/Tier3/BtnBoss
@onready var info_label: Label = $Panel/Margin/VBox/InfoLabel


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	tier1_btn.pressed.connect(_select.bind("fight_easy"))
	tier2_fight_btn.pressed.connect(_select.bind("fight_hard"))
	tier2_shrine_btn.pressed.connect(_select.bind("shrine"))
	tier3_boss_btn.pressed.connect(_select.bind("boss"))
	open_map(0)


func open_map(tier: int) -> void:
	current_tier = tier
	visible = true
	get_tree().paused = true
	tier1_btn.disabled = (tier != 0)
	tier2_fight_btn.disabled = (tier != 1)
	tier2_shrine_btn.disabled = (tier != 1)
	tier3_boss_btn.disabled = (tier != 2)

	match tier:
		0:
			info_label.text = "Etap 1: Rozpocznij wyprawe"
		1:
			info_label.text = "Etap 2: Wybierz sciezke (Walka lub Kapliczka)"
		2:
			info_label.text = "Etap 3: Starcie z Bossem!"
		_:
			info_label.text = "ZWYCIESTWO! Pokonales Bossa! (R - nowa wyprawa)"


func _select(stage_type: String) -> void:
	visible = false
	get_tree().paused = false
	node_selected.emit(stage_type)
