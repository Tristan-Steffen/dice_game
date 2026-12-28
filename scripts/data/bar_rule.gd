class_name BarRule
extends Resource
## Eine Regel eines Balkens: Daten und Texte. Was sie bewirkt, rechnet Stage über die id.

const GROUP_PIPS := "pips"
const GROUP_DICE := "dice"
const GROUP_COMBO := "combo"
const GROUP_REROLL := "reroll"
const GROUP_BLOCK := "block"
const GROUPS: Array[String] = [GROUP_PIPS, GROUP_DICE, GROUP_COMBO, GROUP_REROLL, GROUP_BLOCK]

const FLAT := "flat"
const STEEP := "steep"
const TILTED_FLOOR := "tilted_floor"
const BALANCED_SCALES := "balanced_scales"
const NARROW := "narrow"
const FULL_COUNT := "full_count"
const REGULAR := "regular"
const ALL_ROUNDER := "all_rounder"
const STANDARD_PROTOCOL := "standard_protocol"
const SWIFT := "swift"
const DARING := "daring"
const FRESH := "fresh"
const ROTATION := "rotation"

## id -> [Gruppe, Name, Werte je Stufe (leer = eine Stufe ohne Zahl), Marke, Satz]; {v} ist der Wert.
const CATALOG := {
	FLAT: [GROUP_PIPS, "Flach", [8, 6, 4], "≤ {v}", "Würfel mit mehr als {v} Augen zählen nicht."],
	STEEP: [GROUP_PIPS, "Steil", [3, 4, 5], "≥ {v}", "Würfel mit weniger als {v} Augen zählen nicht."],
	TILTED_FLOOR: [GROUP_PIPS, "Schieflage", [], "ungerade", "Nur ungerade Augen zählen."],
	BALANCED_SCALES: [GROUP_PIPS, "Gleichgewicht", [], "gerade", "Nur gerade Augen zählen."],
	NARROW: [GROUP_DICE, "Schmal", [5, 4, 3], "≤ {v} Würfel", "Höchstens {v} gewählte Würfel."],
	FULL_COUNT: [GROUP_DICE, "Vollzählig", [5, 6], "≥ {v} Würfel", "Mindestens {v} gewählte Würfel."],
	REGULAR: [GROUP_COMBO, "Stammgast", [1, 2, 3], "ohne Top {v}", "Deine {v} meistgespielten Kombinationen zählen nicht."],
	ALL_ROUNDER: [GROUP_COMBO, "Allrounder", [], "jede 1×", "Jede Kombination nur 1×."],
	STANDARD_PROTOCOL: [GROUP_COMBO, "Standardprotokoll", [], "eine Art", "Nur eine Kombinationsart."],
	SWIFT: [GROUP_REROLL, "Zügig", [2, 1, 0], "≤ {v} Neuwürfe", "Höchstens {v} Neuwürfe."],
	DARING: [GROUP_REROLL, "Wagemut", [1, 2], "≥ {v} Neuwürfe", "Mindestens {v} Neuwürfe."],
	FRESH: [GROUP_BLOCK, "Frisch", [], "1. Einsatz", "Nur der erste Einsatz eines Blocks."],
	ROTATION: [GROUP_BLOCK, "Wechsel", [], "Block 1×", "Jeder Block nur 1×."],
}
## Einzahl, wo {v} = 1 sonst falsch klänge: id -> [Marke, Satz].
const SINGULAR := {
	REGULAR: ["ohne Top 1", "Deine meistgespielte Kombination zählt nicht."],
	SWIFT: ["≤ 1 Neuwurf", "Höchstens 1 Neuwurf."],
	DARING: ["≥ 1 Neuwurf", "Mindestens 1 Neuwurf."],
}

@export var id: String = ""
@export var group: String = ""
@export var display_name: String = ""
@export var step: int = 0

static func make(rule_id: String, at_step := 0) -> BarRule:
	if not CATALOG.has(rule_id):
		return null
	var rule := BarRule.new()
	rule.id = rule_id
	rule.group = CATALOG[rule_id][0]
	rule.display_name = CATALOG[rule_id][1]
	rule.step = clampi(at_step, 0, step_count(rule_id) - 1)
	return rule

static func ids() -> Array[String]:
	var out: Array[String] = []
	out.assign(CATALOG.keys())
	return out

static func ids_of(rule_group: String) -> Array[String]:
	return ids().filter(func(rule_id: String) -> bool: return CATALOG[rule_id][0] == rule_group)

## Jede Regel in ihrer ersten Stufe.
static func all() -> Array[BarRule]:
	var out: Array[BarRule] = []
	for rule_id in ids():
		out.append(make(rule_id))
	return out

static func step_count(rule_id: String) -> int:
	return maxi(1, (CATALOG[rule_id][2] as Array).size())

## Die Zahl der Stufe (0 = die Regel hat keine).
func value() -> int:
	var values: Array = CATALOG[id][2]
	return int(values[step]) if not values.is_empty() else 0

func mark() -> String:
	return _filled(0, 3)

func text() -> String:
	return _filled(1, 4)

func can_tighten() -> bool:
	return step + 1 < step_count(id)

## Dieselbe Regel eine Stufe schärfer; diese hier bleibt.
func tightened() -> BarRule:
	return make(id, step + 1)

func _filled(singular_at: int, at: int) -> String:
	if value() == 1 and SINGULAR.has(id):
		return SINGULAR[id][singular_at]
	return String(CATALOG[id][at]).format({"v": value()})
