extends Node3D

@export var brick_scene: PackedScene = preload("res://scenes/brick.tscn")
@export var loot_scene: PackedScene = preload("res://scenes/loot_drop.tscn")
@export var projectile_scene: PackedScene = preload("res://scenes/enemy_projectile.tscn")
@export var drop_chance: float = 0.35
@export var rows: int = 4
@export var cols: int = 6

const ROW_COLORS := [
	Color(0.9, 0.25, 0.25),
	Color(0.95, 0.55, 0.2),
	Color(0.95, 0.85, 0.25),
	Color(0.3, 0.8, 0.4),
]

var score: int = 0
var score_per_brick: int = 10
var remaining_bricks: int = 0
var total_wave_bricks: int = 0
var wave_count: int = 0

@onready var bricks_container: Node3D = $Bricks
@onready var score_label: Label = $UI/ScoreLabel
@onready var level_label: Label = $UI/LevelLabel
@onready var hp_label: Label = $UI/HPLabel
@onready var xp_bar: ProgressBar = $UI/XPBar
@onready var status_label: Label = $UI/StatusLabel
@onready var level_up_ui: Control = $UI/LevelUpUI
@onready var inventory_ui: Control = $UI/InventoryUI
@onready var map_ui: Control = $UI/MapUI
@onready var ball: CharacterBody3D = $Ball
@onready var paddle: CharacterBody3D = $Paddle
@onready var stats: Node = $PlayerStats


func _ready() -> void:
	status_label.visible = false
	ball.fell_out.connect(_on_ball_fell_out)
	stats.xp_changed.connect(_on_xp_changed)
	stats.leveled_up.connect(_on_leveled_up)
	stats.stats_changed.connect(_apply_stats)
	stats.hp_changed.connect(_on_hp_changed)
	stats.died.connect(_on_player_died)
	$AttackTimer.timeout.connect(_spawn_projectile)
	level_up_ui.upgrade_selected.connect(_on_upgrade_selected)
	map_ui.node_selected.connect(_on_map_node_selected)
	inventory_ui.setup(stats)
	_update_score_label()
	_on_xp_changed(stats.xp, stats.xp_to_next, stats.level)
	_on_hp_changed(stats.hp, stats.max_hp)


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo:
		if event.keycode == KEY_R:
			get_tree().paused = false
			get_tree().reload_current_scene()
		elif event.keycode in [KEY_I, KEY_TAB] and not level_up_ui.visible:
			if inventory_ui.visible:
				inventory_ui.close_inventory()
			else:
				inventory_ui.open_inventory()


func _on_map_node_selected(stage_type: String) -> void:
	for child in bricks_container.get_children():
		child.queue_free()
	remaining_bricks = 0

	if stage_type == "shrine":
		stats.hp = mini(stats.max_hp, stats.hp + 4)
		stats.hp_changed.emit(stats.hp, stats.max_hp)
		stats.add_to_backpack(ItemData.roll_random())
		map_ui.open_map(map_ui.current_tier + 1)
		return

	$AttackTimer.wait_time = 1.6 if stage_type == "boss" else 2.5
	$AttackTimer.start()
	ball.set_physics_process(true)
	ball.reset_above_paddle(paddle.global_position + Vector3(0.0, 0.0, -1.5))

	if stage_type == "fight_easy":
		rows = 2
		_spawn_bricks()
	elif stage_type == "fight_hard":
		rows = 4
		_spawn_bricks()
	elif stage_type == "boss":
		_spawn_boss()


func _spawn_boss() -> void:
	var boss := brick_scene.instantiate()
	boss.position = Vector3(0.0, 0.0, -6.5)
	boss.scale = Vector3(2.8, 1.8, 2.2)
	boss.hp = 12
	boss.destroyed.connect(_on_brick_destroyed.bind(boss))
	bricks_container.add_child(boss)
	boss.set_color(Color(0.75, 0.15, 0.85))
	remaining_bricks = 1

	# Obstawa 4 klockow
	for x_pos in [-5.5, -3.0, 3.0, 5.5]:
		var guard := brick_scene.instantiate()
		guard.position = Vector3(x_pos, 0.0, -4.0)
		guard.hp = 2
		guard.destroyed.connect(_on_brick_destroyed.bind(guard))
		bricks_container.add_child(guard)
		guard.set_color(Color(0.45, 0.45, 0.55))
		remaining_bricks += 1


func _spawn_bricks() -> void:
	var start_x := -6.25
	var start_z := -7.0
	var step_x := 2.5
	var step_z := 1.2

	for r in rows:
		var row_color: Color = ROW_COLORS[r % ROW_COLORS.size()]
		for c in cols:
			var brick := brick_scene.instantiate()
			brick.position = Vector3(start_x + c * step_x, 0.0, start_z + r * step_z)
			brick.destroyed.connect(_on_brick_destroyed.bind(brick))
			bricks_container.add_child(brick)
			brick.set_color(row_color)
			remaining_bricks += 1


func _on_brick_destroyed(brick: Node3D) -> void:
	score += score_per_brick
	remaining_bricks -= 1
	_update_score_label()
	stats.add_xp(stats.get_brick_xp())
	if randf() <= drop_chance:
		_spawn_loot(brick.position)
	if remaining_bricks <= 0:
		$AttackTimer.stop()
		ball.set_physics_process(false)
		stats.add_xp(50)
		map_ui.open_map(map_ui.current_tier + 1)


func _spawn_loot(pos: Vector3) -> void:
	var loot := loot_scene.instantiate()
	loot.item_data = ItemData.roll_random()
	loot.position = pos
	loot.picked_up.connect(_on_loot_picked_up)
	add_child(loot)


func _on_loot_picked_up(item: ItemData) -> void:
	stats.add_to_backpack(item)
	inventory_ui.open_inventory()


func _on_ball_fell_out() -> void:
	stats.take_damage(3)
	if stats.hp > 0:
		ball.reset_above_paddle(paddle.global_position + Vector3(0.0, 0.0, -1.5))


func _on_xp_changed(current_xp: int, xp_to_next: int, level: int) -> void:
	xp_bar.max_value = xp_to_next
	xp_bar.value = current_xp
	level_label.text = "Poz: %d (%d/%d XP)" % [level, current_xp, xp_to_next]


func _on_leveled_up(new_level: int) -> void:
	level_up_ui.show_choices(new_level)


func _on_upgrade_selected(upgrade_id: String) -> void:
	match upgrade_id:
		"paddle_wide":
			stats.bonus_paddle_width_upgrades += 0.2
		"ball_fast":
			stats.bonus_ball_speed_upgrades += 0.15
		"xp_boost":
			stats.bonus_brick_xp_upgrades += 10
		"score_boost":
			score_per_brick += 10
	_apply_stats()


func _apply_stats() -> void:
	paddle.set_width_multiplier(stats.get_paddle_width_mult())
	ball.set_speed_multiplier(stats.get_ball_speed_mult())
	_on_hp_changed(stats.hp, stats.max_hp)


func _spawn_projectile() -> void:
	if status_label.visible:
		return
	var proj := projectile_scene.instantiate()
	proj.position = Vector3(randf_range(-7.0, 7.0), 0.0, -8.5)
	proj.hit_player.connect(_on_projectile_hit_player)
	add_child(proj)


func _on_projectile_hit_player(damage: int) -> void:
	stats.take_damage(damage)


func _on_hp_changed(current_hp: int, max_hp: int) -> void:
	hp_label.text = "HP: %d/%d | Obrona: %d" % [current_hp, max_hp, stats.get_total_defense()]


func _on_player_died() -> void:
	status_label.text = "KONIEC GRY! Nacisnij R, aby zrestartowac"
	status_label.visible = true
	ball.set_physics_process(false)
	$AttackTimer.stop()


func _update_score_label() -> void:
	score_label.text = "Punkty: %d" % score
