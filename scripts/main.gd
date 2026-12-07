extends Node3D

@export var enemy_scene: PackedScene = preload("res://scenes/enemy.tscn")
@export var loot_scene: PackedScene = preload("res://scenes/loot_drop.tscn")
@export var projectile_scene: PackedScene = preload("res://scenes/enemy_projectile.tscn")
@export var particles_scene: PackedScene = preload("res://scenes/hit_particles.tscn")
@export var drop_chance: float = 0.35
@export var rows: int = 4
@export var cols: int = 6

var score: int = 0
var score_per_brick: int = 10
var remaining_bricks: int = 0
var _pending_level_ups: Array[int] = []
var _pending_map_tier: int = -1
var _exploding: bool = false
var _last_set_counts: Dictionary = {}
var _toast: Label
var _toast_tween: Tween

@onready var bricks_container: Node3D = $Bricks
@onready var score_label: Label = $UI/ScoreLabel
@onready var level_label: Label = $UI/LevelLabel
@onready var hp_label: Label = $UI/HPLabel
@onready var boss_bar: ProgressBar = $UI/BossBar
@onready var xp_bar: ProgressBar = $UI/XPBar
@onready var status_label: Label = $UI/StatusLabel
@onready var level_up_ui: Control = $UI/LevelUpUI
@onready var inventory_ui: Control = $UI/InventoryUI
@onready var map_ui: Control = $UI/MapUI
@onready var ball: CharacterBody3D = $Ball
@onready var paddle: CharacterBody3D = $Paddle
@onready var stats: Node = $PlayerStats
@onready var audio: Node = $AudioManager
@onready var camera: Camera3D = $Camera3D


func _ready() -> void:
	_build_toast()
	status_label.visible = false
	ball.fell_out.connect(_on_ball_fell_out)
	ball.bounced.connect(func(): audio.play_sfx("hit"))
	ball.paddle_hit.connect(_on_paddle_hit)
	stats.xp_changed.connect(_on_xp_changed)
	stats.leveled_up.connect(_on_leveled_up)
	stats.stats_changed.connect(_apply_stats)
	stats.hp_changed.connect(_on_hp_changed)
	stats.died.connect(_on_player_died)
	$AttackTimer.timeout.connect(_spawn_projectile)
	level_up_ui.upgrade_selected.connect(_on_upgrade_selected)
	inventory_ui.closed.connect(_sync_pause)
	map_ui.node_selected.connect(_on_map_node_selected)
	inventory_ui.setup(stats)
	_update_score_label()
	_on_xp_changed(stats.xp, stats.xp_to_next, stats.level)
	_on_hp_changed(stats.hp, stats.max_hp)
	_sync_pause()


func _sync_pause() -> void:
	get_tree().paused = level_up_ui.visible or inventory_ui.visible or map_ui.visible


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo:
		if event.keycode == KEY_R:
			get_tree().paused = false
			get_tree().reload_current_scene()
		elif event.keycode in [KEY_I, KEY_TAB] and not level_up_ui.visible and not map_ui.visible:
			if inventory_ui.visible:
				inventory_ui.close_inventory()
			else:
				inventory_ui.open_inventory()
			_sync_pause()


func _on_map_node_selected(stage_type: String) -> void:
	_clear_stage_objects()

	if stage_type == "shrine":
		stats.hp = mini(stats.max_hp, stats.hp + 4)
		stats.hp_changed.emit(stats.hp, stats.max_hp)
		var item := _roll_item()
		stats.add_to_backpack(item)
		audio.play_sfx("pickup")
		map_ui.open_map(map_ui.current_tier + 1, "Kapliczka: +4 HP i znaleziono %s!" % item.item_name)
		_sync_pause()
		return
	elif stage_type == "merchant":
		var msg := ""
		if score >= 50:
			score -= 50
			_update_score_label()
			var item := _roll_item()
			stats.add_to_backpack(item)
			audio.play_sfx("pickup")
			msg = "Kupiec: Kupiono %s za 50 pkt!" % item.item_name
		else:
			stats.hp = mini(stats.max_hp, stats.hp + 2)
			stats.hp_changed.emit(stats.hp, stats.max_hp)
			msg = "Kupiec: Za malo punktow (<50) - otrzymano darmowe +2 HP."
		map_ui.open_map(map_ui.current_tier + 1, msg)
		_sync_pause()
		return
	elif stage_type == "campfire":
		stats.hp = stats.max_hp
		stats.hp_changed.emit(stats.hp, stats.max_hp)
		audio.play_sfx("level_up")
		map_ui.open_map(map_ui.current_tier + 1, "Ognisko: Przywrocono pelne HP (%d/%d)!" % [stats.hp, stats.max_hp])
		_sync_pause()
		return

	$AttackTimer.wait_time = 1.6 if stage_type == "boss" else 2.5
	$AttackTimer.start()
	ball.set_physics_process(true)
	ball.reset_above_paddle(paddle.global_position + Vector3(0.0, 0.0, -1.5))

	if stage_type == "fight_1":
		rows = 2
		_spawn_enemies(0)
	elif stage_type == "fight_2":
		rows = 3
		_spawn_enemies(1)
	elif stage_type == "fight_3":
		rows = 3
		_spawn_enemies(2)
	elif stage_type == "fight_4":
		rows = 4
		_spawn_enemies(3)
	elif stage_type == "boss":
		_spawn_boss()

	_sync_pause()


func _clear_stage_objects() -> void:
	boss_bar.visible = false
	for child in bricks_container.get_children():
		child.queue_free()
	for obj in get_tree().get_nodes_in_group("stage_transient"):
		obj.queue_free()
	remaining_bricks = 0


func _spawn_boss() -> void:
	var boss := enemy_scene.instantiate()
	boss.position = Vector3(0.0, 0.0, -6.5)
	boss.destroyed.connect(_on_brick_destroyed.bind(boss))
	boss.hp_changed.connect(func(cur: int, mx: int):
		boss_bar.max_value = mx
		boss_bar.value = cur
		if cur <= 0:
			boss_bar.visible = false
	)
	bricks_container.add_child(boss)
	boss.setup(3)
	boss_bar.max_value = boss.max_hp
	boss_bar.value = boss.hp
	boss_bar.visible = true
	remaining_bricks = 1

	for x_pos in [-5.5, -3.0, 3.0, 5.5]:
		var guard := enemy_scene.instantiate()
		guard.position = Vector3(x_pos, 0.0, -4.0)
		guard.destroyed.connect(_on_brick_destroyed.bind(guard))
		bricks_container.add_child(guard)
		guard.setup(1)
		remaining_bricks += 1


func _spawn_enemies(difficulty: int) -> void:
	var start_x := -6.25
	var start_z := -7.0
	var step_x := 2.5
	var step_z := 1.4

	for r in rows:
		for c in cols:
			var enemy := enemy_scene.instantiate()
			enemy.position = Vector3(start_x + c * step_x, 0.0, start_z + r * step_z)
			enemy.destroyed.connect(_on_brick_destroyed.bind(enemy))
			bricks_container.add_child(enemy)
			var etype := 0
			if difficulty == 1 and r == 0:
				etype = 1
			elif difficulty == 2:
				etype = 1
			elif difficulty >= 3:
				etype = 2 if r == 0 else 1
			enemy.setup(etype)
			remaining_bricks += 1


func _on_brick_destroyed(brick: Node3D) -> void:
	audio.play_sfx("destroy")
	if camera.has_method("add_shake"):
		camera.add_shake(0.22)
	var parts := particles_scene.instantiate()
	parts.position = brick.position
	parts.add_to_group("stage_transient")
	add_child(parts)
	if brick.has_method("get_base_color"):
		parts.setup(brick.get_base_color())
	score += score_per_brick
	remaining_bricks -= 1
	_update_score_label()
	stats.add_xp(stats.get_brick_xp())
	if randf() < stats.get_lifesteal_chance():
		stats.heal(1)
	if randf() <= drop_chance:
		_spawn_loot(brick.position)
	if remaining_bricks <= 0:
		$AttackTimer.stop()
		ball.set_physics_process(false)
		_pending_map_tier = map_ui.current_tier + 1
		stats.add_xp(50)
		if not level_up_ui.visible:
			map_ui.open_map(_pending_map_tier)
			_pending_map_tier = -1
			_sync_pause()
	elif stats.has_set_bonus(ItemData.ItemSet.RUNY, 4):
		_runic_explosion(brick.position)


func _spawn_loot(pos: Vector3) -> void:
	var loot := loot_scene.instantiate()
	loot.item_data = _roll_item()
	loot.position = pos
	loot.add_to_group("stage_transient")
	loot.picked_up.connect(_on_loot_picked_up)
	add_child(loot)


func _on_loot_picked_up(item: ItemData) -> void:
	audio.play_sfx("pickup")
	stats.add_to_backpack(item)
	if not level_up_ui.visible and not map_ui.visible:
		inventory_ui.open_inventory()
		_sync_pause()


func _on_ball_fell_out() -> void:
	audio.play_sfx("hurt")
	if camera.has_method("add_shake"):
		camera.add_shake(0.4)
	stats.take_damage(3)
	if stats.hp > 0:
		ball.reset_above_paddle(paddle.global_position + Vector3(0.0, 0.0, -1.5))


func _on_xp_changed(current_xp: int, xp_to_next: int, level: int) -> void:
	xp_bar.max_value = xp_to_next
	xp_bar.value = current_xp
	level_label.text = "Poz: %d (%d/%d XP)" % [level, current_xp, xp_to_next]


func _on_leveled_up(new_level: int) -> void:
	if level_up_ui.visible:
		_pending_level_ups.append(new_level)
		return
	audio.play_sfx("level_up")
	level_up_ui.show_choices(new_level)
	_sync_pause()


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
		"max_hp_boost":
			stats.max_hp += 3
			stats.hp = mini(stats.max_hp, stats.hp + 3)
			stats.hp_changed.emit(stats.hp, stats.max_hp)
		"damage_boost":
			stats.bonus_damage_upgrades += 1
	_apply_stats()

	if _pending_level_ups.size() > 0:
		var next_lvl: int = _pending_level_ups.pop_front()
		audio.play_sfx("level_up")
		level_up_ui.show_choices(next_lvl)
	elif _pending_map_tier >= 0:
		map_ui.open_map(_pending_map_tier)
		_pending_map_tier = -1
	_sync_pause()


func _apply_stats() -> void:
	paddle.set_width_multiplier(stats.get_paddle_width_mult())
	paddle.update_equipment_visuals(stats.equipped)
	ball.set_speed_multiplier(stats.get_ball_speed_mult())
	ball.damage = stats.get_total_damage()
	ball.crit_chance = stats.get_crit_chance()
	ball.splash_radius = stats.get_splash_radius()
	ball.crit_chain = stats.has_set_bonus(ItemData.ItemSet.BURZA, 4)
	_check_set_activation()
	_on_hp_changed(stats.hp, stats.max_hp)


func _spawn_projectile() -> void:
	if status_label.visible:
		return
	var shooters: Array[Node3D] = []
	var boss_node: Node3D = null
	for child in bricks_container.get_children():
		if "enemy_type" in child:
			if child.enemy_type == 3:
				boss_node = child
			elif child.enemy_type == 2:
				shooters.append(child)

	if boss_node:
		for dir_x in [-0.25, 0.25]:
			_fire_projectile(boss_node.position + Vector3(0.0, 0.0, 1.0), Vector3(dir_x, 0.0, 1.0), 4)
	elif shooters.size() > 0:
		var shooter: Node3D = shooters[randi() % shooters.size()]
		_fire_projectile(shooter.position + Vector3(0.0, 0.0, 0.6), Vector3(0.0, 0.0, 1.0), 3)
	else:
		_fire_projectile(Vector3(randf_range(-7.0, 7.0), 0.0, -8.5), Vector3(0.0, 0.0, 1.0), 2)


func _fire_projectile(pos: Vector3, dir: Vector3, dmg: int) -> void:
	var proj := projectile_scene.instantiate()
	proj.position = pos
	proj.move_dir = dir
	proj.damage = dmg
	proj.add_to_group("stage_transient")
	proj.hit_player.connect(_on_projectile_hit_player)
	add_child(proj)


func _roll_item() -> ItemData:
	return ItemData.roll_random(stats.get_dominant_set(), 0.45)


func _build_toast() -> void:
	_toast = Label.new()
	_toast.process_mode = Node.PROCESS_MODE_ALWAYS
	_toast.visible = false
	_toast.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_toast.add_theme_font_size_override("font_size", 26)
	_toast.add_theme_color_override("font_outline_color", Color(0, 0, 0, 1))
	_toast.add_theme_constant_override("outline_size", 8)
	_toast.anchor_left = 0.5
	_toast.anchor_right = 0.5
	_toast.offset_left = -320.0
	_toast.offset_right = 320.0
	_toast.offset_top = 150.0
	$UI.add_child(_toast)


func _show_toast(text: String, color: Color) -> void:
	_toast.text = text
	_toast.modulate = color
	_toast.visible = true
	if _toast_tween:
		_toast_tween.kill()
	_toast_tween = create_tween()
	_toast_tween.set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
	_toast_tween.tween_interval(2.2)
	_toast_tween.tween_property(_toast, "modulate:a", 0.0, 0.5)
	_toast_tween.tween_callback(func(): _toast.visible = false)


func _check_set_activation() -> void:
	for set_id in ItemData.SET_NAMES:
		var count: int = stats.get_set_count(set_id)
		var prev: int = _last_set_counts.get(set_id, 0)
		var bonuses: Dictionary = ItemData.SET_BONUS_TEXT[set_id]
		for pieces in bonuses:
			if prev < pieces and count >= pieces:
				audio.play_sfx("level_up")
				_show_toast("ZESTAW %s (%d)!\n%s" % [ItemData.SET_NAMES[set_id], pieces, bonuses[pieces]], ItemData.SET_COLORS[set_id])
		_last_set_counts[set_id] = count


func _on_paddle_hit() -> void:
	if stats.has_set_bonus(ItemData.ItemSet.STAL, 4) and randf() < 0.25:
		stats.heal(1)


func _runic_explosion(origin: Vector3) -> void:
	if _exploding:
		return
	_exploding = true
	for node in get_tree().get_nodes_in_group("breakables"):
		if not is_instance_valid(node) or node.is_queued_for_deletion():
			continue
		var d := Vector2(node.position.x - origin.x, node.position.z - origin.z).length()
		if d <= 2.4:
			node.hit(1)
	_exploding = false


func _on_projectile_hit_player(damage: int) -> void:
	audio.play_sfx("hurt")
	if camera.has_method("add_shake"):
		camera.add_shake(0.35)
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
