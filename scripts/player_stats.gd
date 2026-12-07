extends Node

signal xp_changed(current_xp: int, xp_to_next: int, level: int)
signal leveled_up(new_level: int)
signal stats_changed
signal hp_changed(current_hp: int, max_hp: int)
signal died

@export var base_xp_to_next: int = 100
@export var base_brick_xp: int = 25
@export var max_hp: int = 10

var hp: int = 10
var level: int = 1
var xp: int = 0
var xp_to_next: int = 100

var bonus_brick_xp_upgrades: int = 0
var bonus_paddle_width_upgrades: float = 0.0
var bonus_ball_speed_upgrades: float = 0.0
var bonus_damage_upgrades: int = 0

var equipped: Dictionary = {
	ItemData.Slot.HELMET: null,
	ItemData.Slot.ARMOR: null,
	ItemData.Slot.WEAPON: null,
	ItemData.Slot.BOOTS: null,
}
var backpack: Array[ItemData] = []


func _ready() -> void:
	hp = max_hp
	xp_to_next = base_xp_to_next
	xp_changed.emit(xp, xp_to_next, level)
	hp_changed.emit(hp, max_hp)


func take_damage(raw_damage: int) -> void:
	var dmg := maxi(1, raw_damage - get_total_defense())
	hp = maxi(0, hp - dmg)
	hp_changed.emit(hp, max_hp)
	if hp <= 0:
		died.emit()


func add_xp(amount: int) -> void:
	xp += amount
	while xp >= xp_to_next:
		xp -= xp_to_next
		level += 1
		xp_to_next = int(xp_to_next * 1.25)
		leveled_up.emit(level)
	xp_changed.emit(xp, xp_to_next, level)


func add_to_backpack(item: ItemData) -> void:
	backpack.append(item)


func equip_from_backpack(index: int) -> void:
	if index < 0 or index >= backpack.size():
		return
	var item: ItemData = backpack[index]
	backpack.remove_at(index)
	var prev: ItemData = equipped.get(item.slot)
	if prev != null:
		backpack.append(prev)
	equipped[item.slot] = item
	stats_changed.emit()


func unequip_slot(slot: ItemData.Slot) -> void:
	var prev: ItemData = equipped.get(slot)
	if prev == null:
		return
	equipped[slot] = null
	backpack.append(prev)
	stats_changed.emit()


func get_total_defense() -> int:
	var total := 0
	for item in equipped.values():
		if item:
			total += item.bonus_defense
	return total


func get_total_damage() -> int:
	var total := 1 + bonus_damage_upgrades
	for item in equipped.values():
		if item:
			total += item.bonus_damage
	return total


func get_paddle_width_mult() -> float:
	var total := 1.0 + bonus_paddle_width_upgrades
	for item in equipped.values():
		if item:
			total += item.bonus_paddle_width
	return total


func get_ball_speed_mult() -> float:
	var total := 1.0 + bonus_ball_speed_upgrades
	for item in equipped.values():
		if item:
			total += item.bonus_ball_speed
	return total


func get_brick_xp() -> int:
	var total := base_brick_xp + bonus_brick_xp_upgrades
	for item in equipped.values():
		if item:
			total += item.bonus_xp
	return total
