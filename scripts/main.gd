extends Node2D
## Arkanoid + RPG (2D). Jedna arena, kolejne fale wrogow, level-up, loot do plecaka.
## Plansza po lewej (Arena), stały panel ekwipunku po prawej (SidePanel).

@export var enemy_scene: PackedScene = preload("res://scenes/enemy.tscn")
@export var loot_scene: PackedScene = preload("res://scenes/loot_drop.tscn")
@export var projectile_scene: PackedScene = preload("res://scenes/enemy_projectile.tscn")
@export var particles_scene: PackedScene = preload("res://scenes/hit_particles.tscn")
@export var drop_chance: float = 0.35

const BOSS_EVERY := 5
const COLS := 6
# Liczba rzedow dla poziomow trudnosci 0..3
const ROWS_BY_DIFFICULTY := [2, 3, 3, 4]

var score: int = 0
var score_per_brick: int = 10
var wave: int = 0
var remaining_bricks: int = 0

var _pending_level_ups: Array[int] = []
var _exploding: bool = false
var _game_over: bool = false
var _forge_pending: bool = false
var _last_set_counts: Dictionary = {}
var _toast: Label
var _toast_tween: Tween
var _status_label: Label
var _boss_bar: ProgressBar

@onready var bricks_container: Node2D = $Bricks
@onready var ball: CharacterBody2D = $Ball
@onready var paddle: CharacterBody2D = $Paddle
@onready var stats: Node = $PlayerStats
@onready var audio: Node = $AudioManager
@onready var camera: Camera2D = $Camera2D
@onready var side_panel: Control = $UI/SidePanel
@onready var level_up_ui: Control = $UI/LevelUpUI
@onready var forge_ui: Control = $UI/ForgeUI


func _ready() -> void:
	_build_walls()
	_build_toast()
	_build_status_label()
	_build_boss_bar()

	ball.fell_out.connect(_on_ball_fell_out)
	ball.bounced.connect(func(): audio.play_sfx("hit"))
	ball.paddle_hit.connect(_on_paddle_hit)
	stats.xp_changed.connect(_on_xp_changed)
	stats.leveled_up.connect(_on_leveled_up)
	stats.stats_changed.connect(_apply_stats)
	stats.hp_changed.connect(_on_hp_changed)
	stats.died.connect(_on_player_died)
	stats.forge_points_changed.connect(func(_points: int): side_panel.refresh())
	$AttackTimer.timeout.connect(_spawn_projectile)
	level_up_ui.upgrade_selected.connect(_on_upgrade_selected)
	forge_ui.closed.connect(_on_forge_closed)

	side_panel.setup(stats)
	side_panel.set_score(score)
	_on_xp_changed(stats.xp, stats.xp_to_next, stats.level)
	_apply_stats()
	_sync_pause()
	_start_wave()


func _draw() -> void:
	# Tlo areny: jednolity kolor + lekkie pasy, czarna ramka z trzech stron
	draw_rect(Rect2(0.0, 0.0, Arena.WIDTH, Arena.HEIGHT), Style.BG_ARENA)
	var x := 0.0
	var odd := false
	while x < Arena.WIDTH:
		if odd:
			draw_rect(Rect2(x, 0.0, 96.0, Arena.HEIGHT), Style.BG_ARENA_STRIPE)
		odd = not odd
		x += 96.0
	draw_polyline(PackedVector2Array([
		Vector2(0.0, Arena.HEIGHT), Vector2(0.0, 0.0), Vector2(Arena.WIDTH, 0.0), Vector2(Arena.WIDTH, Arena.HEIGHT),
	]), Style.INK, 12.0)


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo:
		if event.keycode == KEY_R:
			get_tree().paused = false
			get_tree().reload_current_scene()
		elif event.keycode == KEY_ESCAPE:
			get_tree().paused = false
			get_tree().change_scene_to_file("res://scenes/main_menu.tscn")


func _sync_pause() -> void:
	get_tree().paused = level_up_ui.visible or forge_ui.visible


# --- Budowa elementow w kodzie ---

func _build_walls() -> void:
	var walls := Node2D.new()
	walls.name = "Walls"
	add_child(walls)
	_add_wall(walls, Vector2(-20.0, Arena.HEIGHT * 0.5), Vector2(40.0, Arena.HEIGHT * 2.0))
	_add_wall(walls, Vector2(Arena.WIDTH + 20.0, Arena.HEIGHT * 0.5), Vector2(40.0, Arena.HEIGHT * 2.0))
	_add_wall(walls, Vector2(Arena.WIDTH * 0.5, -20.0), Vector2(Arena.WIDTH + 80.0, 40.0))


func _add_wall(parent: Node, pos: Vector2, wall_size: Vector2) -> void:
	var body := StaticBody2D.new()
	body.position = pos
	var col := CollisionShape2D.new()
	var shape := RectangleShape2D.new()
	shape.size = wall_size
	col.shape = shape
	body.add_child(col)
	parent.add_child(body)


func _build_toast() -> void:
	_toast = Label.new()
	_toast.process_mode = Node.PROCESS_MODE_ALWAYS
	_toast.visible = false
	_toast.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_toast.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_toast.add_theme_font_size_override("font_size", 28)
	_toast.add_theme_color_override("font_outline_color", Style.INK)
	_toast.add_theme_constant_override("outline_size", 10)
	_toast.position = Vector2(Arena.WIDTH * 0.5 - 320.0, 250.0)
	_toast.size = Vector2(640.0, 100.0)
	$UI.add_child(_toast)


func _build_status_label() -> void:
	_status_label = Label.new()
	_status_label.visible = false
	_status_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_status_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_status_label.add_theme_font_size_override("font_size", 36)
	_status_label.add_theme_color_override("font_color", Color.WHITE)
	_status_label.add_theme_color_override("font_outline_color", Style.INK)
	_status_label.add_theme_constant_override("outline_size", 12)
	_status_label.position = Vector2(Arena.WIDTH * 0.5 - 340.0, 280.0)
	_status_label.size = Vector2(680.0, 120.0)
	$UI.add_child(_status_label)


func _build_boss_bar() -> void:
	_boss_bar = Style.make_bar(Style.BOSS_COLOR, 24.0)
	_boss_bar.theme = Style.make_theme()
	_boss_bar.position = Vector2(148.0, 16.0)
	_boss_bar.size = Vector2(600.0, 24.0)
	_boss_bar.visible = false
	var label := Style.make_label("BOSS", 14)
	label.set_anchors_preset(Control.PRESET_FULL_RECT)
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_boss_bar.add_child(label)
	$UI.add_child(_boss_bar)


# --- Fale ---

func _start_wave() -> void:
	wave += 1
	_clear_stage_objects()
	side_panel.set_wave(wave)

	var is_boss := wave % BOSS_EVERY == 0
	$AttackTimer.wait_time = 1.6 if is_boss else 2.5
	$AttackTimer.start()

	ball.set_physics_process(false)
	ball.reset_above_paddle(paddle.global_position + Vector2(0.0, -40.0))

	var hp_bonus := floori((wave - 1) / float(BOSS_EVERY))
	if is_boss:
		_spawn_boss(hp_bonus * 5)
	else:
		_spawn_enemies((wave % BOSS_EVERY) - 1, hp_bonus)

	_show_toast("FALA %d%s" % [wave, " - BOSS!" if is_boss else ""], Color.WHITE)
	get_tree().create_timer(1.0).timeout.connect(_launch_ball)


func _launch_ball() -> void:
	if not _game_over:
		ball.set_physics_process(true)


func _clear_stage_objects() -> void:
	_boss_bar.visible = false
	for child in bricks_container.get_children():
		child.queue_free()
	for obj in get_tree().get_nodes_in_group("stage_transient"):
		obj.queue_free()
	remaining_bricks = 0


func _spawn_boss(bonus_hp: int) -> void:
	var boss := enemy_scene.instantiate()
	boss.position = Vector2(Arena.WIDTH * 0.5, 118.0)
	boss.destroyed.connect(_on_brick_destroyed.bind(boss))
	boss.hp_changed.connect(func(cur: int, mx: int):
		_boss_bar.max_value = mx
		_boss_bar.value = cur
		if cur <= 0:
			_boss_bar.visible = false
	)
	bricks_container.add_child(boss)
	boss.setup(3, bonus_hp)
	_boss_bar.max_value = boss.max_hp
	_boss_bar.value = boss.hp
	_boss_bar.visible = true
	remaining_bricks = 1

	for x_pos in [180.0, 330.0, 566.0, 716.0]:
		var guard := enemy_scene.instantiate()
		guard.position = Vector2(x_pos, 225.0)
		guard.destroyed.connect(_on_brick_destroyed.bind(guard))
		bricks_container.add_child(guard)
		guard.setup(1, floori(bonus_hp / 5.0))
		remaining_bricks += 1


func _spawn_enemies(difficulty: int, bonus_hp: int) -> void:
	var rows: int = ROWS_BY_DIFFICULTY[difficulty]
	for r in rows:
		for c in COLS:
			var enemy := enemy_scene.instantiate()
			enemy.position = Vector2(148.0 + c * 120.0, 96.0 + r * 56.0)
			enemy.destroyed.connect(_on_brick_destroyed.bind(enemy))
			bricks_container.add_child(enemy)
			var etype := 0
			match difficulty:
				1:
					etype = 1 if r == 0 else 0
				2:
					etype = 1
				3:
					etype = 2 if r == 0 else 1
			enemy.setup(etype, bonus_hp)
			remaining_bricks += 1


func _on_brick_destroyed(brick: Node2D) -> void:
	audio.play_sfx("destroy")
	camera.add_shake(0.22)
	var parts := particles_scene.instantiate()
	parts.position = brick.position
	parts.add_to_group("stage_transient")
	add_child(parts)
	if brick.has_method("get_base_color"):
		parts.setup(brick.get_base_color())

	score += score_per_brick
	remaining_bricks -= 1
	side_panel.set_score(score)
	stats.add_xp(stats.get_brick_xp())
	if randf() < stats.get_lifesteal_chance():
		stats.heal(1)
	if randf() <= drop_chance:
		_spawn_loot.call_deferred(brick.position)

	if remaining_bricks <= 0:
		$AttackTimer.stop()
		var forge_gain := 2 + (3 if wave % BOSS_EVERY == 0 else 0)
		stats.add_forge_points(forge_gain)
		stats.add_xp(50)
		_forge_pending = true
		_try_open_forge.call_deferred()
	elif stats.has_set_bonus(ItemData.ItemSet.RUNY, 4):
		_runic_explosion(brick.position)


# --- Kuznia (miedzy falami) ---

func _try_open_forge() -> void:
	if not _forge_pending or _game_over:
		return
	if level_up_ui.visible:
		return  # level-up ma pierwszenstwo; po jego zamknieciu wroc tutaj
	audio.play_sfx("level_up")
	forge_ui.open(stats, wave)
	_sync_pause()


func _on_forge_closed() -> void:
	_forge_pending = false
	_sync_pause()
	_start_wave()


func _runic_explosion(origin: Vector2) -> void:
	if _exploding:
		return
	_exploding = true
	for node in get_tree().get_nodes_in_group("breakables"):
		if not is_instance_valid(node) or node.is_queued_for_deletion():
			continue
		if node.position.distance_to(origin) <= 2.4 * Arena.UNIT:
			node.hit(1)
	_exploding = false


# --- Loot ---

func _spawn_loot(pos: Vector2) -> void:
	var loot := loot_scene.instantiate()
	loot.item_data = _roll_item()
	loot.position = pos
	loot.add_to_group("stage_transient")
	loot.picked_up.connect(_on_loot_picked_up)
	add_child(loot)


func _on_loot_picked_up(item: ItemData) -> void:
	audio.play_sfx("pickup")
	stats.add_to_backpack(item)
	side_panel.refresh()
	_show_toast("Zdobyto: %s" % item.item_name, item.get_rarity_color())


func _roll_item() -> ItemData:
	return ItemData.roll_random(stats.get_dominant_set(), 0.45)


# --- Pilka, gracz ---

func _on_ball_fell_out() -> void:
	audio.play_sfx("hurt")
	camera.add_shake(0.4)
	stats.take_damage(3)
	if stats.hp > 0:
		ball.reset_above_paddle(paddle.global_position + Vector2(0.0, -40.0))


func _on_paddle_hit() -> void:
	if stats.has_set_bonus(ItemData.ItemSet.STAL, 4) and randf() < 0.25:
		stats.heal(1)


func _on_projectile_hit_player(damage: int) -> void:
	audio.play_sfx("hurt")
	camera.add_shake(0.35)
	stats.take_damage(damage)


func _on_xp_changed(current_xp: int, xp_to_next: int, level: int) -> void:
	side_panel.set_xp(current_xp, xp_to_next, level)


func _on_hp_changed(current_hp: int, max_hp: int) -> void:
	side_panel.set_hp(current_hp, max_hp, stats.get_total_defense())


func _on_player_died() -> void:
	_game_over = true
	_forge_pending = false
	forge_ui.visible = false
	level_up_ui.visible = false
	_sync_pause()
	_status_label.text = "KONIEC GRY!\nNacisnij R, aby zrestartowac"
	_status_label.visible = true
	ball.set_physics_process(false)
	$AttackTimer.stop()


# --- Level-up i statystyki ---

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
	else:
		_try_open_forge.call_deferred()
	_sync_pause()


func _apply_stats() -> void:
	paddle.set_width_multiplier(stats.get_paddle_width_mult())
	paddle.update_equipment_visuals(stats.equipped)
	ball.set_speed_multiplier(stats.get_ball_speed_mult())
	ball.damage = stats.get_total_damage()
	ball.crit_chance = stats.get_crit_chance()
	ball.splash_radius = stats.get_splash_radius() * Arena.UNIT
	ball.crit_chain = stats.has_set_bonus(ItemData.ItemSet.BURZA, 4)
	_check_set_activation()
	_on_hp_changed(stats.hp, stats.max_hp)
	side_panel.refresh()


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


# --- Wrogie pociski ---

func _spawn_projectile() -> void:
	if _game_over:
		return
	var shooters: Array[Node2D] = []
	var boss_node: Node2D = null
	for child in bricks_container.get_children():
		if "enemy_type" in child:
			if child.enemy_type == 3:
				boss_node = child
			elif child.enemy_type == 2:
				shooters.append(child)

	if boss_node:
		for dir_x in [-0.25, 0.25]:
			_fire_projectile(boss_node.position + Vector2(0.0, 70.0), Vector2(dir_x, 1.0), 4)
	elif shooters.size() > 0:
		var shooter: Node2D = shooters[randi() % shooters.size()]
		_fire_projectile(shooter.position + Vector2(0.0, 30.0), Vector2.DOWN, 3)
	else:
		_fire_projectile(Vector2(randf_range(40.0, Arena.WIDTH - 40.0), 30.0), Vector2.DOWN, 2)


func _fire_projectile(pos: Vector2, dir: Vector2, dmg: int) -> void:
	var proj := projectile_scene.instantiate()
	proj.position = pos
	proj.move_dir = dir
	proj.damage = dmg
	proj.add_to_group("stage_transient")
	proj.hit_player.connect(_on_projectile_hit_player)
	add_child(proj)


# --- Komunikaty ---

func _show_toast(text: String, color: Color) -> void:
	_toast.text = text
	_toast.modulate = color
	_toast.visible = true
	if _toast_tween:
		_toast_tween.kill()
	_toast_tween = create_tween()
	_toast_tween.set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
	_toast_tween.tween_interval(1.6)
	_toast_tween.tween_property(_toast, "modulate:a", 0.0, 0.5)
	_toast_tween.tween_callback(func(): _toast.visible = false)
