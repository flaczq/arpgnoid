class_name ItemData
extends Resource

enum Slot { HELMET, ARMOR, WEAPON, BOOTS }
enum Rarity { NORMAL, MAGIC, RARE, UNIQUE }
enum ItemSet { STAL, BURZA, RUNY }

const SLOT_NAMES := {
	Slot.HELMET: "Helm",
	Slot.ARMOR: "Zbroja",
	Slot.WEAPON: "Bron",
	Slot.BOOTS: "Buty",
}

const RARITY_COLORS := {
	Rarity.NORMAL: Color(0.9, 0.9, 0.9),
	Rarity.MAGIC: Color(0.35, 0.55, 1.0),
	Rarity.RARE: Color(1.0, 0.85, 0.2),
	Rarity.UNIQUE: Color(0.95, 0.45, 0.15),
}

const SET_NAMES := {
	ItemSet.STAL: "Stal",
	ItemSet.BURZA: "Burza",
	ItemSet.RUNY: "Runy",
}

const SET_COLORS := {
	ItemSet.STAL: Color(0.6, 0.78, 1.0),
	ItemSet.BURZA: Color(1.0, 0.9, 0.3),
	ItemSet.RUNY: Color(0.82, 0.5, 1.0),
}

const SET_PREFIXES := {
	ItemSet.STAL: ["Stalowy", "Zelazny", "Bastionowy"],
	ItemSet.BURZA: ["Burzowy", "Blyskawiczny", "Szybki"],
	ItemSet.RUNY: ["Runiczny", "Mroczny", "Plomienny"],
}

# Bonusy zestawow: liczba czesci -> opis (logika w PlayerStats/Ball/Main)
const SET_BONUS_TEXT := {
	ItemSet.STAL: {
		2: "+2 Obrony",
		4: "Odbicie od paletki: 25% szansy na +1 HP",
	},
	ItemSet.BURZA: {
		2: "+15% Crit",
		4: "Trafienie krytyczne razi sasiednich wrogow",
	},
	ItemSet.RUNY: {
		2: "+1 Obrazen",
		4: "Zabity wrog wybucha (1 obr. w promieniu)",
	},
}

@export var item_name: String = ""
@export var slot: Slot = Slot.HELMET
@export var rarity: Rarity = Rarity.NORMAL
@export var item_set: ItemSet = ItemSet.STAL
@export var bonus_defense: int = 0
@export var bonus_damage: int = 0
@export var bonus_crit_chance: float = 0.0
@export var bonus_paddle_width: float = 0.0
@export var bonus_ball_speed: float = 0.0
@export var bonus_xp: int = 0
@export var bonus_splash: int = 0
@export var bonus_lifesteal: float = 0.0


func get_rarity_color() -> Color:
	return RARITY_COLORS.get(rarity, Color.WHITE)


func get_slot_label() -> String:
	return SLOT_NAMES.get(slot, "Przedmiot")


func get_set_label() -> String:
	return SET_NAMES.get(item_set, "")


func get_summary() -> String:
	var parts: Array[String] = []
	if bonus_defense > 0:
		parts.append("+%d Obrony" % bonus_defense)
	if bonus_damage > 0:
		parts.append("+%d Obrazen" % bonus_damage)
	if bonus_crit_chance > 0.0:
		parts.append("+%d%% Crit" % int(bonus_crit_chance * 100))
	if bonus_paddle_width > 0.0:
		parts.append("+%d%% Szer." % int(bonus_paddle_width * 100))
	if bonus_ball_speed > 0.0:
		parts.append("+%d%% Pred. pilki" % int(bonus_ball_speed * 100))
	if bonus_xp > 0:
		parts.append("+%d XP" % bonus_xp)
	if bonus_splash > 0:
		parts.append("+%d Rozbryzg" % bonus_splash)
	if bonus_lifesteal > 0.0:
		parts.append("+%d%% Leczenie z zabojstw" % int(round(bonus_lifesteal * 100.0)))
	return "%s [%s | Zestaw: %s]\n%s" % [item_name, get_slot_label(), get_set_label(), ", ".join(parts)]


static func roll_random(preferred_set: int = -1, bias: float = 0.0) -> ItemData:
	var item := ItemData.new()
	item.slot = randi() % 4 as Slot
	if preferred_set >= 0 and randf() < bias:
		item.item_set = preferred_set as ItemSet
	else:
		item.item_set = randi() % 3 as ItemSet

	var roll := randf()
	var affix_count := 1
	if roll < 0.05:
		item.rarity = Rarity.UNIQUE
		affix_count = 3
	elif roll < 0.22:
		item.rarity = Rarity.RARE
		affix_count = 3
	elif roll < 0.55:
		item.rarity = Rarity.MAGIC
		affix_count = 2
	else:
		item.rarity = Rarity.NORMAL
		affix_count = 1

	var prefixes: Array = SET_PREFIXES[item.item_set]
	var prefix: String = prefixes[randi() % prefixes.size()]
	item.item_name = "%s %s" % [prefix, item.get_slot_label()]

	for _i in affix_count:
		match randi() % 8:
			0:
				item.bonus_defense += randi_range(1, 3)
			1:
				item.bonus_paddle_width += 0.08
			2:
				item.bonus_ball_speed += 0.08
			3:
				item.bonus_xp += 5
			4:
				item.bonus_damage += 1
			5:
				item.bonus_crit_chance += 0.10
			6:
				item.bonus_splash += 1
			7:
				item.bonus_lifesteal += 0.06
	return item
