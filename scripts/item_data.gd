class_name ItemData
extends Resource
## Przedmiot z systemem prefiksow i sufiksow (w stylu Path of Exile).
## Bonusy sa wyliczane z listy affixow, wiec dodanie/usuniecie affixu od razu
## zmienia statystyki przedmiotu. Nazwa przedmiotu tez jest budowana z affixow.

enum Slot { HELMET, ARMOR, WEAPON, BOOTS }
enum Rarity { NORMAL, MAGIC, RARE, UNIQUE }
enum ItemSet { STAL, BURZA, RUNY }

const SLOT_NAMES := {
	Slot.HELMET: "Helm",
	Slot.ARMOR: "Zbroja",
	Slot.WEAPON: "Bron",
	Slot.BOOTS: "Buty",
}

const RARITY_NAMES := {
	Rarity.NORMAL: "Zwykly",
	Rarity.MAGIC: "Magiczny",
	Rarity.RARE: "Rzadki",
	Rarity.UNIQUE: "Unikalny",
}

const RARITY_COLORS := {
	Rarity.NORMAL: Color(0.3, 0.29, 0.27),
	Rarity.MAGIC: Color(0.18, 0.44, 0.90),
	Rarity.RARE: Color(0.78, 0.57, 0.05),
	Rarity.UNIQUE: Color(0.86, 0.28, 0.10),
}

const SET_NAMES := {
	ItemSet.STAL: "Stal",
	ItemSet.BURZA: "Burza",
	ItemSet.RUNY: "Runy",
}

const SET_COLORS := {
	ItemSet.STAL: Color(0.25, 0.45, 0.78),
	ItemSet.BURZA: Color(0.80, 0.58, 0.08),
	ItemSet.RUNY: Color(0.52, 0.24, 0.80),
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

const AFFIX_COLORS := {
	"prefix": Color(0.23, 0.42, 1.0),
	"suffix": Color(0.72, 0.42, 0.0),
}

# kind: "prefix" | "suffix"; stat: pole bonus_* w tym pliku.
const AFFIX_DEFS := {
	"defense": {"kind": "prefix", "name": "Obrony", "stat": "defense", "min": 1.0, "max": 3.0},
	"damage": {"kind": "prefix", "name": "Ostrza", "stat": "damage", "min": 1.0, "max": 2.0},
	"width": {"kind": "prefix", "name": "Szerokosci", "stat": "paddle_width", "min": 0.05, "max": 0.10},
	"wisdom": {"kind": "prefix", "name": "Madrosci", "stat": "xp", "min": 3.0, "max": 8.0},
	"crit": {"kind": "suffix", "name": "Precyzji", "stat": "crit", "min": 0.05, "max": 0.12},
	"speed": {"kind": "suffix", "name": "Predkosci", "stat": "ball_speed", "min": 0.05, "max": 0.10},
	"splash": {"kind": "suffix", "name": "Rozbryzgu", "stat": "splash", "min": 1.0, "max": 2.0},
	"leech": {"kind": "suffix", "name": "Wampiryzmu", "stat": "lifesteal", "min": 0.04, "max": 0.08},
}

const MAX_PREFIX := {
	Rarity.NORMAL: 1,
	Rarity.MAGIC: 1,
	Rarity.RARE: 3,
	Rarity.UNIQUE: 3,
}

const MAX_SUFFIX := {
	Rarity.NORMAL: 0,
	Rarity.MAGIC: 1,
	Rarity.RARE: 3,
	Rarity.UNIQUE: 3,
}

@export var item_name: String = ""
@export var slot: Slot = Slot.HELMET
@export var rarity: Rarity = Rarity.NORMAL
@export var item_set: ItemSet = ItemSet.STAL

var prefixes: Array[Dictionary] = []
var suffixes: Array[Dictionary] = []

# Wyliczane z affixow przez _recompute_bonuses().
var bonus_defense: int = 0
var bonus_damage: int = 0
var bonus_crit_chance: float = 0.0
var bonus_paddle_width: float = 0.0
var bonus_ball_speed: float = 0.0
var bonus_xp: int = 0
var bonus_splash: int = 0
var bonus_lifesteal: float = 0.0


func get_rarity_color() -> Color:
	return RARITY_COLORS.get(rarity, Color.WHITE)


func get_rarity_name() -> String:
	return RARITY_NAMES.get(rarity, "Przedmiot")


func get_slot_label() -> String:
	return SLOT_NAMES.get(slot, "Przedmiot")


func get_set_label() -> String:
	return SET_NAMES.get(item_set, "")


func get_power() -> int:
	var value := 0.0
	value += bonus_defense * 3.0
	value += bonus_damage * 8.0
	value += bonus_crit_chance * 60.0
	value += bonus_paddle_width * 25.0
	value += bonus_ball_speed * 25.0
	value += bonus_xp * 0.4
	value += bonus_splash * 5.0
	value += bonus_lifesteal * 50.0
	return int(round(value))


# --- Affixy ---

func max_prefixes() -> int:
	return int(MAX_PREFIX.get(rarity, 1))


func max_suffixes() -> int:
	return int(MAX_SUFFIX.get(rarity, 0))


func can_add_prefix() -> bool:
	return prefixes.size() < max_prefixes()


func can_add_suffix() -> bool:
	return suffixes.size() < max_suffixes()


func affix_count() -> int:
	return prefixes.size() + suffixes.size()


func add_random_affix(kind: String) -> bool:
	if kind == "prefix" and not can_add_prefix():
		return false
	if kind == "suffix" and not can_add_suffix():
		return false
	if kind != "prefix" and kind != "suffix":
		return false

	var pool: Array[String] = []
	for affix_id in AFFIX_DEFS:
		var def: Dictionary = AFFIX_DEFS[affix_id]
		if String(def["kind"]) != kind:
			continue
		if _has_affix(kind, affix_id):
			continue
		pool.append(affix_id)
	if pool.is_empty():
		return false

	var chosen: String = pool[randi() % pool.size()]
	var value := _roll_value(AFFIX_DEFS[chosen])
	var entry := {"id": chosen, "value": value}
	if kind == "prefix":
		prefixes.append(entry)
	else:
		suffixes.append(entry)
	_recompute_bonuses()
	return true


func remove_affix(kind: String, index: int) -> bool:
	var list: Array[Dictionary]
	if kind == "prefix":
		list = prefixes
	else:
		list = suffixes
	if index < 0 or index >= list.size():
		return false
	list.remove_at(index)
	_recompute_bonuses()
	return true


func get_affix_entries() -> Array[Dictionary]:
	var result: Array[Dictionary] = []
	for i in prefixes.size():
		result.append(_make_entry("prefix", i, prefixes[i]))
	for i in suffixes.size():
		result.append(_make_entry("suffix", i, suffixes[i]))
	return result


func get_affix_text(entry: Dictionary) -> String:
	var def: Dictionary = AFFIX_DEFS[entry["id"]]
	var value: float = float(entry["value"])
	match String(def["stat"]):
		"defense":
			return "+%d Obrony" % int(value)
		"damage":
			return "+%d Obrazen" % int(value)
		"paddle_width":
			return "+%d%% Szer. paletki" % int(round(value * 100.0))
		"xp":
			return "+%d XP za wroga" % int(value)
		"crit":
			return "+%d%% Kryt." % int(round(value * 100.0))
		"ball_speed":
			return "+%d%% Pred. pilki" % int(round(value * 100.0))
		"splash":
			return "+%d Rozbryzg" % int(value)
		"lifesteal":
			return "+%d%% Leczenie" % int(round(value * 100.0))
	return "?"


func get_summary() -> String:
	var lines: Array[String] = []
	lines.append("%s [%s | %s | Zestaw: %s]" % [
		item_name, get_rarity_name(), get_slot_label(), get_set_label()])
	for entry in get_affix_entries():
		lines.append(get_affix_text(entry))
	lines.append("MOC %d" % get_power())
	return "\n".join(lines)


func _make_entry(kind: String, index: int, affix: Dictionary) -> Dictionary:
	var def: Dictionary = AFFIX_DEFS[affix["id"]]
	return {
		"kind": kind,
		"index": index,
		"id": affix["id"],
		"value": affix["value"],
		"name": String(def["name"]),
		"text": get_affix_text(affix),
		"color": AFFIX_COLORS.get(kind, Color.WHITE),
	}


func _has_affix(kind: String, affix_id: String) -> bool:
	var list: Array[Dictionary]
	if kind == "prefix":
		list = prefixes
	else:
		list = suffixes
	for affix in list:
		if String(affix["id"]) == affix_id:
			return true
	return false


func _roll_value(def: Dictionary) -> float:
	var lo: float = float(def["min"])
	var hi: float = float(def["max"])
	var ratio := randf_range(0.0, 1.0)
	if rarity == Rarity.UNIQUE:
		ratio = randf_range(0.6, 1.0)
	var value := lerpf(lo, hi, ratio)
	match String(def["stat"]):
		"defense", "damage", "xp", "splash":
			return float(roundi(value))
		_:
			return snappedf(value, 0.01)


func _recompute_bonuses() -> void:
	bonus_defense = 0
	bonus_damage = 0
	bonus_crit_chance = 0.0
	bonus_paddle_width = 0.0
	bonus_ball_speed = 0.0
	bonus_xp = 0
	bonus_splash = 0
	bonus_lifesteal = 0.0

	for affix in prefixes + suffixes:
		var def: Dictionary = AFFIX_DEFS[affix["id"]]
		var value: float = float(affix["value"])
		match String(def["stat"]):
			"defense":
				bonus_defense += int(value)
			"damage":
				bonus_damage += int(value)
			"crit":
				bonus_crit_chance += value
			"paddle_width":
				bonus_paddle_width += value
			"ball_speed":
				bonus_ball_speed += value
			"xp":
				bonus_xp += int(value)
			"splash":
				bonus_splash += int(value)
			"lifesteal":
				bonus_lifesteal += value
	_rebuild_name()


func _rebuild_name() -> void:
	var parts: Array[String] = [get_slot_label()]
	for affix in prefixes:
		parts.append(String(AFFIX_DEFS[affix["id"]]["name"]))
	for affix in suffixes:
		parts.append(String(AFFIX_DEFS[affix["id"]]["name"]))
	item_name = " ".join(parts)


# --- Losowanie przedmiotu ---

static func roll_random(preferred_set: int = -1, bias: float = 0.0) -> ItemData:
	var item := ItemData.new()
	item.slot = randi() % 4 as Slot
	if preferred_set >= 0 and randf() < bias:
		item.item_set = preferred_set as ItemSet
	else:
		item.item_set = randi() % 3 as ItemSet

	var roll := randf()
	var rolled_affixes := 1
	if roll < 0.05:
		item.rarity = Rarity.UNIQUE
		rolled_affixes = 3
	elif roll < 0.22:
		item.rarity = Rarity.RARE
		rolled_affixes = 3
	elif roll < 0.55:
		item.rarity = Rarity.MAGIC
		rolled_affixes = 2
	else:
		item.rarity = Rarity.NORMAL
		rolled_affixes = 1

	item.prefixes.clear()
	item.suffixes.clear()
	for _i in rolled_affixes:
		var kind := item._choose_affix_kind()
		if kind == "":
			break
		item.add_random_affix(kind)
	item._recompute_bonuses()
	return item


func _choose_affix_kind() -> String:
	var can_prefix := can_add_prefix()
	var can_suffix := can_add_suffix()
	if can_prefix and can_suffix:
		return "prefix" if randf() < 0.5 else "suffix"
	if can_prefix:
		return "prefix"
	if can_suffix:
		return "suffix"
	return ""
