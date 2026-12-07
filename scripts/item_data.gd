class_name ItemData
extends Resource

enum Slot { HELMET, ARMOR, WEAPON, BOOTS }
enum Rarity { NORMAL, MAGIC, RARE, UNIQUE }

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

@export var item_name: String = ""
@export var slot: Slot = Slot.HELMET
@export var rarity: Rarity = Rarity.NORMAL
@export var bonus_defense: int = 0
@export var bonus_damage: int = 0
@export var bonus_paddle_width: float = 0.0
@export var bonus_ball_speed: float = 0.0
@export var bonus_xp: int = 0


func get_rarity_color() -> Color:
	return RARITY_COLORS.get(rarity, Color.WHITE)


func get_slot_label() -> String:
	return SLOT_NAMES.get(slot, "Przedmiot")


func get_summary() -> String:
	var parts: Array[String] = []
	if bonus_defense > 0:
		parts.append("+%d Obrony" % bonus_defense)
	if bonus_damage > 0:
		parts.append("+%d Obrazen" % bonus_damage)
	if bonus_paddle_width > 0.0:
		parts.append("+%d%% Szer." % int(bonus_paddle_width * 100))
	if bonus_ball_speed > 0.0:
		parts.append("+%d%% Pred. pilki" % int(bonus_ball_speed * 100))
	if bonus_xp > 0:
		parts.append("+%d XP" % bonus_xp)
	return "%s [%s]\n%s" % [item_name, get_slot_label(), ", ".join(parts)]


static func roll_random() -> ItemData:
	var item := ItemData.new()
	item.slot = randi() % 4 as Slot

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

	var prefixes := ["Stalowy", "Szybki", "Zloty", "Mroczny", "Runiczny"]
	var prefix: String = prefixes[randi() % prefixes.size()]
	item.item_name = "%s %s" % [prefix, item.get_slot_label()]

	for _i in affix_count:
		match randi() % 5:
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
	return item
