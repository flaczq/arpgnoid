extends Control

signal closed

var _stats: Node

@onready var slot_buttons: Dictionary = {
	ItemData.Slot.HELMET: $Panel/Margin/VBox/Columns/LeftCol/SlotHelmet,
	ItemData.Slot.ARMOR: $Panel/Margin/VBox/Columns/LeftCol/SlotArmor,
	ItemData.Slot.WEAPON: $Panel/Margin/VBox/Columns/LeftCol/SlotWeapon,
	ItemData.Slot.BOOTS: $Panel/Margin/VBox/Columns/LeftCol/SlotBoots,
}
@onready var stats_label: Label = $Panel/Margin/VBox/Columns/LeftCol/StatsLabel
@onready var backpack_list: VBoxContainer = $Panel/Margin/VBox/Columns/RightCol/Scroll/BackpackList
@onready var close_btn: Button = $Panel/Margin/VBox/CloseButton


func _ready() -> void:
	visible = false
	process_mode = Node.PROCESS_MODE_ALWAYS
	close_btn.pressed.connect(close_inventory)
	for slot in slot_buttons:
		slot_buttons[slot].pressed.connect(_on_slot_pressed.bind(slot))


func _unhandled_input(event: InputEvent) -> void:
	if visible and event is InputEventKey and event.pressed and not event.echo:
		if event.keycode in [KEY_I, KEY_TAB, KEY_ESCAPE]:
			close_inventory()
			get_viewport().set_input_as_handled()


func setup(stats: Node) -> void:
	_stats = stats


func open_inventory() -> void:
	refresh()
	visible = true


func close_inventory() -> void:
	visible = false
	closed.emit()


func refresh() -> void:
	if not _stats:
		return

	for slot in slot_buttons:
		var btn: Button = slot_buttons[slot]
		var item: ItemData = _stats.equipped.get(slot)
		if item:
			btn.text = item.get_summary()
			btn.modulate = item.get_rarity_color()
		else:
			btn.text = "[%s: Pusto]" % ItemData.SLOT_NAMES[slot]
			btn.modulate = Color(0.65, 0.65, 0.7)

	var stats_text := "Obrona: %d | DMG: %d | Crit: %d%% | Szer.: %d%% | Pilka: %d%% | XP/kl.: %d" % [
		_stats.get_total_defense(),
		_stats.get_total_damage(),
		int(_stats.get_crit_chance() * 100),
		int(_stats.get_paddle_width_mult() * 100),
		int(_stats.get_ball_speed_mult() * 100),
		_stats.get_brick_xp(),
	]
	stats_text += "\nRozbryzg: %.1f | Leczenie z zabojstw: %d%%" % [
		_stats.get_splash_radius(),
		int(round(_stats.get_lifesteal_chance() * 100.0)),
	]
	var set_lines: Array[String] = _stats.get_set_lines()
	if set_lines.size() > 0:
		stats_text += "\n" + "\n".join(set_lines)
	stats_label.text = stats_text

	for child in backpack_list.get_children():
		child.queue_free()

	for i in _stats.backpack.size():
		var item: ItemData = _stats.backpack[i]
		var btn := Button.new()
		btn.text = item.get_summary()
		btn.modulate = item.get_rarity_color()
		btn.alignment = HORIZONTAL_ALIGNMENT_LEFT
		btn.pressed.connect(_on_backpack_item_pressed.bind(i))
		backpack_list.add_child(btn)


func _on_slot_pressed(slot: ItemData.Slot) -> void:
	_stats.unequip_slot(slot)
	refresh()


func _on_backpack_item_pressed(index: int) -> void:
	_stats.equip_from_backpack(index)
	refresh()
