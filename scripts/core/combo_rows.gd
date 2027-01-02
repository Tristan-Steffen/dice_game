class_name ComboRows
## Die PYRAMIDE der Kombinationen: fünf Ebenen, jede Kombination hat EINEN Steckplatz. Reihe 0 ist die Spitze,
## 4 der Boden; ein Platz ist überall (Reihe, Platz von links).

const LEVELS: Array = [
	[DiceScoring.SIX_KIND],
	[DiceScoring.LARGE_STRAIGHT, DiceScoring.FIVE_KIND],
	[DiceScoring.FOUR_KIND_AND_PAIR, DiceScoring.DOUBLE_THREE_KIND],
	[DiceScoring.FOUR_KIND, DiceScoring.FULL_HOUSE, DiceScoring.THREE_PAIRS],
	[DiceScoring.SMALL_STRAIGHT, DiceScoring.THREE_KIND, DiceScoring.TWO_PAIR, DiceScoring.TWO_KIND],
]
const ROWS := 5
const SLOTS := 12
## Alle Platten in Fallfolge; ihr Index ist der PLATTEN-INDEX der Wertung.
const ORDER: Array[String] = [
	DiceScoring.SIX_KIND, DiceScoring.LARGE_STRAIGHT, DiceScoring.FIVE_KIND, DiceScoring.FOUR_KIND_AND_PAIR,
	DiceScoring.DOUBLE_THREE_KIND, DiceScoring.FOUR_KIND, DiceScoring.FULL_HOUSE, DiceScoring.THREE_PAIRS,
	DiceScoring.SMALL_STRAIGHT, DiceScoring.THREE_KIND, DiceScoring.TWO_PAIR, DiceScoring.TWO_KIND,
]
## Wohin das Licht einer Kombination fällt; der Boden gibt nichts weiter.
const FALLS := {
	DiceScoring.SIX_KIND: [DiceScoring.LARGE_STRAIGHT, DiceScoring.FIVE_KIND],
	DiceScoring.LARGE_STRAIGHT: [DiceScoring.FOUR_KIND_AND_PAIR],
	DiceScoring.FIVE_KIND: [DiceScoring.DOUBLE_THREE_KIND],
	DiceScoring.FOUR_KIND_AND_PAIR: [DiceScoring.FOUR_KIND, DiceScoring.FULL_HOUSE],
	DiceScoring.DOUBLE_THREE_KIND: [DiceScoring.FULL_HOUSE, DiceScoring.THREE_PAIRS],
	DiceScoring.FOUR_KIND: [DiceScoring.SMALL_STRAIGHT, DiceScoring.THREE_KIND],
	DiceScoring.FULL_HOUSE: [DiceScoring.THREE_KIND, DiceScoring.TWO_PAIR],
	DiceScoring.THREE_PAIRS: [DiceScoring.TWO_PAIR, DiceScoring.TWO_KIND],
}

## Die Ebene einer Kombination (-1 = keine, etwa NO_HAND).
static func row_of(key: String) -> int:
	return home_of(key).x

static func keys_of(row: int) -> Array[String]:
	var keys: Array[String] = []
	if is_row(row):
		keys.assign(LEVELS[row])
	return keys

static func is_row(row: int) -> bool:
	return row >= 0 and row < ROWS

static func slots_of(row: int) -> int:
	return (LEVELS[row] as Array).size() if is_row(row) else 0

## Der Steckplatz einer Kombination als (Reihe, Platz); (-1, -1) = keiner.
static func home_of(key: String) -> Vector2i:
	for row in ROWS:
		var slot := (LEVELS[row] as Array).find(key)
		if slot >= 0:
			return Vector2i(row, slot)
	return Vector2i(-1, -1)

static func key_at(row: int, slot: int) -> String:
	return LEVELS[row][slot] if slot >= 0 and slot < slots_of(row) else ""

## Der Steckplatz eines Platten-Index.
static func home_at(index: int) -> Vector2i:
	return home_of(ORDER[index]) if index >= 0 and index < SLOTS else Vector2i(-1, -1)

## Was das Licht ab key trifft, key selbst zuerst; jede Kombination genau einmal, in Fallfolge.
static func lit_from(key: String) -> Array[String]:
	var hit := {key: true}
	var out: Array[String] = []
	for plate in ORDER:
		if hit.has(plate):
			out.append(plate)
			for below: String in FALLS.get(plate, []):
				hit[below] = true
	return out

## Dasselbe je TIEFE: [[key], [darunter], …]. Jeder Fall geht genau eine Ebene tiefer.
static func falls_from(key: String) -> Array:
	var out: Array = []
	var top := row_of(key)
	for plate in lit_from(key):
		var depth := row_of(plate) - top
		while out.size() <= depth:
			out.append([] as Array[String])
		out[depth].append(plate)
	return out

## Ebenen über dem Boden, 0 bis 4; so oft kommt der Zuschlag eines Moduls dazu. Ohne Reihe 0.
static func tier_of(row: int) -> int:
	return ROWS - 1 - row if is_row(row) else 0

## "Ebene 5" für die Spitze.
static func title_of(row: int) -> String:
	return "Ebene %d" % (ROWS - row)

# --- Platz für weitere Module ------------------------------------------------------

## Der Platz einer Belegung: {free: freie Plätze, twins: {Zwillings-Schlüssel: Anzahl}}.
static func room_of(combo_parts: Dictionary) -> Dictionary:
	var room := {"free": 0, "twins": {}}
	for row in ROWS:
		var sockets: Array = combo_parts.get(row, [])
		room["free"] += maxi(0, slots_of(row) - ComboPartEffects.part_count(sockets))
		for part: ComboPart in sockets:
			_add_twin(room, part)
	return room

## Findet das Modul einen freien Platz oder einen Zwilling?
static func fits(room: Dictionary, part: ComboPart) -> bool:
	return part != null and (int(room["free"]) > 0 or _has_twin(room, part))

## Belegt den Platz des Moduls, einen Zwilling zuerst; das Ergebnis kann selbst Zwilling sein.
static func claim(room: Dictionary, part: ComboPart) -> bool:
	if not fits(room, part):
		return false
	if _has_twin(room, part):
		var twins: Dictionary = room["twins"]
		twins[_twin_key(part.id, part.level)] -= 1
		_add_twin(room, part.merged(part))
	else:
		room["free"] -= 1
		_add_twin(room, part)
	return true

static func _has_twin(room: Dictionary, part: ComboPart) -> bool:
	return part.can_rise() and int((room["twins"] as Dictionary).get(_twin_key(part.id, part.level), 0)) > 0

static func _add_twin(room: Dictionary, part: ComboPart) -> void:
	if part == null or not part.can_rise():
		return
	var key := _twin_key(part.id, part.level)
	room["twins"][key] = int(room["twins"].get(key, 0)) + 1

static func _twin_key(part_id: String, level: int) -> String:
	return "%s:%d" % [part_id, level]
