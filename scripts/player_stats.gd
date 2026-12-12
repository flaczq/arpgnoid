extends Node

signal xp_changed(current_xp: int, xp_to_next: int, level: int)
signal leveled_up(new_level: int)
signal stats_changed
signal hp_changed(current_hp: int, max_hp: int)
signal forge_points_changed(points: int)
signal died

@export var base_xp_to_next: int = 100
@export var base_brick_xp: int = 25
@export var max_hp: int = 10
@export var starting_forge_points: int = 3

var hp: int = 10
var level: int = 1
var xp: int = 0
var xp_to_next: int = 100
var forge_points: int = 3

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
	forge_points = starting_forge_points
	xp_changed.emit(xp, xp_to_next, level)
	hp_changed.emit(hp, max_hp)
	forge_points_changed.emit(forge_points)


func take_damage(raw_damage: int) -> void:
	var dmg := maxi(1, raw_damage - get_total_defense())
	hp = maxi(0, hp - dmg)
	hp_changed.emit(hp, max_hp)
	if hp <= 0:
		died.emit()


func heal(amount: int) -> void:
	if hp <= 0 or hp >= max_hp:
		return
	hp = mini(max_hp, hp + amount)
	hp_changed.emit(hp, max_hp)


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
	equip_item(backpack[index])


# Zaklada konkretny przedmiot (referencja) z plecaka; stary przedmiot wraca do plecaka.
func equip_item(item: ItemData) -> bool:
	if item == null:
		return false
	if equipped.get(item.slot) == item:
		return true
	var index := backpack.find(item)
	if index < 0:
		return false
	backpack.remove_at(index)
	var prev: ItemData = equipped.get(item.slot)
	if prev != null:
		backpack.append(prev)
	equipped[item.slot] = item
	stats_changed.emit()
	return true


func unequip_slot(slot: ItemData.Slot) -> void:
	var prev: ItemData = equipped.get(slot)
	if prev == null:
		return
	equipped[slot] = null
	backpack.append(prev)
	stats_changed.emit()


# Sortowanie plecaka: rzadkosc malejaco, potem MOC malejaco, potem slot.
func sort_backpack() -> void:
	backpack.sort_custom(func(a: ItemData, b: ItemData) -> bool:
		if a.rarity != b.rarity:
			return a.rarity > b.rarity
		var pa := a.get_power()
		var pb := b.get_power()
		if pa != pb:
			return pa > pb
		return a.slot < b.slot
	)
	stats_changed.emit()


# --- Punkty kuzni ---

func add_forge_points(amount: int) -> void:
	if amount <= 0:
		return
	forge_points += amount
	forge_points_changed.emit(forge_points)


func spend_forge_points(amount: int = 1) -> bool:
	if amount <= 0:
		return true
	if forge_points < amount:
		return false
	forge_points -= amount
	forge_points_changed.emit(forge_points)
	return true


# Suma MOC zalozonego ekwipunku i ulepszen z level-upow (jedna liczba "sily postaci").
func get_total_power() -> int:
	var total := level * 2
	for item in equipped.values():
		if item:
			total += item.get_power()
	total += bonus_damage_upgrades * 8
	total += int(round(bonus_paddle_width_upgrades * 25.0))
	total += int(round(bonus_ball_speed_upgrades * 25.0))
	total += int(round(bonus_brick_xp_upgrades * 0.4))
	return total


# --- Zestawy przedmiotow ---

func get_set_count(set_id: int) -> int:
	var total := 0
	for item in equipped.values():
		if item and item.item_set == set_id:
			total += 1
	return total


func has_set_bonus(set_id: int, pieces: int) -> bool:
	return get_set_count(set_id) >= pieces


# Zestaw z najwieksza liczba zalozonych czesci (-1, gdy nic nie zalozono).
func get_dominant_set() -> int:
	var best := -1
	var best_count := 0
	for set_id in ItemData.SET_NAMES:
		var count := get_set_count(set_id)
		if count > best_count:
			best_count = count
			best = set_id
	return best


func get_set_lines() -> Array[String]:
	var lines: Array[String] = []
	for set_id in ItemData.SET_NAMES:
		var count := get_set_count(set_id)
		if count == 0:
			continue
		lines.append("Zestaw %s (%d/4):" % [ItemData.SET_NAMES[set_id], count])
		var bonuses: Dictionary = ItemData.SET_BONUS_TEXT[set_id]
		for pieces in bonuses:
			var mark := "[x]" if count >= pieces else "[ ]"
			lines.append("  %s (%d) %s" % [mark, pieces, bonuses[pieces]])
	return lines


# --- Statystyki ---

func get_total_defense() -> int:
	var total := 0
	for item in equipped.values():
		if item:
			total += item.bonus_defense
	if has_set_bonus(ItemData.ItemSet.STAL, 2):
		total += 2
	return total


func get_total_damage() -> int:
	var total := 1 + bonus_damage_upgrades
	for item in equipped.values():
		if item:
			total += item.bonus_damage
	if has_set_bonus(ItemData.ItemSet.RUNY, 2):
		total += 1
	return total


func get_crit_chance() -> float:
	var total := 0.05
	for item in equipped.values():
		if item:
			total += item.bonus_crit_chance
	if has_set_bonus(ItemData.ItemSet.BURZA, 2):
		total += 0.15
	return minf(0.75, total)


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


func get_splash_radius() -> float:
	var levels := 0
	for item in equipped.values():
		if item:
			levels += item.bonus_splash
	if levels <= 0:
		return 0.0
	return minf(4.0, 1.5 + 0.5 * levels)


func get_lifesteal_chance() -> float:
	var total := 0.0
	for item in equipped.values():
		if item:
			total += item.bonus_lifesteal
	return minf(0.6, total)
